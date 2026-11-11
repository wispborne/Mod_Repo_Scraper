import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mod_repo_scraper/bot/common.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/download_resolver.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/llm/clusters.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/llm/extraction_store.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/llm/openai_client.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/llm/post_extractor.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/llm/prompt.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/models/mod_detail.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/models/post_extraction.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/throttled_client.dart';
import 'package:mod_repo_scraper/catalog/discord_posts.dart';
import 'package:mod_repo_scraper/catalog/source_post.dart';

/// Where the model is and what it is called. Read from the environment first
/// (`LLM_BASE_URL`, `LLM_MODEL`, `LLM_API_TOKEN`), then from
/// `config.properties` if there is one, then the llama.cpp default. So these
/// tests read the same model the real runs use, and there is no second place
/// to keep the settings in step.
class LiveLlmSettings {
  final String baseUrl;
  final String model;
  final String? apiToken;
  final bool disableThinking;
  final bool structuredOutput;

  LiveLlmSettings({
    required this.baseUrl,
    required this.model,
    this.apiToken,
    this.disableThinking = true,
    this.structuredOutput = true,
  });

  static LiveLlmSettings read() {
    final env = Platform.environment;
    final config =
        File('config.properties').existsSync() ? Common.readConfig() : null;
    return LiveLlmSettings(
      baseUrl: env['LLM_BASE_URL'] ??
          config?.llmBaseUrl ??
          'http://localhost:8080/v1/chat/completions',
      model: env['LLM_MODEL'] ?? config?.llmModel ?? '',
      apiToken: env['LLM_API_TOKEN'] ?? config?.llmApiToken,
      disableThinking: config?.llmDisableThinking ?? true,
      structuredOutput: config?.llmStructuredOutput ?? true,
    );
  }

  /// The models endpoint next to the configured chat-completions endpoint.
  Uri? get modelsUrl {
    final uri = Uri.tryParse(baseUrl);
    if (uri == null || !uri.hasAuthority) return null;
    final segments = [...uri.pathSegments];
    if (segments.length < 2 ||
        segments[segments.length - 2] != 'chat' ||
        segments.last != 'completions') {
      return null;
    }
    segments
      ..removeLast()
      ..removeLast()
      ..add('models');
    return uri.replace(pathSegments: segments, query: null, fragment: null);
  }
}

bool _checked = false;
String? _reason;

/// Why the live tests cannot run, or null when they can. Asked once and
/// remembered, so a whole file of tests costs one request.
Future<String?> whyLiveLlmIsOff() async {
  if (_checked) return _reason;
  _checked = true;
  _reason = await _check();
  return _reason;
}

Future<String?> _check() async {
  final settings = LiveLlmSettings.read();
  if (settings.model.trim().isEmpty) {
    return 'no model named — set LLM_MODEL, or llm_model in config.properties';
  }
  final modelsUrl = settings.modelsUrl;
  if (modelsUrl == null) {
    return 'llm_base_url is not a URL: "${settings.baseUrl}"';
  }
  try {
    final answer =
        await http.get(modelsUrl).timeout(const Duration(seconds: 5));
    if (answer.statusCode >= 400) {
      return 'the model server at $modelsUrl answered ${answer.statusCode}';
    }
    final body = jsonDecode(answer.body);
    final ids = <String>[
      if (body is Map && body['data'] is List)
        for (final m in body['data'] as List)
          if (m is Map && m['id'] is String) m['id'] as String,
    ];
    if (ids.isNotEmpty && !ids.contains(settings.model)) {
      return 'the server at $modelsUrl does not offer "${settings.model}"';
    }
    return null;
  } catch (e) {
    return 'no model server at $modelsUrl ($e)';
  }
}

/// A saved forum thread from `test/llm_live/posts/`. These are real posts,
/// copied out of a real scrape, because what these tests are for is what the
/// model does with what authors actually write.
QbModDetail loadPost(int topicId) {
  final file = File('test/llm_live/posts/$topicId.json');
  if (!file.existsSync()) {
    throw StateError('No saved post for topic $topicId at ${file.path}');
  }
  return QbModDetailMapper.fromJson(file.readAsStringSync());
}

/// True when each check reads its post twice: once with every cluster, then
/// again asking for only the clusters it tests, and checks the joined answer.
/// Set `LLM_LIVE_ALONE=1`. A cluster is allowed to be read alone only once
/// both ways pass.
bool get readAloneMode => Platform.environment['LLM_LIVE_ALONE'] == '1';

/// How a call asking for some clusters gives its instructions. Set
/// `LLM_LIVE_INSTRUCTIONS=askedOnly` to send only the asked clusters'.
PromptInstructions get liveInstructions =>
    Platform.environment['LLM_LIVE_INSTRUCTIONS'] == 'askedOnly'
        ? PromptInstructions.askedOnly
        : PromptInstructions.everyCluster;

/// Reads one saved thread with the real model and hands back what was stored.
///
/// [tests] names the clusters the check is about. With [readAloneMode] on,
/// they are then read again on their own and joined to the full answer, the
/// way a version increase reads them.
///
/// The download resolver is given a mock HTTP client: these tests are about
/// what the model says, and resolving a download would otherwise reach out to
/// GitHub and friends on every run.
Future<LlmStoreEntry?> readWithTheModel(
  int topicId, {
  bool summaries = true,
  int? maxTokens,
  Set<LlmCluster> tests = const {},
}) =>
    _readWithTheModel(SourcePost.fromForumDetail(loadPost(topicId)),
        summaries: summaries, maxTokens: maxTokens, tests: tests);

/// A saved Discord thread from `test/llm_live/discord/`: the opening run of a
/// real thread, as `discord-posts.json` holds it.
DiscordThreadPost loadDiscordThread(String threadId) {
  final file = File('test/llm_live/discord/$threadId.json');
  if (!file.existsSync()) {
    throw StateError('No saved thread $threadId at ${file.path}');
  }
  return DiscordThreadPostMapper.fromJson(file.readAsStringSync());
}

/// [readWithTheModel] for a saved Discord thread.
Future<LlmStoreEntry?> readDiscordWithTheModel(
  String threadId, {
  bool summaries = true,
  Set<LlmCluster> tests = const {},
}) =>
    _readWithTheModel(loadDiscordThread(threadId).toSourcePost(),
        summaries: summaries, tests: tests);

/// How the last read's changelog entries came back: cut out of the post from
/// the model's first and last words, copied whole, or dropped. The stored
/// answer only holds the notes, so this is the one way to tell a long entry
/// the model pointed at from one it copied anyway.
({int cut, int copied, int dropped})? lastChangelogCounts;

Future<LlmStoreEntry?> _readWithTheModel(
  SourcePost source, {
  bool summaries = true,
  int? maxTokens,
  Set<LlmCluster> tests = const {},
}) async {
  final settings = LiveLlmSettings.read();
  final tempDir = Directory.systemTemp.createTempSync('llm_live');
  final httpClient = ThrottledClient(client: http.Client(), delayMs: 0);
  final store = LlmExtractionStore(tempDir.path, flushEveryN: 1000);
  try {
    PostExtractor extractor({Set<LlmCluster> readAlone = const {}}) => PostExtractor(
      client: OpenAiCompatibleClient(
        client: httpClient,
        baseUrl: settings.baseUrl,
        model: settings.model,
        apiToken: settings.apiToken,
        disableThinking: settings.disableThinking,
        structuredOutput: settings.structuredOutput,
        idleTimeout: const Duration(seconds: 300),
        totalTimeout: const Duration(minutes: 15),
      ),
      store: store,
      resolver: QbDownloadResolver(
        client: MockClient((req) async => http.Response('', 200)),
        dataPath: tempDir.path,
      ),
      dataPath: tempDir.path,
      generateSummaries: summaries,
      maxTokens: maxTokens,
      maxConcurrentCalls: 1,
      readAlone: readAlone,
      instructions: liveInstructions,
    );
    final full = extractor();
    await full.extractFor(source, []);
    lastChangelogCounts = full.changelogCounts;

    final saved = store.getKey(source.storeKey);
    if (readAloneMode && tests.isNotEmpty && saved != null) {
      // Make the tested clusters out of date, as raising their versions
      // would, and read them again on their own.
      await store.putKey(
          source.storeKey,
          saved.copyWith(clusters: {
            for (final e in saved.clusters.entries)
              e.key: tests.contains(e.key)
                  ? LlmClusterRecord(version: 0, answeredAt: e.value.answeredAt)
                  : e.value,
          }));
      final alone = extractor(readAlone: tests);
      await alone.extractFor(source, []);
      lastChangelogCounts = alone.changelogCounts;
    }
    return store.getKey(source.storeKey);
  } finally {
    httpClient.close();
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  }
}

/// Every download URL the model gave, across every mod on the thread.
List<String> allDownloadUrls(LlmStoreEntry? entry) => [
      for (final mod in entry?.mods ?? const <LlmMod>[])
        for (final download in mod.downloads) download.url,
    ];

/// The mod on the thread whose name holds [wanted], or null. Names are
/// compared on letters and digits only, so punctuation, capitals and spacing
/// don't matter — the model writes "Kwin's Sector Industry Compilation" one
/// run and "Kwins Sector Industry Compilation" the next, and that is not a
/// difference worth failing over.
LlmMod? modNamed(LlmStoreEntry? entry, String wanted) {
  for (final mod in entry?.mods ?? const <LlmMod>[]) {
    if (nameHolds(mod.name, wanted)) return mod;
  }
  return null;
}

/// True when [name] and [wanted] are the same name written differently.
bool sameName(String name, String wanted) => flatten(name) == flatten(wanted);

/// True when [name] holds [wanted] somewhere inside it, compared the same way.
bool nameHolds(String name, String wanted) =>
    flatten(name).contains(flatten(wanted));

String flatten(String s) =>
    s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

/// What the model said, written out for a failure message. A test that fails
/// here is usually a prompt to tighten, so the message has to show enough to
/// work from without running the whole thing again by hand.
String describe(LlmStoreEntry? entry) {
  if (entry == null) return '(nothing stored — the call failed)';
  final b = StringBuffer('isRelease=${entry.isRelease}, ${entry.mods.length} mod(s):');
  for (final mod in entry.mods) {
    b.write('\n  - "${mod.name}" (${mod.role}');
    if (mod.parentMod != null) b.write(', parent "${mod.parentMod}"');
    b.write(')');
    for (final d in mod.downloads) {
      b.write('\n      ${d.type}: ${d.url}');
    }
    final needs = mod.requirements?.required;
    if (needs != null && needs.isNotEmpty) b.write('\n      needs: $needs');
    final optionalNeeds = mod.requirements?.optional;
    if (optionalNeeds != null && optionalNeeds.isNotEmpty) {
      b.write('\n      optional: $optionalNeeds');
    }
    for (final conflict in mod.conflicts ?? const <LlmConflict>[]) {
      b.write('\n      conflict: ${conflict.name} (${conflict.type?.name}) '
          '— "${conflict.quote}"');
    }
    final version = mod.release?.version;
    if (version != null) b.write('\n      version: $version');
    final anchors = mod.description;
    if (anchors != null && anchors.hasAnchors) {
      b.write('\n      description: "${anchors.startsWith}" ... '
          '"${anchors.endsWith}"');
    }
    {
      if (mod.summary != null) {
        b.write('\n      summary: "${mod.summary?.sentence}" / '
            '"${mod.summary?.paragraph}"');
      }
      final saves = mod.saveCompat;
      for (final (label, answer, words) in [
        ('adding', saves?.adding?.answer, saves?.adding?.quote),
        for (final note in saves?.updateNotes ?? const <LlmUpdateNote>[])
          ('updating to ${note.version ?? '(no version)'}', note.answer,
              note.quote),
        ('removing', saves?.removing?.answer, saves?.removing?.quote),
      ]) {
        if (answer == null && words == null) continue;
        b.write('\n      $label: ${answer?.name ?? '-'} "${words ?? ''}"');
      }
      for (final link in mod.supportLinks ?? const <LlmSupportLink>[]) {
        b.write('\n      support: ${link.url} "${link.label ?? ''}"');
      }
      final aiUse = mod.aiUse;
      if (aiUse != null) {
        b.write(switch (aiUse.usesAi) {
          true => '\n      AI use: yes "${aiUse.quote}"',
          false => '\n      AI use: no "${aiUse.quote}"',
          null => '\n      AI use: not stated',
        });
        for (final use in aiUse.uses ?? const <LlmAiUseEntry>[]) {
          b.write('\n        ${use.area.name}');
          if (use.how != null) b.write(' ${use.how!.name}');
          if (use.extent != null) b.write(', ${use.extent!.name}');
          if (use.isOptional == true) b.write(', optional');
        }
        if (aiUse.tools != null) b.write('\n        tools: ${aiUse.tools}');
      }
      final changelog = mod.release?.changelog;
      if (changelog?.url != null) b.write('\n      changelog: ${changelog!.url}');
      for (final e in (changelog?.entries ?? const <String, String>{}).entries) {
        final notes = e.value.replaceAll('\n', ' / ');
        b.write('\n      changelog ${e.key}: '
            '"${notes.length > 160 ? '${notes.substring(0, 160)}…' : notes}"');
      }
    }
  }
  final counts = lastChangelogCounts;
  if (counts != null) {
    b.write('\nchangelog entries: ${counts.cut} cut, ${counts.copied} copied, '
        '${counts.dropped} dropped');
  }
  return b.toString();
}
