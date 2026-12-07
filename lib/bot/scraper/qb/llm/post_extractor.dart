import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:logging/logging.dart';
import 'package:path/path.dart' as p;
import 'package:synchronized/synchronized.dart';

import '../download_resolver.dart';
import '../html_processor.dart';
import '../models/assumed_download.dart';
import '../models/mod_detail.dart';
import '../../../../catalog/source_post.dart';
import '../models/post_extraction.dart';
import '../plain_spaces.dart';
import '../url_normalizer.dart';
import 'anchor_key.dart';
import 'changelog_slice.dart';
import 'clusters.dart';
import 'cross_cluster_checks.dart';
import '../../../../site/gallery_filter.dart';
import 'extraction_store.dart';
import 'guessed_release_file.dart';
import 'llm_client.dart';
import 'picture_caption_store.dart';
import 'picture_captioner.dart';
import 'post_reducer.dart';
import 'prompt.dart';
import 'quote_cut.dart';

/// One download line the model returned, before it is grounded or resolved.
class _RawDownload {
  /// The address as the model copied it. Empty when it gave only [link].
  final String url;
  final String label;
  final String type;

  /// The download's number in the prompt's list of links, when the model
  /// named it that way.
  final int? link;
  _RawDownload(this.url, this.label, this.type, {this.link});
}

/// One version's changelog notes as the model pointed at them, before they
/// are cut out of the post: either [text], copied whole, or the first and
/// last few words of the notes.
class _RawChangelogEntry {
  final String version;
  final String? text;
  final String? startsWith;
  final String? endsWith;
  _RawChangelogEntry(this.version,
      {this.text, this.startsWith, this.endsWith});
}

/// One use of AI the model sorted out of the author's statement, before its
/// values are checked against the allowed lists.
class _RawAiUseEntry {
  final String? area;
  final String? how;
  final String? extent;
  final bool optional;
  _RawAiUseEntry(this.area, this.how, this.extent, this.optional);
}

/// What the model says the author says about AI use, before it is checked
/// against the post. [usesAi] is null when the model found no statement.
///
/// A short statement is copied whole in [quote]. A longer one is pointed at by
/// its first words, [startsWith], and its last words, [endsWith], and cut out
/// of the post.
class _RawAiUse {
  final String? quote;
  final String? startsWith;
  final String? endsWith;
  final bool? usesAi;
  final List<_RawAiUseEntry> uses;
  final List<String> tools;
  _RawAiUse(this.quote, this.startsWith, this.endsWith, this.usesAi, this.uses,
      this.tools);
}

/// One mod the model returned, parsed but not yet checked against the post.
class _RawMod {
  final String name;
  final String role;

  /// `mod`, `tool` or both, as the model answered.
  final List<String> types;

  /// Other names the post uses for this mod, before they are checked against
  /// the author's words.
  final List<String> nicknames;
  final String? requires;
  final List<_RawDownload> downloads;

  /// A post image URL the model tied to this mod, before it is checked against
  /// the post's real images. Null when the model chose none.
  final String? image;
  final String? changelogLink;

  /// One entry per version the model pointed at. Empty when the model returned
  /// a link or no changelog text.
  final List<_RawChangelogEntry> changelogEntries;
  final String? version;
  final List<LlmSupportLink> supportLinks;
  final String? license;

  /// A link to where the mod's code is kept, before it is checked against the
  /// post's links.
  final String? sourceCode;
  final String? saveCompatibility;
  final List<LlmUpdateNote> updateNotes;
  final String? removalCompatibility;
  final SaveAnswer? canAdd;
  final SaveAnswer? canRemove;

  /// The generated summary, when summaries are on and the model returned one.
  /// Not checked against the post (it is written, not copied).
  final LlmModSummary? summary;

  /// The other mods this one needs, before they are checked against the post.
  final List<String> needs;

  /// Mods the post calls optional or recommends.
  /// Their names have not yet been checked against the post.
  final List<String> optionalNeeds;

  /// Conflicts returned by the model. Names and quotes have not been checked
  /// against the post yet.
  final List<LlmConflict> conflicts;

  /// Where in the post the author describes this mod: the first few words and
  /// the last few words of that stretch of text. Checked against the posts
  /// before it is kept.
  final _Anchors? descriptionAnchors;

  /// What the author says about using AI tools, before it is checked against
  /// the post.
  final _RawAiUse? aiUse;

  _RawMod({
    required this.name,
    required this.role,
    this.types = const [],
    this.nicknames = const [],
    this.requires,
    required this.downloads,
    this.image,
    this.changelogLink,
    required this.changelogEntries,
    this.version,
    required this.supportLinks,
    this.license,
    this.sourceCode,
    this.saveCompatibility,
    this.updateNotes = const [],
    this.removalCompatibility,
    this.canAdd,
    this.canRemove,
    this.summary,
    this.needs = const [],
    this.optionalNeeds = const [],
    this.conflicts = const [],
    this.descriptionAnchors,
    this.aiUse,
  });
}

/// Where in the author's post the description of one mod starts and ends, as
/// the model pointed at it: the first few words and the last few words.
class _Anchors {
  final String startsWith;
  final String endsWith;
  _Anchors({required this.startsWith, required this.endsWith});

  bool get isEmpty => startsWith.trim().isEmpty || endsWith.trim().isEmpty;
}

/// The author's opening posts, cleaned up for the model.
///
/// [posts] is one entry per post, in the order they were posted — the prompt
/// shows them apart, and a description anchor has to sit inside one of them.
/// [combined] is the same thing as a single post, which is what every check
/// that treats a thread as one lump of text reads.
class _ReadPosts {
  final List<ReducedPost> posts;
  final ReducedPost combined;

  _ReadPosts(this.posts, this.combined);

  factory _ReadPosts.of(SourcePost source) {
    final posts = [
      for (final post in source.posts)
        PostReducer.reduce(post.contentHtml),
    ];

    final links = <String, ReducedLink>{};
    final urls = <String>{};
    for (final post in posts) {
      for (final link in post.links) {
        links.putIfAbsent(
            PostReducer.normalizeForMatching(link.url), () => link);
      }
      urls.addAll(post.urlSet);
    }

    return _ReadPosts(
      posts,
      ReducedPost(
        text: posts
            .map((p) => p.text)
            .where((t) => t.trim().isNotEmpty)
            .join('\n\n'),
        links: links.values.toList(),
        urlSet: urls,
      ),
    );
  }

  /// The first post's text. Empty when the thread somehow has no posts.
  String get firstText => posts.isEmpty ? '' : posts.first.text;

  /// The author's later posts' text, in order.
  List<String> get followUpTexts =>
      posts.length < 2 ? const [] : [for (final p in posts.skip(1)) p.text];
}

/// The model's answer: the list of mods it found for the thread, and its call
/// on whether the thread is a downloadable mod release at all. An answer to a
/// call that did not ask for `mods` is one mod's fields, so [mods] holds that
/// one mod and [isMod] is not read from it.
class _LlmAnswer {
  final List<_RawMod> mods;
  final bool isMod;
  _LlmAnswer(this.mods, {this.isMod = true});
}

/// A successful call: the raw response plus the parsed answer.
class _Attempt {
  final LlmResponse response;
  final _LlmAnswer answer;
  _Attempt(this.response, this.answer);
}

/// Reads each scraped post once with the LLM and turns the answer into a list of
/// mods, each with its own grounded, resolver-filled downloads and extras.
/// Handles retry, stopping after repeated failures, and the optional limit. Safe
/// to call from multiple places at once: shared counters use a lock.
class PostExtractor {
  final LlmClient _client;
  final LlmExtractionStore _store;

  /// Resolves the links the LLM chooses, so each stored download carries a
  /// direct URL, filename, and manual-step flag — the same work the rules-based
  /// download step does.
  final QbDownloadResolver _resolver;

  final Logger _log;

  final int maxConsecutiveFailures;
  final int? maxTopics;

  /// Cap on tokens per reply. null = [ExtractionPrompt.maxTokens]. Raise it for
  /// reasoning models that can't turn thinking off, so the reply is not cut off
  /// before the JSON is written.
  final int? maxTokens;

  /// Cap on how many characters of the post body are sent to the model. null =
  /// no cap. Guards against a very long post overflowing the model's context
  /// window. Only the body text is trimmed; the title and links are always sent
  /// in full, and grounding still checks the model's answer against the whole
  /// post, not the trimmed copy.
  final int? maxInputChars;

  /// When true, ask the model for a plain-English summary too, and include it
  /// in each mod's extras.
  final bool generateSummaries;

  final bool testMode;
  final int testLimit;
  final Set<int>? testTopicIds;
  final String _dataPath;

  /// How many topics may be talking to the model at the same time. A caller
  /// can start a read for every topic it has and move on; only this many are
  /// actually in flight, and the rest wait their turn. From
  /// `llm_max_concurrent_calls`.
  final int maxConcurrentCalls;

  /// The saved descriptions of the posts' pictures. Each picture that has one
  /// is shown with it in the prompt, so the model can tell the mod's banner
  /// from a Patreon button. Used whenever it is given, even with [captioner]
  /// off, so turning captioning off does not change any prompt.
  final PictureCaptionStore? pictureCaptions;

  /// Looks at the pictures that have no description yet, before the post is
  /// read. Null when `llm_caption_pictures` is off.
  final PictureCaptioner? captioner;

  /// When set, a saved answer made before this time, or with no time, is out
  /// of date even when its post has not changed, so the post is read again.
  /// Such an answer is never moved to a new fingerprint in place of a call.
  /// Set to the job's start for "Run LLM: All". Null reads only posts with no
  /// answer or a changed post.
  final DateTime? rereadBefore;

  /// The clusters that may be asked for without the others. Defaults to
  /// [LlmCluster.readAlone]; the tests give their own.
  final Set<LlmCluster> readAlone;

  final Lock _lock = Lock();
  final Map<LlmCluster, int> _clusterReads = {};
  int _consecutiveFailures = 0;
  bool _bailed = false;
  int _processed = 0;

  late final _CallSlots _slots =
      _CallSlots(maxConcurrentCalls < 1 ? 1 : maxConcurrentCalls);

  /// Set when a caller asked for no more calls (a cancelled run). Reads
  /// already talking to the model finish and are kept; reads still waiting
  /// their turn come back without calling.
  bool _stopAsked = false;

  int _testCallCount = 0;
  final List<Map<String, dynamic>> _testReport = [];

  PostExtractor({
    required LlmClient client,
    required LlmExtractionStore store,
    required QbDownloadResolver resolver,
    required String dataPath,
    this.maxConsecutiveFailures = 10,
    this.maxTopics,
    this.maxConcurrentCalls = 3,
    this.maxTokens,
    this.maxInputChars,
    this.generateSummaries = false,
    this.testMode = false,
    this.testLimit = 5,
    this.testTopicIds,
    this.pictureCaptions,
    this.captioner,
    this.rereadBefore,
    this.readAlone = LlmCluster.readAlone,
    Logger? logger,
  })  : _client = client,
        _store = store,
        _resolver = resolver,
        _dataPath = dataPath,
        _log = logger ?? Logger('PostExtractor');

  bool get hasBailed => _bailed;

  /// Asks for no more calls this run. Reads already talking to the model
  /// finish and their answers are kept; reads still waiting their turn come
  /// back without calling. For a cancelled run with reads queued up — they
  /// should not keep spending money after the person said stop.
  void stopNewCalls() => _stopAsked = true;

  /// How many live calls this run has spent, counting the ones that failed.
  /// This is what [maxTopics] caps, so a caller can tell whether the run still
  /// has budget left and report how much of it was used.
  int get liveCallCount => _processed;

  /// This run's changelog entries: how many were cut out of a post, how many
  /// short ones were copied whole, and how many were dropped because they
  /// could not be found. The drop count says whether the prompt needs work.
  ({int cut, int copied, int dropped}) get changelogCounts =>
      (cut: _changelogCut, copied: _changelogCopied, dropped: _changelogDropped);
  int _changelogCut = 0;
  int _changelogCopied = 0;
  int _changelogDropped = 0;

  /// How many posts this run read each cluster for, counting only calls that
  /// answered. A call that asks for every cluster counts once for each.
  Map<LlmCluster, int> get clusterReadCounts => Map.unmodifiable(_clusterReads);

  /// The client used to send posts. Other small jobs in the same run use
  /// this client to share its fallback and delay between calls.
  LlmClient get client => _client;

  /// Reserves one call from this run's budget for another task,
  /// such as matching a requirement name. Returns false if the run has stopped
  /// calling or has no calls left. The call counts in [liveCallCount].
  Future<bool> takeCall() async => !_stopAsked && await _reserveSlot();

  /// How many live test-mode calls have been made so far (for driving the loop
  /// that feeds stored posts in).
  int get testCallCount => _testCallCount;

  // ---------------------------------------------------------------------------
  // Entry point
  // ---------------------------------------------------------------------------

  /// Returns true when a live call was spent on this topic (a failed call
  /// counts — it still spent the budget), false when a stored answer, a
  /// guardrail, or [stopNewCalls] meant no call was made. Test mode always
  /// returns false; it keeps its own counter ([testCallCount]).
  Future<bool> extractForTopic(
    QbModDetail detail,
    List<DownloadCandidate> ruleCandidates,
  ) =>
      extractFor(SourcePost.fromForumDetail(detail), ruleCandidates);

  /// [extractForTopic] for any source post: a forum topic or a Discord
  /// thread. Both go through the same prompt and the same checks; a Discord
  /// thread's answer is filed under `discord:<thread id>` and counted against
  /// [ExtractionPrompt.discordPromptVersion].
  Future<bool> extractFor(
    SourcePost source,
    List<DownloadCandidate> ruleCandidates,
  ) async {
    // Never spend a call on a stub post.
    if (source.isPlaceholder) {
      _log.fine('Skipping placeholder ${source.label}');
      return false;
    }

    if (testMode) {
      await _extractTestMode(source, ruleCandidates);
      return false;
    }

    // The pictures are looked at first, because what the model sees in them
    // goes into the prompt. Descriptions are excluded from the fingerprint,
    // so changing them does not cause the post to be read again.
    final looked = await _lookAtPictures(source);
    if (looked == null) return false;
    return await _extract(source, ruleCandidates) || looked;
  }

  /// Describes pictures in [source] without reading the post. [redo] includes
  /// pictures with saved descriptions. Returns whether an LLM call was made,
  /// or null if the run was asked to stop or reached its call limit.
  /// Does nothing without a [captioner].
  Future<bool?> describePictures(SourcePost source, {bool redo = false}) async {
    if (source.isPlaceholder) return false;
    return _lookAtPictures(source, redo: redo);
  }

  /// Looks at the post's pictures that have no description yet. Returns
  /// whether a call was spent, or null when the run has been asked to stop or
  /// has no budget left, so the post is not read either. Takes a turn like any
  /// other call, and counts against [maxTopics].
  Future<bool?> _lookAtPictures(SourcePost source, {bool redo = false}) async {
    final captioner = this.captioner;
    if (captioner == null) return false;
    final pictures = captioner.picturesToLookAt(source, redo: redo);
    if (pictures.isEmpty) return false;

    await _slots.take();
    try {
      if (_stopAsked) return null;
      if (!await _reserveSlot()) return null;
      await captioner.lookAt(pictures, where: source.label, title: source.title);
      return true;
    } finally {
      _slots.release();
    }
  }

  /// The clusters a call for [source] would ask for now, or null when every
  /// cluster that applies is fresh and no call is needed. Makes no call and
  /// spends nothing. The coverage pass uses it to run calls that ask for the
  /// same clusters together.
  Set<LlmCluster>? plannedClusters(
      SourcePost source, List<DownloadCandidate> ruleCandidates) {
    if (source.isPlaceholder || testMode) return null;
    final read = _ReadPosts.of(source);
    final prompts = _buildUserPrompt(source, read, ruleCandidates);
    final stale = _staleFor(source, prompts.fingerprinted);
    return stale.isEmpty ? null : _clustersToAsk(stale);
  }

  StaleClusters _staleFor(SourcePost source, String fingerprinted) =>
      _store.staleClusters(
        source.storeKey,
        fingerprint: _fingerprintOf(source, fingerprinted),
        kind: source.kind,
        generateSummaries: generateSummaries,
        rereadBefore: rereadBefore,
      );

  /// The fingerprint excludes picture descriptions, so changing them does
  /// not cause another post read. It also excludes Discord URL signatures,
  /// which change on every fetch.
  static String _fingerprintOf(SourcePost source, String fingerprinted) =>
      LlmExtractionStore.computeFingerprint(source.kind == SourceKind.discord
          ? LlmExtractionStore.withoutDiscordSignatures(fingerprinted)
          : fingerprinted);

  /// Which clusters one call asks for, given the ones out of date.
  ///
  /// The saved number of mods decides it. A post with two or more entries is
  /// always read in full, so an answer never has to be matched to a mod by
  /// name. A post with one mod is asked for just its out-of-date clusters,
  /// and a post with no mods for `mods` alone (the others do not apply) —
  /// but only when every one of them may be read alone ([readAlone]);
  /// otherwise the post is read in full.
  Set<LlmCluster> _clustersToAsk(StaleClusters stale) {
    final count = stale.savedCount;
    if (stale.isAll || count == null || count > 1) return LlmCluster.all;
    if (!stale.clusters.every(readAlone.contains)) return LlmCluster.all;
    return stale.clusters;
  }

  Future<bool> _extract(
    SourcePost source,
    List<DownloadCandidate> ruleCandidates,
  ) async {
    final read = _ReadPosts.of(source);
    final prompts = _buildUserPrompt(source, read, ruleCandidates);
    final userPrompt = prompts.sent;
    final fingerprint = _fingerprintOf(source, prompts.fingerprinted);

    // Already done (also lets interrupted runs pick up here): skip the call.
    //
    // This check must stay ahead of _reserveSlot(): a stored result costs no
    // [maxTopics] budget, so a capped run spends its budget only on topics that
    // really need a call. That is what lets a run over every stored topic pick
    // up where the last one stopped instead of re-chewing the same first few
    // topics every time.
    //
    // An answer older than [rereadBefore] is out of date even if its
    // fingerprint matches.
    final stale = _staleFor(source, prompts.fingerprinted);
    if (stale.isEmpty) {
      _log.fine('LLM store hit for ${source.label}');
      return false;
    }
    final asked = _clustersToAsk(stale);

    // Wait for a turn. Callers fire a read per topic without waiting for the
    // answers, so this is the one place that keeps the calls to
    // [maxConcurrentCalls] at a time. Everything past this point — the call
    // and putting its answer away — happens inside the slot.
    await _slots.take();
    try {
      // The run was cancelled while this read waited its turn.
      if (_stopAsked) {
        _log.fine('Skipping ${source.label} (asked to stop)');
        return false;
      }

      // Check if we've stopped or hit the limit before making a call. Inside
      // the slot on purpose: budget is spent in the order calls are actually
      // made, not the order reads were started.
      if (!await _reserveSlot()) {
        _log.fine('Skipping ${source.label} '
            '(${_bailed ? 'LLM gave up' : 'limit reached'})');
        return false;
      }

      await _callAndStore(
          source, read, ruleCandidates, userPrompt, fingerprint, asked);
      return true;
    } finally {
      _slots.release();
    }
  }

  /// The request for a call asking for [asked].
  LlmRequest _requestFor(String userPrompt, Set<LlmCluster> asked) =>
      LlmRequest(
        systemPrompt: ExtractionPrompt.buildSystemPrompt(
          clusters: asked,
          includeSummary: generateSummaries,
        ),
        userPrompt: userPrompt,
        temperature: ExtractionPrompt.temperature,
        maxTokens: maxTokens ?? ExtractionPrompt.maxTokens,
        // The client only sends this when structured output is on; it does not
        // affect the cache key, so turning structured output on/off does not
        // re-run stored posts.
        jsonSchema: ExtractionPrompt.buildResponseSchema(
            clusters: asked, includeSummary: generateSummaries),
      );

  /// One call asking for [asked], with its retries, or null when it failed
  /// (the failure is recorded). Counts each asked cluster as read.
  Future<_Attempt?> _ask(
      SourcePost source, String userPrompt, Set<LlmCluster> asked) async {
    final attempt =
        await _callWithRetry(_requestFor(userPrompt, asked), source.label, asked);
    if (attempt == null) {
      await _recordFailure();
      _log.warning('LLM extraction failed for ${source.label}; using '
          'rule-based results instead');
      return null;
    }
    await _recordSuccess();
    await _lock.synchronized(() {
      for (final c in asked) {
        _clusterReads[c] = (_clusterReads[c] ?? 0) + 1;
      }
    });
    _log.info('LLM ok for ${source.label} '
        '${asked.length == LlmCluster.values.length ? '' : '(${asked.map((c) => c.id).join(', ')}) '}'
        '(${attempt.response.usageSummary})');
    return attempt;
  }

  /// The live half of [extractForTopic]: one call to the model for [asked],
  /// the answer checked against the post and put in the store. Runs inside a
  /// [_CallSlots] slot, after the budget was spent on it.
  ///
  /// A call that asks for every cluster replaces the saved answer. A call
  /// that asks for fewer is joined to the saved answer, cluster by cluster:
  /// the post has one mod (or none), so the new fields belong to that mod.
  /// When such a call asked for `mods` and the model named a different number
  /// of mods than were saved, a second call asks for every cluster; when that
  /// call cannot be made, nothing from the first is saved and `mods` stays
  /// out of date.
  Future<void> _callAndStore(
    SourcePost source,
    _ReadPosts read,
    List<DownloadCandidate> ruleCandidates,
    String userPrompt,
    String fingerprint,
    Set<LlmCluster> asked,
  ) async {
    final attempt = await _ask(source, userPrompt, asked);
    if (attempt == null) return;

    final everything = asked.length == LlmCluster.values.length;
    final saved = _store.getKey(source.storeKey);
    if (everything || saved == null) {
      await _saveFull(source, read, ruleCandidates, fingerprint, attempt);
      return;
    }

    // Counted before any mod is dropped for having nothing in it: a post
    // with no saved mods whose new answer names one with no download must
    // still get its full read.
    if (asked.contains(LlmCluster.mods) &&
        attempt.answer.mods.length != saved.savedMods.length) {
      _log.info('The number of mods on ${source.label} changed '
          '(${saved.savedMods.length} saved, ${attempt.answer.mods.length} '
          'now); reading every part again.');
      if (_stopAsked || !await _reserveSlot()) {
        _log.info('No call left for the full read of ${source.label}; its '
            'saved answer is kept and it is read in full next time.');
        return;
      }
      final full = await _ask(source, userPrompt, LlmCluster.all);
      if (full == null) return;
      await _saveFull(source, read, ruleCandidates, fingerprint, full);
      return;
    }

    final checked = _checkAgainstPost(source.label, attempt.answer, read,
        _postUrls(source, read.combined, ruleCandidates),
        _postImages(source),
        _postRepoUrls(source, read.combined, ruleCandidates),
        truncated: attempt.response.wasTruncated,
        postTitle: source.title,
        dropEmpty: false);
    final fresh = await _resolveMods(checked, ruleCandidates);
    final merged = [
      for (var i = 0; i < fresh.length && i < saved.savedMods.length; i++)
        mergeClusters(saved.savedMods[i], fresh[i], asked),
    ];
    // Which mods are kept is decided now that every cluster is in.
    final kept = [for (final m in merged) if (!hasNothingToPublish(m)) m];

    await _store.putKey(
      source.storeKey,
      LlmStoreEntry(
        postFingerprint: fingerprint,
        sharedVersion: LlmSharedVersion.forKind(source.kind),
        savedMods: kept,
        isRelease: asked.contains(LlmCluster.mods)
            ? attempt.answer.isMod
            : saved.isRelease,
        clusters: {
          ...saved.clusters,
          for (final c in asked) c: _recordFor(c, attempt.response),
        },
        stats: attempt.response.stats,
      ),
    );
  }

  /// Saves the answer to a call that asked for every cluster, in place of
  /// whatever was saved.
  Future<void> _saveFull(
    SourcePost source,
    _ReadPosts read,
    List<DownloadCandidate> ruleCandidates,
    String fingerprint,
    _Attempt attempt,
  ) async {
    final checked = _checkAgainstPost(source.label, attempt.answer, read,
        _postUrls(source, read.combined, ruleCandidates),
        _postImages(source),
        _postRepoUrls(source, read.combined, ruleCandidates),
        truncated: attempt.response.wasTruncated,
        postTitle: source.title);
    final mods = await _resolveMods(checked, ruleCandidates);
    await _store.putKey(
      source.storeKey,
      LlmStoreEntry(
        postFingerprint: fingerprint,
        sharedVersion: LlmSharedVersion.forKind(source.kind),
        savedMods: mods,
        isRelease: attempt.answer.isMod,
        clusters: {
          for (final c in LlmCluster.values) c: _recordFor(c, attempt.response),
        },
        stats: attempt.response.stats,
      ),
    );
  }

  LlmClusterRecord _recordFor(LlmCluster cluster, LlmResponse response) =>
      LlmClusterRecord(
        version: cluster.version,
        answeredAt: DateTime.now().toUtc(),
        model: response.model,
        endpoint: response.endpoint,
        usesSummaries:
            cluster == LlmCluster.description ? generateSummaries : null,
      );

  // ---------------------------------------------------------------------------
  // Prompt building
  // ---------------------------------------------------------------------------

  /// Returns the model prompt and a copy without picture descriptions for
  /// the fingerprint. Both are identical when no pictures have descriptions.
  ({String sent, String fingerprinted}) _buildUserPrompt(
    SourcePost source,
    _ReadPosts read,
    List<DownloadCandidate> ruleCandidates,
  ) =>
      _userPrompts(source, read, ruleCandidates,
          maxInputChars: maxInputChars, pictureCaptions: pictureCaptions, log: _log);

  /// The fingerprint the store keeps for [source], worked out the same way a
  /// read does, with no model call. `mod-files.json` uses it to tell whether
  /// a mod's post changed, whether the LLM is on or off. [ruleCandidates] are
  /// the download resolver's saved candidates for the post.
  static String fingerprintFor(SourcePost source, List<DownloadCandidate> ruleCandidates, {int? maxInputChars}) =>
      _fingerprintOf(
          source,
          _userPrompts(source, _ReadPosts.of(source), ruleCandidates, maxInputChars: maxInputChars)
              .fingerprinted);

  static ({String sent, String fingerprinted}) _userPrompts(
    SourcePost source,
    _ReadPosts read,
    List<DownloadCandidate> ruleCandidates, {
    int? maxInputChars,
    PictureCaptionStore? pictureCaptions,
    Logger? log,
  }) {
    final reduced = read.combined;

    // Flag reduced links the scraper already marked downloadable.
    final downloadable = <String, bool>{
      for (final l in source.allLinks)
        PostReducer.normalizeForMatching(l.url): l.isDownloadable,
    };
    final links = reduced.links
        .map((l) => (
              url: l.url,
              text: l.text,
              isDownloadable:
                  downloadable[PostReducer.normalizeForMatching(l.url)] ??
                      false,
            ))
        .toList();

    // Rule links handed to the model as their ORIGINAL post URLs.
    final ruleLinks = ruleCandidates.map((c) => c.sourceUrl).toList();

    // Trim only the body text when a cap is set, so a very long post can't
    // overflow the model's context window. The title and links are still sent
    // in full below, and grounding checks against the whole post.
    //
    // The author's later posts keep their words; the first post gives up
    // whatever room is left over. Those later posts are short and are usually
    // where the downloads are, while the first post is the long write-up — so
    // trimming in the order they were posted would let a huge first post push
    // the Downloads post out of the prompt entirely, which is the very thing
    // reading them was for.
    var bodyText = read.firstText;
    final followUpTexts = read.followUpTexts;
    final cap = maxInputChars;
    if (cap != null) {
      final followUpLength =
          followUpTexts.fold<int>(0, (n, text) => n + text.length);
      final roomForFirst = cap - followUpLength;
      if (bodyText.length > roomForFirst) {
        log?.warning(
            'The opening posts of ${source.label} run to '
            '${bodyText.length + followUpLength} chars; trimming the first '
            'post to ${roomForFirst < 0 ? 0 : roomForFirst} before sending to '
            'the LLM, and sending the author\'s other '
            '${followUpTexts.length} post(s) whole');
        bodyText = roomForFirst <= 0 ? '' : bodyText.substring(0, roomForFirst);
      }
    }

    // The post's images, so the model can tie one to a mod. Donation buttons,
    // badges, avatars and spinners are dropped before the model ever sees them
    // — asking it nicely not to pick a Patreon banner is weaker than never
    // offering one. The filter is the site's own (see gallery_filter.dart), so
    // the two can never disagree about what a donation button looks like.
    final images = [
      for (final img in source.allImages)
        if (!isBadgeOrDonationImage(img.originalUrl))
          (
            url: img.originalUrl,
            alt: img.alt,
            seen: pictureCaptions?.captionFor(img.originalUrl)?.promptText,
          ),
    ];

    String build(List<({String url, String? alt, String? seen})> images) =>
        ExtractionPrompt.buildUserPrompt(
          reducedText: bodyText,
          links: links,
          ruleLinks: ruleLinks,
          images: images,
          gameVersion: source.gameVersion,
          // The thread title helps the model name each mod, so it is always
          // sent.
          modTitle: source.title,
          followUpTexts: followUpTexts,
          // Identify Discord threads in the prompt. Keep forum prompts
          // unchanged so saved answers can still be reused.
          isDiscordThread: source.kind == SourceKind.discord,
        );

    final sent = build(images);
    return (
      sent: sent,
      fingerprinted: images.every((img) => img.seen == null)
          ? sent
          : build([for (final img in images) (url: img.url, alt: img.alt, seen: null)]),
    );
  }

  // ---------------------------------------------------------------------------
  // Call + retry
  // ---------------------------------------------------------------------------
  static const maxAttempts = 3;

  /// Temperature used on a retry after the model returned unparseable JSON. At
  /// the request's temperature (0 for extraction) the model is deterministic, so
  /// a plain retry would reproduce the same broken text; a small bump makes it
  /// sample differently and gives the retry a real chance to recover. Only
  /// reached when structured output is off (or the endpoint ignored it) — a
  /// compliant server can't return unparseable JSON.
  static const _parseRetryTemperature = 0.4;

  Future<_Attempt?> _callWithRetry(
      LlmRequest request, String where, Set<LlmCluster> asked) async {
    // Bumped only after a parse failure, so a network/server retry keeps the
    // original (deterministic) settings.
    var req = request;
    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      LlmResponse? response;
      try {
        response = await _client.complete(req);
        final answer = _parseAnswer(response.content, asked);
        return _Attempt(response, answer);
      } on LlmException catch (e) {
        // The call itself failed (network, bad status, timeout, empty answer).
        _log.warning('LLM attempt $attempt failed for $where: $e');
        if (e.hitTokenLimit) {
          _warnTokenLimit(where, request);
          return null;
        }
        // A timeout means the request ran past a limit. Retrying with the
        // same limit would almost always time out again — just burning more
        // minutes — so stop now and fall back to the rule-based result.
        if (e.cause is TimeoutException) {
          _log.warning('LLM timed out for $where; not retrying. If '
              'this is common, raise llm_idle_timeout_seconds (nothing new '
              'arrived) or llm_timeout_seconds (the whole call ran too long).');
          return null;
        }
        if (attempt == maxAttempts) return null;
        // else: retry as-is (a transient network/server problem).
      } catch (e) {
        // The answer was cut off at the token limit, so its JSON is not
        // finished. A retry would be cut off at the same place.
        if (response != null && response.wasTruncated) {
          _log.warning('LLM answer for $where was cut off on attempt '
              '$attempt ($e).');
          _warnTokenLimit(where, request);
          return null;
        }
        // The call returned, but the answer wasn't usable JSON. Retry at a
        // higher temperature so a deterministic model doesn't just repeat the
        // same broken output.
        _log.warning('LLM answer for $where was not valid JSON on '
            'attempt $attempt ($e); retrying at a higher temperature.');
        if (attempt == maxAttempts) return null;
        req = request.copyWith(temperature: _parseRetryTemperature);
      }
    }
    return null;
  }

  void _warnTokenLimit(String where, LlmRequest request) {
    _log.warning('LLM answer for $where did not fit in llm_max_tokens '
        '(${request.maxTokens}); not retrying, since it would run out of room '
        'again. Raise llm_max_tokens to read this post.');
  }

  // ---------------------------------------------------------------------------
  // Parsing the model's answer
  // ---------------------------------------------------------------------------

  /// Reads the model's answer to a call that asked for [asked]. Only the
  /// asked clusters' fields are read; anything else in the answer is ignored.
  _LlmAnswer _parseAnswer(String content, Set<LlmCluster> asked) {
    final cleaned = _extractJsonObject(content);
    // The model sometimes copies a post's `&nbsp;` along with its words.
    final decoded = withoutNonBreakingSpacesInside(jsonDecode(cleaned));
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Answer is not a JSON object');
    }

    // A call that did not ask for `mods` is about a post with one mod, and
    // its answer is that mod's fields.
    if (!asked.contains(LlmCluster.mods)) {
      return _LlmAnswer([_parseMod(decoded, asked)]);
    }

    final mods = <_RawMod>[];
    final rawMods = decoded['mods'];
    if (rawMods is List) {
      for (final m in rawMods) {
        if (m is! Map<String, dynamic>) continue;
        mods.add(_parseMod(m, asked));
      }
    }
    // Absent or non-bool = assume it is a mod. We never drop a thread on a
    // missing judgment; the bundle filter also requires no version tag before
    // dropping anything.
    final rawIsRelease = decoded['isRelease'];
    return _LlmAnswer(mods, isMod: rawIsRelease is bool ? rawIsRelease : true);
  }

  _RawMod _parseMod(Map<String, dynamic> m, Set<LlmCluster> asked) {
    String? asString(Object? v) =>
        v is String && v.trim().isNotEmpty ? v.trim() : null;
    Map<String, dynamic>? asMap(Object? v) =>
        v is Map<String, dynamic> ? v : null;
    List<String> names(Object? raw) => [
          if (raw is List)
            for (final n in raw)
              if (asString(n) case final name?) name,
        ];
    bool wants(LlmCluster cluster) => asked.contains(cluster);

    // A download is the number of a link in the prompt's list, or an address
    // the list does not have. A label given with an address is still read.
    final downloads = <_RawDownload>[];
    final rawDownloads = wants(LlmCluster.mods) ? m['downloads'] : null;
    if (rawDownloads is List) {
      final raw = rawDownloads;
      for (final d in raw) {
        if (d is! Map<String, dynamic>) continue;
        final link = _linkNumber(d['linkNumber']);
        final url = asString(d['url']) ?? '';
        if (link == null && url.isEmpty) continue;
        final label = d['label'];
        final type = d['type'];
        downloads.add(_RawDownload(
          url,
          label is String ? label.trim() : '',
          LlmDownloadType.orDirect(type is String ? type.trim() : null),
          link: link,
        ));
      }
    }

    // Each entry is copied notes or the two ends of longer notes. A map of
    // version to copied notes is still read.
    final release = wants(LlmCluster.release) ? asMap(m['release']) : null;
    final changelog = asMap(release?['changelog']);
    final changelogEntries = <_RawChangelogEntry>[];
    final rawEntries = changelog?['entries'];
    if (rawEntries is List) {
      for (final e in rawEntries) {
        if (e is! Map) continue;
        final version = asString(e['version']);
        if (version == null) continue;
        changelogEntries.add(_RawChangelogEntry(
          version,
          text: asString(e['quote']),
          startsWith: asString(e['startsWith']),
          endsWith: asString(e['endsWith']),
        ));
      }
    } else if (rawEntries is Map) {
      for (final e in rawEntries.entries) {
        final version = e.key;
        final text = asString(e.value);
        if (version is String && version.trim().isNotEmpty && text != null) {
          changelogEntries.add(_RawChangelogEntry(version.trim(), text: text));
        }
      }
    }

    // Each is an address and a few words naming it. A plain address is still
    // read.
    final supportLinks = <LlmSupportLink>[];
    final rawSupport = wants(LlmCluster.supportLinks) ? m['supportLinks'] : null;
    if (rawSupport is List) {
      final raw = rawSupport;
      for (final s in raw) {
        final u = s is Map ? asString(s['url']) : asString(s);
        if (u == null) continue;
        supportLinks.add(LlmSupportLink.fromUrl(u,
            label: s is Map ? asString(s['label']) : null));
      }
    }

    final requirements =
        wants(LlmCluster.requirements) ? asMap(m['requirements']) : null;
    final rawConflicts = wants(LlmCluster.conflicts) ? m['conflicts'] : null;
    final conflicts = [
      if (rawConflicts is List)
        for (final c in rawConflicts)
          if (c is Map)
            if ((asString(c['name']), asString(c['quote']))
                case (final name?, final quote?))
              LlmConflict(
                name: name,
                quote: quote,
                type: _conflictType(asString(c['type'])),
              ),
    ];

    final description =
        wants(LlmCluster.description) ? asMap(m['description']) : null;
    LlmModSummary? summary;
    final rawSummary = generateSummaries ? asMap(description?['summary']) : null;
    if (rawSummary != null) {
      final sentence = asString(rawSummary['sentence']);
      final paragraph = asString(rawSummary['paragraph']);
      if (sentence != null || paragraph != null) {
        summary = LlmModSummary(sentence: sentence, paragraph: paragraph);
      }
    }
    _Anchors? anchors;
    final startsWith = asString(description?['startsWith']);
    final endsWith = asString(description?['endsWith']);
    if (startsWith != null && endsWith != null) {
      anchors = _Anchors(startsWith: startsWith, endsWith: endsWith);
    }

    _RawAiUse? aiUse;
    final rawAiUse = wants(LlmCluster.aiUse) ? asMap(m['aiUse']) : null;
    if (rawAiUse != null) {
      final usesAi = rawAiUse['usesAi'];
      final rawUses = rawAiUse['uses'];
      final rawTools = rawAiUse['tools'];
      aiUse = _RawAiUse(
        asString(rawAiUse['quote']),
        asString(rawAiUse['startsWith']),
        asString(rawAiUse['endsWith']),
        usesAi is bool ? usesAi : null,
        [
          if (rawUses is List)
            for (final u in rawUses)
              if (u is Map)
                _RawAiUseEntry(asString(u['area']), asString(u['how']),
                    asString(u['extent']), u['isOptional'] == true),
        ],
        [
          if (rawTools is List)
            for (final t in rawTools)
              if (asString(t) != null) asString(t)!,
        ],
      );
    }

    final saves = wants(LlmCluster.saveCompat) ? asMap(m['saveCompat']) : null;
    final adding = asMap(saves?['adding']);
    final removing = asMap(saves?['removing']);
    final sourceCode =
        wants(LlmCluster.sourceCode) ? asMap(m['sourceCode']) : null;

    return _RawMod(
      name: wants(LlmCluster.mods) ? asString(m['name']) ?? '' : '',
      role: LlmModRole.orMain(
          wants(LlmCluster.mods) ? asString(m['role']) : null),
      types: wants(LlmCluster.mods) ? names(m['types']) : const [],
      nicknames:
          wants(LlmCluster.nicknames) ? names(m['nicknames']) : const [],
      requires: wants(LlmCluster.mods) ? asString(m['parentMod']) : null,
      downloads: downloads,
      image: wants(LlmCluster.image) ? asString(m['imageUrl']) : null,
      changelogLink: asString(changelog?['url']),
      changelogEntries: changelogEntries,
      version: asString(release?['version']),
      supportLinks: supportLinks,
      license: asString(sourceCode?['license']),
      sourceCode: asString(sourceCode?['url']),
      saveCompatibility: asString(adding?['quote']),
      updateNotes: [
        for (final note in (saves?['updateNotes'] is List
            ? saves!['updateNotes'] as List
            : const []))
          if (note is Map && asString(note['quote']) != null)
            LlmUpdateNote(
              version: asString(note['version']),
              quote: asString(note['quote'])!,
              answer: _saveAnswer(asString(note['answer'])),
            ),
      ],
      removalCompatibility: asString(removing?['quote']),
      canAdd: _saveAnswer(asString(adding?['answer'])),
      canRemove: _saveAnswer(asString(removing?['answer'])),
      summary: summary,
      needs: names(requirements?['required']),
      optionalNeeds: names(requirements?['optional']),
      conflicts: conflicts,
      descriptionAnchors: anchors,
      aiUse: aiUse,
    );
  }

  /// A download's number in the prompt's list of links: a whole number, or a
  /// string holding one the way the list writes it ("3", "[3]"). Null for
  /// anything else.
  static int? _linkNumber(Object? value) {
    if (value is int) return value;
    if (value is num && value == value.roundToDouble()) return value.toInt();
    if (value is String) {
      final m = _linkNumberText.firstMatch(value.trim());
      if (m != null) return int.parse(m.group(1)!);
    }
    return null;
  }

  static final RegExp _linkNumberText = RegExp(r'^\[?(\d+)\]?$');

  /// A version written the one way every stored version is written: without a
  /// leading "v". The model writes "v3.0.2" on one run and "3.0.2" on the next
  /// for the same post, and every flip shows up as a change. Only a "v" (or
  /// "v.") straight before a digit goes; the rest is kept as the post wrote it,
  /// so "0.12.2c" and "1.0-rc1" are untouched.
  static String plainVersion(String version) =>
      version.trim().replaceFirst(_leadingV, '');

  static final RegExp _leadingV = RegExp(r'^[vV]\.?\s*(?=\d)');

  /// Reads the model's yes / no / depends. Anything else is no answer.
  static SaveAnswer? _saveAnswer(String? value) =>
      switch (value?.trim().toLowerCase()) {
        'yes' => SaveAnswer.yes,
        'no' => SaveAnswer.no,
        'depends' => SaveAnswer.depends,
        _ => null,
      };

  /// Unknown types become null.
  static ConflictType? _conflictType(String? value) =>
      switch (value?.trim().toLowerCase()) {
        'technical' => ConflictType.technical,
        'gameplay' => ConflictType.gameplay,
        'withnotes' => ConflictType.withNotes,
        'other' => ConflictType.other,
        _ => null,
      };

  static String _stripCodeFences(String content) {
    var s = content.trim();
    if (s.startsWith('```')) {
      final firstNewline = s.indexOf('\n');
      if (firstNewline != -1) s = s.substring(firstNewline + 1);
      if (s.endsWith('```')) s = s.substring(0, s.length - 3);
    }
    return s.trim();
  }

  /// Pulls the JSON object out of the model's reply. Some models — especially
  /// local reasoning GGUFs — ignore the "JSON only" instruction and wrap the
  /// object in prose, e.g. `Here's a thinking process: ... {..}`. We strip any
  /// markdown fences, then return the first balanced `{...}` object, ignoring
  /// braces that sit inside strings. When there is no object, the original text
  /// is returned so [jsonDecode] reports a clear error.
  static String _extractJsonObject(String content) {
    final s = _stripCodeFences(content);
    if (s.startsWith('{')) return s;
    final start = s.indexOf('{');
    if (start == -1) return s;

    var depth = 0;
    var inString = false;
    var escaped = false;
    for (var i = start; i < s.length; i++) {
      final ch = s[i];
      if (inString) {
        if (escaped) {
          escaped = false;
        } else if (ch == r'\') {
          escaped = true;
        } else if (ch == '"') {
          inString = false;
        }
        continue;
      }
      if (ch == '"') {
        inString = true;
      } else if (ch == '{') {
        depth++;
      } else if (ch == '}') {
        depth--;
        if (depth == 0) return s.substring(start, i + 1);
      }
    }
    // Unbalanced (e.g. the reply was cut off): hand back what we have so the
    // caller's decode fails loudly and the call is retried.
    return s.substring(start);
  }

  // ---------------------------------------------------------------------------
  // Checking answers against the post
  // ---------------------------------------------------------------------------

  /// Grounds every mod against the post: drops download/support/changelog URLs
  /// that do not appear, and copied text that cannot be found. The summary is
  /// passed through (it is written, not copied). Mods with nothing left are
  /// dropped.
  List<_CheckedMod> _checkAgainstPost(
    String where,
    _LlmAnswer answer,
    _ReadPosts read,
    Set<String> postUrls,
    Map<String, String> postImages,
    List<Uri> postRepoUrls, {
    required bool truncated,
    required String postTitle,
    bool dropEmpty = true,
  }) {
    // All the text we showed the model — the thread title, post text (including
    // image alt text), link URLs, and link labels. Extracted info can sit in the title,
    // a badge, or a link. Version numbers in particular often live only in the
    // thread title (e.g. "My Mod v1.2.3").
    final corpus = _fullPostText(read.combined, postTitle);
    final postTexts = [for (final post in read.posts) post.text];
    final authorWords = _authorWords(read.combined, postTitle);

    final checked = <_CheckedMod>[];
    for (final mod in answer.mods) {
      final c = _checkMod(where, mod, read.combined.links, postUrls, postImages,
          postRepoUrls, corpus, postTexts, authorWords,
          truncated: truncated, postTitle: postTitle);
      if (!dropEmpty || !c.isEmpty) checked.add(c);
    }
    return checked;
  }

  _CheckedMod _checkMod(
    String where,
    _RawMod mod,
    List<ReducedLink> links,
    Set<String> postUrls,
    Map<String, String> postImages,
    List<Uri> postRepoUrls,
    String corpus,
    List<String> postTexts,
    String authorWords, {
    required bool truncated,
    required String postTitle,
  }) {
    // Downloads: a link number becomes that link's address, and every address
    // must appear in the post.
    final downloads = <_RawDownload>[];
    for (final named in mod.downloads) {
      final d = _fromLinkList(where, named, links);
      if (d == null) continue;
      if (_urlInPost(d.url, postUrls)) {
        downloads.add(d);
      } else {
        _log.warning(
            'Dropped download URL not found in post ($where): ${d.url}');
      }
    }

    // Support links: every URL must appear in the post, and none may be a
    // forum thread or a form, which are never a place to support anybody.
    final supportLinks = <LlmSupportLink>[];
    for (final s in mod.supportLinks) {
      if (!_urlInPost(s.url, postUrls)) {
        _log.warning(
            'Dropped support URL not found in post ($where): ${s.url}');
      } else if (SupportLinkType.isNeverSupport(s.url)) {
        _log.info('Dropped support URL that is a thread or a form '
            '($where): ${s.url}');
      } else {
        supportLinks.add(s);
      }
    }

    // Changelog link must appear in the post; text must be found word-for-word.
    String? changelogLink;
    if (mod.changelogLink != null) {
      if (_urlInPost(mod.changelogLink!, postUrls)) {
        changelogLink = mod.changelogLink;
      } else {
        _log.warning(
            'Dropped changelog link not found in post ($where): ${mod.changelogLink}');
      }
    }

    // Changelog entries: each is cut out of the post, or copied whole when it
    // is short, and dropped when it cannot be found. On truncation the last
    // entry may be cut off, so drop them all instead.
    final changelogEntries = <String, String>{};
    if (mod.changelogEntries.isNotEmpty) {
      if (truncated) {
        _log.warning(
            'Answer truncated ($where); dropping changelog entries');
      } else {
        for (final e in mod.changelogEntries) {
          final notes = _changelogNotes(where, e, postTexts, corpus, postTitle);
          if (notes != null) changelogEntries[plainVersion(e.version)] = notes;
        }
      }
    }

    String? version;
    if (mod.version != null) {
      if (_textInPost(mod.version!, corpus)) {
        version = plainVersion(mod.version!);
      } else {
        _log.warning(
            'Dropped version not found in post ($where): ${mod.version}');
      }
    }
    String? license;
    if (mod.license != null) {
      if (_textInPost(mod.license!, corpus)) {
        license = mod.license;
      } else if (_hasLicenseLink(postUrls)) {
        // The post links to a license (e.g. a Creative Commons badge or a
        // LICENSE file), so the model naming that license still counts even
        // though the exact name isn't spelled out in the text.
        license = mod.license;
        _log.info(
            'License "${mod.license}" confirmed via a license link ($where)');
      } else {
        _log.warning(
            'Dropped license not found in post ($where): ${mod.license}');
      }
    }

    final sourceCode = mod.sourceCode == null
        ? null
        : _groundSourceCode(where, mod.sourceCode!, postUrls, postRepoUrls);

    // What the post says about saves: adding the mod, updating it, removing
    // it. Each is copied word-for-word, so it must be found in the post.
    String? copiedSaveText(String? text, String what) {
      if (text == null) return null;
      if (_textInPost(text, corpus)) return text;
      _log.warning(
          'Dropped $what text not found in post ($where): $text');
      return null;
    }

    final saveCompatibility =
        copiedSaveText(mod.saveCompatibility, 'save-compatibility');
    final removalCompatibility =
        copiedSaveText(mod.removalCompatibility, 'removal-compatibility');

    // A short answer stands on the words it was read from. With no words in
    // the post behind it, the model decided it, so it goes.
    final canAdd = saveCompatibility == null ? null : mod.canAdd;
    final canRemove = removalCompatibility == null ? null : mod.canRemove;

    // An update note's words must be in the post, and so must the version it
    // names. A version the post never writes goes with its whole note: keeping
    // the words without it would turn a note about one old release into a note
    // about the mod as it is now, which is the mistake the version is there to
    // stop.
    final updateNotes = <LlmUpdateNote>[];
    for (final note in mod.updateNotes) {
      if (copiedSaveText(note.quote, 'update-note') == null) continue;
      final version = note.version;
      if (version != null && !_textInPost(version, corpus)) {
        _log.warning('Dropped update note whose version is not in the post '
            '($where): $version — ${note.quote}');
        continue;
      }
      updateNotes.add(version == null
          ? note
          : LlmUpdateNote(
              version: plainVersion(version),
              quote: note.quote,
              answer: note.answer,
            ));
    }

    // Image: the model must have copied a real post image URL. Keep the exact
    // scraped URL (not the model's copy) and store it in the `ext:` form the
    // thread thumbnail uses. Drop anything not in the post's images.
    String? image;
    if (mod.image != null) {
      final match = postImages[PostReducer.normalizeForMatching(
          HtmlProcessor.decodeEntities(mod.image!))];
      if (match != null) {
        image = 'ext:$match';
      } else {
        _log.warning(
            'Dropped image not found in post images ($where): ${mod.image}');
      }
    }

    final needs = _groundNeeds(where, mod.needs, corpus);
    final optionalNeeds =
        _groundNeeds(where, mod.optionalNeeds, corpus, leaveOut: needs);

    return _CheckedMod(
      name: mod.name,
      role: mod.role,
      types: mod.types,
      nicknames: _groundNicknames(where, mod.nicknames, authorWords),
      requires: mod.requires,
      downloads: downloads,
      image: image,
      changelogLink: changelogLink,
      changelogEntries: changelogEntries,
      version: version,
      supportLinks: supportLinks,
      license: license,
      sourceCode: sourceCode,
      saveCompatibility: saveCompatibility,
      updateNotes: updateNotes,
      removalCompatibility: removalCompatibility,
      canAdd: canAdd,
      canRemove: canRemove,
      // Passed through as-is: the summary is written, not copied, so there is
      // nothing to find in the post.
      summary: mod.summary,
      needs: needs,
      // A mod in both lists is required because the post says it is.
      optionalNeeds: optionalNeeds,
      conflicts: _groundConflicts(where, mod.conflicts, corpus, authorWords),
      descriptionAnchors:
          _groundAnchors(where, mod.descriptionAnchors, postTexts, mod.name),
      aiUse: _groundAiUse(where, mod.aiUse, corpus, authorWords, postTexts),
    );
  }

  /// What the author says about AI use, once the post backs it up.
  ///
  /// Never null: the post has been read with a prompt that asks, so even no
  /// answer is an answer, [LlmAiUse.notStated]. That is how the site tells a
  /// post that says nothing from one that has not been read for this yet,
  /// which carries no `aiUse` at all.
  ///
  /// The statement has to be in the post, or the whole answer is not stated:
  /// the sorted uses were read off it, so they cannot stand without it. A
  /// "no AI" answer that still lists uses contradicts itself, so it is not
  /// stated either. Values outside the allowed lists are dropped, and a use
  /// with no known area goes with them.
  LlmAiUse _groundAiUse(
    String where,
    _RawAiUse? raw,
    String corpus,
    String authorWords,
    List<String> postTexts,
  ) {
    if (raw == null || raw.usesAi == null) return LlmAiUse.notStated();
    final quote = _aiUseQuote(where, raw, corpus, authorWords, postTexts);
    if (quote == null) return LlmAiUse.notStated();
    final usesAi = raw.usesAi!;
    if (!usesAi && raw.uses.isNotEmpty) {
      _log.warning('Dropped an AI-use answer that says no AI was used and '
          'still lists uses ($where): $quote');
      return LlmAiUse.notStated();
    }

    final uses = <LlmAiUseEntry>[];
    for (final u in raw.uses) {
      final area = _enumByName(AiUseArea.values, u.area);
      if (area == null) {
        _log.warning(
            'Dropped an AI use with an unknown area ($where): ${u.area}');
        continue;
      }
      final entry = LlmAiUseEntry(
        area: area,
        how: _enumByName(AiUseHow.values, u.how),
        extent: _enumByName(AiUseExtent.values, u.extent),
        isOptional: u.optional ? true : null,
      );
      if (!uses.contains(entry)) uses.add(entry);
    }
    // The author said AI was used but not for what.
    if (usesAi && uses.isEmpty) uses.add(LlmAiUseEntry(area: AiUseArea.other));

    // A tool list beside "no AI was used" would only confuse, so tools are
    // kept only for an answer that says AI was used.
    final tools = usesAi
        ? _groundAiTools(where, raw.tools, authorWords)
        : const <String>[];
    return LlmAiUse(
      quote: quote,
      usesAi: usesAi,
      uses: uses.isEmpty ? null : uses,
      tools: tools.isEmpty ? null : tools,
    );
  }

  /// The author's statement about AI use, found in the post, or null.
  ///
  /// The two ends are tried first, and what they point at is cut out of one
  /// post (`cutQuote`). A statement that straddles two posts is not found, the
  /// same rule description anchors follow. Failing that, a short quote copied
  /// whole is kept when its words are in the post.
  String? _aiUseQuote(
    String where,
    _RawAiUse raw,
    String corpus,
    String authorWords,
    List<String> postTexts,
  ) {
    final startsWith = raw.startsWith;
    final endsWith = raw.endsWith;
    if (startsWith != null && endsWith != null) {
      for (final text in postTexts) {
        final cut = cutQuote(text, startsWith, endsWith);
        if (cut != null) return cut;
      }
      _log.warning('AI-use anchors not found in any one post, or too far '
          'apart ($where): "$startsWith" … "$endsWith"');
    }

    final quote = raw.quote;
    if (quote == null) {
      _log.warning('Dropped an AI-use answer with no statement ($where)');
      return null;
    }
    // Compared word by word, because these statements are often a list and
    // the model joins the items without the "- " marks between them. The
    // author's words with our link notes taken out count too: a statement
    // often names the tool's maker as a link ("generated using <a>Severian
    // Void's</a> Stable Diffusion model"), and the model is told never to copy
    // a note, so the sentence it copies has none.
    if (!_wordsInPost(quote, corpus) && !_wordsInPost(quote, authorWords)) {
      _log.warning('Dropped AI-use text not found in post ($where): $quote');
      return null;
    }
    return quote;
  }

  /// The AI tools the author really names. Each has to stand as a whole word
  /// in [authorWords], the same check nicknames get, because a model asked
  /// which tool made a picture will offer "Stable Diffusion" whether the post
  /// says so or not. Repeats go, and only the first [_maxNicknames] are kept.
  List<String> _groundAiTools(
    String where,
    List<String> names,
    String authorWords,
  ) {
    final kept = <String>[];
    final seen = <String>{};
    final words = _norm(authorWords);
    for (final raw in names) {
      final name = raw.trim();
      if (name.length < 2 || name.length > _maxNicknameLength) continue;
      final key = _lettersAndDigits(name);
      if (key.isEmpty || !seen.add(key)) continue;
      if (_wholeWordIn(_norm(name), words)) {
        kept.add(name);
        if (kept.length == _maxNicknames) break;
      } else {
        _log.warning(
            'Dropped an AI tool the post does not name ($where): $name');
      }
    }
    return kept;
  }

  /// The value in [values] named [name], ignoring case, or null.
  static T? _enumByName<T extends Enum>(List<T> values, String? name) {
    final wanted = name?.trim().toLowerCase();
    if (wanted == null) return null;
    for (final v in values) {
      if (v.name.toLowerCase() == wanted) return v;
    }
    return null;
  }

  /// The description anchors the post really backs up, or null.
  ///
  /// Both ends have to be found in one post, the start at or before the end. A
  /// model asked where a mod's description sits will point somewhere whether the
  /// words are there or not, and what it points at is published as the author's
  /// own writing — so anything that cannot be found is thrown away rather than
  /// guessed at. Anchors that straddle two posts are dropped for the same
  /// reason: text cut from two places was never one description.
  _Anchors? _groundAnchors(
    String where,
    _Anchors? anchors,
    List<String> postTexts,
    String name,
  ) {
    if (anchors == null || anchors.isEmpty) return null;

    for (final text in postTexts) {
      if (anchorsFoundIn(text, anchors.startsWith, anchors.endsWith)) {
        return anchors;
      }
    }

    _log.warning('Dropped where "$name" is described ($where): the '
        'words are not in any one of the author\'s posts.');
    return null;
  }

  /// The needed mods the post really names.
  ///
  /// A name the post never mentions is dropped: nearly every Starsector mod
  /// needs LazyLib, so a model asked what a mod needs will happily say LazyLib
  /// whether the post did or not, and a wrong requirement sends a reader off to
  /// install something they do not need. Optional mods use the same check.
  /// Required mods are passed as [leaveOut]. A mod's own name is dropped when
  /// the answer is read ([checkedAcrossClusters]), since the name is in
  /// another cluster.
  List<String> _groundNeeds(
    String where,
    List<String> names,
    String corpus, {
    List<String> leaveOut = const [],
  }) {
    final kept = <String>[];
    final seen = {for (final name in leaveOut) name.trim().toLowerCase()};
    for (final raw in names) {
      final name = raw.trim();
      if (name.length < 2) continue;
      if (!seen.add(name.toLowerCase())) continue;
      if (_textInPost(name, corpus)) {
        kept.add(name);
      } else {
        _log.warning('Dropped a needed mod not named in the post '
            '($where): $name');
      }
    }
    return kept;
  }

  /// Keeps conflicts backed by a quote from the post.
  ///
  /// The quote must name the other mod. A false conflict could stop readers
  /// from using a mod.
  ///
  /// The checks that need another cluster — a conflict that is also a
  /// requirement, one the mod's own changelog says was fixed, and the mod's
  /// own name — run when the answer is read ([checkedAcrossClusters]).
  List<LlmConflict> _groundConflicts(
    String where,
    List<LlmConflict> conflicts,
    String corpus,
    String authorWords,
  ) {
    final kept = <LlmConflict>[];
    final seen = <String>{};
    for (final conflict in conflicts) {
      final name = conflict.name.trim();
      final quote = conflict.quote.trim();
      final key = _lettersAndDigits(name);
      if (key.length < 2) continue;
      if (!seen.add(key)) continue;
      // [authorWords] has our `[link: …]` notes taken out. A quote that runs
      // past a linked name needs it: PatchLib (topic 36191) links "Mikohime
      // 28" in the middle of its warning.
      if (!_wordsInPost(quote, corpus) && !_wordsInPost(quote, authorWords)) {
        _log.warning('Dropped a conflict: quote not found in the post '
            '($where): $name — $quote');
      } else if (!_wordsInPost(name, quote)) {
        _log.warning('Dropped a conflict: quote does not name the mod '
            '($where): $name — $quote');
      } else if (_fixedMark.hasMatch(quote)) {
        _log.info('Dropped a conflict: the quote says the problem was fixed '
            '($where): $name — $quote');
      } else if (_isVersionNumber(name)) {
        _log.info('Dropped a conflict: the name is only a version number '
            '($where): $name — $quote');
      } else if (_aboutOldVersion(name, quote)) {
        _log.info('Dropped a conflict: it only affects an older version of the '
            'other mod ($where): $name — $quote');
      } else {
        kept.add(LlmConflict(
            name: name, quote: quote, type: conflict.type));
      }
    }
    return kept;
  }

  /// A quote ending in "(Fixed)" says the conflict was fixed. Bushi's
  /// "Hiigarans won't play nice with Fleaden mod (Fixed)" was still listed by
  /// the model despite the prompt's example. A quote the mod's own changelog
  /// says was fixed is dropped when the answer is read
  /// ([changelogSaysFixed]).
  static final _fixedMark = RegExp(r'\(\s*fixed\s*\)\W*$', caseSensitive: false);
  /// True if [name] is just a version number, such as "0.96a" or "v1.13+".
  /// PAGSM's Discord thread says "Incompatible with 0.96a and v1.13+ versions
  /// of PAGSM". The model used the two versions as mod names.
  static bool _isVersionNumber(String name) =>
      RegExp(r'^v?\d+(\.\d+)*[a-z]?\+?$', caseSensitive: false)
          .hasMatch(name.trim());

  /// True if the conflict affects only an older version of the other mod.
  ///
  /// Players install the current version. The warning does not apply to
  /// them. Additional Console Commands' Discord thread says "This is strictly
  /// incompatible with LazyWizard's older version of console commands".
  /// The site listed it as a conflict with the current Console Commands.
  /// The words must be right next to the name: "older version of X",
  /// "v1.14.1 and below versions of X", or "X (pre 2.0)". The [name] can also
  /// say this, as in "presidentMattDamon's previous version".
  static bool _aboutOldVersion(String name, String quote) {
    final plainName = _plainWords(name);
    if (_oldVersionName.hasMatch(plainName)) return true;
    final plainQuote = _plainWords(quote);
    final at = plainQuote.indexOf(plainName);
    if (plainName.isEmpty || at < 0) return false;
    final before = plainQuote.substring(0, at).trimRight();
    final after = plainQuote.substring(at + plainName.length).trimLeft();
    return _oldVersionBefore.hasMatch(before) || _oldVersionAfter.hasMatch(after);
  }

  /// Makes the text lowercase. Replaces each group of characters other than
  /// letters and digits with one space.
  static String _plainWords(String text) => text
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
      .trim();

  static final _oldVersionName = RegExp(
      r'\b(old|older|previous|earlier|outdated|legacy) (versions?|builds?|releases?)\b|'
      r'\bpre v?\d');
  static final _oldVersionBefore = RegExp(
      r'\b(old|older|previous|earlier|outdated|legacy) (versions?|builds?|releases?) (of|for)$|'
      r'\b(and|or) (below|earlier|older|lower) (versions?|builds?|releases?) (of|for)$');
  static final _oldVersionAfter = RegExp(
      r'^(pre|before|prior to|older than|below) v?\d|'
      r'^v?\d+( \d+)*[a-z]? (and|or) (below|earlier|older|lower)\b');

  /// The nicknames the author really writes for this mod.
  ///
  /// A model asked for a mod's short name will offer its initials whether the
  /// post writes them or not, and a nickname is something readers search by,
  /// so a made-up one sends them to the wrong mod. So each one has to stand as
  /// a whole word in [authorWords] — the title, the post's own text and the
  /// words of its links, but not the link addresses. A name found only in an
  /// address or a file name ("Ships_v2.zip") is not something the author calls
  /// the mod. A name with no letters in it (a version) and repeats are left
  /// out too, and only the first [_maxNicknames] are kept. The mod's own name
  /// is dropped when the answer is read ([checkedAcrossClusters]).
  List<String> _groundNicknames(
    String where,
    List<String> names,
    String authorWords,
  ) {
    final kept = <String>[];
    final seen = <String>{};
    final words = _norm(authorWords);
    for (final raw in names) {
      final name = raw.trim();
      if (name.length < 2 || name.length > _maxNicknameLength) continue;
      if (!_hasLetter.hasMatch(name)) continue;
      final key = _lettersAndDigits(name);
      if (key.isEmpty || !seen.add(key)) continue;
      if (_wholeWordIn(_norm(name), words)) {
        kept.add(name);
        if (kept.length == _maxNicknames) break;
      } else {
        _log.warning('Dropped a nickname the post does not write '
            '($where): $name');
      }
    }
    return kept;
  }

  static const int _maxNicknames = 5;
  static const int _maxNicknameLength = 40;
  static final RegExp _hasLetter = RegExp(r'\p{L}', unicode: true);
  static final RegExp _notLetterOrDigit = RegExp(r'[^\p{L}\p{N}]', unicode: true);

  static String _lettersAndDigits(String s) =>
      s.toLowerCase().replaceAll(_notLetterOrDigit, '');

  /// True when [needle] sits in [haystack] with no letter or digit straight
  /// before or after it, so "ED" is not found inside "added".
  static bool _wholeWordIn(String needle, String haystack) {
    if (needle.isEmpty) return false;
    final pattern = RegExp(
        '(?<![\\p{L}\\p{N}])${RegExp.escape(needle)}(?![\\p{L}\\p{N}])',
        unicode: true);
    return pattern.hasMatch(haystack);
  }

  /// The source-code link to keep, or null when the post does not back it up.
  ///
  /// A post rarely links the repository's own page: it links a file inside it —
  /// a raw file, a release, a page of the code. That file's own URL says which
  /// repository it belongs to, so a repository link the model returns counts as
  /// stated when the post links something inside it. What gets kept is then the
  /// post's own spelling of that repository, cut out of the longer link, rather
  /// than the model's copy — the same rule the mod image follows.
  String? _groundSourceCode(
    String where,
    String candidate,
    Set<String> postUrls,
    List<Uri> postRepoUrls,
  ) {
    // A file to download is never the answer, even when the post has it.
    if (_isDownloadLink(candidate)) {
      _log.warning('Dropped source-code link that is a download rather than a '
          'repository ($where): $candidate');
      return null;
    }
    // Spelled out in the post: kept as written, except for a clone link's
    // ".git" tail, which is the same repository written for git rather than
    // for a reader.
    if (_urlInPost(candidate, postUrls)) return _withoutGitTail(candidate.trim());

    final wanted = Uri.tryParse(candidate.trim());
    final wantedPath = _pathParts(wanted);
    // Two parts is owner and repository. One is a person's page, which says
    // nothing about where this mod's code is.
    if (wanted != null && _isCodeHost(wanted.host) && wantedPath.length >= 2) {
      for (final url in postRepoUrls) {
        if (url.host.toLowerCase() != wanted.host.toLowerCase()) continue;
        final path = _pathParts(url);
        if (path.length < wantedPath.length) continue;
        var same = true;
        for (var i = 0; i < wantedPath.length; i++) {
          if (_samePathPart(path[i], wantedPath[i])) continue;
          same = false;
          break;
        }
        if (!same) continue;
        final kept = path.take(wantedPath.length).toList();
        // A clone link ends in ".git". That is the same repository, but it is
        // not what anyone wants to be sent to, so the tail comes off.
        kept[kept.length - 1] = _withoutGitTail(kept.last);
        final root = Uri(
          scheme: url.scheme,
          host: url.host,
          pathSegments: kept,
        ).toString();
        _log.info('Source code "$root" confirmed by a link inside that '
            'repository ($where)');
        return root;
      }
    }

    _log.warning(
        'Dropped source-code link not found in post ($where): '
        '$candidate');
    return null;
  }

  /// Whether two parts of a link's path name the same thing. Case is ignored,
  /// and so is the ".git" a clone link ends in: a post that says
  /// `.../Guardian-Prototype.git` is naming the same repository as
  /// `.../Guardian-Prototype`.
  static bool _samePathPart(String a, String b) =>
      _withoutGitTail(a).toLowerCase() == _withoutGitTail(b).toLowerCase();

  /// The same text without a clone link's ".git" tail. Works on one part of a
  /// path or on a whole link, since either way the tail is at the end.
  static String _withoutGitTail(String text) =>
      text.toLowerCase().endsWith('.git')
          ? text.substring(0, text.length - 4)
          : text;

  static List<String> _pathParts(Uri? url) =>
      url == null ? const [] : url.pathSegments.where((s) => s.isNotEmpty).toList();

  /// The code-hosting sites we can read a repository out of a link's path on.
  /// Anywhere else, only a link the post spells out in full is kept.
  static const List<String> _codeHosts = [
    'github.com',
    'gitlab.com',
    'bitbucket.org',
    'codeberg.org',
  ];

  static bool _isCodeHost(String host) {
    final h = host.toLowerCase();
    return _codeHosts.any((c) => h == c || h.endsWith('.$c'));
  }

  /// The links to code-hosting sites the post really has, kept as written, so
  /// [_groundSourceCode] can tell which repository each one belongs to.
  List<Uri> _postRepoUrls(
    SourcePost source,
    ReducedPost reduced,
    List<DownloadCandidate> ruleCandidates,
  ) {
    final urls = <String, Uri>{};
    void add(String raw) {
      final u = HtmlProcessor.decodeEntities(raw.trim());
      if (u.isEmpty) return;
      final parsed = Uri.tryParse(u);
      if (parsed == null || !_isCodeHost(parsed.host)) return;
      urls.putIfAbsent(PostReducer.normalizeForMatching(u), () => parsed);
    }

    // The links as written come first, so the post's own spelling is what gets
    // kept. The reducer's URL set is lowercased for matching, so it goes last:
    // it is the only place a URL written as bare text turns up, and a
    // lowercased repository link still works, but it is not what the post says.
    for (final l in source.allLinks) {
      add(l.url);
    }
    for (final l in reduced.links) {
      add(l.url);
    }
    for (final c in ruleCandidates) {
      add(c.sourceUrl);
    }
    for (final u in reduced.urlSet) {
      add(u);
    }
    return urls.values.toList();
  }

  bool _urlInPost(String url, Set<String> postUrls) {
    if (postUrls.contains(PostReducer.normalizeForMatching(url))) return true;
    // Fall back to the direct-download form. This matches a clean link the
    // model returned against a messy one in the post that points at the same
    // file — e.g. a Google Drive link with a junk "//link" glued on the end, or
    // one written as a share URL where the model gave the download URL.
    return postUrls.contains(PostReducer.normalizeForMatching(
        UrlNormalizer.normalizeDownloadUrl(url)));
  }

  /// Every URL that really belongs to this post. We collect them from three
  /// places: the URLs the reducer pulled from the post, the links the page
  /// reader already found ([QbModDetail.links]), and the rule links we showed
  /// the model. The reducer scans the post a second time and can miss links the
  /// page reader caught — a link wrapped around an image, a link written without
  /// quotes, or links in an unusual order. For each one we store both the link
  /// as written and its direct-download form, so the model's answer matches even
  /// when its link and the post's link differ only in download-host cruft. We
  /// check the model's answer against this fuller list, so we only drop URLs the
  /// model made up.
  Set<String> _postUrls(
    SourcePost source,
    ReducedPost reduced,
    List<DownloadCandidate> ruleCandidates,
  ) {
    final urls = <String>{};
    void add(String raw) {
      final u = raw.trim();
      if (u.isEmpty) return;
      final decoded = HtmlProcessor.decodeEntities(u);
      urls.add(PostReducer.normalizeForMatching(decoded));
      urls.add(PostReducer.normalizeForMatching(
          UrlNormalizer.normalizeDownloadUrl(decoded)));
    }

    for (final u in reduced.urlSet) {
      add(u);
    }
    for (final l in source.allLinks) {
      add(l.url);
    }
    for (final c in ruleCandidates) {
      add(c.sourceUrl);
    }
    return urls;
  }

  /// The post's real images, keyed by their normalized URL and valued by the
  /// exact scraped URL. Used to ground the image the model picked for a mod and
  /// to store the scraped URL rather than the model's copy. Badges and spinners
  /// are left out — they are never offered to the model as a mod image.
  Map<String, String> _postImages(SourcePost source) {
    final images = <String, String>{};
    for (final img in source.allImages) {
      final url = img.originalUrl.trim();
      if (url.isEmpty || isBadgeOrDonationImage(url)) continue;
      images[PostReducer.normalizeForMatching(
          HtmlProcessor.decodeEntities(url))] = url;
    }
    return images;
  }

  /// Everything we showed the model, used to check its answers: the cleaned-up
  /// post text (which includes image alt text) plus every link URL and label.
  String _fullPostText(ReducedPost reduced, String postTitle) {
    final b = StringBuffer(postTitle);
    b.write('\n');
    b.write(reduced.text);
    for (final l in reduced.links) {
      b.write('\n');
      b.write(l.url);
      if (l.text.isNotEmpty) {
        b.write(' ');
        b.write(l.text);
      }
    }
    return b.toString();
  }

  /// The author's own words: the thread title, the post text with our
  /// `[link: <url>]` notes taken back out, and each link's own text. Unlike
  /// [_fullPostText] it leaves out every link address, so nothing found here
  /// came from a URL or a file name.
  String _authorWords(ReducedPost reduced, String postTitle) {
    final b = StringBuffer(postTitle);
    b.write('\n');
    b.write(reduced.text.replaceAll(_linkMarker, ' '));
    for (final l in reduced.links) {
      if (l.text.isEmpty) continue;
      b.write('\n');
      b.write(l.text);
    }
    return b.toString();
  }

  static final RegExp _linkMarker = RegExp(r'\[link: [^\]]*\]');

  static final RegExp _licenseUrlHint =
      RegExp(r'licen[sc]e|creativecommons', caseSensitive: false);

  /// True when the post links to a license — a LICENSE file, a Creative Commons
  /// page, a shields.io license badge, and the like.
  bool _hasLicenseLink(Set<String> postUrls) =>
      postUrls.any(_licenseUrlHint.hasMatch);

  /// A link to a file you download rather than a page you read: a GitHub
  /// release asset, a source zip, or any archive. Used to keep such a link out
  /// of the source-code field, which wants the repository's own page.
  static final RegExp _downloadUrlHint = RegExp(
      r'/releases/download/|/archive/|\.(zip|7z|rar|jar|tgz|gz)(\?|#|$)',
      caseSensitive: false);

  static bool _isDownloadLink(String url) => _downloadUrlHint.hasMatch(url);

  static final RegExp _whitespace = RegExp(r'\s+');

  /// [named] with its address and label filled in from the prompt's list of
  /// links, or null when it names a number the list does not have.
  ///
  /// A number is that list item's address and its text. An address the model
  /// copied keeps the label it came with (the shape before links were
  /// numbered), else takes the text of the listed link it matches, else none.
  _RawDownload? _fromLinkList(
      String where, _RawDownload named, List<ReducedLink> links) {
    final number = named.link;
    if (number != null) {
      if (number >= 1 && number <= links.length) {
        final link = links[number - 1];
        return _RawDownload(
            link.url, withoutNonBreakingSpaces(link.text).trim(), named.type);
      }
      if (named.url.isEmpty) {
        _log.warning('Dropped download with link number $number, which the '
            'list of ${links.length} link(s) does not have ($where)');
        return null;
      }
    }
    if (named.label.isNotEmpty) return named;
    final key = PostReducer.normalizeForMatching(named.url);
    for (final link in links) {
      if (PostReducer.normalizeForMatching(link.url) == key) {
        return _RawDownload(
            named.url, withoutNonBreakingSpaces(link.text).trim(), named.type);
      }
    }
    return named;
  }

  /// One version's notes: cut out of the post between the first and last
  /// words the model gave, or its short copy when that is found in the post.
  /// Null, logged and counted when neither works.
  String? _changelogNotes(String where, _RawChangelogEntry entry,
      List<String> postTexts, String corpus, String title) {
    // One long end and no other is the model copying the notes whole into it,
    // which it does for notes a little over the length it was told to copy.
    // A short one may be a pointer that lost its other half, and keeping it
    // as the notes would store part of an entry as the whole.
    final lone = entry.endsWith == null
        ? entry.startsWith
        : (entry.startsWith == null ? entry.endsWith : null);
    final text = entry.text ??
        (lone != null && _wordCount(lone) > _longestPointer ? lone : null);
    if (text != null) {
      if (_textInPost(text, corpus)) {
        _changelogCopied++;
        return text;
      }
      _changelogDropped++;
      _log.warning('Dropped changelog entry "${entry.version}" ($where): its '
          'copied notes are not in the post');
      return null;
    }

    final startsWith = entry.startsWith;
    final endsWith = entry.endsWith;
    if (startsWith == null || endsWith == null) {
      _changelogDropped++;
      _log.warning('Dropped changelog entry "${entry.version}" ($where): no '
          'notes and no first and last words');
      return null;
    }

    final cut = cutChangelogEntry(
        postTexts, entry.version, startsWith, endsWith,
        title: title);
    final notes = cut.notes;
    if (notes != null) {
      _changelogCut++;
      return notes;
    }
    _changelogDropped++;
    final why = switch (cut.failure!) {
      ChangelogCutFailure.pointerTooShort =>
        'its first or last words are too short',
      ChangelogCutFailure.versionNotFound => 'the version is not in the post',
      ChangelogCutFailure.firstWordsNotFound =>
        'its first words do not follow the version',
      ChangelogCutFailure.lastWordsNotFound =>
        'its last words do not follow its first words',
    };
    _log.warning(
        'Dropped changelog entry "${entry.version}" ($where): $why');
    return null;
  }

  /// More words than the model is asked to give for one end of a changelog
  /// entry (five or six), with room for a model that gives a few more.
  static const int _longestPointer = 10;

  static int _wordCount(String text) =>
      text.split(_whitespace).where((w) => w.isNotEmpty).length;

  bool _textInPost(String needle, String postText) {
    final n = _norm(needle);
    if (n.isEmpty) return false;
    return _norm(postText).contains(n);
  }

  /// True when [needle]'s words appear in [postText] in the same order, as
  /// whole words, with punctuation, list marks and line breaks ignored.
  static bool _wordsInPost(String needle, String postText) {
    final words = _wordsOnly(needle);
    return words.isNotEmpty && ' ${_wordsOnly(postText)} '.contains(' $words ');
  }

  static String _wordsOnly(String s) => plainSpaces(s)
      .toLowerCase()
      .replaceAll(_notLetterOrDigit, ' ')
      .replaceAll(_whitespace, ' ')
      .trim();

  static String _norm(String s) => plainSpaces(s)
      .toLowerCase()
      .replaceAll(_whitespace, ' ')
      .trim();

  // ---------------------------------------------------------------------------
  // Resolve each mod's downloads and build its extras
  // ---------------------------------------------------------------------------

  /// Turns grounded mods into stored [LlmMod]s: runs each kept download link
  /// through the resolver (reusing the rule candidate when it already resolved
  /// the same link), and builds each mod's extras.
  Future<List<LlmMod>> _resolveMods(
    List<_CheckedMod> mods,
    List<DownloadCandidate> ruleCandidates,
  ) async {
    // Index the rule candidates by their normalized URL, so a link the rules
    // already resolved is reused instead of resolved again.
    final ruleByKey = <String, DownloadCandidate>{
      for (final c in ruleCandidates) _matchKey(c.sourceUrl): c,
    };

    final result = <LlmMod>[];
    // Every archive of each release that holds more than one, keyed by the
    // link as the model gave it, which is how a download records it.
    final releaseFiles = <String, List<String>>{};
    for (final mod in mods) {
      final downloads = <LlmDownload>[];
      final seen = <String>{};
      for (final raw in mod.downloads) {
        final key = _matchKey(raw.url);
        if (!seen.add(key)) continue; // drop a repeat of the same link
        final candidate = ruleByKey[key] ??
            await _resolver.resolveSingleLink(
                LinkRef(url: raw.url, text: raw.label, isExternal: true));
        if (candidate != null && candidate.otherFiles.isNotEmpty) {
          releaseFiles[raw.url.trim()] = [
            candidate.resolvedUrl,
            ...candidate.otherFiles,
          ];
        }
        downloads.add(_resolveDownload(raw, candidate));
      }
      result.add(_buildMod(mod, downloads));
    }
    return withoutFilesGuessedForAnotherMod(result,
        releaseFiles: releaseFiles);
  }

  /// One download as it is stored, from the resolver's [candidate] for its
  /// link: the matching rule candidate, else the link resolved on its own.
  /// With no candidate the raw link is kept as a low-confidence manual step.
  LlmDownload _resolveDownload(_RawDownload raw, DownloadCandidate? candidate) {
    if (candidate == null) {
      // Unknown host or nothing to resolve — keep the raw link, flagged manual.
      return LlmDownload(
        url: raw.url,
        label: raw.label,
        type: raw.type,
        sourceHost: Uri.tryParse(raw.url)?.host ?? '',
        confidence: DownloadConfidence.low.name,
        requiresManualStep: true,
      );
    }

    // Reuse the resolver's host/filename inference via the bundle candidate.
    final resolved = AssumedDownloadCandidate.fromDownloadCandidate(candidate);
    return LlmDownload(
      url: raw.url,
      label: raw.label.isNotEmpty ? raw.label : resolved.linkText,
      type: raw.type,
      resolvedDirectUrl: resolved.resolvedDirectUrl,
      sourceHost: resolved.sourceHost,
      fileName: resolved.fileName,
      confidence: resolved.confidence,
      requiresManualStep: resolved.requiresManualStep,
    );
  }

  static String _matchKey(String url) => PostReducer.normalizeForMatching(
      UrlNormalizer.normalizeDownloadUrl(url.trim()));

  // ---------------------------------------------------------------------------
  // Extras
  // ---------------------------------------------------------------------------

  /// One mod as it is saved, in the answer format: each cluster's fields
  /// together, and a cluster with nothing to say left out.
  LlmMod _buildMod(_CheckedMod g, List<LlmDownload> downloads) {
    // A post can offer both a link to a full changelog page AND copied notes
    // for recent versions — keep whichever the post has. They are not exclusive.
    final entries = g.changelogEntries.isEmpty ? null : g.changelogEntries;
    final changelog = (g.changelogLink != null || entries != null)
        ? LlmChangelog(url: g.changelogLink, entries: entries)
        : null;
    final release = LlmRelease(version: g.version, changelog: changelog);

    final saveCompat = LlmSaveCompat(
      adding: g.saveCompatibility == null
          ? null
          : LlmSaveAnswer(quote: g.saveCompatibility!, answer: g.canAdd),
      removing: g.removalCompatibility == null
          ? null
          : LlmSaveAnswer(quote: g.removalCompatibility!, answer: g.canRemove),
      updateNotes: g.updateNotes.isEmpty ? null : g.updateNotes,
    );
    final requirements = LlmRequirements(
      required: g.needs.isEmpty ? null : g.needs,
      optional: g.optionalNeeds.isEmpty ? null : g.optionalNeeds,
    );
    final sourceCode = LlmSourceCode(url: g.sourceCode, license: g.license);
    final summary =
        (g.summary != null && !g.summary!.isEmpty) ? g.summary : null;
    final description = LlmDescription(
      startsWith: g.descriptionAnchors?.startsWith,
      endsWith: g.descriptionAnchors?.endsWith,
      summary: summary,
    );

    return LlmMod(
      name: g.name,
      role: g.role,
      parentMod: g.requires,
      types: LlmModType.clean(g.types),
      downloads: downloads,
      // Absent when the post uses no other name, which is most posts.
      nicknames: g.nicknames.isEmpty ? null : g.nicknames,
      imageUrl: g.image,
      release: release.isEmpty ? null : release,
      saveCompat: saveCompat.isEmpty ? null : saveCompat,
      requirements: requirements.isEmpty ? null : requirements,
      conflicts: g.conflicts.isEmpty ? null : g.conflicts,
      aiUse: g.aiUse,
      sourceCode: sourceCode.isEmpty ? null : sourceCode,
      supportLinks: g.supportLinks.isEmpty ? null : g.supportLinks,
      description: description.isEmpty ? null : description,
    );
  }

  // ---------------------------------------------------------------------------
  // Shared counters (locked)
  // ---------------------------------------------------------------------------

  Future<bool> _reserveSlot() => _lock.synchronized(() {
        if (_bailed) return false;
        if (maxTopics != null && _processed >= maxTopics!) return false;
        _processed++;
        return true;
      });

  Future<void> _recordSuccess() => _lock.synchronized(() {
        _consecutiveFailures = 0;
      });

  Future<void> _recordFailure() => _lock.synchronized(() {
        _consecutiveFailures++;
        if (!_bailed && _consecutiveFailures >= maxConsecutiveFailures) {
          _bailed = true;
          _log.warning(
              'LLM stopping: $_consecutiveFailures consecutive failures reached '
              'the limit ($maxConsecutiveFailures). No more LLM calls this '
              'run; remaining topics use rule-based downloads only.');
        }
      });

  // ---------------------------------------------------------------------------
  // Test mode
  // ---------------------------------------------------------------------------

  Future<void> _extractTestMode(
    SourcePost source,
    List<DownloadCandidate> ruleCandidates,
  ) async {
    // Selection: explicit topic IDs, else sample the hard posts.
    final targeted = testTopicIds != null
        ? source.kind == SourceKind.forum &&
            testTopicIds!.contains(int.tryParse(source.id))
        : _isHardPost(ruleCandidates);
    if (!targeted) return;

    if (!await _reserveTestSlot()) return;

    final read = _ReadPosts.of(source);
    final userPrompt = _buildUserPrompt(source, read, ruleCandidates).sent;
    final request = _requestFor(userPrompt, LlmCluster.all);

    // Live call, no saved answers, nothing written to disk.
    String? rawAnswer;
    String? error;
    _LlmAnswer? answer;
    LlmResponse? response;
    try {
      response = await _client.complete(request);
      rawAnswer = response.content;
      answer = _parseAnswer(rawAnswer, LlmCluster.all);
    } catch (e) {
      error = e.toString();
      _log.warning('Test-mode call failed for ${source.label}: $e');
    }

    final record = <String, dynamic>{
      if (source.kind == SourceKind.forum)
        'topicId': int.tryParse(source.id) ?? source.id
      else
        'source': source.storeKey,
      'title': source.title,
      'inputSent': userPrompt,
      'rawAnswer': rawAnswer,
      if (error != null) 'error': error,
      if (response != null) 'tokenUsage': response.usageSummary,
    };

    if (answer != null) {
      final postUrls = _postUrls(source, read.combined, ruleCandidates);
      final postImages = _postImages(source);
      final postRepoUrls = _postRepoUrls(source, read.combined, ruleCandidates);
      final checked = _checkAgainstPost(
          source.label, answer, read, postUrls, postImages, postRepoUrls,
          truncated: response?.wasTruncated ?? false, postTitle: source.title);
      final mods = await _resolveMods(checked, ruleCandidates);
      record['isRelease'] = answer.isMod;
      record['parsedGrounded'] = {
        'mods': mods.map((m) => m.toMap()).toList(),
      };
      final rawDownloadCount =
          answer.mods.fold<int>(0, (n, m) => n + m.downloads.length);
      final keptDownloadCount =
          mods.fold<int>(0, (n, m) => n + m.downloads.length);
      record['dropped'] = {
        'downloads': rawDownloadCount - keptDownloadCount,
        'mods': answer.mods.length - mods.length,
      };
      record['rulesVsLlm'] = {
        'ruleLinks': ruleCandidates.map((c) => c.sourceUrl).toList(),
        'llmMods': answer.mods
            .map((m) => {
                  'name': m.name,
                  'role': m.role,
                  if (m.types.isNotEmpty) 'types': m.types,
                  if (m.nicknames.isNotEmpty) 'nicknames': m.nicknames,
                  if (m.requires != null) 'parentMod': m.requires,
                  'downloads': m.downloads
                      .map((d) => {
                            if (d.link != null) 'linkNumber': d.link,
                            if (d.url.isNotEmpty) 'url': d.url,
                            if (d.label.isNotEmpty) 'label': d.label,
                            'type': d.type,
                          })
                      .toList(),
                })
            .toList(),
      };
    }

    await _lock.synchronized(() => _testReport.add(record));
  }

  Future<bool> _reserveTestSlot() => _lock.synchronized(() {
        if (_testCallCount >= testLimit) return false;
        _testCallCount++;
        return true;
      });

  bool _isHardPost(List<DownloadCandidate> candidates) =>
      candidates.isEmpty ||
      candidates.every((c) => c.confidence == DownloadConfidence.low);

  /// Writes the verbose test-mode report. Call after the run in test mode.
  Future<void> writeTestReport() async {
    final path = p.join(_dataPath, 'llm-test-output.json');
    await Directory(_dataPath).create(recursive: true);
    final json = const JsonEncoder.withIndent('  ').convert({
      'generatedAt': DateTime.now().toUtc().toIso8601String(),
      'sharedVersion': LlmSharedVersion.forum,
      'clusterVersions': {
        for (final c in LlmCluster.values) c.id: c.version,
      },
      'callCount': _testCallCount,
      'topics': _testReport,
    });
    await File(path).writeAsString(json);
    _log.info(
        'Wrote LLM test report to $path ($_testCallCount call(s))');
  }
}

/// One grounded mod, ready to resolve and store.
class _CheckedMod {
  final String name;
  final String role;

  /// `mod`, `tool` or both, as the model answered.
  final List<String> types;

  /// Other names the author writes for this mod, once found in their words.
  final List<String> nicknames;
  final String? requires;
  final List<_RawDownload> downloads;

  /// A grounded post image for this mod, already in `ext:<url>` form, or null.
  final String? image;
  final String? changelogLink;
  final Map<String, String> changelogEntries;
  final String? version;
  final List<LlmSupportLink> supportLinks;
  final String? license;

  /// The link to where the mod's code is kept, once checked against the post.
  final String? sourceCode;
  final String? saveCompatibility;
  final List<LlmUpdateNote> updateNotes;
  final String? removalCompatibility;
  final SaveAnswer? canAdd;
  final SaveAnswer? canRemove;
  final LlmModSummary? summary;

  /// The other mods this one needs, once checked against the post.
  final List<String> needs;

  /// Mods the post calls optional or recommends, with names checked against
  /// the post. Excludes mods already in [needs].
  final List<String> optionalNeeds;

  /// Conflicts whose quotes were found in the post.
  final List<LlmConflict> conflicts;

  /// Where the author describes this mod, once found in one of the posts.
  final _Anchors? descriptionAnchors;

  /// What the author says about AI use, once the quote is found in the post.
  /// It does not keep a mod on its own (see [isEmpty]).
  final LlmAiUse? aiUse;

  _CheckedMod({
    required this.name,
    required this.role,
    this.types = const [],
    this.nicknames = const [],
    this.requires,
    required this.downloads,
    this.image,
    this.changelogLink,
    required this.changelogEntries,
    this.version,
    required this.supportLinks,
    this.license,
    this.sourceCode,
    this.saveCompatibility,
    this.updateNotes = const [],
    this.removalCompatibility,
    this.canAdd,
    this.canRemove,
    this.summary,
    this.needs = const [],
    this.optionalNeeds = const [],
    this.conflicts = const [],
    this.descriptionAnchors,
    this.aiUse,
  });

  /// True when nothing downloadable or factual survived grounding. A name alone
  /// does not count: a mod that is only mentioned (its download URL was not in
  /// the post, and it carries no grounded extras) is dropped, so only mods
  /// actually downloadable from this thread are kept.
  bool get isEmpty =>
      downloads.isEmpty &&
      changelogLink == null &&
      changelogEntries.isEmpty &&
      version == null &&
      supportLinks.isEmpty &&
      license == null &&
      sourceCode == null &&
      saveCompatibility == null &&
      updateNotes.isEmpty &&
      removalCompatibility == null &&
      needs.isEmpty &&
      optionalNeeds.isEmpty &&
      conflicts.isEmpty &&
      (summary == null || summary!.isEmpty);
}

/// A fixed number of turns. [take] waits until one of [limit] slots is free;
/// [release] hands the slot straight to whoever has waited longest. This is
/// what holds [PostExtractor] to `llm_max_concurrent_calls` topics talking to
/// the model at once, however many reads its callers have started.
class _CallSlots {
  final int limit;
  int _inUse = 0;
  final List<Completer<void>> _waiting = [];

  _CallSlots(this.limit);

  Future<void> take() {
    if (_inUse < limit) {
      _inUse++;
      return Future.value();
    }
    final turn = Completer<void>();
    _waiting.add(turn);
    return turn.future;
  }

  void release() {
    if (_waiting.isNotEmpty) {
      // The slot passes straight along, so _inUse stays as it is.
      _waiting.removeAt(0).complete();
    } else {
      _inUse--;
    }
  }
}

/// [saved] with the fields of the clusters in [asked] taken from [fresh]. The
/// two are the same mod: a call that does not ask for every cluster is only
/// made for a post with one mod, or none.
LlmMod mergeClusters(LlmMod saved, LlmMod fresh, Set<LlmCluster> asked) {
  T pick<T>(LlmCluster cluster, T savedValue, T freshValue) =>
      asked.contains(cluster) ? freshValue : savedValue;
  final mods = asked.contains(LlmCluster.mods);
  return LlmMod(
    name: mods ? fresh.name : saved.name,
    role: mods ? fresh.role : saved.role,
    parentMod: mods ? fresh.parentMod : saved.parentMod,
    types: mods ? fresh.types : saved.types,
    downloads: mods ? fresh.downloads : saved.downloads,
    nicknames: pick(LlmCluster.nicknames, saved.nicknames, fresh.nicknames),
    imageUrl: pick(LlmCluster.image, saved.imageUrl, fresh.imageUrl),
    release: pick(LlmCluster.release, saved.release, fresh.release),
    saveCompat: pick(LlmCluster.saveCompat, saved.saveCompat, fresh.saveCompat),
    requirements:
        pick(LlmCluster.requirements, saved.requirements, fresh.requirements),
    conflicts: pick(LlmCluster.conflicts, saved.conflicts, fresh.conflicts),
    aiUse: pick(LlmCluster.aiUse, saved.aiUse, fresh.aiUse),
    sourceCode: pick(LlmCluster.sourceCode, saved.sourceCode, fresh.sourceCode),
    supportLinks:
        pick(LlmCluster.supportLinks, saved.supportLinks, fresh.supportLinks),
    description:
        pick(LlmCluster.description, saved.description, fresh.description),
  );
}

/// True when [mod] has nothing worth keeping: no download and no other
/// extracted info. A name, other names, a picture, a place in the post and
/// what the author says about AI do not count — they describe a mod, they do
/// not make an otherwise-empty entry worth keeping. The same rule a full
/// answer's mods pass through before they are saved.
bool hasNothingToPublish(LlmMod mod) =>
    mod.downloads.isEmpty &&
    (mod.release == null || mod.release!.isEmpty) &&
    (mod.supportLinks == null || mod.supportLinks!.isEmpty) &&
    (mod.sourceCode == null || mod.sourceCode!.isEmpty) &&
    (mod.saveCompat == null || mod.saveCompat!.isEmpty) &&
    (mod.requirements == null || mod.requirements!.isEmpty) &&
    (mod.conflicts == null || mod.conflicts!.isEmpty) &&
    (mod.summary == null || mod.summary!.isEmpty);
