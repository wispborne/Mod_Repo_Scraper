import 'dart:convert';
import 'dart:io';

import 'package:mod_repo_scraper/bot/scraper/qb/llm/clusters.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/llm/cross_cluster_checks.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/llm/extraction_store.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/models/llm_format.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/models/post_extraction.dart';
import 'package:mod_repo_scraper/catalog/source_post.dart';
import 'package:mod_repo_scraper/manager/bundle_snapshot_store.dart';
import 'package:mod_repo_scraper/viewer/bundle_views.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// The switch to the nested answer format: saved answers are converted and
/// kept, the checks between clusters run when an answer is read, and old
/// snapshots compare cleanly with new ones.
void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('llm_format_switch'));
  tearDown(() => dir.deleteSync(recursive: true));

  Map<String, dynamic> oldMod() => {
        'name': 'Industrial.Evolution',
        'role': 'main',
        'downloads': [
          {'url': 'https://e/ie.zip', 'label': 'Download', 'kind': 'direct', 'sourceHost': 'e', 'confidence': 'high', 'requiresManualStep': false},
        ],
        'extras': {
          'version': '4.1.b',
          'saveCompatibility': 'Needs a new game',
          'canAdd': 'no',
          'needs': ['LazyLib'],
          'conflicts': [
            {'name': 'AoTD Governments', 'quote': 'Limited compatibility with AoTD Governments', 'kind': 'withNotes'},
          ],
          'aiUse': <String, dynamic>{},
        },
      };

  Map<String, dynamic> oldEntry() => {
        'fingerprint': 'old',
        'schemaVersion': 6,
        'promptVersion': 34,
        'isMod': true,
        'mods': [oldMod()],
        'model': 'scraper',
        'endpoint': 'https://llm/v1/chat/completions',
        'answeredAt': '2026-11-06T07:07:38.000Z',
      };

  File cacheFile() => File(p.join(dir.path, 'llm-extraction-cache.json'));

  group('the saved store', () {
    test('an old entry is converted on load, and readers see its answer', () async {
      cacheFile().writeAsStringSync(jsonEncode({'26307': oldEntry()}));
      final store = LlmExtractionStore(dir.path);
      await store.load();

      final mod = store.get(26307)!.mods.single;
      expect(mod.release!.version, '4.1.b');
      expect(mod.saveCompat!.adding!.quote, 'Needs a new game');
      expect(mod.saveCompat!.adding!.answer, SaveAnswer.no);
      expect(mod.requirements!.required, ['LazyLib']);
      expect(mod.conflicts!.single.type, ConflictType.withNotes);
      expect(mod.downloads.single.type, 'direct');
      expect(mod.aiUse, LlmAiUse.notStated());
    });

    test('every cluster of a converted entry is out of date, with its old time, model and endpoint', () async {
      cacheFile().writeAsStringSync(jsonEncode({'26307': oldEntry()}));
      final store = LlmExtractionStore(dir.path);
      await store.load();

      final entry = store.get(26307)!;
      expect(entry.clusters.keys.toSet(), LlmCluster.all);
      for (final record in entry.clusters.values) {
        expect(record.version, 0);
        expect(record.answeredAt, DateTime.utc(2026, 11, 6, 7, 7, 38));
        expect(record.model, 'scraper');
        expect(record.endpoint, 'https://llm/v1/chat/completions');
      }
      // Even a fingerprint that happens to match leaves every cluster stale.
      final stale = store.staleClusters('26307',
          fingerprint: 'old', kind: SourceKind.forum, generateSummaries: false);
      expect(stale.isAll, isTrue);
    });

    test('the old file is copied once before the first save in the new format', () async {
      final before = jsonEncode({'26307': oldEntry()});
      cacheFile().writeAsStringSync(before);
      final store = LlmExtractionStore(dir.path);
      await store.load();
      await store.flush();

      final copy = File(p.join(dir.path, LlmExtractionStore.oldFormatCopyName));
      expect(copy.readAsStringSync(), before);
      final saved = jsonDecode(cacheFile().readAsStringSync()) as Map<String, dynamic>;
      expect((saved['26307'] as Map)['schemaVersion'], LlmExtractionStore.schemaVersion);
      expect(((saved['26307'] as Map)['mods'] as List).single, containsPair('release', {'version': '4.1.b'}));

      // A second save does not touch the copy.
      copy.writeAsStringSync('kept');
      await store.flush();
      final again = LlmExtractionStore(dir.path);
      await again.load();
      await again.flush();
      expect(copy.readAsStringSync(), 'kept');
    });

    test('a cluster version, the shared version and the summaries switch each decide on their own', () async {
      final store = LlmExtractionStore(dir.path);
      LlmClusterRecord record(LlmCluster c, {int? version, bool? summaries}) => LlmClusterRecord(
            version: version ?? c.version,
            usesSummaries: c == LlmCluster.description ? (summaries ?? false) : null,
          );
      await store.putKey(
          '1',
          LlmStoreEntry(
            postFingerprint: 'f',
            sharedVersion: LlmSharedVersion.forum,
            savedMods: [LlmMod(name: 'A')],
            clusters: {
              for (final c in LlmCluster.values)
                c: record(c, version: c == LlmCluster.conflicts ? 0 : null),
            },
          ));
      StaleClusters stale({String fingerprint = 'f', bool summaries = false}) => store.staleClusters('1',
          fingerprint: fingerprint, kind: SourceKind.forum, generateSummaries: summaries);

      expect(stale().clusters, {LlmCluster.conflicts});
      expect(stale(summaries: true).clusters, {LlmCluster.conflicts, LlmCluster.description});
      expect(stale(fingerprint: 'edited').isAll, isTrue);
      // Discord's shared version is separate, so a forum key read as Discord
      // only differs when the two versions do.
      expect(stale().savedCount, 1);
    });

    test('a post with no mods is only ever out of date for mods', () async {
      final store = LlmExtractionStore(dir.path);
      await store.putKey(
          '2',
          LlmStoreEntry(
            postFingerprint: 'f',
            sharedVersion: LlmSharedVersion.forum,
            savedMods: const [],
            isRelease: false,
            clusters: {for (final c in LlmCluster.values) c: const LlmClusterRecord(version: 0)},
          ));
      final stale = store.staleClusters('2',
          fingerprint: 'f', kind: SourceKind.forum, generateSummaries: true);
      expect(stale.clusters, {LlmCluster.mods});
      expect(stale.noMods, isTrue);
    });

    test('useReleaseFiles leaves every cluster record as it was', () async {
      cacheFile().writeAsStringSync(jsonEncode({'26307': oldEntry()}));
      final store = LlmExtractionStore(dir.path);
      await store.load();
      final before = store.get(26307)!.toJson()['clusters'];
      await store.useReleaseFiles(forumCandidates: (_) => const [], discordCandidates: (_) => const []);
      expect(store.get(26307)!.toJson()['clusters'], before);
    });
  });

  group('checks between clusters, when the answer is read', () {
    LlmMod mod({String name = 'Ships', List<String>? required, List<String>? nicknames, Map<String, String>? changelog, List<LlmConflict>? conflicts}) =>
        LlmMod(
          name: name,
          nicknames: nicknames,
          release: changelog == null ? null : LlmRelease(changelog: LlmChangelog(entries: changelog)),
          requirements: required == null ? null : LlmRequirements(required: required),
          conflicts: conflicts,
        );
    final magicLibConflict = LlmConflict(name: 'MagicLib', quote: 'Crashes with MagicLib');

    test('a conflict that is also a requirement is hidden, and the saved answer keeps it', () {
      final saved = mod(required: ['MagicLib'], conflicts: [magicLibConflict]);
      expect(checkedAcrossClusters(saved).conflicts, isNull);
      expect(saved.conflicts, [magicLibConflict]);
    });

    test('the conflict comes back when the requirement goes away, with no call', () {
      final entry = LlmStoreEntry(
        postFingerprint: 'f',
        sharedVersion: 1,
        savedMods: [mod(required: ['MagicLib'], conflicts: [magicLibConflict])],
      );
      expect(entry.mods.single.conflicts, isNull);

      // A later read of `requirements` no longer names MagicLib.
      final reread = entry.copyWith(savedMods: [mod(conflicts: [magicLibConflict])]);
      expect(reread.mods.single.conflicts, [magicLibConflict]);
    });

    test("a conflict the mod's own changelog says was fixed is hidden", () {
      final fixed = LlmConflict(name: 'Arthrs mod', quote: 'Made it stop crashing with Arthrs mod');
      final saved = mod(changelog: {'3.3.e': 'Fixed pets. Made it stop crashing with Arthrs mod'}, conflicts: [fixed]);
      expect(checkedAcrossClusters(saved).conflicts, isNull);
    });

    test("a renamed mod's lists are checked against its new name", () {
      final saved = mod(name: 'Industrial Evolution', nicknames: ['IndEvo']);
      expect(checkedAcrossClusters(saved).nicknames, ['IndEvo']);
      final renamed = mod(name: 'IndEvo', nicknames: ['IndEvo']);
      expect(checkedAcrossClusters(renamed).nicknames, isNull);
      expect(renamed.nicknames, ['IndEvo']);
    });

    test('a requirement that is the mod itself is hidden', () {
      expect(checkedAcrossClusters(mod(name: 'LazyLib', required: ['LazyLib', 'Other'])).requirements!.required, ['Other']);
    });

    test('an answer with nothing to drop is returned as it is', () {
      final saved = mod(required: ['LazyLib']);
      expect(checkedAcrossClusters(saved), same(saved));
    });
  });

  group('snapshots across the switch', () {
    Map<String, dynamic> snapshot({required bool newFormat}) {
      final mods = [newFormat ? modToNewFormat(oldMod()) : oldMod()];
      return BundleSnapshotStore.withoutPostText({
        'updatedAt': '2026-11-09T00:00:00Z',
        'meta': {
          'generatedAt': '2026-11-09T00:00:00Z',
          if (newFormat) 'llmFormat': llmFormatVersion,
        },
        'index': [
          {'topicId': 18011, 'title': 'Industrial.Evolution', 'author': 'SirHartley', 'llm': {'mods': mods}},
        ],
        'details': {
          '18011': {'topicId': 18011, 'contentHtml': '<p>A mod.</p>', 'images': <dynamic>[], 'links': <dynamic>[]},
        },
        'assumedDownloads': <String, dynamic>{},
      });
    }

    test('the last old snapshot and the first new one show no change', () {
      final result = compareBundles(older: snapshot(newFormat: false), newer: snapshot(newFormat: true));
      expect(result['changedCount'], 0, reason: jsonEncode(result['rows']));
    });

    test("one topic's history has no entry caused by the switch", () {
      final history = topicHistory(topicId: 18011, snapshots: [
        HistorySnapshot('old', DateTime.utc(2026, 11, 9), () => snapshot(newFormat: false)),
        HistorySnapshot('new', DateTime.utc(2026, 11, 10), () => snapshot(newFormat: true)),
      ]);
      final entries = (history['entries'] as List).cast<Map<String, dynamic>>();
      expect(entries.where((e) => e['kind'] == 'changed'), isEmpty, reason: jsonEncode(entries));
    });

    test('an old snapshot read as a bundle has its versions where the new format puts them', () {
      final bundle = bundleToNewFormat(snapshot(newFormat: false));
      final mod = ((bundle['index'] as List).single['llm'] as Map)['mods'][0] as Map;
      expect((mod['release'] as Map)['version'], '4.1.b');
    });
  });
}
