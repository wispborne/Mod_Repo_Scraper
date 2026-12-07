import '../bot/scraper/qb/forum_constants.dart';
import '../bot/scraper/qb/models/post_extraction.dart';
import '../bot/scraper/qb/plain_spaces.dart';
import '../bot/scraper/scraped_mod.dart';
import '../site/mod_name_match.dart';
import '../site/post_html.dart';
import 'download_key.dart';
import 'listing.dart';
import 'source_post.dart';

/// What one source post gives the merge.
class PostListings {
  /// The listings that go into the merge.
  final List<Listing> listings;

  /// When the post is a Collection — two or more mods, none of them the one
  /// the rules named — this is the rules listing it dropped. Its name is the
  /// Collection's name, and its catalog id, if it already had one, stays
  /// reserved for a page listing the mods. Null when the post is not one.
  final Listing? collection;

  /// The mods on the post that only point at a forum thread of their own,
  /// which make no listing here: the key of the ref each would have had
  /// (`forum:36175#Cloning`) to the key of the topic it links to
  /// (`forum:35130`). An old id once given to one of them leads to the mod on
  /// that topic.
  final Map<String, String> pointers;

  const PostListings(this.listings, {this.collection, this.pointers = const {}});

  bool get isCollection => collection != null;
}

/// Works out which mods one forum topic or Discord thread describes, by
/// combining the listing the rules found with the LLM's reading of the post.
///
/// Forum and Discord go through this one rule. Only the LLM's `main` mods that
/// are *grounded* count: the name has to be written in the author's opening run
/// and at least one download has to be tied to it. A model asked what a thread
/// holds will pad the list out, and a mod invented here would be given a
/// permanent address nobody can take back.
///
/// | Grounded main mods | Result |
/// | --- | --- |
/// | None | The rules listing, alone. |
/// | One | The rules listing with the LLM's extracted info, whatever either is called. |
/// | Two or more | One listing each. The rules listing joins the one whose name or grounded nickname matches its name or other names; when none does, the post is a Collection and the rules listing is dropped. |
///
/// Add-ons and variants are never listings: they are listed on their main
/// mod's page. A `separate` mod is no listing either.
///
/// On a forum topic with two or more, a mod whose every download is a link to
/// one other forum topic in this build is that topic's mod, and makes no
/// listing here. Topic 36175 is one author's list of fourteen mods, thirteen
/// of them linking to a thread of their own, and the LLM took each link for
/// the mod's download; each became a second page for a mod that already had
/// one, because two forum topics never become one mod. The rest of the post
/// goes through the rule for two or more, so a post left with no mods of its
/// own is a Collection.
///
/// A mod on such a topic also gets no listing if the post links to another
/// forum topic about that mod alone and the names match. Topic 34161
/// ("Hartley's Mods") lists all of the author's mods with TriOS install links.
/// It also links to each mod's own thread where one exists.
/// Install links do not point to topics, so the rule above missed these mods.
/// Ten mods got a second page, including Industrial.Evolution (topic 18011).
/// A link from that mod's topic back to the list counts too
/// ([linkedEitherWay]).
///
/// With the LLM off, every post gives exactly its rules listing. The
/// Collection case is the only way the LLM can take the rules listing away; it
/// can never rename it or merge it into a different mod.
class SourcePostListings {
  SourcePostListings._();

  /// [rules] is the post's rules listing. [llmMods] is the LLM's answer for
  /// the post, empty when it has none. [postWords] is the plain text of the
  /// author's opening run, which a mod's name has to appear in.
  /// [forumTopicsInBuild] is the id of every forum topic that gives listings
  /// this build; a mod is only taken as pointing at a topic in it, so a mod
  /// whose own thread we do not have keeps its listing here.
  /// [linkedTopicNames] lists the mod's names for each linked forum topic
  /// in this build. Only topics with one mod of their own count
  /// (see [ownModNames]).
  static PostListings combine({
    required Listing rules,
    required List<LlmMod> llmMods,
    required String? postWords,
    Set<String> forumTopicsInBuild = const {},
    Map<String, List<String>> linkedTopicNames = const {},
  }) {
    final grounded = groundedMainMods(llmMods, postWords);

    if (grounded.length >= 2 && rules.ref.kind == SourceKind.forum) {
      final pointers = <String, String>{};
      final own = <LlmMod>[];
      for (final llmMod in grounded) {
        final topic = _topicPointedTo(llmMod, rules.ref.id, forumTopicsInBuild) ??
            _topicNamedLike(llmMod, rules.ref.id, linkedTopicNames);
        if (topic == null) {
          own.add(llmMod);
        } else {
          pointers[rules.ref.copyWith(llmModName: llmMod.name.trim()).key] =
              SourcePostRef(kind: SourceKind.forum, id: topic).key;
        }
      }
      if (pointers.isNotEmpty) return _several(rules, own, postWords, pointers: pointers);
    }

    if (grounded.isEmpty) {
      // Unchanged, except that the post's one LLM mod — where it is plain which
      // one — is where the mod's extracted info is read from. The listing itself is the
      // rules' own: same name, same everything.
      final factSource = _factSourceFor(rules, llmMods);
      return PostListings([
        factSource == null ? rules : rules.copyWith(ref: rules.ref.copyWith(llmModName: factSource.name)),
      ]);
    }

    if (grounded.length == 1) {
      return PostListings([_joined(rules, grounded.single, postWords)]);
    }

    return _several(rules, grounded, postWords);
  }

  /// The rule for a post holding two or more mods, [mods] being the ones that
  /// make listings here.
  static PostListings _several(Listing rules, List<LlmMod> mods, String? postWords,
      {Map<String, String> pointers = const {}}) {
    final match = _matchFor(rules, mods);
    if (match == null) {
      return PostListings(
        [for (final llmMod in mods) _llmListing(rules, llmMod, postWords)],
        collection: rules,
        pointers: pointers,
      );
    }
    return PostListings(
      [
        for (final llmMod in mods)
          identical(llmMod, match) ? _joined(rules, llmMod, postWords) : _llmListing(rules, llmMod, postWords),
      ],
      pointers: pointers,
    );
  }

  /// The id of the one other forum topic in [inBuild] that every download of
  /// [llmMod] links to, or null. A file attached to a topic is a download,
  /// not a link to it, so an `action=` address never counts.
  static String? _topicPointedTo(LlmMod llmMod, String ownTopic, Set<String> inBuild) {
    final topics = <String>{};
    for (final download in llmMod.downloads) {
      final url = download.url;
      if (!ForumConstants.isForumHosted(url) || url.contains('action=')) return null;
      final topic = ForumConstants.tryExtractTopicId(url)?.toString();
      if (topic == null || topic == ownTopic || !inBuild.contains(topic)) return null;
      topics.add(topic);
    }
    return topics.length == 1 ? topics.single : null;
  }

  /// Returns the topic in [linkedTopicNames] whose mod matches [llmMod]'s
  /// name or one of its nicknames. Excludes [ownTopic].
  /// Returns null if no topic matches or more than one matches.
  static String? _topicNamedLike(
      LlmMod llmMod, String ownTopic, Map<String, List<String>> linkedTopicNames) {
    final names = [llmMod.name, ...?llmMod.nicknames];
    final topics = [
      for (final MapEntry(key: topic, value: theirs) in linkedTopicNames.entries)
        if (topic != ownTopic &&
            names.any((name) => theirs.any((their) => modNamesMatch(name, their))))
          topic,
    ];
    return topics.length == 1 ? topics.single : null;
  }

  /// Returns the names of the topic's one mod for [combine]'s `linkedTopicNames`.
  /// Includes the rules listing's name and other names.
  /// Also includes the LLM's one grounded main mod's name and nicknames, if any.
  /// Returns null when the topic has two or more mods of its own.
  /// A topic with several mods cannot count as one mod's own thread.
  static List<String>? ownModNames(Listing rules, List<LlmMod> llmMods, String? postWords) {
    final grounded = groundedMainMods(llmMods, postWords);
    if (grounded.length > 1) return null;
    return [
      rules.mod.name,
      ...rules.otherNames,
      for (final llmMod in grounded) ...[llmMod.name, ...?llmMod.nicknames],
    ];
  }

  /// Returns, for each topic in [linksOut], the topics it links to and the
  /// topics that link to it. [linksOut] is each topic's
  /// [linkedForumTopics].
  ///
  /// A mod's own thread is often posted after the list that names it. Topic
  /// 36175 ("Oddish's Mods") links Achievements - Renewed to GitHub, with
  /// "no thread yet". Its thread, topic 36288, came later and links back to
  /// the list. The list was never edited, so it gave the mod a second page.
  static Map<String, Set<String>> linkedEitherWay(Map<String, Set<String>> linksOut) {
    final result = <String, Set<String>>{
      for (final MapEntry(:key, :value) in linksOut.entries) key: {...value}..remove(key),
    };
    for (final MapEntry(key: from, value: targets) in linksOut.entries) {
      for (final target in targets) {
        if (target != from) result[target]?.add(from);
      }
    }
    return result;
  }

  /// Returns forum topics linked from the author's opening run.
  /// Links to attached files are downloads, so they do not count as topic links.
  /// Addresses with `action=` are excluded.
  static Set<String> linkedForumTopics(SourcePost post) => {
        for (final link in post.allLinks)
          if (ForumConstants.isForumHosted(link.url) && !link.url.contains('action='))
            if (ForumConstants.tryExtractTopicId(link.url) case final topic?) '$topic',
      };

  /// The LLM's `main` mods on a post that count: named in the author's own
  /// words, with a download tied to them, each name once.
  ///
  /// Two mods offering exactly the same downloads are one mod, and only the
  /// first is kept: one file cannot be two mods. Discord thread
  /// 1355071745366822950 offers one Emergent Threats zip, and the LLM listed it
  /// as "Emergent Threats" and "ET: IX Revival", which made the thread a
  /// Collection and moved the mod off its own address.
  static List<LlmMod> groundedMainMods(List<LlmMod> llmMods, String? postWords) {
    final kept = <LlmMod>[];
    final keptDownloads = <Set<String>>[];
    for (final llmMod in llmMods) {
      if (llmMod.role != LlmModRole.main) continue;
      final name = llmMod.name.trim();
      if (name.isEmpty) continue;
      if (llmMod.downloads.isEmpty) continue;
      if (!postNames(name, postWords)) continue;
      if (kept.any((other) => modNamesMatch(other.name, name))) continue;
      final downloads = downloadKeysOf(llmMod);
      if (downloads.isNotEmpty && keptDownloads.any((other) => _sameSet(other, downloads))) continue;
      kept.add(llmMod);
      keptDownloads.add(downloads);
    }
    return kept;
  }

  static bool _sameSet(Set<String> a, Set<String> b) => a.length == b.length && a.containsAll(b);

  /// The plain words of a source post's title and opening run, run together,
  /// for [combine]'s name check. The title counts because it is the author's
  /// own words too, and the extractor's own check counts it: topic 34457 names
  /// its four start options in its title and nowhere in the post.
  static String? openingRunWords(SourcePost post) {
    final words = <String>[
      if (post.title.trim().isNotEmpty) post.title.trim(),
      for (final entry in post.posts)
        if (plainWordsOf(cleanPostHtml(entry.contentHtml)) case final plain?) plain,
    ];
    return words.isEmpty ? null : words.join('\n\n');
  }

  /// True when the post really writes this name. `&nbsp;` in any spelling
  /// counts as a space, capitals do not matter, and runs of space are one.
  static bool postNames(String name, String? postWords) {
    if (postWords == null || postWords.isEmpty) return false;
    String tidy(String s) => plainSpaces(s).toLowerCase().replaceAll(_spaces, ' ').trim();
    final wanted = tidy(name);
    return wanted.isNotEmpty && tidy(postWords).contains(wanted);
  }

  /// The game version the post writes in brackets straight before the mod's
  /// name or one of its nicknames, or null. Topic 34161 heads each of its four
  /// mods this way ("[0.98a] Lost.Sector") and has no version in its title.
  /// Only a version starting with "0." counts, as in a title. After the name
  /// the line must end, or go on with only a version, a dash, a colon or a
  /// bracket, so "[0.97a] Lost.Sector Extended" says nothing about Lost.Sector.
  static String? gameVersionBefore(LlmMod llmMod, String? postWords) {
    if (postWords == null || postWords.isEmpty) return null;
    final words = plainSpaces(postWords);
    for (final name in [llmMod.name, ...?llmMod.nicknames]) {
      if (name.trim().isEmpty) continue;
      final heading = RegExp(
        r'\[[ \t]*(\d*\.\d+[\w.\-]*)[^\]\n]*\][ \t]*' +
            RegExp.escape(name.trim()) +
            r'(?=[ \t]*(?:$|[-–—:(\[|]|v?\d))',
        caseSensitive: false,
        multiLine: true,
      );
      for (final match in heading.allMatches(words)) {
        var version = match.group(1)!;
        if (version.startsWith('.')) version = '0$version';
        if (version.startsWith('0.')) return version;
      }
    }
    return null;
  }

  static final RegExp _spaces = RegExp(r'\s+');

  /// The rules listing with one LLM mod's reading joined on. The name and
  /// everything else the rules found stay; the LLM adds the mod's version
  /// where the rules have none, its nicknames as other names, and the name its
  /// extracted info is filed under. Where the rules found no game version, the one the
  /// post writes before the mod's name is used.
  static Listing _joined(Listing rules, LlmMod llmMod, String? postWords) => rules.copyWith(
        mod: rules.mod.copyWith(
          modVersion: _firstNonEmpty([rules.mod.modVersion, llmMod.version]),
          gameVersionReq: _firstNonEmpty([rules.mod.gameVersionReq, gameVersionBefore(llmMod, postWords)]) ?? '',
        ),
        ref: rules.ref.copyWith(llmModName: llmMod.name.trim()),
        origin: ListingOrigin.rulesAndLlm,
        otherNames: [...rules.otherNames, ...?llmMod.nicknames],
        downloadKeys: downloadKeysOf(llmMod),
      );

  /// A listing for a mod only the LLM found on this post. It carries the post's
  /// own links — the forum topic, the Discord thread and the forum link a
  /// thread names, which is how the merge joins a Discord announcement to its
  /// own mod on a shared forum topic — but not the post's download links, which
  /// belong to whichever mod the rules picked them for. Its game version is
  /// the one the post writes before its name, else the post's own.
  static Listing _llmListing(Listing rules, LlmMod llmMod, String? postWords) {
    final urls = <ModUrlType, String>{
      for (final entry in rules.mod.getUrls().entries)
        if (entry.key == ModUrlType.Forum || entry.key == ModUrlType.Discord || entry.key == ModUrlType.NexusMods)
          entry.key: entry.value,
    };
    final sources = rules.ref.kind == SourceKind.forum ? const [ModSource.ModdingSubforum] : rules.mod.sources;
    return Listing(
      mod: ScrapedMod(
        name: llmMod.name.trim(),
        gameVersionReq: gameVersionBefore(llmMod, postWords) ?? rules.mod.gameVersionReq,
        modVersion: _firstNonEmpty([llmMod.version]),
        authorsList: rules.mod.authorsList,
        urls: urls,
        sources: sources,
        categories: rules.mod.categories,
        images: const {},
        dateTimeCreated: rules.mod.dateTimeCreated,
        dateTimeEdited: rules.mod.dateTimeEdited,
      ),
      ref: rules.ref.copyWith(llmModName: llmMod.name.trim()),
      origin: ListingOrigin.llm,
      otherNames: [...?llmMod.nicknames],
      postedAt: rules.postedAt,
      downloadKeys: downloadKeysOf(llmMod),
    );
  }

  /// The grounded mod whose name or nickname matches the rules listing's name
  /// or other names, or null.
  static LlmMod? _matchFor(Listing rules, List<LlmMod> grounded) {
    final rulesNames = [rules.mod.name, ...rules.otherNames];
    for (final llmMod in grounded) {
      final llmNames = [llmMod.name, ...?llmMod.nicknames];
      for (final a in rulesNames) {
        for (final b in llmNames) {
          if (modNamesMatch(a, b)) return llmMod;
        }
      }
    }
    return null;
  }

  /// Where the extracted info of a post with no grounded main mod is read from: an LLM
  /// mod with the rules listing's name, else the post's only main mod, else
  /// its only mod. This is the choice the site made for a merged mod before the
  /// catalog did it, so the pages keep their extracted info.
  static LlmMod? _factSourceFor(Listing rules, List<LlmMod> llmMods) {
    if (llmMods.isEmpty) return null;
    final rulesNames = [rules.mod.name, ...rules.otherNames];
    for (final llmMod in llmMods) {
      if (llmMod.name.trim().isEmpty) continue;
      if (rulesNames.any((name) => modNamesMatch(name, llmMod.name))) return llmMod;
    }
    final mains = [for (final m in llmMods) if (m.role == LlmModRole.main) m];
    if (mains.length == 1) return mains.single;
    if (mains.isEmpty && llmMods.length == 1) return llmMods.single;
    return null;
  }

  static String? _firstNonEmpty(List<String?> values) {
    for (final value in values) {
      final trimmed = value?.trim();
      if (trimmed != null && trimmed.isNotEmpty) return trimmed;
    }
    return null;
  }
}
