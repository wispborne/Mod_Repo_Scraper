// Checks whether one cluster reads the same on its own as with every other
// cluster, on the posts the live-model tests use (test/llm_live/posts and
// test/llm_live/discord), against the LLM named in config.properties.
//
// 1. Every post is read in full, twice. How much one cluster's answer differs
//    between those two reads is how much the model changes on its own.
// 2. Starting from the first full read, the cluster is read alone on every
//    post with one mod, three times. Each answer is compared with the first
//    full read, and each call is timed.
//
// Nothing is written to qb_data. Answers and the report go in the folder
// given.
//
// Usage: dart run tool/compare_partial_reads.dart <folder> [cluster] [runs]
//   cluster defaults to conflicts, runs (reads alone) to 3.
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mod_repo_scraper/bot/common.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/download_resolver.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/llm/clusters.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/llm/extraction_store.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/llm/llm_client.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/llm/openai_client.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/llm/post_extractor.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/models/mod_detail.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/models/post_extraction.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/throttled_client.dart';
import 'package:mod_repo_scraper/catalog/discord_posts.dart';
import 'package:mod_repo_scraper/catalog/source_post.dart';
import 'package:path/path.dart' as p;

Future<void> main(List<String> args) async {
  if (args.isEmpty) {
    stderr.writeln('Usage: dart run tool/compare_partial_reads.dart <folder> [cluster] [runs]');
    exitCode = 64;
    return;
  }
  final out = Directory(args[0])..createSync(recursive: true);
  final cluster = LlmCluster.byId(args.length > 1 ? args[1] : 'conflicts');
  if (cluster == null || cluster == LlmCluster.mods) {
    stderr.writeln('Name a cluster other than mods.');
    exitCode = 64;
    return;
  }
  final runs = args.length > 2 ? int.parse(args[2]) : 3;
  final config = Common.readConfig()!;
  final posts = _livePosts();
  stdout.writeln('${posts.length} posts, cluster ${cluster.id}, $runs reads alone.');

  final timing = _TimingClient(OpenAiCompatibleClient(
    client: ThrottledClient(client: http.Client(), delayMs: 0),
    baseUrl: config.llmBaseUrl,
    model: config.llmModel,
    apiToken: config.llmApiToken,
    disableThinking: config.llmDisableThinking,
    structuredOutput: config.llmStructuredOutput,
    idleTimeout: const Duration(seconds: 300),
    totalTimeout: const Duration(minutes: 15),
  ));

  Future<LlmExtractionStore> readAll(String name, List<SourcePost> posts,
      {String? from}) async {
    final dir = Directory(p.join(out.path, name))..createSync(recursive: true);
    if (from != null) {
      File(p.join(out.path, from, 'llm-extraction-cache.json'))
          .copySync(p.join(dir.path, 'llm-extraction-cache.json'));
    }
    final store = LlmExtractionStore(dir.path, flushEveryN: 1000);
    await store.load();
    if (from != null) {
      // Make the cluster out of date on every saved answer, as raising its
      // version would.
      for (final post in posts) {
        final saved = store.getKey(post.storeKey);
        if (saved == null) continue;
        await store.putKey(
            post.storeKey,
            saved.copyWith(clusters: {
              for (final e in saved.clusters.entries)
                e.key: e.key == cluster
                    ? LlmClusterRecord(version: 0, answeredAt: e.value.answeredAt)
                    : e.value,
            }));
      }
    }
    final extractor = PostExtractor(
      client: timing,
      store: store,
      resolver: QbDownloadResolver(
        client: MockClient((_) async => http.Response('', 200)),
        dataPath: dir.path,
      ),
      dataPath: dir.path,
      generateSummaries: config.enableLlmSummaries,
      maxConcurrentCalls: config.llmMaxConcurrentCalls,
      readAlone: {cluster},
    );
    timing.label = name;
    final started = DateTime.now();
    await Future.wait([for (final post in posts) extractor.extractFor(post, const [])]);
    await store.flush();
    stdout.writeln('$name: ${extractor.liveCallCount} calls in '
        '${DateTime.now().difference(started).inSeconds} s');
    return store;
  }

  final full1 = await readAll('full-1', posts);
  final full2 = await readAll('full-2', posts);
  // Only a post with one mod is ever read for one cluster alone; the others
  // would be read in full, so they are left out.
  final oneMod = [
    for (final post in posts)
      if (full1.getKey(post.storeKey)?.savedMods.length == 1) post,
  ];
  final alone = [
    for (var i = 1; i <= runs; i++) await readAll('alone-$i', oneMod, from: 'full-1'),
  ];
  String valueOf(LlmExtractionStore store, SourcePost post) {
    final mods = store.getKey(post.storeKey)?.savedMods ?? const <LlmMod>[];
    return jsonEncode([for (final m in mods) _clusterValue(m, cluster)]);
  }

  final report = StringBuffer()
    ..writeln('# ${cluster.id} read alone, compared with full reads')
    ..writeln()
    ..writeln('${oneMod.length} one-mod posts of ${posts.length}. Values are compared on the '
        'saved answer, before the checks between clusters.')
    ..writeln();

  int differences(LlmExtractionStore a, LlmExtractionStore b, [List<String>? lines, String? name]) {
    var n = 0;
    for (final post in oneMod) {
      final va = valueOf(a, post);
      final vb = valueOf(b, post);
      if (va == vb) continue;
      n++;
      lines?.add('- ${name ?? ''} ${post.label}: full `$va` / this `$vb`');
    }
    return n;
  }

  final noise = <String>[];
  final noiseCount = differences(full1, full2, noise, 'second full read');
  report
    ..writeln('## How much a full read changes on its own')
    ..writeln()
    ..writeln('$noiseCount of ${oneMod.length} posts differ between the two full reads.')
    ..writeln()
    ..writeAll(noise.map((l) => '$l\n'))
    ..writeln();

  final lines = <String>[];
  final counts = [
    for (final (i, store) in alone.indexed) differences(full1, store, lines, 'run ${i + 1}'),
  ];
  final times = timing.secondsFor('alone');
  final average = times.isEmpty ? 0 : times.reduce((a, b) => a + b) / times.length;
  report
    ..writeln('## Read alone')
    ..writeln()
    ..writeln('Posts differing from the first full read, per run: ${counts.join(', ')} '
        '(average ${(counts.reduce((a, b) => a + b) / counts.length).toStringAsFixed(1)}).')
    ..writeln('Calls: ${times.length}, average ${average.toStringAsFixed(1)} s each.')
    ..writeln()
    ..writeAll(lines.map((l) => '$l\n'))
    ..writeln();
  final fullTimes = [...timing.secondsFor('full-1'), ...timing.secondsFor('full-2')];
  report.writeln('Full reads: ${fullTimes.length} calls, average '
      '${(fullTimes.reduce((a, b) => a + b) / fullTimes.length).toStringAsFixed(1)} s each.');

  final file = File(p.join(out.path, 'report-${cluster.id}.md'))..writeAsStringSync(report.toString());
  stdout.writeln('Report: ${file.path}');
  exit(0);
}

/// The live-test posts: the saved forum threads, then the Discord threads.
List<SourcePost> _livePosts() {
  List<File> jsonIn(String folder) => [
        for (final f in Directory(folder).listSync().whereType<File>())
          if (f.path.endsWith('.json')) f,
      ]..sort((a, b) => a.path.compareTo(b.path));
  return [
    for (final f in jsonIn('test/llm_live/posts'))
      SourcePost.fromForumDetail(QbModDetailMapper.fromJson(f.readAsStringSync())),
    for (final f in jsonIn('test/llm_live/discord'))
      DiscordThreadPostMapper.fromJson(f.readAsStringSync()).toSourcePost(),
  ];
}

/// One cluster's fields of [mod], for comparing. Conflicts are compared by
/// name and type, ignoring order and the quote's exact words.
Object? _clusterValue(LlmMod mod, LlmCluster cluster) {
  final map = mod.toMap();
  if (cluster == LlmCluster.conflicts) {
    final list = [
      for (final c in mod.conflicts ?? const <LlmConflict>[])
        '${c.name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '')}:${c.type?.name}',
    ]..sort();
    return list;
  }
  return {for (final f in cluster.modFields) f: map[f]};
}

/// Times each call, under the label of the pass that made it.
class _TimingClient implements LlmClient {
  final LlmClient inner;
  String label = '';
  final Map<String, List<double>> _seconds = {};
  _TimingClient(this.inner);

  List<double> secondsFor(String prefix) => [
        for (final e in _seconds.entries)
          if (e.key.startsWith(prefix)) ...e.value,
      ];

  @override
  Future<LlmResponse> complete(LlmRequest request) async {
    final at = label;
    final watch = Stopwatch()..start();
    try {
      return await inner.complete(request);
    } finally {
      (_seconds[at] ??= []).add(watch.elapsedMilliseconds / 1000);
    }
  }
}
