import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../bot/common.dart';
import '../bot/scraper/qb/download_resolver.dart';
import '../bot/scraper/qb/llm/extraction_store.dart';
import '../bot/scraper/qb/llm/picture_caption_store.dart';
import '../bot/scraper/qb/llm/post_guide_store.dart';
import '../bot/scraper/qb/models/llm_format.dart';
import '../bot/scraper/qb/models/mod_detail.dart';
import '../bot/scraper/qb/models/mod_summary.dart';
import '../catalog/discord_posts.dart';
import '../catalog/game_mod_ids.dart';
import '../catalog/left_out_posts.dart';
import '../catalog/takedowns.dart';
import '../manager/bundle_snapshot_store.dart';
import '../manager/merge_snapshot_store.dart';
import '../modfiles/download_page_picker.dart';
import '../modfiles/mod_file_models.dart';
import '../modfiles/mod_file_store.dart';
import '../site/catalog_extras.dart';
import '../site/extracted_info_sources_file.dart';
import 'working_bundle.dart';

/// One file the raw-file/log endpoints are allowed to serve, addressed by a
/// short [id] and never by a path the client supplies. [hint] tells the
/// user what run produces the file when it is missing on disk.
class AllowlistEntry {
  final String id;
  final File file;
  final String hint;

  AllowlistEntry(this.id, this.file, this.hint);
}

/// Caches a single parsed file in memory, re-reading only when the file's
/// last-modified time changes. Returns null when the file is absent.
class _MtimeCache<T> {
  final File file;
  final T Function(String contents) parse;

  DateTime? _mtime;
  T? _value;

  _MtimeCache(this.file, this.parse);

  T? get() {
    if (!file.existsSync()) {
      _mtime = null;
      _value = null;
      return null;
    }
    final mtime = file.statSync().modified;
    if (_value == null || _mtime != mtime) {
      _value = parse(file.readAsStringSync());
      _mtime = mtime;
    }
    return _value;
  }
}

/// Read-only access to scraper outputs, cached by file modification time.
/// From `config.properties` it reads only `llm_enabled` ([llmEnabledInConfig]),
/// and never serves it.
class DataAccess {
  final String dataDir;
  final String outputsDir;
  final String rootDir;

  /// The config file the manager reads. Defaults to `config.properties` in
  /// [rootDir], which is where the viewer server looks for it by default.
  final String configPath;

  late final File _indexFile = File(p.join(dataDir, 'mods-index.json'));
  late final File _llmCacheFile =
      File(p.join(dataDir, 'llm-extraction-cache.json'));
  late final File _llmTestFile = File(p.join(dataDir, 'llm-test-output.json'));
  late final File _assumedFile =
      File(p.join(dataDir, 'assumed-downloads-cache.json'));
  late final File _modRepoFile = File(p.join(outputsDir, 'mod-catalog.json'));
  late final File _bundleFile =
      File(p.join(outputsDir, 'mod-catalog-details.json'));
  late final File _catalogExtrasFile =
      File(p.join(outputsDir, catalogExtrasFileName));
  late final File _mergeDebugFile = File(p.join(rootDir, 'merge-debug.json'));
  late final File _logFile = File(p.join(rootDir, 'ModRepo.log'));
  late final Directory _modsDir = Directory(p.join(dataDir, 'mods'));
  late final File _discordPostsFile =
      File(p.join(dataDir, DiscordPostsFile.fileName));
  late final File _pictureCaptionsFile =
      File(p.join(dataDir, PictureCaptionStore.fileName));
  late final File _siteModsFile = File(p.join(outputsDir, 'site', 'mods.json'));
  late final File _postGuidesFile =
      File(p.join(dataDir, PostGuideStore.fileName));

  late final _MtimeCache<PostGuideFile> _postGuidesCache =
      _MtimeCache(_postGuidesFile, PostGuideFile.read);

  /// Each mod thread's saved check against the forum's mod post guide, by
  /// topic id, or null when no post has been checked.
  Map<int, PostGuideEntry>? get postGuides => _postGuidesCache.get()?.entries;

  /// The whole saved guide checks file, with the last pass's time and list.
  PostGuideFile? get postGuideFile => _postGuidesCache.get();

  /// How many of the website's mods have no download, from
  /// `outputs/site/mods.json`. Only the count is kept: the file is large.
  late final _MtimeCache<int> _modsWithoutDownloadCache = _MtimeCache(
    _siteModsFile,
    (s) {
      final mods = (jsonDecode(s) as Map<String, dynamic>)['mods'] as List<dynamic>? ?? const [];
      return mods.where((mod) => mod is Map && mod['bestDownload'] == null).length;
    },
  );

  /// What the model saw in each picture, as saved: keyed the way
  /// [PictureCaptionStore.keyFor] keys them.
  late final _MtimeCache<Map<String, Map<String, dynamic>>> _pictureCaptionsCache =
      _MtimeCache(
    _pictureCaptionsFile,
    (s) {
      final pictures = (jsonDecode(s) as Map<String, dynamic>)['pictures'];
      if (pictures is! Map<String, dynamic>) return const {};
      return {
        for (final e in pictures.entries)
          if (e.value is Map<String, dynamic>) e.key: e.value as Map<String, dynamic>,
      };
    },
  );

  late final _MtimeCache<List<QbModSummary>> _indexCache = _MtimeCache(
    _indexFile,
    (s) => (jsonDecode(s) as List<dynamic>)
        .map((e) => QbModSummaryMapper.fromMap(e as Map<String, dynamic>))
        .toList(),
  );

  late final _MtimeCache<Map<int, LlmStoreEntry>> _llmCache = _MtimeCache(
    _llmCacheFile,
    (s) {
      final map = jsonDecode(s) as Map<String, dynamic>;
      final out = <int, LlmStoreEntry>{};
      for (final e in map.entries) {
        final id = int.tryParse(e.key);
        if (id == null) continue;
        out[id] = LlmStoreEntry.fromSaved(e.value as Map<String, dynamic>);
      }
      return out;
    },
  );

  /// The Discord threads' LLM answers, keyed by thread id. They sit in the
  /// same file as the forum's, under `discord:<thread id>`.
  late final _MtimeCache<Map<String, LlmStoreEntry>> _discordLlmCache =
      _MtimeCache(
    _llmCacheFile,
    (s) => {
      for (final e in (jsonDecode(s) as Map<String, dynamic>).entries)
        if (e.key.startsWith('discord:'))
          e.key.substring('discord:'.length):
              LlmStoreEntry.fromSaved(e.value as Map<String, dynamic>),
    },
  );

  /// The download rules' answers for Discord threads, keyed by thread id.
  late final _MtimeCache<Map<String, List<DownloadCandidate>>>
      _discordAssumedCache = _MtimeCache(
    _assumedFile,
    (s) => {
      for (final e in (jsonDecode(s) as Map<String, dynamic>).entries)
        if (e.key.startsWith('discord:'))
          e.key.substring('discord:'.length): [
            for (final c in ((e.value as Map<String, dynamic>)['candidates']
                    as List<dynamic>? ??
                const []))
              DownloadCandidate.fromJson(c as Map<String, dynamic>),
          ],
    },
  );

  late final _MtimeCache<DiscordPostsFile> _discordPostsCache = _MtimeCache(
    _discordPostsFile,
    (_) => DiscordPostsFile.read(_discordPostsFile),
  );

  late final _MtimeCache<Map<int, List<DownloadCandidate>>> _assumedCache =
      _MtimeCache(
    _assumedFile,
    (s) {
      final map = jsonDecode(s) as Map<String, dynamic>;
      final out = <int, List<DownloadCandidate>>{};
      for (final e in map.entries) {
        final id = int.tryParse(e.key);
        if (id == null) continue;
        final entry = e.value as Map<String, dynamic>;
        final candidates = (entry['candidates'] as List<dynamic>? ?? [])
            .map((c) => DownloadCandidate.fromJson(c as Map<String, dynamic>))
            .toList();
        out[id] = candidates;
      }
      return out;
    },
  );

  /// The names the Discord reader gave each thread, keyed by thread id, from
  /// the ModRepo pipeline's `discord_cache.json`.
  late final _MtimeCache<Map<String, List<String>>> _discordAuthorsCache = _MtimeCache(
    File(p.join(rootDir, 'discord_cache.json')),
    (s) {
      final out = <String, List<String>>{};
      final items = (jsonDecode(s) as Map<String, dynamic>)['items'] as List<dynamic>? ?? const [];
      for (final item in items.whereType<Map<String, dynamic>>()) {
        final url = '${(item['urls'] as Map?)?['Discord'] ?? ''}';
        final thread = RegExp(r'/channels/\d+/(\d+)').firstMatch(url)?.group(1);
        if (thread == null) continue;
        out.putIfAbsent(thread, () => []).addAll([
          for (final name in item['authorsList'] as List<dynamic>? ?? const []) '$name',
        ]);
      }
      return out;
    },
  );

  /// The website's list records (`outputs/site/mods.json`), by catalog id.
  late final _MtimeCache<Map<String, Map<String, dynamic>>> _siteModsCache = _MtimeCache(
    _siteModsFile,
    (s) => {
      for (final mod in ((jsonDecode(s) as Map<String, dynamic>)['mods'] as List<dynamic>? ?? const []))
        if (mod is Map<String, dynamic> && mod['id'] is String) mod['id'] as String: mod,
    },
  );

  /// How many conflicts each mod's own post names, from
  /// `outputs/site/conflicts.json`, by catalog id.
  late final _MtimeCache<Map<String, int>> _siteConflictsCache = _MtimeCache(
    File(p.join(outputsDir, 'site', 'conflicts.json')),
    (s) => {
      for (final mod in ((jsonDecode(s) as Map<String, dynamic>)['mods'] as List<dynamic>? ?? const []))
        if (mod is Map && mod['modId'] is String) mod['modId'] as String: ((mod['conflicts'] as List?) ?? const []).length,
    },
  );

  /// One cache per published mod file, created on its first request.
  final Map<String, _MtimeCache<Map<String, dynamic>>> _siteModFileCaches = {};

  /// The takedown list as saved (`takedowns.json`).
  late final _MtimeCache<Map<String, dynamic>> _takedownListCache = _MtimeCache(
      File(p.join(dataDir, TakedownList.fileName)), (s) => jsonDecode(s) as Map<String, dynamic>);

  /// Where each published piece of extracted info came from, as the last
  /// website build saved it.
  late final _MtimeCache<ExtractedInfoSourcesFile> _extractedInfoSourcesCache = _MtimeCache(ExtractedInfoSourcesFile.fileIn(dataDir),
      (s) => ExtractedInfoSourcesFile.fromMap(jsonDecode(s) as Map<String, dynamic>));

  /// The catalog ids as saved (`mod-ids.json`).
  late final _MtimeCache<Map<String, dynamic>> _modIdsCache =
      _MtimeCache(File(p.join(dataDir, 'mod-ids.json')), (s) => jsonDecode(s) as Map<String, dynamic>);

  /// How the last catalog build decided each mod's mod id
  /// (`game-mod-ids-report.json`). Null when it is missing or unreadable.
  late final _MtimeCache<Map<String, dynamic>> _gameModIdReportCache = _MtimeCache(
      File(p.join(dataDir, GameModIdReport.fileName)), (s) => jsonDecode(s) as Map<String, dynamic>);
  Map<String, dynamic>? get gameModIdReport => _orNull(_gameModIdReportCache.get);

  /// What was read from each mod file (`mod-files.json`). Null when it is
  /// missing or unreadable.
  late final _MtimeCache<ModFilesFile> _modFilesCache = _MtimeCache(File(p.join(dataDir, ModFileStore.fileName)),
      (s) => ModFilesFileMapper.fromMap(jsonDecode(s) as Map<String, dynamic>));
  ModFilesFile? get modFiles => _orNull(_modFilesCache.get);

  /// The LLM's picks on download pages (`download-page-picks.json`). Null
  /// when it is missing or unreadable.
  late final _MtimeCache<DownloadPagePicksFile> _downloadPagePicksCache = _MtimeCache(
      File(p.join(dataDir, DownloadPagePickStore.fileName)),
      (s) => DownloadPagePicksFileMapper.fromMap(jsonDecode(s) as Map<String, dynamic>));
  DownloadPagePicksFile? get downloadPagePicks => _orNull(_downloadPagePicksCache.get);

  /// The hand-entered mod ids (`game-mod-ids.json`), by catalog id.
  /// Null when it is missing or unreadable.
  late final _MtimeCache<Map<String, GameModIdHandEntry>> _gameModIdHandsCache = _MtimeCache(
      File(p.join(dataDir, GameModIdHandEntries.fileName)),
      (s) => {
            for (final item in ((jsonDecode(s) as Map<String, dynamic>)['entries'] as List? ?? const []))
              if (item is Map)
                (item['mod'] as String): GameModIdHandEntry.fromMap(Map<String, dynamic>.from(item)),
          });
  Map<String, GameModIdHandEntry>? get gameModIdHands => _orNull(_gameModIdHandsCache.get);

  static T? _orNull<T>(T? Function() read) {
    try {
      return read();
    } on Object {
      return null;
    }
  }

  /// What the takedowns left out of the last catalog build.
  late final _MtimeCache<Map<String, dynamic>> _takedownMatchesCache = _MtimeCache(
      File(p.join(dataDir, TakedownList.matchesFileName)), (s) => jsonDecode(s) as Map<String, dynamic>);

  /// Which forum topics the last catalog build left out, and why.
  late final _MtimeCache<LeftOutPosts> _leftOutCache = _MtimeCache(File(p.join(dataDir, LeftOutPosts.fileName)),
      (s) => LeftOutPosts.fromMap(jsonDecode(s) as Map<String, dynamic>));

  late final _MtimeCache<Map<String, dynamic>> _modRepoCache =
      _MtimeCache(_modRepoFile, (s) => jsonDecode(s) as Map<String, dynamic>);
  late final _MtimeCache<Map<String, dynamic>> _bundleCache =
      _MtimeCache(_bundleFile, (s) => jsonDecode(s) as Map<String, dynamic>);

  /// Caches the mod count, schema version and build date.
  /// The viewer has no page for the individual mod records.
  late final _MtimeCache<Map<String, dynamic>> _catalogExtrasCache = _MtimeCache(
    _catalogExtrasFile,
    (s) {
      final file = jsonDecode(s) as Map<String, dynamic>;
      return {
        'total': ((file['mods'] as Map?) ?? const {}).length,
        'schemaVersion': file['schemaVersion'],
        'generatedAt': file['generatedAt'],
      };
    },
  );
  late final _MtimeCache<Map<String, dynamic>> _mergeDebugCache = _MtimeCache(
      _mergeDebugFile, (s) => jsonDecode(s) as Map<String, dynamic>);
  late final _MtimeCache<Map<String, dynamic>> _llmTestCache =
      _MtimeCache(_llmTestFile, (s) => jsonDecode(s) as Map<String, dynamic>);

  // Invalidate the placeholder scan when mods/ or the index changes.
  DateTime? _placeholderModsMtime;
  DateTime? _placeholderIndexMtime;
  Set<int>? _placeholderIds;
  Set<int>? _savedDetailIds;

  DataAccess({
    required this.dataDir,
    required this.outputsDir,
    required this.rootDir,
    String? configPath,
  }) : configPath = configPath ?? p.join(rootDir, 'config.properties');

  late final _MtimeCache<bool> _llmSetting = _MtimeCache(
    File(configPath),
    (s) => Common.configFromProperties(
            Common.parseProperties(const LineSplitter().convert(s)))
        .enableLlm,
  );

  /// Whether `llm_enabled` is on in the config file, read the way the manager
  /// reads it. Null when there is no config file or it cannot be read.
  bool? get llmEnabledInConfig {
    try {
      return _llmSetting.get();
    } catch (_) {
      return null;
    }
  }

  /// The fixed allowlist for raw-file and log endpoints.
  late final List<AllowlistEntry> allowlist = [
    AllowlistEntry('mods-index', _indexFile, 'Run the QB scraper.'),
    AllowlistEntry('llm-extraction-cache', _llmCacheFile,
        'Run the scraper with LLM extraction enabled.'),
    AllowlistEntry('picture-captions', _pictureCaptionsFile,
        'Run the scraper with llm_caption_pictures on.'),
    AllowlistEntry('post-guide-checks', _postGuidesFile,
        'Run the scraper with the LLM on; it checks mod threads started since '
        'the post guide was posted.'),
    AllowlistEntry('llm-test-output', _llmTestFile,
        'Run the scraper with LLM test mode enabled.'),
    AllowlistEntry(
        'assumed-downloads-cache', _assumedFile, 'Run the QB scraper.'),
    AllowlistEntry('modrepo', _modRepoFile, 'Run the mod repo merge.'),
    AllowlistEntry('forum-data-bundle', _bundleFile,
        'Run the QB scraper to publish the mod details.'),
    AllowlistEntry('catalog-extras', _catalogExtrasFile,
        'Rebuild the website to create this file.'),
    AllowlistEntry('merge-debug', _mergeDebugFile,
        'Run the scraper with modrepo_merge_debug enabled.'),
    AllowlistEntry('log', _logFile, 'Run the scraper.'),
    AllowlistEntry('discord-posts', _discordPostsFile,
        'Run a ModRepo scrape that includes Discord.'),
  ];

  AllowlistEntry? allowlistById(String id) {
    for (final e in allowlist) {
      if (e.id == id) return e;
    }
    return null;
  }

  // --- Typed loaders (null when the backing file is absent) ---

  List<QbModSummary>? get index => _indexCache.get();

  Map<int, LlmStoreEntry>? get llmCache => _llmCache.get();

  /// What the model saw in [url], as saved — its kind and caption, or why it
  /// could not be read — or null when it has not been looked at.
  Map<String, dynamic>? pictureCaption(String url) =>
      _pictureCaptionsCache.get()?[PictureCaptionStore.keyFor(url)];

  Map<int, List<DownloadCandidate>>? get assumedDownloads =>
      _assumedCache.get();

  Map<String, dynamic>? get modRepo => _modRepoCache.get();

  /// `takedown-matches.json` as saved, or null when there is none.
  Map<String, dynamic>? get takedownMatches => _takedownMatchesCache.get();

  /// The website's list records by catalog id, or null when the website has not
  /// been built.
  Map<String, Map<String, dynamic>>? get siteMods => _siteModsCache.get();

  /// How many conflicts each mod's own post names, by catalog id, or null when
  /// the website has not been built.
  Map<String, int>? get siteConflictCounts => _siteConflictsCache.get();

  static final RegExp _modIdShape = RegExp(r'^[a-z0-9][a-z0-9-]*$');

  /// `outputs/site/mods/<id>.json` as published, or null when there is no
  /// such file. An id that is not lowercase letters, digits and dashes is
  /// never looked for, so no address can reach outside the folder.
  Map<String, dynamic>? siteModFile(String id) {
    if (!_modIdShape.hasMatch(id)) return null;
    final cache = _siteModFileCaches.putIfAbsent(
        id,
        () => _MtimeCache(File(p.join(outputsDir, 'site', 'mods', '$id.json')),
            (s) => jsonDecode(s) as Map<String, dynamic>));
    return cache.get();
  }

  /// `takedowns.json` as saved, or null when there is none.
  Map<String, dynamic>? get takedownList => _takedownListCache.get();

  /// `extracted-info-sources.json`, or null when no website build has saved one.
  ExtractedInfoSourcesFile? get extractedInfoSources => _extractedInfoSourcesCache.get();

  /// `mod-ids.json` as saved, or null when there is none.
  Map<String, dynamic>? get modIds => _modIdsCache.get();

  /// `catalog-left-out.json`, or null when no catalog build has saved one.
  LeftOutPosts? get leftOutPosts => _leftOutCache.get();

  /// The mod count, schema version and build date from `mod-catalog-extras.json`.
  /// Returns null if the file is missing.
  Map<String, dynamic>? get catalogExtrasMeta => _catalogExtrasCache.get();

  /// The names the Discord reader gave each thread, or null when Discord has
  /// never been scraped here.
  Map<String, List<String>>? get discordAuthors => _discordAuthorsCache.get();

  /// The Discord threads the last Discord scrape saved, or null when there is
  /// no such file yet.
  DiscordPostsFile? get discordPosts => _discordPostsCache.get();

  /// The LLM's answers for Discord threads, keyed by thread id.
  Map<String, LlmStoreEntry>? get discordLlmCache => _discordLlmCache.get();

  /// The download rules' answers for Discord threads, keyed by thread id.
  Map<String, List<DownloadCandidate>>? get discordAssumedDownloads =>
      _discordAssumedCache.get();

  Map<String, dynamic>? get bundle => _bundleCache.get();

  /// How many of the website's mods have no download, or null when the
  /// website has not been built.
  int? get modsWithoutDownload => _modsWithoutDownloadCache.get();

  Map<String, dynamic>? get mergeDebug => _mergeDebugCache.get();

  Map<String, dynamic>? get llmTest => _llmTestCache.get();

  bool get mergeDebugExists => _mergeDebugFile.existsSync();

  // --- Saved merges ---

  late final MergeSnapshotStore mergeSnapshots = MergeSnapshotStore(dataDir);

  /// Retains two immutable snapshots to avoid repeated decompression while
  /// paging or comparing. Merges and bundles share this cache.
  final Map<String, Map<String, dynamic>> _snapshotCache = {};
  final List<String> _snapshotOrder = [];

  /// Cached snapshot keys, oldest insertion first. Exposed for cache tests.
  List<String> get heldSnapshots => List.unmodifiable(_snapshotOrder);

  /// Every saved merge, newest first.
  List<MergeSnapshotInfo> mergeRuns() => mergeSnapshots.list();

  /// One saved merge, or null when there is no such run or it can't be read.
  Map<String, dynamic>? mergeRun(String id) =>
      _held('merge:$id', () => mergeSnapshots.readRaw(id));

  // --- Saved bundles ---

  late final BundleSnapshotStore bundleSnapshots = BundleSnapshotStore(dataDir);

  /// Every saved bundle, newest first.
  List<BundleSnapshotInfo> bundleRuns() => bundleSnapshots.list();

  /// The saved bundle from just before [id], for "what did this run change?".
  String? bundleRunBefore(String id) => bundleSnapshots.idBefore(id);

  /// One saved bundle, or null when there is no such run or it can't be read.
  /// A snapshot saved before the nested LLM answer format is read in that
  /// format ([bundleToNewFormat]), so a comparison across the switch shows
  /// only real changes.
  Map<String, dynamic>? bundleRun(String id) =>
      _held('bundle:$id', () => _inNewFormat(bundleSnapshots.readRaw(id)));

  /// Builds a snapshot-shaped comparison of working data. Null without a mods
  /// index. See [WorkingBundle] for publication restrictions.
  Map<String, dynamic>? workingBundle() => _workingBundle.bundle;

  /// Newest working file write time, populated by [workingBundle].
  DateTime? get workingLastWrittenAt => _workingBundle.lastWrittenAt;

  late final WorkingBundle _workingBundle = WorkingBundle(this);

  /// Bypasses the two-snapshot cache so a history scan does not evict the pair
  /// used by the comparison page.
  Map<String, dynamic>? bundleRunUncached(String id) =>
      _inNewFormat(bundleSnapshots.readRaw(id));

  static Map<String, dynamic>? _inNewFormat(Map<String, dynamic>? snapshot) =>
      snapshot == null ? null : bundleToNewFormat(snapshot);

  Map<String, dynamic>? _held(
      String key, Map<String, dynamic>? Function() read) {
    final already = _snapshotCache[key];
    if (already != null) return already;

    final fresh = read();
    if (fresh == null) return null;

    _snapshotCache[key] = fresh;
    _snapshotOrder.add(key);
    while (_snapshotOrder.length > 2) {
      _snapshotCache.remove(_snapshotOrder.removeAt(0));
    }
    return fresh;
  }

  /// Reads one topic's detail without caching.
  QbModDetail? loadDetail(int topicId) {
    final file =
        File(p.join(dataDir, 'mods', topicId.toString(), 'detail.json'));
    if (!file.existsSync()) return null;
    return QbModDetailMapper.fromMap(
        jsonDecode(file.readAsStringSync()) as Map<String, dynamic>);
  }

  /// Topic ids whose detail.json is a placeholder. Rebuilt only when
  /// the mods/ directory mtime or the index mtime changes.
  Set<int> placeholderDetailIds() {
    _scanDetails();
    return _placeholderIds!;
  }

  /// Topic ids with a `detail.json` saved. Shares the placeholder scan.
  Set<int> savedDetailIds() {
    _scanDetails();
    return _savedDetailIds!;
  }

  void _scanDetails() {
    final modsMtime =
        _modsDir.existsSync() ? _modsDir.statSync().modified : null;
    final indexMtime =
        _indexFile.existsSync() ? _indexFile.statSync().modified : null;
    if (_placeholderIds != null &&
        _placeholderModsMtime == modsMtime &&
        _placeholderIndexMtime == indexMtime) {
      return;
    }

    final ids = <int>{};
    final saved = <int>{};
    if (_modsDir.existsSync()) {
      for (final entry in _modsDir.listSync()) {
        if (entry is! Directory) continue;
        final topicId = int.tryParse(p.basename(entry.path));
        if (topicId == null) continue;
        final detail = File(p.join(entry.path, 'detail.json'));
        if (!detail.existsSync()) continue;
        saved.add(topicId);
        try {
          final map = jsonDecode(detail.readAsStringSync());
          if (map is Map && map['isPlaceholderDetail'] == true) {
            ids.add(topicId);
          }
        } catch (_) {
          // Skip unreadable detail files rather than failing the whole scan.
        }
      }
    }

    _placeholderIds = ids;
    _savedDetailIds = saved;
    _placeholderModsMtime = modsMtime;
    _placeholderIndexMtime = indexMtime;
  }
}
