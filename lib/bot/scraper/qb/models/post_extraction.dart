import 'package:dart_mappable/dart_mappable.dart';

part 'post_extraction.mapper.dart';

// The LLM's answer about one source post, in the format the model writes, the
// store saves and the details file publishes. Field names follow fixed rules:
// the author's words copied exactly are `quote`; a longer passage is pointed
// at by `startsWith` and `endsWith`; an address is `url` inside an object
// named for the thing and `<thing>Url` on its own; the field that says which
// sort an item is, is `type` (or `types` for a list), never `kind`; a yes/no
// field starts with `is` or `uses`; a list has a plural name.
//
// `forum-data-bundle.json` keeps the old format; see `llm_format.dart`.

/// The short answer to one of the save questions on [LlmSaveCompat].
/// [depends] means the post's words are not a plain yes or no — "save
/// compatible with versions 1.6.0 and higher", "safe to add, but some
/// derelicts won't spawn" — so the reader has to read the words themselves.
@MappableEnum()
enum SaveAnswer { yes, no, depends }

/// The author's words on adding the mod to a game in progress, or on taking
/// it out of one, with the short answer read off them. There is never a short
/// answer without its words.
@MappableClass(ignoreNull: true)
class LlmSaveAnswer with LlmSaveAnswerMappable {
  /// The post's own words, copied word for word.
  final String quote;

  /// Yes, no or depends, read off [quote].
  final SaveAnswer? answer;

  LlmSaveAnswer({required this.quote, this.answer});
}

/// One thing the post says about updating: whether a game that already uses an
/// older version of the mod survives moving to a newer one.
///
/// Updating is the one save question whose answer belongs to a release —
/// "Minor patch v1.0.1 is out. It is save-compatible." says nothing about
/// v3.0.2 — so each note carries the release it was written for. [version] is
/// null for a note that is not tied to one release: a standing rule ("All
/// updates are save-compatible") or a statement about the mod as it is now
/// ("Not save compatible with versions prior to 2.0.0").
@MappableClass(ignoreNull: true)
class LlmUpdateNote with LlmUpdateNoteMappable {
  /// The release this note is about, as the post writes it. Null when the note
  /// is not tied to one release.
  final String? version;

  /// The post's own words, copied word for word.
  final String quote;

  /// Yes, no or depends, read off [quote].
  final SaveAnswer? answer;

  LlmUpdateNote({this.version, required this.quote, this.answer});
}

/// What the post says about saves, as three separate questions. A mod can be
/// safe to add to a running game and still break that game when it is
/// updated, so one answer never stands in for another.
/// - [adding]: whether the mod can be added to a game in progress.
/// - [removing]: whether it can be taken out of one.
/// - [updateNotes]: whether a game using an older version survives updating,
///   one note per statement (see [LlmUpdateNote]).
@MappableClass(ignoreNull: true)
class LlmSaveCompat with LlmSaveCompatMappable {
  final LlmSaveAnswer? adding;
  final LlmSaveAnswer? removing;
  final List<LlmUpdateNote>? updateNotes;

  LlmSaveCompat({this.adding, this.removing, this.updateNotes});

  bool get isEmpty =>
      adding == null &&
      removing == null &&
      (updateNotes == null || updateNotes!.isEmpty);
}

/// The type of conflict the author describes.
///
/// - [technical]: incompatible, because using both breaks something: a crash,
///   a game that will not start, broken saves, missing content, or a feature
///   or quest that stops working.
/// - [gameplay]: incompatible, but nothing breaks: using both is pointless or
///   unbalanced, such as two mods that add the same thing.
/// - [withNotes]: compatible, but the author adds a note about a
///   rare problem, one that only happens with one option, version or graphics
///   card, or a setting to change.
/// - [other]: the author is unsure, or the problem is not about playing the
///   game, such as how to install it.
@MappableEnum()
enum ConflictType { technical, gameplay, withNotes, other }

/// A mod the author says conflicts with this one. It may crash, break, or
/// only partly work when both are installed. Most posts name no conflicts.
@MappableClass(ignoreNull: true)
class LlmConflict with LlmConflictMappable {
  /// The other mod's name in the post.
  final String name;

  /// A quote from the author about the conflict. It explains the problem
  /// ("may rarely crash in very large battles", "limited compatibility").
  final String quote;

  /// Null when the answer has no type or gives an unknown value.
  final ConflictType? type;

  LlmConflict({required this.name, required this.quote, this.type});
}

/// Which part of a mod an AI tool was used for, as the author says.
@MappableEnum()
enum AiUseArea {
  portraits,
  illustrations,
  sprites,
  icons,
  music,
  voice,
  writing,
  translation,
  code,
  other,
}

/// How an AI tool was used for one part of a mod.
/// - [generated]: made by the tool and used as it came.
/// - [edited]: made by the tool, then changed by hand.
/// - [assisted]: made by a person with the tool's help — a grammar pass, code
///   completion, help with a translation.
@MappableEnum()
enum AiUseHow { generated, edited, assisted }

/// How much of one part of a mod was made with an AI tool.
@MappableEnum()
enum AiUseExtent { all, most, some }

/// One use of an AI tool the author's statement names. [how], [extent] and
/// [isOptional] are left out when the statement does not say; [isOptional] is
/// written only when true.
@MappableClass(ignoreNull: true)
class LlmAiUseEntry with LlmAiUseEntryMappable {
  final AiUseArea area;
  final AiUseHow? how;
  final AiUseExtent? extent;

  /// True when the player can leave this part of the mod out, such as an
  /// optional portrait pack.
  final bool? isOptional;

  LlmAiUseEntry({required this.area, this.how, this.extent, this.isOptional});
}

/// What the author says about using AI tools to make the mod.
///
/// Only the author's statement counts: nothing is guessed from the pictures or
/// the writing. There are three cases, and they must never be confused:
/// - No [LlmAiUse] at all: the post has not been read with a prompt that asks
///   about AI use yet.
/// - An [LlmAiUse] with [usesAi] null ([LlmAiUse.notStated], written `{}`):
///   the post was read for it and says nothing usable about AI use.
/// - [usesAi] true or false: the author says AI was used, or says none was.
///
/// "AI" in a Starsector post usually means ship AI or AI cores, which is not
/// this.
@MappableClass(ignoreNull: true)
class LlmAiUse with LlmAiUseMappable {
  /// The author's own words, copied from the post and checked against it.
  /// Null when the post says nothing about AI use.
  final String? quote;

  /// True when the author says AI was used, false when they say none was, and
  /// null when the post was read and says nothing about it.
  final bool? usesAi;

  /// What AI was used for. At least one entry when [usesAi] is true, and none
  /// when it is false.
  final List<LlmAiUseEntry>? uses;

  /// The AI tools the post names, each found in the author's own words.
  final List<String>? tools;

  LlmAiUse({this.quote, this.usesAi, this.uses, this.tools});

  /// The post was read for what it says about AI use, and says nothing.
  factory LlmAiUse.notStated() => LlmAiUse();

  /// True when the author says something about AI use, either way.
  bool get isStated => usesAi != null;
}

/// A changelog the LLM found in a post. A post can have both: [url] is a link
/// to the mod's changelog when the post offers one, and [entries] holds the
/// author's notes (never summarized), split by version — keyed by the version
/// string, valued by that version's notes. Either or both may be set. Each
/// entry is checked against the post.
@MappableClass(ignoreNull: true)
class LlmChangelog with LlmChangelogMappable {
  final String? url;
  final Map<String, String>? entries;

  LlmChangelog({this.url, this.entries});

  /// True when there is no link and no entries.
  bool get isEmpty =>
      (url == null || url!.isEmpty) && (entries == null || entries!.isEmpty);
}

/// The mod's own current [version] and its [changelog].
@MappableClass(ignoreNull: true)
class LlmRelease with LlmReleaseMappable {
  final String? version;
  final LlmChangelog? changelog;

  LlmRelease({this.version, this.changelog});

  bool get isEmpty =>
      (version == null || version!.isEmpty) &&
      (changelog == null || changelog!.isEmpty);
}

/// A place readers can support the mod's own author (Patreon, Ko-fi, PayPal,
/// ...). [url] is the link exactly as it appeared in the post; [type] is what
/// sort of page it is, worked out from the link's host — see
/// [SupportLinkType].
///
/// [label] is a few words from the model saying what the link is ("Donate",
/// "Author's Patreon"), for a host [type] has no name for. The post itself
/// rarely says: a donation link is usually a picture button or a bare
/// address, so naming it by its host would give "sc2mafia.com" or "bit.ly".
/// Written only when there is one.
@MappableClass(ignoreNull: true)
class LlmSupportLink with LlmSupportLinkMappable {
  final String url;
  final String type;
  final String? label;

  LlmSupportLink({required this.url, required this.type, this.label});

  /// Builds a support link, working out its [type] from the [url]'s host and
  /// tidying the model's [label] (see [SupportLinkType.cleanLabel]).
  factory LlmSupportLink.fromUrl(String url, {String? label}) => LlmSupportLink(
      url: url,
      type: SupportLinkType.fromUrl(url),
      label: SupportLinkType.cleanLabel(label));
}

/// Names the type of support page a URL points at, based on its host. Returns
/// [other] for any host we don't have a name for. The values are plain,
/// lowercase words so the viewer and TriOS can match on them.
class SupportLinkType {
  SupportLinkType._();

  static const String other = 'other';

  /// Each entry: a substring to look for in the host, and the type name to use
  /// when it's found. Checked in order, first match wins.
  static const List<(String, String)> _hostRules = [
    ('patreon.', 'patreon'),
    ('ko-fi.', 'kofi'),
    ('kofi.', 'kofi'),
    ('paypal.', 'paypal'),
    ('buymeacoffee.', 'buymeacoffee'),
    ('buymeacoff.ee', 'buymeacoffee'),
    ('liberapay.', 'liberapay'),
    ('subscribestar.', 'subscribestar'),
    ('boosty.', 'boosty'),
    ('opencollective.', 'opencollective'),
    ('github.com/sponsors', 'githubsponsors'),
  ];

  /// The longest label kept, in words and in letters. A label is a name for a
  /// button, not a sentence about it.
  static const int maxLabelWords = 4;
  static const int maxLabelLength = 40;

  /// The model's label tidied up, or null when there is nothing usable: empty,
  /// longer than a button's name, or holding an address, which says nothing a
  /// reader can't already see.
  static String? cleanLabel(String? label) {
    if (label == null) return null;
    var words = label.replaceAll(RegExp(r'\s+'), ' ').trim();
    words = words.replaceAll(RegExp(r'''^["'“”‘’]+|["'“”‘’.:!]+$'''), '').trim();
    if (words.isEmpty || words.length > maxLabelLength) return null;
    if (words.split(' ').length > maxLabelWords) return null;
    if (RegExp(r'://|www\.', caseSensitive: false).hasMatch(words)) return null;
    return words;
  }

  /// True for an address that is never a place to support anybody, whatever
  /// the post says beside it: a forum thread (a credits list, a charity drive,
  /// another mod's thread) or a feedback form. Checked in code because the
  /// model keeps offering them.
  static bool isNeverSupport(String url) {
    final uri = Uri.tryParse(url.trim());
    if (uri == null) return false;
    final host = uri.host.toLowerCase();
    final path = uri.path.toLowerCase();
    if (host.endsWith('fractalsoftworks.com') && path.startsWith('/forum')) {
      return true;
    }
    if (host == 'forms.gle') return true;
    if (host == 'docs.google.com' && path.startsWith('/forms')) return true;
    return false;
  }

  /// Works out the support type from a URL. Looks at the host (and, for GitHub
  /// Sponsors, the path). Falls back to [other].
  static String fromUrl(String url) {
    final uri = Uri.tryParse(url.trim());
    if (uri == null) return other;
    final host = uri.host.toLowerCase();
    // GitHub Sponsors lives on a path, so check host+path for that one.
    final hostAndPath = '$host${uri.path}'.toLowerCase();
    for (final (needle, type) in _hostRules) {
      final hay = needle.contains('/') ? hostAndPath : host;
      if (hay.contains(needle)) return type;
    }
    return other;
  }
}

/// A short, plain-English description of the mod that the LLM writes in its own
/// words. Unlike everything else the extractor pulls, this is NOT copied from
/// the post — it is generated, and only when the summaries option is on.
/// [sentence] is a single sentence; [paragraph] is a few sentences.
@MappableClass(ignoreNull: true)
class LlmModSummary with LlmModSummaryMappable {
  final String? sentence;
  final String? paragraph;

  LlmModSummary({this.sentence, this.paragraph});

  /// True when neither summary was produced.
  bool get isEmpty =>
      (sentence == null || sentence!.isEmpty) &&
      (paragraph == null || paragraph!.isEmpty);
}

/// The other mods this one needs, by name, as the post writes them.
/// - [required]: the mods it will not run without. Nearly every Starsector mod
///   needs LazyLib, MagicLib, GraphicsLib or Nexerelin, and the post nearly
///   always says so.
/// - [optional]: mods the post calls optional or recommends with this one.
///   Never a mod already in [required].
@MappableClass(ignoreNull: true)
class LlmRequirements with LlmRequirementsMappable {
  final List<String>? required;
  final List<String>? optional;

  LlmRequirements({this.required, this.optional});

  bool get isEmpty =>
      (required == null || required!.isEmpty) &&
      (optional == null || optional!.isEmpty);
}

/// Where the mod's code is kept and the license the post states.
/// - [url]: the repository's own page (GitHub, GitLab, Bitbucket and the
///   like), not a release file — taken from the post, and where the post only
///   links a file inside the repository, cut back to the repository with the
///   post's spelling kept.
/// - [license]: the license exactly as the post states it.
@MappableClass(ignoreNull: true)
class LlmSourceCode with LlmSourceCodeMappable {
  final String? url;
  final String? license;

  LlmSourceCode({this.url, this.license});

  bool get isEmpty =>
      (url == null || url!.isEmpty) && (license == null || license!.isEmpty);
}

/// The mod's description.
///
/// [startsWith] and [endsWith] say where the author's own words about this mod
/// sit in the post. The model never writes a description — it says where the
/// author's already is, and the words are cut out of the post. Both ends have
/// been found in the same post, in this order, or both are left out: that is
/// what keeps a made-up description from ever reaching a page.
///
/// [summary] is the one thing written in the model's own words, and only when
/// summaries are on.
@MappableClass(ignoreNull: true)
class LlmDescription with LlmDescriptionMappable {
  final String? startsWith;
  final String? endsWith;
  final LlmModSummary? summary;

  LlmDescription({this.startsWith, this.endsWith, this.summary});

  /// True when both ends of the author's description were found.
  bool get hasAnchors =>
      (startsWith?.trim().isNotEmpty ?? false) &&
      (endsWith?.trim().isNotEmpty ?? false);

  bool get isEmpty => !hasAnchors && (summary == null || summary!.isEmpty);
}

/// What type of link a download is. Plain, lowercase words so the viewer and
/// TriOS can match on them.
/// - [direct]: a normal download of the mod's file.
/// - [mirror]: the same file offered on another host.
/// - [trios]: an "Install with TriOS" link.
class LlmDownloadType {
  LlmDownloadType._();

  static const String direct = 'direct';
  static const String mirror = 'mirror';
  static const String trios = 'trios';

  static const List<String> all = [direct, mirror, trios];

  /// Returns [value] when it is a known type, else [direct].
  static String orDirect(String? value) =>
      all.contains(value) ? value! : direct;
}

/// How a mod on a thread relates to the others.
/// - [main]: the thread's primary mod.
/// - [addon]: an optional extra that needs another mod (see
///   [LlmMod.parentMod]).
/// - [separate]: an unrelated second mod that stands on its own.
/// - [variant]: an alternative build of the main mod.
class LlmModRole {
  LlmModRole._();

  static const String main = 'main';
  static const String addon = 'addon';
  static const String separate = 'separate';
  static const String variant = 'variant';

  static const List<String> all = [main, addon, separate, variant];

  /// Returns [value] when it is a known role, else [main].
  static String orMain(String? value) => all.contains(value) ? value! : main;
}

/// What an entry is: something loaded into the game ([mod]), a program run
/// beside it such as a mod manager or an editor ([tool]), or both, when one
/// download is both.
class LlmModType {
  LlmModType._();

  static const String mod = 'mod';
  static const String tool = 'tool';

  static const List<String> all = [mod, tool];

  /// [values] with unknown types and repeats taken out, in a fixed order, and
  /// `["mod"]` when nothing is left.
  static List<String> clean(Iterable<String> values) {
    final kept = [for (final t in all) if (values.contains(t)) t];
    return kept.isEmpty ? const [mod] : kept;
  }
}

/// One download the LLM assigned to a mod. The LLM chooses the link and its
/// [type]; the download resolver then fills the rest, so the entry stands
/// alone.
/// - [url]: the raw link exactly as it appeared in the post.
/// - [label]: the link text copied word-for-word (empty when the post had none).
/// - [type]: [LlmDownloadType] — direct, mirror, or trios.
/// - [resolvedDirectUrl], [sourceHost], [fileName], [confidence],
///   [requiresManualStep]: filled by the resolver, the same work the rules-based
///   download step does. [resolvedDirectUrl] is null when the resolver could not
///   turn the link into a direct download (e.g. an unknown host).
@MappableClass(ignoreNull: true)
class LlmDownload with LlmDownloadMappable {
  final String url;
  final String label;
  final String type;
  final String? resolvedDirectUrl;
  final String sourceHost;
  final String? fileName;
  final String confidence;
  final bool requiresManualStep;

  LlmDownload({
    this.url = '',
    this.label = '',
    this.type = LlmDownloadType.direct,
    this.resolvedDirectUrl,
    this.sourceHost = '',
    this.fileName,
    this.confidence = 'medium',
    this.requiresManualStep = false,
  });
}

/// One mod the LLM found on a thread. A thread carries a list of these — one for
/// a single-mod thread, more for a thread with several mods or a main mod plus
/// add-ons. Each mod owns its own [downloads] and extracted info.
///
/// Its fields come in clusters, each read and saved on its own version (see
/// `clusters.dart`): [name], [role], [parentMod], [types] and [downloads] are
/// the `mods` cluster, and every other field is a cluster of its own or part
/// of one. A cluster with nothing to say is left out.
/// - [role]: [LlmModRole] — main, addon, separate, or variant.
/// - [parentMod]: the mod on this thread an add-on needs, else null.
/// - [types]: [LlmModType]s — `mod`, `tool` or both. Null on a mod the model
///   has not read for it; read as `["mod"]`.
/// - [nicknames]: other names the post itself uses for this mod — a short form
///   such as "IndEvo" for "Industrial Evolution", or a name it used to go by.
///   Each one has been found in the author's own words, not only in a link
///   address.
/// - [imageUrl]: an image from the post that clearly belongs to THIS mod,
///   stored as `ext:<url>` — the same form as the thread's `thumbnailPath`.
@MappableClass(ignoreNull: true)
class LlmMod with LlmModMappable {
  final String name;
  final String role;
  final String? parentMod;
  final List<String>? types;
  final List<LlmDownload> downloads;
  final List<String>? nicknames;
  final String? imageUrl;
  final LlmRelease? release;
  final LlmSaveCompat? saveCompat;
  final LlmRequirements? requirements;

  /// Mods the author says conflict with this one.
  final List<LlmConflict>? conflicts;

  /// What the author says about using AI tools to make the mod.
  final LlmAiUse? aiUse;
  final LlmSourceCode? sourceCode;
  final List<LlmSupportLink>? supportLinks;
  final LlmDescription? description;

  LlmMod({
    this.name = '',
    this.role = LlmModRole.main,
    this.parentMod,
    this.types,
    this.downloads = const [],
    this.nicknames,
    this.imageUrl,
    this.release,
    this.saveCompat,
    this.requirements,
    this.conflicts,
    this.aiUse,
    this.sourceCode,
    this.supportLinks,
    this.description,
  });

  /// [types], or `["mod"]` when the model has not said.
  List<String> get typesOrMod => types ?? const [LlmModType.mod];

  /// True when the entry is a program run beside the game.
  bool get isTool => typesOrMod.contains(LlmModType.tool);

  /// The mod's own current version, or null.
  String? get version => release?.version;

  /// The required mods, or an empty list.
  List<String> get requiredMods => requirements?.required ?? const [];

  /// The optional mods, or an empty list.
  List<String> get optionalMods => requirements?.optional ?? const [];

  /// The generated summary, or null.
  LlmModSummary? get summary => description?.summary;

  /// True when this mod carries nothing worth publishing. A picture, other
  /// names, a place in the post and what the author says about AI do not
  /// count: they describe a mod, they do not make an otherwise-empty entry
  /// worth keeping.
  bool get isEmpty =>
      name.isEmpty &&
      downloads.isEmpty &&
      (release == null || release!.isEmpty) &&
      (saveCompat == null || saveCompat!.isEmpty) &&
      (requirements == null || requirements!.isEmpty) &&
      (conflicts == null || conflicts!.isEmpty) &&
      (sourceCode == null || sourceCode!.isEmpty) &&
      (supportLinks == null || supportLinks!.isEmpty) &&
      (summary == null || summary!.isEmpty) &&
      aiUse == null;
}

/// Everything the LLM produced for one thread: the [mods] it found, always a
/// list — a single-mod thread is a one-item list. This sits on the thread's
/// `index` item as its `llm` field and is the complete, standalone answer for
/// that thread's mods and downloads when present.
@MappableClass(ignoreNull: true)
class LlmThreadData with LlmThreadDataMappable {
  final List<LlmMod> mods;

  LlmThreadData({this.mods = const []});

  /// True when there are no mods, or every mod is empty.
  bool get isEmpty => mods.every((m) => m.isEmpty);
}
