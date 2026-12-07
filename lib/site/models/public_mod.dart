import 'package:dart_mappable/dart_mappable.dart';

import '../../bot/scraper/qb/models/post_extraction.dart';

part 'public_mod.mapper.dart';

/// `mods.json` — every mod the site can list, plus the day the files were built.
///
/// This is the one file the browse page fetches whole, so it holds only what a
/// card and a filter need. Everything else lives in the per-mod files.
@MappableClass(ignoreNull: true)
class PublicModList with PublicModListMappable {
  /// When these files were built. Every page shows this, so a reader can see
  /// how fresh the data is.
  final DateTime generatedAt;

  final List<PublicMod> mods;

  PublicModList({required this.generatedAt, this.mods = const []});
}

/// One mod as the browse page sees it.
///
/// Nothing here comes from the config file, and nothing here is a local path or
/// a run id — see the `public-site-data` spec. [summary] and [aiSummary] are
/// the only fields that may be words the LLM wrote rather than copied, and
/// [summaryIsGenerated] says which of the two [summary] is.
@MappableClass(ignoreNull: true)
class PublicMod with PublicModMappable {
  /// The mod's catalog id, handed out the first time the mod was seen and
  /// never changed after that. The mod's web address is built from it.
  final String id;

  /// The `id` in the mod's `mod_info.json`: the id the game and mod managers
  /// know it by. Read from the mod's download and checked, or given by hand.
  /// Left out when it is not known.
  final String? gameModId;

  /// The mod's name as its thread wrote it, brackets, version and all. The
  /// site searches this, so an old spelling still finds the mod.
  final String name;

  /// The name a reader sees: [name] with the bracketed game version, the mod
  /// version, any date and any leading dash taken off. Left out when it would
  /// be the same as [name], to keep this file small.
  final String? displayName;

  /// Every person credited, tidied and folded together across sources.
  final List<String> authors;

  /// The other names each of these people is known by, keyed by the name in
  /// [authors], so a search for an old or Discord-only spelling still finds
  /// their mods. It never repeats a name already in [authors].
  ///
  /// Kept per person, not as one list for the mod: on a mod by two people, a
  /// flat list made each of them look like another name for the other.
  final Map<String, List<String>> otherAuthorNames;

  /// The site's own short set of categories — see `public_categories.dart`.
  /// The names each source gave the mod are kept on its own page instead, so
  /// nothing is lost, and this stays a list a reader can browse by.
  final List<String> categories;

  /// Where the mod was found: `forum`, `discord`, `nexus`. It is what tells a
  /// reader that a mod with no forum thread is a Discord one, which used to be
  /// published as a category called "Discord Only".
  final List<String> sources;

  /// True when the forum's current mod index lists the mod's thread. The old
  /// index posts for past game versions do not count. Left out otherwise.
  final bool? onModIndex;

  /// The game version the mod is for, e.g. "0.98a".
  final String? gameVersion;

  /// The mod's own version, as the author wrote it. Null when nothing readable
  /// was found.
  final String? modVersion;

  /// One picture for the card. Null when the mod has none.
  ///
  /// This is the picture from the author's forum post where there is one, and
  /// what the site shows unless the reader has asked for the announcement
  /// picture instead — see [announcementImageUrl].
  final String? imageUrl;

  /// The picture from the Discord or Nexus post announcing the mod, which the
  /// reader can ask to see instead of the forum post's one.
  ///
  /// Null when that picture is already what [imageUrl] holds, which is every
  /// mod with only one picture — the same address twice would only make
  /// `mods.json` bigger. So the site reads this or [imageUrl], in that order.
  final String? announcementImageUrl;

  /// A single line describing the mod.
  final String? summary;

  /// True when [summary] is words the LLM wrote rather than words copied from
  /// the author's post. The site labels these, and can hide them.
  final bool summaryIsGenerated;

  /// The sentence the LLM wrote about this mod, whenever there is one — even
  /// when [summary] already holds the author's own words.
  ///
  /// The reader picks between three settings: always show the AI summary,
  /// show it only where the author wrote nothing, or never show it. The first
  /// of those needs the AI summary for a mod that also has its own summary,
  /// so both are published and the site picks. It repeats [summary] where the
  /// author wrote nothing, which is the price of the site never having to
  /// guess which of the two it is holding.
  final String? aiSummary;

  /// The short answer to whether the mod can be added to a game already in
  /// progress: `saveCompat.adding.answer` and nothing else, since this file is
  /// near its size limit. The author's words are in the mod's own file. Null
  /// when nobody said.
  final PublicSaveCompat? saveCompat;

  /// True when at least one download goes straight to a file.
  final bool hasDirectDownload;

  /// The download a button should offer, picked by `download_order.dart`. Null
  /// when the mod has none, in which case the site offers its original page.
  ///
  /// This is the one thing about downloads that `mods.json` carries, because
  /// browse loads that file whole and draws hundreds of cards from it — a card
  /// that had to fetch a mod's own file to know what its button does would mean
  /// hundreds of requests to draw one page.
  final PublicBestDownload? bestDownload;

  /// The first download that is not a TriOS link, written only when
  /// [bestDownload] is a TriOS link. Settings can make plain downloads the default.
  /// Cards need this field because they cannot fetch each mod's file to find one.
  /// About 40 mods have a TriOS link first, so this adds a few KB.
  final PublicBestDownload? plainDownload;

  /// How many downloads the mod offers. The card shows the best one and says
  /// how many more there are.
  final int downloadCount;

  /// The mod's forum thread. Null when it has none.
  ///
  /// A quarter of mods have nothing to download, and their card offers the
  /// thread instead — so the address has to be in the file the cards are drawn
  /// from, not only in the mod's own file.
  final String? forumUrl;

  /// The mod's Discord post. Null when it is not on Discord.
  ///
  /// The other half of the same fallback: 160 mods have no download and no
  /// forum thread, and every one of them is on Discord. Without this their
  /// cards are the only ones on the page offering nothing at all.
  final String? discordUrl;

  /// The mod's Nexus Mods page. Null when it is not on Nexus.
  ///
  /// Nexus-only mods need this in the compact list for the same reason forum
  /// and Discord links live here: a card or row can offer the download and the
  /// original page without fetching the mod's full record first.
  final String? nexusUrl;

  /// True when we know where the mod's code is kept.
  final bool sourceIsPublic;

  /// True when the thread marks the mod as a work in progress.
  final bool isWorkInProgress;

  /// What the entry is: `mod`, `tool` (a program run beside the game, as
  /// identified in the author’s post) or both. Left out when it is `["mod"]`,
  /// which is most mods; a reader treats a missing `types` as `["mod"]`.
  final List<String>? types;

  /// Search aliases extracted from and checked against the author’s post.
  /// Omitted when none are known.
  final List<String>? nicknames;

  /// What the author says about using AI tools: true when they say AI was
  /// used, false when they say none was. Left out when the author says
  /// nothing, which means unknown and never means "no AI".
  final bool? usesAi;

  /// AI uses for the Browse filter: area, how and optional.
  /// Sorted by area, with duplicates removed. The amount is omitted to keep
  /// the file small. Written only when [usesAi] is true. The author's quote
  /// is in the mod's own file.
  final List<LlmAiUseEntry>? aiUses;

  /// The day the mod last put out a new version, as the release feed saw it.
  /// Null when no release has been recorded for it yet.
  final DateTime? lastReleaseDate;

  /// The day this mod first showed up, as `YYYY-MM-DD` — the day its forum
  /// thread was posted, or the day of the Discord message or Nexus page it was
  /// read from, whichever is earlier. Where there is no such date, the day we
  /// first gave it an id stands in. It is what "newest" and "recently added"
  /// mean on the site.
  final String? addedOn;

  /// The day the mod's forum thread was last posted on, as `YYYY-MM-DD`. Null
  /// when the mod has no thread, and null when the forum gave a date with no
  /// day in it — it writes "Today at 03:12:22 PM" for a recent post, which
  /// names no day.
  ///
  /// It is what separates a live thread from an archive, and that is the one
  /// thing a reader needs when two mods carry one name. Everything else
  /// published about such a pair is either the same on both or missing: the
  /// names match, the author is often the same person, plenty of these threads
  /// carry no game version, and [addedOn] says when the thread started rather
  /// than whether anybody still posts on it.
  ///
  /// The day and not the moment, because the forum writes its times with no
  /// time zone on them. Published as a moment, every reader's browser would
  /// read them as its own local time and some would land on the wrong day.
  final String? threadLastPostOn;

  /// The day the author last edited the mod's post, as `YYYY-MM-DD`: the latest
  /// edit of the forum post and the author's follow-up posts, or of the Discord
  /// messages the mod was read from. Null when none of them was ever edited, or
  /// when the forum named no day ("Today at 03:12:22 PM"). Browse's "Last
  /// edited" filter reads [addedOn] for a mod with none.
  final String? editedOn;

  /// The other mods this one will not run without, in `required`. Nearly every
  /// Starsector mod needs LazyLib, MagicLib, GraphicsLib or Nexerelin, and
  /// knowing which is the single most useful thing a reader can be told before
  /// they download. Optional mods are only in the mod's own file. Null when
  /// the post names none.
  final PublicRequirements? requirements;

  /// The title of a shared thread this mod was found on, like the four mods in
  /// "Hartley's Miscellaneous Mods". The site says `part of <thread>` so four
  /// mods sharing one forum link do not read as a mistake.
  ///
  /// Null when this is the only mod on its thread. Also null for every mod that
  /// came from the merge, whether or not its thread holds other mods.
  final String? partOfThreadTitle;

  PublicMod({
    required this.id,
    this.gameModId,
    required this.name,
    this.displayName,
    this.authors = const [],
    this.otherAuthorNames = const {},
    this.categories = const [],
    this.sources = const [],
    this.onModIndex,
    this.gameVersion,
    this.modVersion,
    this.imageUrl,
    this.announcementImageUrl,
    this.summary,
    this.summaryIsGenerated = false,
    this.aiSummary,
    this.saveCompat,
    this.hasDirectDownload = false,
    this.bestDownload,
    this.plainDownload,
    this.downloadCount = 0,
    this.forumUrl,
    this.discordUrl,
    this.nexusUrl,
    this.sourceIsPublic = false,
    this.isWorkInProgress = false,
    this.types,
    this.nicknames,
    this.usesAi,
    this.aiUses,
    this.lastReleaseDate,
    this.addedOn,
    this.threadLastPostOn,
    this.editedOn,
    this.requirements,
    this.partOfThreadTitle,
  });
}

/// The other mods a mod needs. [required] are the mods it will not run
/// without; [optional] are mods the post calls optional or recommends with
/// it, and are only published in the mod's own file. A mod is never in both.
@MappableClass(ignoreNull: true)
class PublicRequirements with PublicRequirementsMappable {
  final List<PublicNeededMod>? required;
  final List<PublicNeededMod>? optional;

  PublicRequirements({this.required, this.optional});

  /// [required], or an empty list.
  List<PublicNeededMod> get requiredMods => required ?? const [];

  /// [optional], or an empty list.
  List<PublicNeededMod> get optionalMods => optional ?? const [];

  bool get isEmpty =>
      (required == null || required!.isEmpty) &&
      (optional == null || optional!.isEmpty);
}

/// The author's words on one save question and the short answer read off
/// them. In `mods.json` only [answer] is published.
@MappableClass(ignoreNull: true)
class PublicSaveAnswer with PublicSaveAnswerMappable {
  final String? quote;
  final SaveAnswer? answer;

  PublicSaveAnswer({this.quote, this.answer});
}

/// What the author says about saves.
/// - [adding]: whether the mod can be added to a game in progress.
/// - [removing]: whether it can be taken out of one.
/// - [latestUpdateNote]: the update note that applies to the version the mod
///   is on now — whether a game using an older version survives updating to
///   it. Left out when no note applies to that version, even when an older
///   release has one.
@MappableClass(ignoreNull: true)
class PublicSaveCompat with PublicSaveCompatMappable {
  final PublicSaveAnswer? adding;
  final PublicSaveAnswer? removing;
  final PublicSaveAnswer? latestUpdateNote;

  PublicSaveCompat({this.adding, this.removing, this.latestUpdateNote});

  bool get isEmpty =>
      adding == null && removing == null && latestUpdateNote == null;
}

/// One mod another mod needs.
///
/// [name] is what the post called it. [id] is the page it belongs to on this
/// site, where the name matched a mod we publish — so most of these are links,
/// and the rest are still worth naming.
@MappableClass(ignoreNull: true)
class PublicNeededMod with PublicNeededModMappable {
  final String name;
  final String? id;

  /// Set when the mod's own post does not name this one, but another mod on
  /// the same list needs it. It holds that other mod's [name]. A mod that
  /// needs MagicLib also needs LazyLib, because MagicLib does, so LazyLib is
  /// listed with `via: "MagicLib"`. Null for a mod the post names itself.
  final String? via;

  /// Set on mods where any one is enough. Mods on the same list with the same
  /// number are one choice: a post that says it needs "Armaa or Strikecraft
  /// Standalone" gives both `oneOf: 1`. Null for a mod that is needed on its
  /// own.
  final int? oneOf;

  PublicNeededMod({required this.name, this.id, this.via, this.oneOf});
}

/// The download a card or a row offers, as `mods.json` carries it.
///
/// [url] is one address, already resolved: the straight-to-file link where the
/// resolver worked one out, and the link as the post wrote it otherwise. The
/// unresolved link is of no use to a card, and this file is the one the whole
/// site loads at once, so only one address is published.
@MappableClass(ignoreNull: true)
class PublicBestDownload with PublicBestDownloadMappable {
  final String url;

  /// `direct`, `mirror` or `trios`.
  final String type;

  /// True when the link opens the host's own page rather than handing over the
  /// file. The button says so, so nobody is surprised by what they land on.
  final bool needsAnotherStep;

  PublicBestDownload({
    required this.url,
    this.type = 'direct',
    this.needsAnotherStep = false,
  });
}
