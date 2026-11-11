import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/download_resolver.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/llm/clusters.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/llm/extraction_store.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/llm/llm_client.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/llm/post_extractor.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/llm/prompt.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/models/mod_detail.dart';
import 'package:mod_repo_scraper/catalog/source_post.dart';
import 'package:test/test.dart';

/// The prompt is put together from one definition per cluster, and a post is
/// read again only for its out-of-date clusters.
void main() {
  group('the prompt', () {
    const guidanceStarts = {
      LlmCluster.mods: '- "isRelease" says whether this thread',
      LlmCluster.nicknames: '- "nicknames" is the other names',
      LlmCluster.image: '- "imageUrl" is a picture for the mod',
      LlmCluster.release: '- "release.version" is the mod\'s own current version',
      LlmCluster.saveCompat: '- Saves: posts answer up to three',
      LlmCluster.requirements: '- "requirements.required" is the other mods',
      LlmCluster.conflicts: '- "conflicts" is the other mods the post says',
      LlmCluster.aiUse: '- "aiUse" is what the author says',
      LlmCluster.sourceCode: '- "sourceCode.url" is where the mod\'s code is kept',
      LlmCluster.supportLinks: '- "supportLinks" is where readers can give money',
      LlmCluster.description: '- "description.startsWith" and "description.endsWith"',
    };
    int count(String text, String needle) => needle.allMatches(text).length;

    test('the prompt for every cluster holds each cluster\'s guidance once', () {
      for (final instructions in PromptInstructions.values) {
        final prompt = ExtractionPrompt.buildSystemPrompt(
            includeSummary: true, instructions: instructions);
        for (final MapEntry(key: cluster, value: start) in guidanceStarts.entries) {
          expect(count(prompt, start), 1, reason: '$instructions ${cluster.id}');
        }
        expect(prompt, isNot(contains('Answer only these parts')));
        // Every rule is written once.
        expect(count(prompt, 'A mod is never in "conflicts" and also in "requirements".'), 1,
            reason: '$instructions');
      }
    });

    test('every field of a mod belongs to exactly one cluster', () {
      final schema = ExtractionPrompt.buildResponseSchema(includeSummary: true);
      final item = ((schema['properties'] as Map)['mods'] as Map)['items'] as Map;
      final fields = (item['properties'] as Map).keys.toSet();
      final owned = [for (final c in LlmCluster.values) ...c.modFields];
      expect(owned.toSet(), fields);
      expect(owned.length, owned.toSet().length, reason: 'no field is in two clusters');
    });

    test('a conflicts-only call has only conflicts in its template and schema', () {
      final schema = ExtractionPrompt.buildResponseSchema(clusters: {LlmCluster.conflicts});
      expect((schema['properties'] as Map).keys, ['conflicts']);
      for (final instructions in PromptInstructions.values) {
        final prompt = ExtractionPrompt.buildSystemPrompt(
            clusters: {LlmCluster.conflicts}, instructions: instructions);
        final template = prompt.substring(
            prompt.indexOf('Return this JSON object:'), prompt.indexOf('Answer only these parts'));
        expect(template, contains('"conflicts": ['));
        for (final other in ['"mods"', '"isRelease"', '"release"', '"requirements"', '"saveCompat"', '"aiUse"']) {
          expect(template, isNot(contains(other)), reason: '$instructions $other');
        }
        expect(prompt, contains('Answer only these parts: "conflicts".'));
      }
    });

    test('with every cluster\'s guidance, every call starts with the same text up to the template', () {
      String start(Set<LlmCluster> clusters) {
        final prompt = ExtractionPrompt.buildSystemPrompt(clusters: clusters, includeSummary: true);
        return prompt.substring(0, prompt.indexOf('Return this JSON object:'));
      }

      final full = start(LlmCluster.all);
      expect(start({LlmCluster.conflicts}), full);
      expect(start({LlmCluster.release}), full);
      expect(start({LlmCluster.mods, LlmCluster.aiUse}), full);
    });

    test('with only the asked clusters\' guidance, the rules about two clusters are still there', () {
      final prompt = ExtractionPrompt.buildSystemPrompt(
          clusters: {LlmCluster.conflicts}, instructions: PromptInstructions.askedOnly);
      expect(prompt, contains('A mod is never in "conflicts" and also in "requirements".'));
      expect(prompt, contains('A conflict\'s "name" is the other mod\'s NAME only'));
      expect(prompt, contains('"requirements" is for mods you get somewhere ELSE'));
      expect(prompt, isNot(contains(guidanceStarts[LlmCluster.requirements]!)));
      expect(prompt, contains(guidanceStarts[LlmCluster.conflicts]!));
      expect(prompt.length,
          lessThan(ExtractionPrompt.buildSystemPrompt(clusters: {LlmCluster.conflicts}).length));
    });

    test('the summary rules appear only when summaries are on', () {
      expect(ExtractionPrompt.buildSystemPrompt(), isNot(contains('"description.summary"')));
      expect(ExtractionPrompt.buildSystemPrompt(includeSummary: true), contains('"description.summary"'));
    });
  });

  group('calls asking for the same clusters run together', () {
    test('no-call posts first, then each group in the order its first post comes', () {
      final items = <(String, Set<LlmCluster>?)>[
        ('a', {LlmCluster.conflicts}),
        ('b', LlmCluster.all),
        ('c', null),
        ('d', {LlmCluster.conflicts}),
        ('e', LlmCluster.all),
        ('f', {LlmCluster.release}),
      ];
      expect(groupedByClusters(items, (i) => i.$2).map((i) => i.$1), ['c', 'a', 'd', 'b', 'e', 'f']);
    });
  });

  group('reading a post for some clusters only', () {
    late Directory dir;
    late LlmExtractionStore store;
    late QbDownloadResolver resolver;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('llm_clusters');
      store = LlmExtractionStore(dir.path, flushEveryN: 1000);
      resolver = QbDownloadResolver(
        client: MockClient((_) async => http.Response('', 200)),
        dataPath: dir.path,
      );
    });
    tearDown(() => dir.deleteSync(recursive: true));

    const post = '<p>Ships 1.2. Requires LazyLib. Not compatible with Old Mod. '
        'Crashes with Other Mod. Safe to add.</p>'
        '<a href="https://example.com/ships.zip">Download</a>';
    QbModDetail detail([String html = post]) =>
        QbModDetail(topicId: 1, title: 'Ships', contentHtml: html);

    PostExtractor extractor(_ScriptedLlm llm,
            {Set<LlmCluster> readAlone = const {}, int? maxTopics}) =>
        PostExtractor(
          client: llm,
          store: store,
          resolver: resolver,
          dataPath: dir.path,
          readAlone: readAlone,
          maxTopics: maxTopics,
        );

    Map<String, dynamic> mod(String name, {bool download = true, String? version = '1.2'}) => {
          'name': name,
          'role': 'main',
          'types': ['mod'],
          'downloads': [
            if (download) {'linkNumber': 1, 'url': null, 'type': 'direct'},
          ],
          'release': version == null ? null : {'version': version, 'changelog': null},
          'requirements': {'required': ['LazyLib'], 'optional': []},
          'conflicts': [
            {'name': 'Old Mod', 'quote': 'Not compatible with Old Mod.', 'type': 'technical'},
          ],
          'saveCompat': {
            'adding': {'quote': 'Safe to add.', 'answer': 'yes'},
            'removing': null,
            'updateNotes': [],
          },
        };
    String full(List<Map<String, dynamic>> mods) => jsonEncode({'isRelease': true, 'mods': mods});

    /// Makes [clusters] out of date on the saved answer for topic 1.
    Future<void> makeStale(Set<LlmCluster> clusters) async {
      final saved = store.get(1)!;
      await store.put(
          1,
          saved.copyWith(clusters: {
            for (final e in saved.clusters.entries)
              e.key: clusters.contains(e.key) ? LlmClusterRecord(version: 0, answeredAt: e.value.answeredAt) : e.value,
          }));
    }

    test('a new post asks for every cluster in one call', () async {
      final llm = _ScriptedLlm([full([mod('Ships')])]);
      expect(await extractor(llm, readAlone: LlmCluster.all).extractForTopic(detail(), const []), isTrue);
      expect(llm.calls.single.asked, LlmCluster.all);
    });

    test('one stale cluster on a one-mod post is asked for alone, and the rest is kept', () async {
      await extractor(_ScriptedLlm([full([mod('Ships')])])).extractForTopic(detail(), const []);
      final before = store.get(1)!;
      await makeStale({LlmCluster.conflicts});

      final llm = _ScriptedLlm([
        jsonEncode({
          'conflicts': [
            {'name': 'Other Mod', 'quote': 'Crashes with Other Mod.', 'type': 'technical'},
          ],
          // Not asked for, so ignored.
          'requirements': {'required': ['MagicLib'], 'optional': []},
        }),
      ]);
      await extractor(llm, readAlone: {LlmCluster.conflicts}).extractForTopic(detail(), const []);

      expect(llm.calls.single.asked, {LlmCluster.conflicts});
      expect((llm.calls.single.schema['properties'] as Map).keys, ['conflicts']);
      final after = store.get(1)!;
      final m = after.savedMods.single;
      expect(m.conflicts!.single.name, 'Other Mod');
      expect(m.requirements!.required, ['LazyLib'], reason: 'requirements were not asked for');
      expect(m.release!.version, '1.2');
      expect(m.downloads.single.url, 'https://example.com/ships.zip');
      expect(after.clusters[LlmCluster.conflicts]!.version, LlmCluster.conflicts.version);
      expect(after.clusters[LlmCluster.release]!.answeredAt, before.clusters[LlmCluster.release]!.answeredAt);
    });

    test('a post with two or more entries is read in full', () async {
      await extractor(_ScriptedLlm([full([mod('Ships'), mod('More Ships')])]))
          .extractForTopic(detail(), const []);
      await makeStale({LlmCluster.conflicts});
      final llm = _ScriptedLlm([full([mod('Ships'), mod('More Ships')])]);
      await extractor(llm, readAlone: LlmCluster.all).extractForTopic(detail(), const []);
      expect(llm.calls.single.asked, LlmCluster.all);
    });

    test('a post with no mods makes no call for conflicts, and nothing is left to read', () async {
      await extractor(_ScriptedLlm([jsonEncode({'isRelease': false, 'mods': []})]))
          .extractForTopic(detail(), const []);
      await makeStale({LlmCluster.conflicts});
      final llm = _ScriptedLlm([full([])]);
      expect(await extractor(llm, readAlone: LlmCluster.all).extractForTopic(detail(), const []), isFalse);
      expect(llm.calls, isEmpty);
    });

    test('a mod with no download on a post with no mods leads to a full call', () async {
      await extractor(_ScriptedLlm([jsonEncode({'isRelease': false, 'mods': []})]))
          .extractForTopic(detail(), const []);
      await makeStale({LlmCluster.mods});
      final llm = _ScriptedLlm([
        jsonEncode({'isRelease': true, 'mods': [{'name': 'Ships', 'role': 'main', 'types': ['mod'], 'downloads': []}]}),
        full([mod('Ships')]),
      ]);
      await extractor(llm, readAlone: LlmCluster.all).extractForTopic(detail(), const []);
      expect(llm.calls.map((c) => c.asked), [{LlmCluster.mods}, LlmCluster.all]);
      expect(store.get(1)!.savedMods.single.name, 'Ships');
    });

    test('a changed number of mods makes a second call for every cluster', () async {
      await extractor(_ScriptedLlm([full([mod('Ships')])])).extractForTopic(detail(), const []);
      await makeStale({LlmCluster.mods});
      final llm = _ScriptedLlm([
        jsonEncode({'isRelease': true, 'mods': [mod('Ships'), mod('More Ships')]}),
        full([mod('Ships'), mod('More Ships')]),
      ]);
      final run = extractor(llm, readAlone: LlmCluster.all);
      await run.extractForTopic(detail(), const []);
      expect(llm.calls.map((c) => c.asked), [{LlmCluster.mods}, LlmCluster.all]);
      expect(store.get(1)!.savedMods.map((m) => m.name), ['Ships', 'More Ships']);
      expect(run.liveCallCount, 2, reason: 'each call counts once');
    });

    test('a changed name alone makes no second call, and the other clusters stay with the mod', () async {
      await extractor(_ScriptedLlm([full([mod('Ships')])])).extractForTopic(detail(), const []);
      await makeStale({LlmCluster.mods});
      final llm = _ScriptedLlm([
        jsonEncode({
          'isRelease': true,
          'mods': [
            {'name': 'Ships Renamed', 'role': 'main', 'types': ['mod'], 'downloads': [{'linkNumber': 1, 'url': null, 'type': 'direct'}]},
          ],
        }),
      ]);
      await extractor(llm, readAlone: LlmCluster.all).extractForTopic(detail(), const []);
      expect(llm.calls, hasLength(1));
      final m = store.get(1)!.savedMods.single;
      expect(m.name, 'Ships Renamed');
      expect(m.release!.version, '1.2');
      expect(m.conflicts!.single.name, 'Old Mod');
    });

    test('a second call that cannot run leaves the saved answer as it was', () async {
      await extractor(_ScriptedLlm([full([mod('Ships')])])).extractForTopic(detail(), const []);
      await makeStale({LlmCluster.mods});
      final before = jsonEncode(store.get(1)!.toJson());
      final llm = _ScriptedLlm([
        jsonEncode({'isRelease': true, 'mods': [mod('Ships'), mod('More Ships')]}),
        full([mod('Ships'), mod('More Ships')]),
      ]);
      final run = extractor(llm, readAlone: LlmCluster.all, maxTopics: 1);
      await run.extractForTopic(detail(), const []);
      expect(llm.calls, hasLength(1));
      expect(jsonEncode(store.get(1)!.toJson()), before);
      expect(run.liveCallCount, 1);
      // `mods` is still out of date, so the next run reads the post in full.
      expect(store.staleClusters('1', fingerprint: store.get(1)!.postFingerprint, kind: SourceKind.forum,
              generateSummaries: false).clusters,
          {LlmCluster.mods});
    });

    test('a one-mod post whose mod has no downloads keeps it after a mods-only call', () async {
      await extractor(_ScriptedLlm([full([mod('Ships', download: false)])]))
          .extractForTopic(detail(), const []);
      expect(store.get(1)!.savedMods.single.downloads, isEmpty);
      await makeStale({LlmCluster.mods});
      final llm = _ScriptedLlm([
        jsonEncode({
          'isRelease': true,
          'mods': [{'name': 'Ships', 'role': 'main', 'types': ['mod'], 'downloads': []}],
        }),
      ]);
      await extractor(llm, readAlone: LlmCluster.all).extractForTopic(detail(), const []);
      expect(llm.calls, hasLength(1));
      expect(store.get(1)!.savedMods.single.release!.version, '1.2',
          reason: 'kept for the version saved with it');
    });

    test('a cluster not allowed alone causes a full read', () async {
      await extractor(_ScriptedLlm([full([mod('Ships')])])).extractForTopic(detail(), const []);
      await makeStale({LlmCluster.release});
      final llm = _ScriptedLlm([full([mod('Ships')])]);
      await extractor(llm, readAlone: {LlmCluster.conflicts}).extractForTopic(detail(), const []);
      expect(llm.calls.single.asked, LlmCluster.all);
    });

    test('a partial call counts once against the call limit', () async {
      await extractor(_ScriptedLlm([full([mod('Ships')])])).extractForTopic(detail(), const []);
      await makeStale({LlmCluster.conflicts});
      final llm = _ScriptedLlm([jsonEncode({'conflicts': []})]);
      final run = extractor(llm, readAlone: LlmCluster.all, maxTopics: 1);
      expect(await run.extractForTopic(detail(), const []), isTrue);
      expect(run.liveCallCount, 1);
      expect(run.clusterReadCounts, {LlmCluster.conflicts: 1});
    });

    test('the plan for a post is what its call asks for', () async {
      await extractor(_ScriptedLlm([full([mod('Ships')])])).extractForTopic(detail(), const []);
      final source = SourcePost.fromForumDetail(detail());
      final run = extractor(_ScriptedLlm(const []), readAlone: LlmCluster.all);
      expect(run.plannedClusters(source, const []), isNull);
      await makeStale({LlmCluster.conflicts});
      expect(run.plannedClusters(source, const []), {LlmCluster.conflicts});
    });
  });
}

/// One call the scripted model was asked: the clusters its schema holds.
class _Call {
  final Map<String, dynamic> schema;
  final String systemPrompt;
  _Call(this.schema, this.systemPrompt);

  /// The clusters this call asked for, read off its schema.
  Set<LlmCluster> get asked {
    final props = schema['properties'] as Map;
    if (props.containsKey('mods')) {
      final item = (props['mods'] as Map)['items'] as Map;
      final fields = (item['properties'] as Map).keys.toSet();
      return {
        LlmCluster.mods,
        for (final c in LlmCluster.values)
          if (c != LlmCluster.mods && c.modFields.every(fields.contains)) c,
      };
    }
    return {
      for (final c in LlmCluster.values)
        if (c != LlmCluster.mods && c.modFields.every(props.keys.contains)) c,
    };
  }
}

/// A model that gives each call the next answer in [answers].
class _ScriptedLlm implements LlmClient {
  final List<String> answers;
  final List<_Call> calls = [];
  _ScriptedLlm(this.answers);

  @override
  Future<LlmResponse> complete(LlmRequest request) async {
    calls.add(_Call(request.jsonSchema!, request.systemPrompt));
    final i = calls.length - 1;
    return LlmResponse(content: i < answers.length ? answers[i] : '{"isRelease":true,"mods":[]}', totalTokens: 1);
  }
}
