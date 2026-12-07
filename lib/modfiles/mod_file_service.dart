import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:synchronized/synchronized.dart';

import '../bot/scraper/qb/download_resolver.dart';
import '../bot/scraper/qb/json_data_store.dart';
import '../bot/scraper/qb/llm/llm_client.dart';
import '../bot/scraper/qb/llm/post_extractor.dart';
import '../catalog/discord_posts.dart';
import '../catalog/mod_catalog.dart';
import '../catalog/source_post.dart';
import '../manager/cancel_token.dart';
import '../manager/job.dart';
import '../manager/run_reporter.dart';
import '../manager/scraper_service.dart';
import '../manager/scraper_settings.dart';
import 'download_page_picker.dart';
import 'download_pages.dart';
import 'fetcher.dart';
import 'mod_file_finder.dart';
import 'mod_file_models.dart';
import 'mod_file_plan.dart';
import 'mod_file_reader.dart';
import 'mod_file_store.dart';
import 'seven_zip.dart';

/// The job that reads mod files: each due mod's download is fetched (in part
/// where it can be), its `mod_info.json` and Version Checker files are kept
/// in `mod-files.json`, and nothing else from the file stays on disk.
///
/// It only reads. The [JobRouter] rebuilds the catalog and website after it.
class ModFileService implements JobRunner {
  static const String noSiteBuild = "Build the website first ('Rebuild from saved')";

  /// How many mods are worked on at once. The host queue still allows only
  /// one request at a time to each host, and four hosts at once.
  static const int workers = 8;

  final ModFilesEnvironment environment;
  final ModFilesGuardrails guardrails;
  final http.Client Function() _createHttpClient;

  /// Stands in for the real LLM in tests.
  final LlmClient Function()? _createLlmClient;

  /// Whether `modfiles_enabled` is on: the scheduled run reads mod files,
  /// and the viewer's "Fetch and update" ticks its mod file box.
  final bool enabledInSettings;

  ModFileService({
    required this.environment,
    this.guardrails = const ModFilesGuardrails(),
    this.enabledInSettings = false,
    http.Client Function()? createHttpClient,
    LlmClient Function()? createLlmClient,
  })  : _createHttpClient = createHttpClient ?? http.Client.new,
        _createLlmClient = createLlmClient; // ignore: prefer_initializing_formals

  /// The ids among [ids] that are not mods in the last catalog, so a job
  /// naming them can be refused before it waits in the queue.
  List<String> notCatalogMods(Iterable<String> ids) {
    final catalog = ModCatalog.read(File(p.join(environment.outputPath, ModCatalog.fileName)));
    final known = {for (final mod in catalog?.mods ?? const <CatalogMod>[]) mod.id};
    return [for (final id in ids) if (!known.contains(id)) id];
  }

  Directory get downloadDir => Directory(p.join(environment.dataPath, 'mod-file-downloads'));

  @override
  Future<JobOutcome> runJob(
    JobRequest request, {
    RunReporter reporter = const SilentRunReporter(),
    CancelToken? cancel,
    String? runId,
  }) async {
    if (request.kind != JobKind.readModFiles) {
      throw ArgumentError('The mod file service cannot run ${request.kind.name}.');
    }
    // Read before anything is fetched: an unreadable file stops the job.
    final store = ModFileStore.load(environment.dataPath);
    final picks = DownloadPagePickStore.load(environment.dataPath);
    final catalog = ModCatalog.read(File(p.join(environment.outputPath, ModCatalog.fileName)));
    final siteMods = Directory(p.join(environment.outputPath, 'site', 'mods'));
    if (catalog == null || !siteMods.existsSync()) throw StateError(noSiteBuild);

    final http.Client client = _createHttpClient();
    final llm = _llmClients();
    final fetcher = Fetcher(client: client, queue: HostQueue(delay: guardrails.delay));
    final totals = ReadTotals(maxDownloadBytes: guardrails.maxDownloadMb * 1024 * 1024);
    final reader = ModFileReader(
      fetcher: fetcher,
      sevenZip: SevenZip(environment.sevenZipPath),
      downloadDir: downloadDir,
      maxFileBytes: guardrails.maxFileMb * 1024 * 1024,
      totals: totals,
    );
    reader.emptyDownloadDir();
    var llmCalls = 0;
    final maxCalls = guardrails.llm.llmMaxTopics;
    final picker = DownloadPagePicker(
      store: picks,
      client: llm?.client,
      takeCall: () async {
        if (cancel?.isCancelled ?? false) return false;
        if (maxCalls != null && llmCalls >= maxCalls) return false;
        llmCalls++;
        return true;
      },
    );
    final finder = ModFileFinder(
      reader: reader,
      fetcher: fetcher,
      github: GitHubReleases(
          fetcher: fetcher, token: environment.githubToken, resolverAnswers: _githubFiles()),
      picker: picker,
    );

    final run = _Run(
      store: store,
      finder: finder,
      fetcher: fetcher,
      totals: totals,
      reporter: reporter,
      cancel: cancel,
      llmCalls: () => llmCalls,
    );
    try {
      reporter.phase('Working out which mod files to read');
      final plans = await _plan(request, catalog, siteMods, store, picks, reporter);
      reporter.log('${plans.length} of ${catalog.mods.length} mods are due for a mod file read.');
      reporter.phase('Reading mod files');
      await run.readAll(plans);
      if (totals.limitReached) {
        reporter.log('The run download limit was reached. Zips were still read in part.');
      }
      reporter.log('Mod files: ${run.checked} tried, ${run.failed} could not be read, '
          '${totals.partialReads} read in part, ${totals.wholeDownloads} downloaded whole, '
          '${_megabytes(totals.bytesDownloaded)} fetched.');
      return JobOutcome(
        itemsDone: run.modsDone,
        itemsTotal: plans.length,
        llmCalls: llmCalls,
        guardrailStop: totals.limitReached ? 'The run download limit was reached' : null,
        cancelled: cancel?.isCancelled ?? false,
        files: run.counts,
      );
    } finally {
      await store.save();
      reader.emptyDownloadDir();
      client.close();
      llm?.close();
    }
  }

  static String _megabytes(int bytes) => '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';

  ({LlmClient client, void Function() close})? _llmClients() {
    final settings = environment.llm;
    if (settings == null) return null;
    final override = _createLlmClient;
    if (override != null) return (client: override(), close: () {});
    final built = buildLlmClients(settings, guardrails.llm);
    return (client: built.client, close: () {
      built.primaryHttp.close();
      built.fallbackHttp?.close();
    });
  }

  /// Each GitHub release page in `assumed-downloads-cache.json` with the
  /// file the download resolver found behind it.
  Map<String, String> _githubFiles() {
    final file = File(p.join(environment.dataPath, 'assumed-downloads-cache.json'));
    final Object? json;
    try {
      json = file.existsSync() ? jsonDecode(file.readAsStringSync()) : null;
    } on FormatException {
      return const {};
    }
    final files = <String, String>{};
    if (json is! Map) return files;
    for (final entry in json.values) {
      final candidates = entry is Map ? entry['candidates'] : null;
      if (candidates is! List) continue;
      for (final candidate in candidates) {
        if (candidate is! Map) continue;
        final source = candidate['sourceUrl'];
        final resolved = candidate['resolvedUrl'];
        if (source is String && resolved is String && source != resolved && DownloadPages.githubReleasePage(source) != null) {
          files[source] = resolved;
        }
      }
    }
    return files;
  }

  Future<List<_ModPlan>> _plan(JobRequest request, ModCatalog catalog, Directory siteMods, ModFileStore store,
      DownloadPagePickStore picks, RunReporter reporter) async {
    final chosen = request.modFileScope == ModFileScope.chosen ? request.modIds.toSet() : null;
    if (chosen != null) {
      final known = {for (final mod in catalog.mods) mod.id};
      for (final id in chosen.difference(known)) {
        reporter.log('$id is not a catalog mod, so it was not read.');
      }
    }
    final fingerprints = await _Fingerprints.load(environment.dataPath, guardrails.llm.llmMaxInputChars);
    final githubFiles = _githubFiles();
    final plans = <_ModPlan>[];
    for (final mod in catalog.mods) {
      if (chosen != null && !chosen.contains(mod.id)) continue;
      final siteFile = File(p.join(siteMods.path, '${mod.id}.json'));
      if (!siteFile.existsSync()) continue;
      final Object? json;
      try {
        json = jsonDecode(siteFile.readAsStringSync());
      } on FormatException {
        continue;
      }
      // A moved id or a taken-down mod's placeholder has no listing.
      if (json is! Map || json['listing'] == null) continue;
      final downloads = ModFilePlan.downloadsOf(json['downloads'] as List? ?? const [], githubFiles: githubFiles);
      final posts = await fingerprints.of(mod.sourcePosts.map((s) => (kind: s.kind, id: s.id)));
      final entry = store.mods[mod.id];
      final reason = switch (request.modFileScope) {
        ModFileScope.all => ReadReason.all,
        ModFileScope.chosen => ReadReason.chosen,
        ModFileScope.changed => ModFilePlan.dueReason(
            entry: entry, downloads: downloads, fingerprints: posts, records: (key) => store.files[key]),
      };
      if (reason == null) continue;
      if (request.askAgain && chosen != null) {
        final pages = <String>{
          for (final download in downloads.toTry)
            if (store.files[download.key] case final record?) ...[
              ?record.lastTry.page,
              ?record.lastTry.fileUrl,
              ?record.good?.page,
              download.address,
            ],
        };
        if (picks.drop(pages)) await picks.save();
      }
      plans.add(_ModPlan(mod.id, downloads, posts, reason));
    }
    return plans;
  }
}

/// One mod to read.
class _ModPlan {
  final String id;
  final ModDownloads downloads;
  final Map<String, String> fingerprints;
  final ReadReason reason;
  const _ModPlan(this.id, this.downloads, this.fingerprints, this.reason);
}

/// One run's reading: each mod in turn, a few at a time, each file once.
class _Run {
  final ModFileStore store;
  final ModFileFinder finder;
  final Fetcher fetcher;
  final ReadTotals totals;
  final RunReporter reporter;
  final CancelToken? cancel;
  final int Function() llmCalls;

  final Map<String, Future<FindOutcome>> _thisRun = {};
  final Lock _saving = Lock();
  int checked = 0;
  int failed = 0;
  int modsDone = 0;
  int _sinceSave = 0;

  _Run({
    required this.store,
    required this.finder,
    required this.fetcher,
    required this.totals,
    required this.reporter,
    required this.cancel,
    required this.llmCalls,
  });

  FileCounts get counts => (
        checked: checked,
        partial: totals.partialReads,
        whole: totals.wholeDownloads,
        bytes: totals.bytesDownloaded,
        failed: failed,
      );

  bool get _stopped => cancel?.isCancelled ?? false;

  Future<void> readAll(List<_ModPlan> plans) async {
    var next = 0;
    Future<void> worker() async {
      while (!_stopped && next < plans.length) {
        final plan = plans[next++];
        await _readMod(plan);
        modsDone++;
        reporter.progress(modsDone, plans.length, item: plan.id, llmCalls: llmCalls(), files: counts);
      }
    }

    await Future.wait([for (var i = 0; i < ModFileService.workers; i++) worker()]);
  }

  Future<void> _readMod(_ModPlan plan) async {
    final old = store.mods[plan.id];
    final now = DateTime.now().toUtc();

    // Only a post changed: ask for one byte, and leave the file alone when
    // the host says it is the one last read.
    if (plan.reason == ReadReason.postChanged && old?.fileKey != null) {
      final good = store.files[old!.fileKey!]?.good;
      if (good != null && await _unchanged(good)) {
        store.mods[plan.id] = old.copyWith(postFingerprints: plan.fingerprints);
        return;
      }
    }

    final skipped = <String, String>{...plan.downloads.passedOver};
    String? fileKey;
    ModFileRead? read;
    for (final download in plan.downloads.toTry) {
      if (_stopped) return;
      final outcome = await _find(download);
      if (outcome.read != null) {
        fileKey = download.key;
        read = outcome.read;
        break;
      }
      skipped[download.address] = outcome.attempt.reason ?? 'Not read';
    }
    if (_stopped && read == null) return;

    // A failed read never takes the last good one away.
    final keptKey = fileKey ?? (old?.fileKey != null && store.files[old!.fileKey!]?.good != null ? old.fileKey : null);
    var reads = old?.reads ?? const <ModReadHistoryItem>[];
    if (read != null) {
      reads = (old ?? ModFileModEntry(reason: plan.reason, at: now)).withRead(ModReadHistoryItem(
        at: read.at,
        fileKey: fileKey!,
        fileName: read.fileName,
        size: read.size,
        ids: [
          for (final info in read.modInfos)
            if (!ModFileReader.isMacJunk(info.path) && info.id != null && info.id!.trim().isNotEmpty) info.id!.trim(),
        ],
      ));
    }
    store.mods[plan.id] = ModFileModEntry(
      fileKey: keptKey,
      addresses: plan.downloads.addresses,
      postFingerprints: plan.fingerprints,
      reason: plan.reason,
      at: now,
      reads: reads,
      skipped: skipped,
      triosId: plan.downloads.triosId,
    );
  }

  /// Reads one download, once per run however many mods offer it.
  Future<FindOutcome> _find(DownloadToTry download) {
    return _thisRun.putIfAbsent(download.key, () async {
      final outcome = await finder.find(download.address,
          foundBy: download.foundBy, page: download.page, cancel: cancel);
      if (_stopped && outcome.read == null && outcome.attempt.reason == 'Stopped') return outcome;
      store.recordTry(download.key, outcome.attempt, outcome.read);
      checked++;
      if (outcome.read == null) {
        failed++;
        reporter.log('Unable to read ${download.address}: ${outcome.attempt.reason}');
      }
      if (++_sinceSave >= 10) {
        _sinceSave = 0;
        await _saving.synchronized(store.save);
      }
      return outcome;
    });
  }

  Future<bool> _unchanged(ModFileRead good) async {
    try {
      final answer = await fetcher.get(good.fileUrl, range: 'bytes=0-0', maxBytes: 1, cancel: cancel);
      totals.bytesDownloaded += answer.body.length;
      if (answer.status != 200 && answer.status != 206) return false;
      return ModFilePlan.sameFile(good, etag: answer.etag, lastModified: answer.lastModified, size: answer.totalSize);
    } on FetchFailure {
      return false;
    }
  }
}

/// The fingerprint the LLM store keeps for each source post, worked out with
/// no model call.
class _Fingerprints {
  final JsonDataStore _posts;
  final QbDownloadResolver _resolver;
  final Map<String, DiscordThreadPost> _threads;
  final int? _maxInputChars;
  final Map<String, String?> _known = {};

  _Fingerprints(this._posts, this._resolver, this._threads, this._maxInputChars);

  static Future<_Fingerprints> load(String dataPath, int? maxInputChars) async {
    final resolver = QbDownloadResolver(client: http.Client(), dataPath: dataPath);
    await resolver.loadCache();
    final threadsFile = File(p.join(dataPath, DiscordPostsFile.fileName));
    Map<String, DiscordThreadPost> threads = const {};
    try {
      if (threadsFile.existsSync()) threads = DiscordPostsFile.read(threadsFile).threads;
    } on Object {
      threads = const {};
    }
    return _Fingerprints(JsonDataStore(dataPath), resolver, threads, maxInputChars);
  }

  Future<Map<String, String>> of(Iterable<({SourceKind kind, String id})> posts) async {
    final out = <String, String>{};
    for (final post in posts) {
      final key = SourcePost.storeKeyFor(post.kind, post.id);
      final fingerprint = _known.containsKey(key) ? _known[key] : (_known[key] = await _work(post.kind, post.id));
      if (fingerprint != null) out[key] = fingerprint;
    }
    return out;
  }

  Future<String?> _work(SourceKind kind, String id) async {
    switch (kind) {
      case SourceKind.forum:
        final topicId = int.tryParse(id);
        if (topicId == null) return null;
        final detail = await _posts.loadDetail(topicId);
        if (detail == null || detail.isPlaceholderDetail) return null;
        return PostExtractor.fingerprintFor(
            SourcePost.fromForumDetail(detail), _resolver.getCachedCandidates(topicId) ?? const [],
            maxInputChars: _maxInputChars);
      case SourceKind.discord:
        final thread = _threads[id];
        if (thread == null) return null;
        return PostExtractor.fingerprintFor(
            thread.toSourcePost(), _resolver.getCachedDiscordCandidates(id) ?? const [],
            maxInputChars: _maxInputChars);
      default:
        return null;
    }
  }
}
