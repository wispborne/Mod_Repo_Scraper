import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:logging/logging.dart';
import 'package:path/path.dart' as p;
import 'package:synchronized/synchronized.dart';

import '../../../../catalog/source_post.dart';
import '../download_resolver.dart';
import '../models/llm_format.dart';
import '../models/post_extraction.dart';
import '../plain_spaces.dart';
import 'clusters.dart';
import 'cross_cluster_checks.dart';
import 'guessed_release_file.dart';
import 'llm_client.dart';

/// When one cluster of a post was read, by which version of its rules, and
/// through which model and endpoint. Shown in the viewer only — never
/// published.
class LlmClusterRecord {
  /// The cluster's version when it was read. 0 for an answer converted from
  /// the old format, which makes it out of date.
  final int version;

  /// When the model gave this answer, in UTC. Null for answers saved before
  /// this was recorded.
  final DateTime? answeredAt;
  final String? model;
  final String? endpoint;

  /// For `description` only: whether summaries were asked for. Switching
  /// summaries on or off reads `description` again and nothing else.
  final bool? usesSummaries;

  const LlmClusterRecord({
    required this.version,
    this.answeredAt,
    this.model,
    this.endpoint,
    this.usesSummaries,
  });

  Map<String, dynamic> toJson() => {
        'version': version,
        if (answeredAt != null)
          'answeredAt': answeredAt!.toUtc().toIso8601String(),
        if (model != null) 'model': model,
        if (endpoint != null) 'endpoint': endpoint,
        if (usesSummaries != null) 'usesSummaries': usesSummaries,
      };

  factory LlmClusterRecord.fromJson(Map<String, dynamic> json) =>
      LlmClusterRecord(
        version: json['version'] as int? ?? 0,
        answeredAt: _readTime(json['answeredAt']),
        model: json['model'] as String?,
        endpoint: json['endpoint'] as String?,
        usesSummaries: json['usesSummaries'] as bool?,
      );

  /// Whether this answer was made before [cutOff]. An answer with no time
  /// counts as older than any cut-off.
  bool answeredBefore(DateTime cutOff) =>
      answeredAt == null || answeredAt!.isBefore(cutOff);
}

/// One finished per-post LLM result: the mods found on it, and what is needed
/// to tell which of its clusters must be read again.
class LlmStoreEntry {
  /// A hash of the user message sent to the model. A post whose fingerprint
  /// changed is read again in full.
  final String postFingerprint;

  /// The shared prompt version it was read with
  /// ([LlmSharedVersion.forKind]).
  final int sharedVersion;

  /// The model's call on whether this post is a downloadable mod release.
  /// Defaults to true, so an entry is never wrongly treated as a non-mod.
  final bool isRelease;

  /// One record per cluster that has been read for this post. A cluster with
  /// no record has not been read yet.
  final Map<LlmCluster, LlmClusterRecord> clusters;

  /// The mods as saved: every item that passed its own cluster's checks.
  /// Readers use [mods], which applies the checks between clusters.
  final List<LlmMod> savedMods;

  /// Token counts and speeds from the latest call for this post, when the
  /// endpoint reported them (llama.cpp does).
  final LlmCallStats? stats;

  LlmStoreEntry({
    required this.postFingerprint,
    required this.sharedVersion,
    required this.savedMods,
    this.isRelease = true,
    this.clusters = const {},
    this.stats,
  });

  /// The mods as every reader sees them: [savedMods] after the checks that
  /// compare one cluster with another ([checkedAcrossClusters]).
  late final List<LlmMod> mods = checkedModsAcrossClusters(savedMods);

  /// The thread's LLM data as it sits on the bundle's `index` item — just the
  /// checked `mods` list.
  LlmThreadData toThreadData() => LlmThreadData(mods: mods);

  /// The time of the oldest answer among this post's clusters, or null when
  /// any cluster has no time. "Run LLM: All" reads the oldest first.
  DateTime? get oldestAnswer {
    if (clusters.isEmpty) return null;
    DateTime? oldest;
    for (final r in clusters.values) {
      final t = r.answeredAt;
      if (t == null) return null;
      if (oldest == null || t.isBefore(oldest)) oldest = t;
    }
    return oldest;
  }

  /// The newest record, for showing which model and endpoint last read this
  /// post.
  LlmClusterRecord? get latestRecord {
    LlmClusterRecord? latest;
    for (final r in clusters.values) {
      if (latest == null) {
        latest = r;
      } else if (r.answeredAt != null &&
          (latest.answeredAt == null || r.answeredAt!.isAfter(latest.answeredAt!))) {
        latest = r;
      }
    }
    return latest;
  }

  /// Whether any cluster of this post was answered before [cutOff], or has no
  /// time.
  bool answeredBefore(DateTime cutOff) =>
      clusters.length < LlmCluster.values.length ||
      clusters.values.any((r) => r.answeredBefore(cutOff));

  LlmStoreEntry copyWith({
    List<LlmMod>? savedMods,
    Map<LlmCluster, LlmClusterRecord>? clusters,
  }) =>
      LlmStoreEntry(
        postFingerprint: postFingerprint,
        sharedVersion: sharedVersion,
        savedMods: savedMods ?? this.savedMods,
        isRelease: isRelease,
        clusters: clusters ?? this.clusters,
        stats: stats,
      );

  Map<String, dynamic> toJson() => {
        'schemaVersion': LlmExtractionStore.schemaVersion,
        'postFingerprint': postFingerprint,
        'sharedVersion': sharedVersion,
        'isRelease': isRelease,
        'clusters': {
          for (final c in LlmCluster.values)
            if (clusters[c] case final record?) c.id: record.toJson(),
        },
        'mods': savedMods.map((m) => m.toMap()).toList(),
        if (stats != null && !stats!.isEmpty) 'stats': stats!.toJson(),
      };

  /// Reads a saved entry in the current format.
  factory LlmStoreEntry.fromJson(Map<String, dynamic> json) => LlmStoreEntry(
        postFingerprint: json['postFingerprint'] as String? ?? '',
        sharedVersion: json['sharedVersion'] as int? ?? 0,
        isRelease: json['isRelease'] as bool? ?? true,
        clusters: {
          for (final e
              in ((json['clusters'] as Map<String, dynamic>?) ?? const {})
                  .entries)
            if (LlmCluster.byId(e.key) case final cluster?)
              cluster:
                  LlmClusterRecord.fromJson(e.value as Map<String, dynamic>),
        },
        // Answers saved before this rule still give an add-on the main mod's
        // file where both link one GitHub releases page.
        savedMods: withoutFilesGuessedForAnotherMod(
            (json['mods'] as List<dynamic>? ?? [])
                .map((e) => LlmModMapper.fromMap(e as Map<String, dynamic>))
                .toList()),
        stats: json['stats'] is Map<String, dynamic>
            ? LlmCallStats.fromJson(json['stats'] as Map<String, dynamic>)
            : null,
      );

  /// Reads a saved entry in either format. An entry in the old format (schema
  /// 6) is converted ([modToNewFormat]) and given a record for every cluster
  /// at version 0, with its old time, model and endpoint, so every cluster is
  /// out of date and the post is read in full once. Its fingerprint was worked
  /// out the old way and never matches a new one.
  factory LlmStoreEntry.fromSaved(Map<String, dynamic> json) {
    final schema = json['schemaVersion'] as int? ?? 0;
    if (schema >= LlmExtractionStore.schemaVersion) {
      return LlmStoreEntry.fromJson(json);
    }
    final record = LlmClusterRecord(
      version: 0,
      answeredAt: _readTime(json['answeredAt']),
      model: json['model'] as String?,
      endpoint: json['endpoint'] as String?,
    );
    return LlmStoreEntry.fromJson({
      'postFingerprint': json['fingerprint'] as String? ?? '',
      'sharedVersion': 0,
      'isRelease': json['isMod'] as bool? ?? true,
      'clusters': {
        for (final c in LlmCluster.values) c.id: record.toJson(),
      },
      'mods': [
        for (final m in (json['mods'] as List<dynamic>? ?? const []))
          modToNewFormat(m as Map<String, dynamic>),
      ],
      if (json['stats'] != null) 'stats': json['stats'],
    });
  }
}

/// Parses a saved time. Returns null if it is missing or invalid.
DateTime? _readTime(Object? value) =>
    value is String ? DateTime.tryParse(value)?.toUtc() : null;

/// Which clusters of a post are out of date, and whether the others apply.
class StaleClusters {
  /// The clusters to read again. Empty when the saved answer is up to date.
  final Set<LlmCluster> clusters;

  /// True when the saved answer has no mods, so every cluster but `mods`
  /// does not apply to the post.
  final bool noMods;

  /// How many entries the saved answer has, or null when there is no saved
  /// answer the post can still use (none at all, or the post changed).
  final int? savedCount;

  const StaleClusters(this.clusters, {this.noMods = false, this.savedCount});

  bool get isEmpty => clusters.isEmpty;

  /// True when every cluster has to be read.
  bool get isAll => clusters.length == LlmCluster.values.length;
}

/// The file that stores all LLM results, doubles as a cache, and lets
/// interrupted runs pick up where they left off. A forum topic's answer is
/// keyed by its bare topic id, as it always was; a Discord thread's by
/// `discord:<thread id>`. [entries] stays forum-only, so everything that reads
/// forum answers by topic id reads them exactly as before. Only one
/// write happens at a time, and saves happen as the run goes so a crash does
/// not lose everything.
class LlmExtractionStore {
  /// 7: the nested answer format, with a record per cluster. Entries saved
  /// at 6 are converted as they are loaded.
  static const int schemaVersion = 7;
  static const String _filename = 'llm-extraction-cache.json';

  /// Where the file in the old format is copied before it is first saved in
  /// the new one, so it can be put back.
  static const String oldFormatCopyName = 'llm-extraction-cache.v6.json';

  final String _dataPath;
  final Logger _log;

  /// Save to disk after this many new/changed entries, or after
  /// [_flushInterval] passes — whichever comes first.
  final int _flushEveryN;
  final Duration _flushInterval;

  final Map<int, LlmStoreEntry> _entries = {};

  /// Discord threads' answers, keyed by thread id (without the `discord:`).
  final Map<String, LlmStoreEntry> _discordEntries = {};

  static const String discordKeyPrefix = 'discord:';
  final Lock _writeLock = Lock();

  int _dirtySinceFlush = 0;
  DateTime? _lastFlush;

  /// True when the file on disk is in the old format, so it is copied to
  /// [oldFormatCopyName] before the first save.
  bool _oldFormatOnDisk = false;

  LlmExtractionStore(
    this._dataPath, {
    Logger? logger,
    int flushEveryN = 5,
    Duration flushInterval = const Duration(seconds: 5),
  })  : _log = logger ?? Logger('LlmExtractionStore'),
        _flushEveryN = flushEveryN,
        _flushInterval = flushInterval;

  File get _file => File(p.join(_dataPath, _filename));

  /// Loads existing entries. Entries in the old format are converted.
  Future<void> load() async {
    final file = _file;
    if (!file.existsSync()) return;
    try {
      final map = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      _entries.clear();
      _discordEntries.clear();
      var converted = 0;
      for (final entry in map.entries) {
        final topicId = int.tryParse(entry.key);
        final threadId = entry.key.startsWith(discordKeyPrefix)
            ? entry.key.substring(discordKeyPrefix.length)
            : null;
        if (topicId == null && threadId == null) continue;
        // Older saved answers still have the post's `&nbsp;` in them. They
        // are cleaned first, then converted, and the release-file rule runs
        // on the result.
        final json = withoutNonBreakingSpacesInside(entry.value)
            as Map<String, dynamic>;
        if ((json['schemaVersion'] as int? ?? 0) < schemaVersion) converted++;
        final stored = LlmStoreEntry.fromSaved(json);
        if (topicId != null) {
          _entries[topicId] = stored;
        } else {
          _discordEntries[threadId!] = stored;
        }
      }
      _oldFormatOnDisk = converted > 0;
      _log.info('Loaded LLM extraction store with ${_entries.length} forum '
          'and ${_discordEntries.length} Discord entries'
          '${converted > 0 ? ' ($converted converted from the old format; '
              'each will be read again in full)' : ''}');
    } catch (e) {
      _log.warning('Failed to load LLM extraction store: $e');
    }
  }

  /// Returns the stored entry for [topicId], or null if absent.
  LlmStoreEntry? get(int topicId) => _entries[topicId];

  /// The stored entry for a store key: a bare topic id or
  /// `discord:<thread id>`. Null if absent or the key is neither.
  LlmStoreEntry? getKey(String key) {
    final topicId = int.tryParse(key);
    if (topicId != null) return _entries[topicId];
    if (key.startsWith(discordKeyPrefix)) {
      return _discordEntries[key.substring(discordKeyPrefix.length)];
    }
    return null;
  }

  /// A Discord thread's stored entry, or null.
  LlmStoreEntry? getDiscord(String threadId) => _discordEntries[threadId];

  /// Which clusters of the post saved under [key] are out of date.
  ///
  /// Every cluster is, when there is no saved answer, the post's
  /// [fingerprint] or the shared version changed. Otherwise a cluster is out
  /// of date when it has never been read, its version changed, it was read
  /// before [rereadBefore] (or has no time), or — for `description` — the
  /// summaries switch differs from [generateSummaries]. On a post whose saved
  /// answer has no mods, every cluster but `mods` does not apply and is never
  /// out of date.
  StaleClusters staleClusters(
    String key, {
    required String fingerprint,
    required SourceKind kind,
    required bool generateSummaries,
    DateTime? rereadBefore,
  }) {
    final e = getKey(key);
    if (e == null ||
        e.postFingerprint != fingerprint ||
        e.sharedVersion != LlmSharedVersion.forKind(kind)) {
      return StaleClusters(LlmCluster.all);
    }
    final noMods = e.savedMods.isEmpty;
    final stale = <LlmCluster>{};
    for (final cluster in LlmCluster.values) {
      if (noMods && cluster != LlmCluster.mods) continue;
      final r = e.clusters[cluster];
      if (r == null ||
          r.version != cluster.version ||
          (rereadBefore != null && r.answeredBefore(rereadBefore)) ||
          (cluster == LlmCluster.description &&
              (r.usesSummaries ?? false) != generateSummaries)) {
        stale.add(cluster);
      }
    }
    return StaleClusters(stale, noMods: noMods, savedCount: e.savedMods.length);
  }

  /// Saves [entry] under a store key: a bare topic id or `discord:<thread id>`.
  Future<void> putKey(String key, LlmStoreEntry entry) async {
    final topicId = int.tryParse(key);
    if (topicId != null) return put(topicId, entry);
    if (!key.startsWith(discordKeyPrefix)) {
      throw ArgumentError('Not a store key: $key');
    }
    _discordEntries[key.substring(discordKeyPrefix.length)] = entry;
    await _markDirty();
  }

  /// Gives each mod its own file where a mod and its add-on link one GitHub
  /// releases page ([withoutFilesGuessedForAnotherMod]), for answers saved
  /// before the release's archives were recorded. [forumCandidates] and
  /// [discordCandidates] are the download resolver's saved results for a
  /// post. Returns how many answers changed; they are saved before it returns.
  /// No post is read again, and every cluster record stays as it was.
  Future<int> useReleaseFiles({
    required List<DownloadCandidate>? Function(int topicId) forumCandidates,
    required List<DownloadCandidate>? Function(String threadId)
        discordCandidates,
  }) async {
    LlmStoreEntry? fixed(LlmStoreEntry e, List<DownloadCandidate>? candidates) {
      final files = releaseFilesOf(candidates ?? const []);
      if (files.isEmpty) return null;
      final mods =
          withoutFilesGuessedForAnotherMod(e.savedMods, releaseFiles: files);
      if (identical(mods, e.savedMods)) return null;
      return e.copyWith(savedMods: mods);
    }

    var changed = 0;
    for (final id in _entries.keys.toList()) {
      final entry = fixed(_entries[id]!, forumCandidates(id));
      if (entry == null) continue;
      _entries[id] = entry;
      changed++;
    }
    for (final id in _discordEntries.keys.toList()) {
      final entry = fixed(_discordEntries[id]!, discordCandidates(id));
      if (entry == null) continue;
      _discordEntries[id] = entry;
      changed++;
    }
    if (changed > 0) {
      _dirtySinceFlush += changed;
      await flush();
    }
    return changed;
  }

  /// Stores a finished result and saves to disk when due.
  Future<void> put(int topicId, LlmStoreEntry entry) async {
    _entries[topicId] = entry;
    await _markDirty();
  }

  Future<void> _markDirty() async {
    _dirtySinceFlush++;

    final due = _dirtySinceFlush >= _flushEveryN ||
        _lastFlush == null ||
        DateTime.now().difference(_lastFlush!) >= _flushInterval;
    if (due) {
      await flush();
    }
  }

  /// Forgets the saved results for these topics, so the next run asks the LLM
  /// about them again. Every other topic's entry is left exactly as it was.
  /// Nothing is written here — the caller saves once it has the new results.
  void dropTopics(Iterable<int> topicIds) {
    for (final id in topicIds) {
      if (_entries.remove(id) != null) _dirtySinceFlush++;
    }
  }

  /// [dropTopics] for Discord threads.
  void dropDiscordThreads(Iterable<String> threadIds) {
    for (final id in threadIds) {
      if (_discordEntries.remove(id) != null) _dirtySinceFlush++;
    }
  }

  /// Saves everything to disk. Safe to call from multiple places at once.
  Future<void> flush() async {
    await _writeLock.synchronized(() async {
      if (_dirtySinceFlush == 0 && _lastFlush != null) return;
      // The dirty count and the snapshot are read together, before the writes
      // below give other work a chance to run. Only what the snapshot caught
      // is subtracted at the end — an entry put while the file was being
      // written stays dirty, so the next flush still saves it. Zeroing the
      // count here instead used to lose those entries: reads now run beside
      // each other, and a second result can land mid-write.
      final inSnapshot = _dirtySinceFlush;
      final snapshot = {
        for (final e in _entries.entries) e.key.toString(): e.value.toJson(),
        for (final e in _discordEntries.entries)
          '$discordKeyPrefix${e.key}': e.value.toJson(),
      };
      final json = const JsonEncoder.withIndent('  ').convert(snapshot);
      await Directory(_dataPath).create(recursive: true);
      if (_oldFormatOnDisk) {
        final copy = File(p.join(_dataPath, oldFormatCopyName));
        if (!copy.existsSync() && _file.existsSync()) {
          await _file.copy(copy.path);
          _log.info('Copied the LLM results in the old format to '
              '${copy.path} before saving them in the new format.');
        }
        _oldFormatOnDisk = false;
      }
      await _file.writeAsString(json);
      _dirtySinceFlush -= inSnapshot;
      _lastFlush = DateTime.now();
      _log.fine('Saved LLM results to disk (${snapshot.length} entries)');
    });
  }

  /// All forum entries, for the bundle publisher.
  Map<int, LlmStoreEntry> get entries => Map.unmodifiable(_entries);

  /// All Discord entries, keyed by thread id.
  Map<String, LlmStoreEntry> get discordEntries =>
      Map.unmodifiable(_discordEntries);

  /// Discord attachment addresses, which carry a signature Discord writes
  /// fresh every time a message is fetched.
  static final RegExp _discordAttachmentUrl = RegExp(
      r'''https?://(?:cdn\.discordapp\.com|media\.discordapp\.net)/[^\s"'<>()\[\]]+''');

  static final RegExp _discordSignaturePart = RegExp(r'^(?:ex|is|hm)=');

  /// [text] with the signature (`ex`, `is` and `hm`) taken off every Discord
  /// attachment address in it.
  ///
  /// A Discord thread's fingerprint is worked out from this. The signature
  /// changes on every fetch while the picture stays the same, so with it left
  /// in, every thread with a picture was read again after each Discord fetch.
  static String withoutDiscordSignatures(String text) =>
      text.replaceAllMapped(_discordAttachmentUrl, (m) {
        final url = m[0]!;
        final q = url.indexOf('?');
        if (q < 0) return url;
        final kept = url
            .substring(q + 1)
            .split('&')
            .where((part) =>
                part.isNotEmpty && !_discordSignaturePart.hasMatch(part))
            .toList();
        final base = url.substring(0, q);
        return kept.isEmpty ? base : '$base?${kept.join('&')}';
      });

  /// A fingerprint of the user message sent to the model, and nothing else.
  /// Versions are compared on their own (see [staleClusters]), so raising
  /// one cluster's version does not make another out of date.
  static String computeFingerprint(String userPrompt) =>
      sha256.convert(utf8.encode(userPrompt)).toString();
}
