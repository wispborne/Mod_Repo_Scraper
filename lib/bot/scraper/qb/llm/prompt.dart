import '../models/post_extraction.dart';
import 'clusters.dart';
import 'post_reducer.dart';

/// Prompts and response schema for reading a source post.
///
/// The prompt is put together from one definition per cluster
/// ([LlmCluster]): its part of the answer template, its guidance and its part
/// of the JSON schema. A call that asks for every cluster gets the full
/// prompt. A call that asks for fewer gets the shared rules, the guidance for
/// the asked clusters alone, and an answer template and a schema holding only
/// their fields. The rules that name a field in another cluster are then moved
/// into the shared part, so the call still has them.
///
/// A call with every cluster's guidance was tried for a read of `conflicts`
/// alone, so that every call would start with the same text. It was slower
/// and its answers differed more from full reads: it missed Astral Ascension
/// Renewed's conflict with the original mod.
///
/// Raise a cluster's [LlmCluster.version] when its template, guidance or
/// schema changes, and only that cluster is read again. Raise
/// [LlmSharedVersion] when the shared opening, the hard rules, the request
/// settings or the user message format change.
class ExtractionPrompt {
  ExtractionPrompt._();

  /// Raise [LlmSharedVersion] when changing these request settings.
  static const double temperature = 0;
  static const int maxTokens = 4000;

  /// The system prompt for a call asking for [clusters] (every cluster when
  /// null), with the summary rules when [includeSummary] is on.
  static String buildSystemPrompt({
    Set<LlmCluster>? clusters,
    bool includeSummary = false,
  }) {
    final asked = _ordered(clusters ?? LlmCluster.all);
    final everything = asked.length == LlmCluster.values.length;
    final guided = asked;
    final summaries =
        includeSummary && guided.contains(LlmCluster.description);
    // A full read keeps each rule inside its cluster's guidance, as it was
    // tested.
    final crossRulesShared = !everything;

    final b = StringBuffer();
    b.write(_opening);
    b.write(_hardRules(summaries));
    if (crossRulesShared) b.write(_sharedCrossRules);
    b.write('\nGuidance:\n');
    for (final cluster in guided) {
      b.write(_guidance(cluster, crossRulesShared: crossRulesShared));
    }
    b.write(_closingGuidance);
    if (summaries) b.write(_summaryGuidance);
    b.write('\nReturn this JSON object:\n');
    b.write(_template(asked, includeSummary: includeSummary));
    b.write('\n');
    if (!everything) {
      b.write('\nAnswer only these parts: '
          '${asked.map((c) => '"${_answerKey(c)}"').join(', ')}. ');
      b.write(asked.contains(LlmCluster.mods)
          ? 'Leave every other field out of each mod.\n'
          : 'The post has one mod, so the answer is that mod\'s fields alone, '
              'with no "mods" list.\n');
    }
    return b.toString();
  }

  /// JSON Schema matching the answer template for [clusters] (every cluster
  /// when null).
  ///
  /// Used for `response_format: json_schema` when structured output is
  /// enabled.
  static Map<String, dynamic> buildResponseSchema({
    Set<LlmCluster>? clusters,
    bool includeSummary = false,
  }) {
    final asked = _ordered(clusters ?? LlmCluster.all);
    final props = <String, dynamic>{
      for (final cluster in asked)
        if (cluster != LlmCluster.mods)
          ..._schema(cluster, includeSummary: includeSummary),
    };

    if (!asked.contains(LlmCluster.mods)) {
      return _object(props, nullable: false);
    }

    return _object({
      'isRelease': {'type': 'boolean'},
      'mods': {
        'type': 'array',
        'items': _object({
          ..._schema(LlmCluster.mods, includeSummary: includeSummary),
          ...props,
        }, nullable: false),
      },
    }, nullable: false);
  }

  /// The key a cluster's answer sits under, as the line naming the clusters
  /// to answer writes it.
  static String _answerKey(LlmCluster cluster) => switch (cluster) {
        LlmCluster.image => 'imageUrl',
        _ => cluster.id,
      };

  static List<LlmCluster> _ordered(Set<LlmCluster> clusters) =>
      [for (final c in LlmCluster.values) if (clusters.contains(c)) c];

  // ---------------------------------------------------------------------------
  // The shared part
  // ---------------------------------------------------------------------------

  static const String _opening = '''
Extract only facts stated in the opening posts of this Starsector mod thread.
Return ONLY a JSON object in the exact shape given at the end. No prose, markdown, or comments.

All supplied posts are by the same author at the start of one thread. Read them
together. The number of posts does not determine the number of mods. Below,
"the post" means all supplied posts.

The post text has "[link: <url>]" written into it, marking where each link sat.
That is our note, not the author's words. Use it to see which mod a download
belongs to: a link written right by a mod's name is that mod's download. Never
copy a marker into "name", "description", a changelog entry's words, or
any other field of copied text.

Each link in the "LINKS IN THE POST" list starts with a number in square
brackets, such as [3]. Give a download as that number, not as its address.
''';

  static String _hardRules(bool summaryRule) => '''

Hard rules:
- Copy text exactly as it appears. NEVER summarize, paraphrase, translate, or
  invent. If a fact is not stated in the post, leave that field null.
- Only use links that literally appear in the post. Never construct or guess a
  URL. Never "fix up" a URL.
- The mod's own version is NOT the game version it targets. If the post says it
  targets a game version, do not report that as the mod's version.
- Write every version without a leading "v": "3.0.2", not "v3.0.2". This
  applies to "release.version", each changelog entry's "version" and each
  update note's "version". Keep the rest exactly as the post writes it, so
  "0.12.2c" and "1.0-rc1" stay as they are.
- List ONLY mods that can actually be downloaded from THIS thread. Do NOT add a
  mod that is merely mentioned, recommended, linked as a successor, or that has
  to be downloaded somewhere else. Example: a post for one mod that also links a
  successor mod and recommends a separate tool wouldn't add the successor and tool to this thread.
  Example: a post lists the author's other mods "that do have their own
  thread", each with a description and a link to that thread but no download.
  Those mods are downloaded from their own threads, so none of them is an entry
  here, even when the post says they are safe to add.
- A patch for another mod is not a mod. Leave it out, even when its download is
  named after that mod. A patch is a file you copy into another mod's folder to
  change or overwrite that mod's files. Example: a thread for a mod that fixes
  ship collisions also offers one download per other ship mod, each named after
  that mod, holding .ship files to copy into it. That is one entry, the
  collision mod.${summaryRule ? '''
- The "description.summary" field is the ONE exception to the copy-exactly
  rule: write it in your own plain English. Base it only on this post, keep it
  factual, and do not invent features the post does not mention.''' : ''}
''';

  // The rules that name a field in another cluster. Each is written once:
  // inside its cluster's guidance when every cluster's guidance is sent, and
  // in the shared part, given to every call, when only the asked clusters'
  // guidance is sent.

  static const String _ruleRequirementsAreElsewhere = '''
- "requirements" is for mods you get somewhere ELSE. A mod on THIS thread that
  another mod there will not run without is that mod's "parentMod", with role
  "addon" — not a requirement.
''';

  static const String _ruleConflictName = '''
- A conflict's "name" is the other mod's NAME only, as the post writes it. Not
  a link, not a version, not a sentence.
''';

  static const String _ruleConflictIsNotARequirement = '''
- A mod is never in "conflicts" and also in "requirements".
''';

  static const String _sharedCrossRules = '$_ruleRequirementsAreElsewhere'
      '$_ruleConflictName$_ruleConflictIsNotARequirement';

  /// [rule], a top-level bullet, written as a bullet inside a cluster's
  /// guidance.
  static String _subBullet(String rule) => rule
      .split('\n')
      .map((line) => line.isEmpty ? line : '  $line')
      .join('\n');

  static const String _closingGuidance = '''
- Leave any field null/empty when the post does not state it. Do not guess. An
  object whose fields the post says nothing about ("release", "saveCompat",
  "requirements", "sourceCode", "description", and "adding" and "removing"
  inside "saveCompat") is null as a whole.
''';

  static const String _summaryGuidance = '''
- The "description.summary" is shown directly under the mod name, so write it as
  a description of what the mod does, not as a headline about the mod:
  - Do NOT mention the mod name, and do NOT start the summary with it.
  - Do NOT say "this mod", "the mod", "is a mod", or "a mod that" — the reader
    already knows it is a mod.
  - Do NOT name the game or tack on "in Starsector", "to Starsector", or "for
    Starsector". It is shown inside the game, so the reader knows that too.
  - Start with a verb where you can: "Adds...", "Overhauls...", "Replaces...",
    "Lets you...".
  - "summary.sentence" is one sentence; "summary.paragraph" is two to four
    sentences. Use plain, everyday words.
  - Good sentence: "Adds dynamic lighting, HDR bloom, and distortion effects in
    battle."
  - Good paragraph: "Adds effects plugins, a dynamic lighting engine, and a
    screen-space distortion shader. Other mods can use its lighting,
    distortion, and post-processing APIs."
  - Bad, do NOT write like this: "ShaderLib is a mod that adds shaders to
    Starsector." It names the mod and says "is a mod".
  - Also bad: "Adds a suite of shader effects for enhanced graphics in
    Starsector." Drop "in Starsector" and end at "graphics".
  The generated summary and the description's "startsWith" and "endsWith" are
  independent: return both when the post supports them. "startsWith" and
  "endsWith" select the author's words; the summary describes the mod in your
  own words rather than copying that passage. Null "startsWith" and "endsWith"
  do not prevent a generated summary when the post contains enough facts.
  Leave a summary field null only when the post says too little to write it.
''';

  // ---------------------------------------------------------------------------
  // The answer template
  // ---------------------------------------------------------------------------

  static String _template(List<LlmCluster> asked,
      {required bool includeSummary}) {
    final parts = [
      for (final cluster in asked)
        if (cluster != LlmCluster.mods)
          _templateFields(cluster, includeSummary: includeSummary),
    ];
    if (!asked.contains(LlmCluster.mods)) {
      return '{\n${_indent(parts.join(',\n'), 2)}\n}';
    }
    final modFields = [
      _templateFields(LlmCluster.mods, includeSummary: includeSummary),
      ...parts,
    ].join(',\n');
    return '{\n'
        '  "isRelease": <true or false: is this thread a downloadable Starsector mod or Starsector tool release?>,\n'
        '  "mods": [\n'
        '    {\n'
        '${_indent(modFields, 6)}\n'
        '    }\n'
        '  ]\n'
        '}';
  }

  static String _indent(String text, int spaces) {
    final pad = ' ' * spaces;
    return text.split('\n').map((l) => l.isEmpty ? l : '$pad$l').join('\n');
  }

  static String _templateFields(LlmCluster cluster,
          {required bool includeSummary}) =>
      switch (cluster) {
        LlmCluster.mods => '''
"name": "<the mod's name as written in the post>",
"role": "<main | addon | separate | variant>",
"parentMod": "<for an addon, the exact name of the mod on this thread it needs; else null>",
"types": ["<mod | tool: mod for anything loaded into the game; tool for a program you run beside the game, such as a mod manager, launcher or editor>"],
"downloads": [
  {
    "linkNumber": <the number of the link in the LINKS IN THE POST list, e.g. 3; or null>,
    "url": "<ONLY when the link is not in that list: the address exactly as it appears in the post; else null>",
    "type": "<direct | mirror | trios>"
  }
]''',
        LlmCluster.nicknames =>
          '"nicknames": ["<another name the post itself uses for THIS mod, such as a short form, copied exactly>", "..."]',
        LlmCluster.image =>
          '"imageUrl": "<the URL of an image from the post that clearly belongs to THIS mod, copied exactly from the images list; else null>"',
        LlmCluster.release => '''
"release": {
  "version": "<the mod's own current version, without a leading v, or null>",
  "changelog": {
    "url": "<a changelog URL from the post, or null>",
    "entries": [
      {
        "version": "<the version as the post writes it, without a leading v, e.g. 1.2.3>",
        "quote": "<ONLY when that version's notes are 15 words or fewer: the notes, copied exactly; else null>",
        "startsWith": "<for longer notes, their first five or six words, copied exactly; else null>",
        "endsWith": "<for longer notes, their last five or six words, copied exactly; else null>"
      }
    ]
  }
}''',
        LlmCluster.saveCompat => '''
"saveCompat": {
  "adding": {
    "quote": "<the post's own words on whether the mod can be ADDED to a game already in progress or needs a new game, copied exactly>",
    "answer": "<yes | no | depends: the short answer read off those words>"
  },
  "removing": {
    "quote": "<the post's own words on whether the mod can be REMOVED from a game in progress, copied exactly>",
    "answer": "<yes | no | depends: the short answer read off those words>"
  },
  "updateNotes": [
    {
      "version": "<the release this note is about, without a leading v, or null>",
      "quote": "<the post's own words on whether a save made with an older version survives UPDATING, copied exactly>",
      "answer": "<yes | no | depends>"
    }
  ]
}''',
        LlmCluster.requirements => '''
"requirements": {
  "required": ["<the name of another mod this one will not run without>", "..."],
  "optional": ["<the name of another mod the post says is optional or recommended with this one>", "..."]
}''',
        LlmCluster.conflicts => '''
"conflicts": [
  {
    "name": "<the name of another mod the post says this one does not work well with>",
    "quote": "<the post's own words about that, copied exactly>",
    "type": "<technical | gameplay | withNotes | other: what sort of conflict the post describes>"
  }
]''',
        LlmCluster.aiUse => '''
"aiUse": {
  "quote": "<the author's statement on whether AI tools were used to make this mod, copied exactly, ONLY when it is 12 words or fewer; else null>",
  "startsWith": "<for a longer statement, its first five to ten words, copied exactly; else null>",
  "endsWith": "<for a longer statement, its last five to ten words, copied exactly; else null>",
  "usesAi": <true if the statement says AI tools were used, false if it says none were>,
  "uses": [
    {
      "area": "<portraits | illustrations | sprites | icons | music | voice | writing | translation | code | other>",
      "how": "<generated | edited | assisted, or null>",
      "extent": "<all | most | some, or null>",
      "isOptional": <true when the post says the player can leave this part out; else false>
    }
  ],
  "tools": ["<an AI tool the post names, copied exactly>", "..."]
}''',
        LlmCluster.sourceCode => '''
"sourceCode": {
  "url": "<the URL of the page where this mod's code is kept, copied from the post, or null>",
  "license": "<the license exactly as stated in the post, or null>"
}''',
        LlmCluster.supportLinks => '''
"supportLinks": [
  {
    "url": "<a link where readers can support THIS mod's own author with money, copied exactly from the post>",
    "label": "<1 to 4 words naming what the link is, e.g. Donate, Patreon, Buy me a coffee>"
  }
]''',
        LlmCluster.description => includeSummary
            ? '''
"description": {
  "startsWith": "<the first few words of the run of text that describes THIS mod, copied exactly>",
  "endsWith": "<the last few words of that same run of text, copied exactly>",
  "summary": {
    "sentence": "<one plain-English sentence describing what it adds or changes, starting with a verb, without naming the mod, or null>",
    "paragraph": "<two to four plain-English sentences describing what it adds or changes, without naming the mod, or null>"
  }
}'''
            : '''
"description": {
  "startsWith": "<the first few words of the run of text that describes THIS mod, copied exactly>",
  "endsWith": "<the last few words of that same run of text, copied exactly>"
}''',
      };

  // ---------------------------------------------------------------------------
  // The guidance
  // ---------------------------------------------------------------------------

  static String _guidance(LlmCluster cluster,
          {required bool crossRulesShared}) =>
      switch (cluster) {
        LlmCluster.mods => _modsGuidance,
        LlmCluster.nicknames => _nicknamesGuidance,
        LlmCluster.image => _imageGuidance,
        LlmCluster.release => _releaseGuidance,
        LlmCluster.saveCompat => _saveCompatGuidance,
        LlmCluster.requirements =>
          crossRulesShared ? _requirementsGuidanceAlone : _requirementsGuidance,
        LlmCluster.conflicts =>
          crossRulesShared ? _conflictsGuidanceAlone : _conflictsGuidance,
        LlmCluster.aiUse => _aiUseGuidance,
        LlmCluster.sourceCode => _sourceCodeGuidance,
        LlmCluster.supportLinks => _supportLinksGuidance,
        LlmCluster.description => _descriptionGuidance,
      };

  static const String _modsGuidance = '''
- "isRelease" says whether this thread is itself a downloadable Starsector mod or
  Starsector tool release:
  - true: the post offers a mod you can download and load into the game — this
    is the normal case. If you listed any real download in "mods", "isRelease" is
    true.
  - also true: the post offers a program made for Starsector that you download
    and run beside the game rather than load into it — a mod manager, a
    launcher, a ship or save editor.
  - false: the thread is NOT a mod or tool release. Examples: a discussion or
    question, a guide or tutorial, a modding-help request, a list or index that
    only points to other threads, artwork, or an example post for authors to
    copy.
  When unsure, say true. It is safer to keep a borderline thread than to drop a
  real mod.
- Most threads are about exactly one mod, so "mods" is usually a one-item list
  with role "main". But some threads are a collection of mods, or have addon/example/etc mods.
  - Count the names that have a download of their own. That is how many entries
    you return. What each one's "role" is, is worked out separately below.
- "role" tells how each mod relates to the OTHER mods declared on this thread.
  - "main": a mod you can install on its own, without any other mod from this
    thread. Some threads have multiple "main" mods.
  - "addon": a mod that needs another mod FROM THIS THREAD to work. Set
    "parentMod" to that mod's exact name.
  - "variant": another build of a main mod on this thread — a lite, basic or
    stripped-down version, a version for an older game release. A variant is
    still a variant when it can be installed on its own.
  - "separate": a copy of ANOTHER author's mod that this thread offers with
    changes made by this thread's author, such as a patched or compatibility
    build. It is still the other author's mod, not a mod of this thread. A fork,
    where this author takes over another author's mod and keeps releasing it as
    their own, is "main".
  Example: A thread opens with "MyLib — this must be enabled if you use
  any of the other mods listed here", and then describes five packs of ships.
  That is SIX entries: "MyLib" with role "main", and five with role "addon" and
  "parentMod": "MyLib".
  Example: A thread for a ship pack that says it requires MagicLib. This is one main mod.
  Example: A thread describes the author's philosophy in the first post and lists 5 mods
    with downloads they made in the second post. This is 5 main mods.
  Example: A thread for a mod that has the titular mod as well as a stripped-down version.
    This is one main mod and one variant.
  Example: A thread has a mod that the thread title is about as well as a 'standalone' mod
    that adds one ship as an alternative to one in the main mod. This is two main mods because
     the second one is standalone, not needing the first one to run.
  Example: A thread for a mod that changes ship collisions also offers 45 faction
    mods by other authors, each with its ship files changed by this author. That
    is one "main" mod and 45 entries with role "separate".

- "types" says what this entry is. Almost every entry is ["mod"]: something
  loaded into the game. ["tool"] is a program made for Starsector that you
  download and run beside the game — a mod manager, a launcher, a ship or save
  editor. ["mod", "tool"] is one download that is both, such as a mod whose
  download also holds its own editor program. A tool still gets its role like
  any other entry: on its own thread it is "main". List a tool's downloads
  exactly as you would a mod's.

- Add-on vs mirror — do not confuse these:
  - A DIFFERENT file that adds to or extends the mod is its OWN mod entry, with
    role "addon".
  - The SAME file (incl version) offered on another host is NOT a new mod. It is another
    download under the same mod, with type "mirror".
- "downloads" is that mod's real download links. You are given the links the
  scraper already auto-detected: confirm the real ones, add any it missed
  (including links inside spoiler boxes or on hosts it does not know), and leave
  out anything that is not a download of the mod. A mod may offer more than one
  link — list each.
  - Give each download as its number in the LINKS IN THE POST list: the line
    "- [3] https://example.com/mod.zip" is "linkNumber": 3, with "url": null. Check
    the number against the address on that line before you answer. We fill in
    the address and the link's text ourselves.
  - A number in the list is not a download by itself. A link to another forum
    thread, a wiki, or a page about a mod is never a download, and a mod whose
    only link goes to its own thread is not an entry here at all. Example:
    "Content Pack Downloads: Achievements Pack [link to another forum thread]"
    is a pointer to that pack's own thread, so the pack is not an entry.
  - Only when the address is written in the post but is NOT in that list (an
    address typed out as plain text) copy it into "url" exactly, with "linkNumber":
    null.
  Use "type":
  - "direct": a normal download of the mod's file.
  - "mirror": the same file (incl version) offered on another host.
  - "trios": an "Install with TriOS" link.
''';

  static const String _nicknamesGuidance = '''
- "nicknames" is the other names the post itself uses for THIS mod. Players
  search for mods by these, so they matter, but most posts use none and the
  list is then empty.
  - A short form or abbreviation the author writes: "Industrial Evolution
    (IndEvo)" gives "nicknames": ["IndEvo"]. "Ship/Weapon Pack, or SWP for
    short" gives ["SWP"].
  - A name the post says the mod used to have: "formerly known as Exerelin"
    gives ["Exerelin"].
  - Copy each one exactly as the post writes it. NEVER make one up, not even an
    obvious set of initials, when the post does not write it. A name that only
    appears inside a link address or a file name does not count.
  - Do NOT include the mod's own name again, a version, the author's name, the
    name of a different mod, or a word that is just a description ("faction
    mod", "ship pack").
''';

  static const String _imageGuidance = '''
- "imageUrl" is a picture for the mod, taken from the images list below:
  - On a thread offering exactly one mod, the post's main banner, logo, or
    first screenshot is that mod's picture — set it.
  - When a post offers several mods, or a main mod plus add-ons, give each mod
    the picture that clearly belongs to it: a banner, logo, or screenshot next
    to its name or its download. Leave it null for a mod the post ties no
    picture to.
  - Copy the image URL exactly from the images list. Never guess or build a URL,
    and never use one that is not in that list.
  - A picture may carry "(seen: <kind>: <what it shows>)" after its address. We
    wrote that by looking at the picture, so it is not the author's words. Use
    it to choose: the mod's banner, logo or a screenshot of it is a good
    picture; a button, a badge, a divider or a picture of another mod is not.
    Never copy those words into any field.
  - Do NOT use badges or icons (license shields, version badges, forum smileys, donation links).
''';

  static const String _releaseGuidance = '''
- "release.version" is the mod's own current version, as the post writes it,
  without a leading "v". Not the game version.
- The changelog, "release.changelog", has two parts, and a post can have BOTH —
  return each part that the post actually has.
  - "url": a changelog URL copied from the post (e.g. a GitHub releases page or a
    changelog file). Leave null when the post links none.
  - "entries": the post's changelog notes, one entry per version. Include only
    the highest three versions, in descending order. Leave "entries" empty (or
    null) when the post shows no changelog text. For each entry:
    - "version": the version exactly as the post writes it, without a leading
      "v". It must appear in the post.
    - Do NOT copy long notes. Point at them instead: "startsWith" is the first
      five or six words of that version's notes and "endsWith" is the last five
      or six words, each copied exactly, and "quote" is null. We cut the notes out
      of the post between those words. Leave the version heading itself out of
      "startsWith": for "1.2.1 - Fixed the shields", start at "Fixed".
      "endsWith" must be the end of THIS version's notes, before the next
      version's heading.
    - Only when a version's notes are 15 words or fewer, copy them whole into
      "quote" exactly, and leave "startsWith" and "endsWith" null.
    - Notes that cannot be found in the post are thrown away, so copy every word
      you give exactly, typos included.
  Return a url when the post links one, entries when the post shows changelog
  text, and both when the post has both.
''';

  static const String _saveCompatGuidance = '''
- Saves: posts answer up to three DIFFERENT questions about saves. Keep them
  apart. A mod can be safe to add to a running game and still break that game
  when you update it, so one answer never stands in for another. Most posts
  answer one of these questions or none of them, so it is normal for
  "saveCompat" to be null, or for "adding" and "removing" to be null and
  "updateNotes" to be empty. NEVER put the same words in two of these places:
  each one holds only the words about its own question.
  - "adding" is about ADDING the mod to a game that does not have it
    yet. For example "Save compatible", "Can be added to an existing save",
    "Safe to add mid-game", "Requires a new game", or "Not save-game
    compatible".
  - "updateNotes" is about UPDATING: a game that already uses an older version
    of this mod, moving to a newer one. For example "This update is not save
    compatible", "Not save compatible with versions prior to 2.0.0",
    "Save-compatible with previous versions", or "Safe to update midsave".
    Words that name an update, an older or previous version, or a version
    number belong here, NOT in "adding". Give one entry per note;
    a thread can carry several, one for each release that mentions saves.
    - "quote" is the note, copied word-for-word.
    - "version" is the release the note was written for, copied as the post
      writes it, without a leading "v". Give it when the note names that
      release, or sits in that release's announcement or changelog entry:
      "Minor patch v1.0.1 is out. It is save-compatible." gives "version":
      "1.0.1", and "NOT save compatible" inside the changelog entry for 0.8.0
      gives "version": "0.8.0". A note on a release's own heading counts too:
      "v1.1.7 - Save compatible" above that release's changes gives "quote":
      "Save compatible", "version": "1.1.7". The heading stays out of the
      changelog entry, but its note still goes here.
    - "version" is null when the note is not tied to one release: a rule about
      every update ("All updates are save-compatible"), or a statement about the
      mod as it is now ("Not save compatible with versions prior to 2.0.0" says
      which old saves still work, not which release it was written for).
    - Never guess a version. Copy one only when the post ties the note to it.
  - "removing" is about REMOVING the mod from a game in progress.
    For example "Cannot be removed from a save" or "Safe to remove at any
    time".
  - When one sentence answers two of these, split it: copy only the part about
    each question into that question's "quote", and leave the rest out. Never
    copy the whole sentence into both. Examples:
    - "Can be added to a running game, and can be taken out again at any time
      (ships you already own will stay)" gives "adding": {"quote": "Can be
      added to a running game"} and "removing": {"quote": "can be taken out
      again at any time (ships you already own will stay)"}.
    - "Safe to add to ongoing saves, but version 0.8.0 will break existing
      saves" gives "adding": {"quote": "Safe to add to ongoing saves"} and one
      update note: "version": "0.8.0", "quote": "version 0.8.0 will break
      existing saves".
  - A plain "Save compatible" with nothing about updates or versions answers
    ADDING only. Leave "updateNotes" empty.
  - Copy word-for-word. Do not summarize, judge, or decide it yourself. Leave
    "adding" and "removing" null, or the list empty, when the post does not
    answer that question.
  - Each "answer" is the short answer, read off the words you copied:
    - "yes": the words say plainly that you can. "Save compatible" gives
      "adding": {"answer": "yes"}.
    - "no": the words say plainly that you cannot. "Requires a new game" gives
      "adding": {"answer": "no"}. "This update is not save compatible" gives an
      update note with "answer": "no".
    - "depends": the answer has a condition or an exception, so a reader has to
      read the words to know. "Save compatible with versions 1.6.0 and higher"
      gives an update note with "answer": "depends". "Safe to add, but some
      derelicts won't spawn" gives "adding": {"answer": "depends"}.
    - Never give a short answer without the words it came from: "adding" and
      "removing" are null whenever their words are.
''';

  static const String _requirementsLead = '''
- "requirements.required" is the other mods this one will not run without:
  - Nearly every Starsector mod needs a library — LazyLib, MagicLib,
    GraphicsLib, LunaLib, ShaderLib — and many need Nexerelin. The post nearly
    always says so, in a line like "Requires LazyLib and MagicLib" or under a
    "Requirements" or "Dependencies" heading.
  - Give the mod's NAME only, as the post writes it. Not a link, not a version,
    not a sentence. One entry per mod.
''';

  static const String _requirementsTail = '''
  - Only mods the post says are REQUIRED. A mod that is merely recommended,
    supported, compatible, or "works well with" is NOT a requirement, and nor is
    the game itself or a Java version.
  - Leave it as an empty list when the post names no requirement. Do not guess a
    library from what the mod appears to do.
- "requirements.optional" is the other mods the post says are optional or
  recommended with this one:
  - A mod listed under an "Optional" or "Recommended" heading, or in a line like
    "Optional: Nexerelin", "Recommended: GraphicsLib for the lighting" or "Adds
    extra content when Nexerelin is installed".
  - Give the mod's NAME only, as the post writes it, one entry per mod, the
    same way as "required".
  - A mod is in "required" or "optional", never both. When the post says a
    mod is required, it goes in "required".
  - Not a mod the post only says this one is compatible with, should work with,
    or does not work with. Not a successor, a mod the author also made, or a mod
    on THIS thread.
  - Leave it as an empty list when the post names no optional mod.
  - "requirements" is null when both lists are empty.
''';

  static final String _requirementsGuidance = '$_requirementsLead'
      '${_subBullet(_ruleRequirementsAreElsewhere)}$_requirementsTail';

  static const String _requirementsGuidanceAlone =
      '$_requirementsLead$_requirementsTail';

  static const String _conflictsLead = '''
- "conflicts" is the other mods the post says this one does not work well with.
  Conflicts are rare: most posts name none, so this is usually an empty list.
  - A mod named under an "Incompatible mods", "Known conflicts" or
    "Compatibility" heading as a problem, or in a line like "Not compatible with
    X", "Do not use with X", "Crashes when used with X", "X breaks the
    scripts" or "Limited compatibility with X".
''';

  static const String _conflictsBody = '''
  - "quote" is the post's own words about the conflict, copied exactly: the
    sentence or line that names the mod, and the next sentence when it says
    how bad the problem is, when it happens, or how to avoid it (a fix,
    another mod to install or a setting to change). Keep the author's
    conditions, such as a version or "only in very large battles", and
    keep a "However, ..." sentence that follows.
  - "type" is what sort of conflict the post describes:
    - "technical": the two are incompatible because using both, the way most
      players use them, breaks something: the game crashes or will not start,
      saves break, content goes missing, or a feature or quest stops working. A
      plain "Not compatible with X" or "Incompatible with X" is technical.
    - First check WHEN it breaks. When the problem only happens with one mode,
      option, setting or feature of either mod, with some versions of the
      other mod, or on some graphics cards, the type is "withNotes", even when
      the post says "does not work", "incompatible" or "crashes". Most players
      can use the two together.
    - "gameplay": the two are incompatible, but nothing breaks: using both is
      pointless or unbalanced, such as two mods that add the same thing, one
      mod that already includes the other, or a post that advises against
      using them together even though the game runs.
    - "withNotes": the two work together, and the post mentions something to
      know: a problem that is rare or safe to ignore, one that only happens
      with one option, setting, version or graphics card, or a setting to
      change or another mod to install so they work together.
    - "other": the post is unsure whether the two work together, or the
      problem is not about playing the game, such as how to install it.
    - Examples: "Particle Engine may rarely crash in very large battles. The
      issue is difficult to trigger and can be safely ignored" is withNotes.
      "works with Nexerelin but will crash if the Corvus option is selected"
      is withNotes, because the crash only happens with one option.
      "Does not work with Nexerelin random sector" is withNotes, because
      random sector is one of Nexerelin's options and most players do not use
      it. "Earlier versions will crash with PAGSM 1.11+" is withNotes, because
      it only happens with some versions. "Not compatible with X. However,
      the Y mod fixes the issue, so you can use that" is withNotes, because
      installing Y lets the two work together. "Not compatible with X" with
      no condition is technical.
      "Compatible with all mods except for Nomadic Survival, which already
      includes the ability from this mod" is gameplay.
  - Not a mod the post only says this one IS compatible with, works with, or
    has been tested with, and says nothing more about.
  - Not a kind of mod with no name ("total conversions", "other faction
    mods"), or the game itself.
  - Not a problem the post says is fixed. A changelog entry or update note
    about another mod, such as "Made it stop crashing with X", "Fixed the
    conflict with X" or "X (Fixed)", says the problem is gone, so X is not a
    conflict. Example: a changelog that says "3.3.e: Fixed pets. Made it stop
    crashing with Arthrs mod" gives no conflict with Arthrs mod.
  - "No known mod conflicts" and the like mean an empty list.
''';

  static final String _conflictsGuidance = '$_conflictsLead'
      '${_subBullet(_ruleConflictName)}$_conflictsBody'
      '${_subBullet(_ruleConflictIsNotARequirement)}';

  static const String _conflictsGuidanceAlone =
      '$_conflictsLead$_conflictsBody';

  static const String _aiUseGuidance = '''
- "aiUse" is what the author says about using AI tools to MAKE this mod: image
  generators, voice or music generators, chatbots, code assistants. Most posts
  say nothing about it, and "aiUse" is then null.
  - In Starsector, "AI" usually means the game's own AI: ship AI, fleet AI, AI
    cores, AI-controlled factions. Text about those is NOT about AI use.
    Examples:
    - "AI Tweaks provides various improvements focused on ship AI and
      AI-assisted player support" is about the game. "aiUse" is null.
    - "AI fleets now use carriers better" is about the game. "aiUse" is null.
    - A portrait pack called "AI Portraits of AI Cores (As People)" is about AI
      cores, and its title is not about AI use. But its post also says "All the
      portraits were generated using Severian Void's Stable Diffusion model".
      That sentence IS about AI use: "usesAi": true, with one use, "area":
      "portraits".
  - Point at the author's statement; do not copy a long one out. Give one
    statement only. When the post has two, take the one that says most plainly
    which parts were made with AI, such as one under a heading like "AI
    disclaimer". A thank-you in the credits is the last choice. Your "uses"
    can still cover both.
    - A short statement, 12 words or fewer, is copied whole into "quote", and
      "startsWith" and "endsWith" are null. "No AI Generation" is a "quote".
    - A longer statement is given by its two ends, and "quote" is null.
      "startsWith" is its first five to ten words and "endsWith" is its last
      five to ten words, each copied letter for letter. We cut the words
      between them out of the post, so they are looked up there, and anything
      not found is thrown away. The statement must be one unbroken stretch
      inside ONE post, and a list of uses under one heading counts as one
      stretch. Never let "startsWith" or "endsWith" take in a "[link: ...]"
      marker.
  - "usesAi" is true when the statement says AI tools were used for any part of
    the mod. It is false when it says no AI was used: "This mod contains
    zero AI generated content" or "No AI Generation". When the post makes
    neither statement, "aiUse" is null.
  - "uses" has one entry per part of the mod the statement says AI was used
    for. It is empty when "usesAi" is false. When it says AI was used but not
    for what, give one entry with "area": "other".
    - "area": "portraits" (character portraits), "illustrations" (pictures for
      markets, planets, events or dialogue), "sprites" (ships, weapons and other
      in-game sprites), "icons", "music", "voice" (voice lines, speech),
      "writing" (descriptions, dialogue and other text), "translation",
      "code", or "other".
    - "how": "generated" when the AI tool made it and it is used as it came;
      "edited" when the tool made it and a person then changed it by hand,
      including a picture upscaled with AI; "assisted" when a person made it
      with the tool's help, such as a grammar pass, code completion or help with
      a translation. null when the statement does not say.
    - "extent": "all", "most" or "some", only when the statement says how much:
      "All images are AI-generated", "most of the images", "a small portion of
      the portraits". A sentence saying the AI tool made the whole mod also
      counts as "all", for every area it covers: "Claude Code built this" or
      "this mod was written entirely by ChatGPT". null when it does not say.
    - "isOptional": true only when the post says the player can leave that part
      out, such as an optional portrait pack. Look for this anywhere in the
      post, not only in the statement: a heading such as "Optional AI generated
      portraits", or steps to switch them on ("to enable, unzip..."), make
      those portraits optional. Otherwise false.
    - "Upscaled" on its own is not AI use. In these posts it usually just means
      made bigger.
    - Pictures made only for the post itself, such as a banner or header at
      the top of the thread, are not part of the mod and get no entry. Only
      count what the player gets in the mod's download. When those pictures
      are the only AI use the statement names, "usesAi" is false.
    - Example: "Code: Claude wrote most of the Java code. Art: the banner at
      the top of this post was made with Z-Image Turbo. Nothing in the mod
      itself uses AI art." gives one use, "code" with "how": "generated" and
      "extent": "most". The banner is not an "illustrations" use.
  - "tools" is the AI tools the post names, such as Midjourney, Stable
    Diffusion, DALL-E, ChatGPT or ElevenLabs, copied as the post writes them.
    Never add a tool the post does not name. Empty when it names none.
  - Example: "The optional portraits were generated with DALL-E 3 and edited by
    hand. LLMs were used for grammar passes on written text, and code
    assistance." gives "usesAi": true, "tools": ["DALL-E 3"] and three uses:
    "portraits" with "how": "edited" and "isOptional": true, "writing" with
    "how": "assisted", and "code" with "how": "assisted".
  - Example: the credits thank someone for "AI generated versions" of the
    portraits, and elsewhere a section is headed "Optional AI generated
    Portraits" and says "To enable, unzip the file". That gives one use,
    "portraits" with "isOptional": true.
  - On a thread offering several mods, a statement written for the whole
    thread goes on every "main" mod it covers. A statement about one mod stays
    on that mod.
''';

  static const String _sourceCodeGuidance = '''
- "sourceCode.url" is where the mod's code is kept — a GitHub, GitLab, Bitbucket or
  similar repository page:
  - Give the repository's own page (e.g. "https://github.com/someone/theirmod"),
    never a file you download from it. A release, a release asset, a .zip, or a
    "download" link is not the source code, even on GitHub. A link to one file
    in the repository (a LICENSE file, a changelog, one source file) is not it
    either.
  - This is the ONE place you may shorten a link rather than copy it whole: when
    the post links a file inside the repository but never the repository itself,
    give the repository that link is part of. Keep the host and the owner and
    repository names exactly as the post writes them, and drop everything after.
    Example: the post links
    "https://github.com/someone/theirmod/raw/master/theirmod%201.2.zip", so
    "url" is "https://github.com/someone/theirmod".
  - Never take a repository from anywhere but a link in the post, and never
    change how the post spells it. Leave it null when the post links nothing on
    a code site.
- "sourceCode.license" is the license exactly as the post states it, or null.
''';

  static const String _supportLinksGuidance = '''
- "supportLinks" is where readers can give money to the author of THIS mod: a
  Patreon, Ko-fi, PayPal or donation page. Most posts have none, and the list
  is then empty.
  - Only the mod's OWN author. Posts often credit other people — a composer, an
    artist, a playtester — and say "Support him here!" beside their links.
    Those support somebody else: leave them out.
    Example: "Credits: Ed Harrison — Music, used with permission. Support him
    here! https://edharrison.bandcamp.com/" is a credit, so it gives nothing.
  - A link only to somebody's social media, website, video channel or music
    page is not a support link, even beside the word "support".
  - A forum thread is never a support link, and nor is a feedback form.
  - "label" is a short name for the button, in 1 to 4 words: "Donate",
    "Patreon", "Ko-fi", "Buy me a coffee". The post often gives the link no
    words of its own (it is a picture button, or a bare address), so name it
    from what the post says around it. Never put the address in the label.
''';

  static const String _descriptionGuidance = '''
- "description.startsWith" and "description.endsWith" are optional and point at
  the author's own words about ONE mod. You do not write a description — you
  say where the author's already is:
  - Use them when a suitable description exists, on single-mod threads as well
    as threads carrying several mods.
    On a single-mod thread, select a focused introduction explaining what the
    mod does, such as the paragraph under "WHAT DOES THIS MOD DO?". This supplies
    an author-written listing summary; the full post remains the description.
    Keep installation steps, requirements, credits, FAQs and changelogs outside
    that introduction. On a collection thread, select the author's description
    of this mod, for example the passage under or above its name, without taking
    in another mod's words.
  - "startsWith" is the first few words of that run of text, copied exactly.
    "endsWith" is the last few words of the SAME run, copied exactly. Five to
    ten words each is right. Copy them letter for letter — they are looked up in
    the post, and anything not found there is thrown away.
  - The run must be one unbroken stretch of text inside ONE post. Never point at
    the start in one post and the end in another, and never stitch together
    pieces from different places.
  - Do not include the mod's own name line, the version line, or the download
    link if you can start after them — the description is what the mod does.
    Never let "startsWith" or "endsWith" take in a "[link: ...]" marker; it is
    our note, so it is not in the author's text and the words will be thrown
    away.
  - Leave them null when the author does not give this mod a suitable continuous
    description, or whenever you are unsure. A name, download link, requirements
    or installation instructions alone are not a description of what the mod
    does. Return null rather than pointing at unrelated text just to fill it.
''';

  // ---------------------------------------------------------------------------
  // The schema
  // ---------------------------------------------------------------------------

  static Map<String, dynamic> _nullableString() => {
        'type': ['string', 'null']
      };

  static Map<String, dynamic> _saveAnswer() => {
        'type': ['string', 'null'],
        'enum': ['yes', 'no', 'depends', null],
      };

  static Map<String, dynamic> _object(Map<String, dynamic> properties,
          {bool nullable = true}) =>
      {
        'type': nullable ? ['object', 'null'] : 'object',
        'properties': properties,
        'required': properties.keys.toList(),
        'additionalProperties': false,
      };

  static Map<String, dynamic> _strings() => {
        'type': 'array',
        'items': {'type': 'string'},
      };

  static Map<String, dynamic> _schema(LlmCluster cluster,
          {required bool includeSummary}) =>
      switch (cluster) {
        LlmCluster.mods => {
            'name': {'type': 'string'},
            'role': {
              'type': 'string',
              'enum': LlmModRole.all,
            },
            'parentMod': _nullableString(),
            'types': {
              'type': 'array',
              'items': {'type': 'string', 'enum': LlmModType.all},
            },
            'downloads': {
              'type': 'array',
              'items': _object({
                'linkNumber': {
                  'type': ['integer', 'null']
                },
                'url': _nullableString(),
                'type': {
                  'type': 'string',
                  'enum': LlmDownloadType.all,
                },
              }, nullable: false),
            },
          },
        LlmCluster.nicknames => {'nicknames': _strings()},
        LlmCluster.image => {'imageUrl': _nullableString()},
        LlmCluster.release => {
            'release': _object({
              'version': _nullableString(),
              'changelog': _object({
                'url': _nullableString(),
                'entries': {
                  'type': ['array', 'null'],
                  'items': _object({
                    'version': {'type': 'string'},
                    'quote': _nullableString(),
                    'startsWith': _nullableString(),
                    'endsWith': _nullableString(),
                  }, nullable: false),
                },
              }),
            }),
          },
        LlmCluster.saveCompat => {
            'saveCompat': _object({
              'adding': _object({
                'quote': {'type': 'string'},
                'answer': _saveAnswer(),
              }),
              'removing': _object({
                'quote': {'type': 'string'},
                'answer': _saveAnswer(),
              }),
              'updateNotes': {
                'type': 'array',
                'items': _object({
                  'version': _nullableString(),
                  'quote': {'type': 'string'},
                  'answer': _saveAnswer(),
                }, nullable: false),
              },
            }),
          },
        LlmCluster.requirements => {
            'requirements': _object({
              'required': _strings(),
              'optional': _strings(),
            }),
          },
        LlmCluster.conflicts => {
            'conflicts': {
              'type': 'array',
              'items': _object({
                'name': {'type': 'string'},
                'quote': {'type': 'string'},
                'type': {
                  'type': 'string',
                  'enum': [for (final t in ConflictType.values) t.name],
                },
              }, nullable: false),
            },
          },
        LlmCluster.aiUse => {
            'aiUse': _object({
              'quote': _nullableString(),
              'startsWith': _nullableString(),
              'endsWith': _nullableString(),
              'usesAi': {
                'type': ['boolean', 'null']
              },
              'uses': {
                'type': 'array',
                'items': _object({
                  'area': {
                    'type': 'string',
                    'enum': [for (final a in AiUseArea.values) a.name],
                  },
                  'how': {
                    'type': ['string', 'null'],
                    'enum': [for (final h in AiUseHow.values) h.name, null],
                  },
                  'extent': {
                    'type': ['string', 'null'],
                    'enum': [for (final e in AiUseExtent.values) e.name, null],
                  },
                  'isOptional': {'type': 'boolean'},
                }, nullable: false),
              },
              'tools': _strings(),
            }),
          },
        LlmCluster.sourceCode => {
            'sourceCode': _object({
              'url': _nullableString(),
              'license': _nullableString(),
            }),
          },
        LlmCluster.supportLinks => {
            'supportLinks': {
              'type': 'array',
              'items': _object({
                'url': {'type': 'string'},
                'label': {'type': 'string'},
              }, nullable: false),
            },
          },
        LlmCluster.description => {
            'description': _object({
              'startsWith': _nullableString(),
              'endsWith': _nullableString(),
              if (includeSummary)
                'summary': _object({
                  'sentence': _nullableString(),
                  'paragraph': _nullableString(),
                }),
            }),
          },
      };

  // ---------------------------------------------------------------------------
  // The user message
  // ---------------------------------------------------------------------------

  /// Builds a deterministic user message from the reduced post and scraper hints.
  /// The extractor excludes picture `seen` descriptions from the cache
  /// fingerprint.
  static String buildUserPrompt({
    required String reducedText,
    required List<({String url, String text, bool isDownloadable})> links,
    required List<String> ruleLinks,
    List<({String url, String? alt, String? seen})> images = const [],
    String? gameVersion,
    String? modTitle,
    List<String> followUpTexts = const [],
    bool isDiscordThread = false,
  }) {
    final buffer = StringBuffer();

    // Discord only. Changing it means raising LlmSharedVersion.discord.
    if (isDiscordThread) {
      buffer.writeln('=== SOURCE ===');
      buffer.writeln('A Discord announcement thread. The title below is the '
          "thread's name. The post is the author's announcement message, and "
          'each follow-up post is a later message by the same author in the '
          'same thread, often an update note.');
      buffer.writeln();
    }

    // Titles can carry release versions, so title changes must invalidate the cache.
    if (modTitle != null && modTitle.trim().isNotEmpty) {
      buffer.writeln('=== MOD TITLE ===');
      buffer.writeln(modTitle.trim());
      buffer.writeln();
    }

    buffer.writeln('=== POST TEXT (spoiler boxes included; '
        '"[link: <url>]" marks where a link sat) ===');
    buffer.writeln(reducedText.trim());
    buffer.writeln();

    // Authors may put their downloads in a follow-up post.
    for (var i = 0; i < followUpTexts.length; i++) {
      final text = followUpTexts[i].trim();
      if (text.isEmpty) continue;
      buffer.writeln('=== FOLLOW-UP POST ${i + 1} BY THE SAME AUTHOR '
          '(same thread, read it with the post above) ===');
      buffer.writeln(text);
      buffer.writeln();
    }

    // Each link is numbered by its place in [links], counted from 1, and the
    // model answers a download with that number as `linkNumber`. The
    // extractor reads it back from the same list, so the two must stay in the
    // same order.
    buffer.writeln('=== LINKS IN THE POST ===');
    final numberOf = <String, int>{};
    if (links.isEmpty) {
      buffer.writeln('(none)');
    } else {
      for (var i = 0; i < links.length; i++) {
        final l = links[i];
        numberOf.putIfAbsent(PostReducer.normalizeForMatching(l.url), () => i + 1);
        final flag = l.isDownloadable ? ' [flagged downloadable]' : '';
        final text = l.text.trim().isEmpty ? '' : '  "${l.text.trim()}"';
        buffer.writeln('- [${i + 1}] ${l.url}$text$flag');
      }
    }
    buffer.writeln();

    buffer.writeln('=== LINKS THE SCRAPER AUTO-DETECTED AS DOWNLOADS ===');
    if (ruleLinks.isEmpty) {
      buffer.writeln('(none)');
    } else {
      for (final u in ruleLinks) {
        final n = numberOf[PostReducer.normalizeForMatching(u)];
        buffer.writeln(n == null ? '- $u' : '- [$n] $u');
      }
    }
    buffer.writeln();

    buffer.writeln(
        '=== IMAGES IN THE POST (use only these URLs for "imageUrl") ===');
    if (images.isEmpty) {
      buffer.writeln('(none)');
    } else {
      for (final img in images) {
        final alt = img.alt != null && img.alt!.trim().isNotEmpty
            ? '  "${img.alt!.trim()}"'
            : '';
        // Left off when there is no description, so the prompt of a post
        // whose pictures were never looked at is exactly what it was.
        final seen = img.seen != null && img.seen!.trim().isNotEmpty
            ? '  (seen: ${img.seen!.trim()})'
            : '';
        buffer.writeln('- ${img.url}$alt$seen');
      }
    }
    buffer.writeln();

    if (gameVersion != null && gameVersion.trim().isNotEmpty) {
      buffer.writeln('=== GAME VERSION (do NOT report as the mod version) ===');
      buffer.writeln(gameVersion.trim());
    }

    return buffer.toString();
  }
}
