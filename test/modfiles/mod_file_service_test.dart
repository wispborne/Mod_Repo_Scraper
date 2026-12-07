import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:mod_repo_scraper/bot/scraper/qb/models/mod_detail.dart';
import 'package:mod_repo_scraper/manager/cancel_token.dart';
import 'package:mod_repo_scraper/manager/job.dart';
import 'package:mod_repo_scraper/manager/scraper_settings.dart';
import 'package:mod_repo_scraper/modfiles/mod_file_models.dart';
import 'package:mod_repo_scraper/modfiles/mod_file_service.dart';
import 'package:mod_repo_scraper/modfiles/mod_file_store.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'fake_host.dart';
import 'zip_builder.dart';

String modInfo(String id, {String version = '1.0.0'}) =>
    '{"id": "$id", "name": "$id", "version": "$version", "gameVersion": "0.98a"}';

/// A data folder and an outputs folder with a catalog and a site build.
class Setup {
  final Directory root;
  Setup(this.root);

  String get data => p.join(root.path, 'qb_data');
  String get outputs => p.join(root.path, 'outputs');

  /// [mods]: id → (forum topic or null, the site's downloads).
  void write(Map<String, (int?, List<Map<String, Object?>>)> mods, {Map<int, String> posts = const {}}) {
    Directory(p.join(outputs, 'site', 'mods')).createSync(recursive: true);
    File(p.join(outputs, 'mod-catalog.json')).writeAsStringSync(jsonEncode({
      'items': [
        for (final MapEntry(:key, :value) in mods.entries)
          {
            'id': key,
            'name': key,
            'sourcePosts': [
              if (value.$1 != null) {'kind': 'forum', 'id': '${value.$1}'},
            ],
          },
      ],
      'collections': [],
      'lastUpdated': '2026-12-06T00:00:00Z',
    }));
    for (final MapEntry(:key, :value) in mods.entries) {
      File(p.join(outputs, 'site', 'mods', '$key.json')).writeAsStringSync(jsonEncode({
        'listing': {'id': key, 'name': key},
        'downloads': value.$2,
      }));
    }
    for (final MapEntry(:key, :value) in posts.entries) {
      final file = File(p.join(data, 'mods', '$key', 'detail.json'))..parent.createSync(recursive: true);
      file.writeAsStringSync(jsonEncode(QbModDetail(topicId: key, title: 'Topic $key', contentHtml: value).toMap()));
    }
  }

  void writeResolverCache(Map<String, String> releaseFiles) {
    Directory(data).createSync(recursive: true);
    File(p.join(data, 'assumed-downloads-cache.json')).writeAsStringSync(jsonEncode({
      '1': {
        'fingerprint': 'x',
        'schemaVersion': 3,
        'candidates': [
          for (final MapEntry(:key, :value) in releaseFiles.entries) {'sourceUrl': key, 'resolvedUrl': value},
        ],
      },
    }));
  }

  ModFileService service(http.Client web) => ModFileService(
        environment: ModFilesEnvironment(dataPath: data, outputPath: outputs, sevenZipPath: 'no-such-7z'),
        guardrails: const ModFilesGuardrails(delay: Duration.zero),
        createHttpClient: () => web,
      );

  ModFileStore get store => ModFileStore.load(data);
}

Map<String, Object?> direct(String url) => {'url': url, 'directUrl': url, 'type': 'direct'};

/// Passes requests to a [FakeWeb], and stops the job when [stopAt] is asked for.
class StoppingWeb extends http.BaseClient {
  final FakeWeb web;
  final String stopAt;
  final CancelToken cancel;
  StoppingWeb(this.web, this.stopAt, this.cancel);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (request.url.toString() == stopAt && !request.headers.containsKey('Range')) cancel.cancel();
    return web.send(request);
  }

  @override
  void close() {}
}

/// A [FakeWeb] the service may close without it going away.
class KeptWeb extends http.BaseClient {
  final FakeWeb web;
  KeptWeb(this.web);
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) => web.send(request);
  @override
  void close() {}
}

void main() {
  late Setup setup;
  setUp(() => setup = Setup(Directory.systemTemp.createTempSync('modfiles_job')));
  tearDown(() => setup.root.deleteSync(recursive: true));

  const read = JobRequest(kind: JobKind.readModFiles);
  const aZip = 'https://files.example.com/alpha.zip';
  const bPage = 'https://pages.example.com/beta';
  const bZip = 'https://dropbox.example.com/beta.zip';

  FakeWeb web() => FakeWeb({
        aZip: FakeFile.bytes(buildZip({'Alpha/mod_info.json': modInfo('alpha')}), headers: {'etag': '"a1"'}),
        bPage: FakeFile.html('<html><body><a href="/x">Somewhere</a></body></html>'),
        bZip: FakeFile.bytes(buildZip({'Beta/mod_info.json': modInfo('beta')}), headers: {'etag': '"b1"'}),
      });

  test('fails with a plain message when there is no site build', () async {
    expect(() => setup.service(KeptWeb(web())).runJob(read),
        throwsA(isA<StateError>().having((e) => e.message, 'message', ModFileService.noSiteBuild)));
  });

  test('a full run reads each mod, and a page no rule knows is passed over', () async {
    setup.write({
      'alpha': (100, [direct(aZip)]),
      'beta': (null, [direct(bPage), direct(bZip)]),
    }, posts: {100: '<p>Alpha</p>'});
    final outcome = await setup.service(KeptWeb(web())).runJob(read);
    expect(outcome.files?.checked, 3);
    expect(outcome.files?.partial, 2);
    final store = setup.store;
    expect(store.files[store.mods['alpha']!.fileKey]!.good!.ids, ['alpha']);
    expect(store.mods['alpha']!.reason, ReadReason.newMod);
    expect(store.mods['alpha']!.postFingerprints.keys, ['100']);
    expect(store.mods['beta']!.skipped[bPage], 'Web page, not a file');
    expect(store.files[store.mods['beta']!.fileKey]!.good!.ids, ['beta']);
    expect(store.mods['beta']!.reads.single.ids, ['beta']);
    final temp = Directory(p.join(setup.data, 'mod-file-downloads'));
    expect(!temp.existsSync() || temp.listSync().isEmpty, isTrue);
  });

  test('a run where nothing changed sends no request for any file', () async {
    setup.write({'alpha': (100, [direct(aZip)])}, posts: {100: '<p>Alpha</p>'});
    await setup.service(KeptWeb(web())).runJob(read);
    final again = web();
    final outcome = await setup.service(KeptWeb(again)).runJob(read);
    expect(again.requests, isEmpty);
    expect(outcome.itemsTotal, 0);
  });

  test('a post edit with the same file asks for one byte and nothing more', () async {
    setup.write({'alpha': (100, [direct(aZip)])}, posts: {100: '<p>Alpha</p>'});
    await setup.service(KeptWeb(web())).runJob(read);
    final before = setup.store.mods['alpha']!;
    setup.write({'alpha': (100, [direct(aZip)])}, posts: {100: '<p>Alpha, now with more words</p>'});
    final again = web();
    await setup.service(KeptWeb(again)).runJob(read);
    expect([for (final r in again.requests) r.headers['Range']], ['bytes=0-0']);
    final after = setup.store.mods['alpha']!;
    expect(after.postFingerprints['100'], isNot(before.postFingerprints['100']));
    expect(after.reads, hasLength(1));
  });

  test('a new GitHub release with no post edit is read', () async {
    const page = 'https://github.com/a/alpha/releases';
    const old = 'https://github.com/a/alpha/releases/download/1.0/alpha-1.0.zip';
    const newer = 'https://github.com/a/alpha/releases/download/1.1/alpha-1.1.zip';
    final files = FakeWeb({
      old: FakeFile.bytes(buildZip({'Alpha/mod_info.json': modInfo('alpha')})),
      newer: FakeFile.bytes(buildZip({'Alpha/mod_info.json': modInfo('alpha', version: '1.1.0')})),
    });
    setup.write({'alpha': (100, [{'url': page, 'type': 'direct'}])}, posts: {100: '<p>Alpha</p>'});
    setup.writeResolverCache({page: old});
    await setup.service(KeptWeb(files)).runJob(read);
    setup.writeResolverCache({page: newer});
    await setup.service(KeptWeb(files)).runJob(read);
    final entry = setup.store.mods['alpha']!;
    expect(entry.reason, ReadReason.addressChanged);
    expect(setup.store.files[entry.fileKey]!.good!.modInfos.single.version, '1.1.0');
    expect(setup.store.files[entry.fileKey]!.good!.foundBy, FoundBy.githubRelease);
  });

  test('stopping during a download deletes the file and keeps what was read', () async {
    const whole = 'https://slow.example.com/gamma.zip';
    final files = web();
    files.files[whole] = FakeFile.bytes(buildZip({'Gamma/mod_info.json': modInfo('gamma')}), ranges: false);
    setup.write({
      'alpha': (100, [direct(aZip)]),
      'gamma': (null, [direct(whole)]),
    }, posts: {100: '<p>Alpha</p>'});
    final cancel = CancelToken();
    final service = ModFileService(
      environment: ModFilesEnvironment(dataPath: setup.data, outputPath: setup.outputs, sevenZipPath: 'no-such-7z'),
      guardrails: const ModFilesGuardrails(delay: Duration.zero),
      createHttpClient: () => StoppingWeb(files, whole, cancel),
    );
    final outcome = await service.runJob(read, cancel: cancel);
    expect(outcome.cancelled, isTrue);
    expect(files.to(whole), isNotEmpty);
    expect(Directory(p.join(setup.data, 'mod-file-downloads')).listSync(), isEmpty);
    final store = setup.store;
    expect(store.mods.containsKey('gamma'), isFalse);
    expect(store.files.keys.where((k) => k.contains('gamma')), isEmpty);
  });

  test('a failed re-read keeps the last good read', () async {
    setup.write({'alpha': (100, [direct(aZip)])}, posts: {100: '<p>Alpha</p>'});
    await setup.service(KeptWeb(web())).runJob(read);
    final down = FakeWeb({aZip: FakeFile.status(503)});
    await setup.service(KeptWeb(down)).runJob(const JobRequest(kind: JobKind.readModFiles, modFileScope: ModFileScope.all));
    final entry = setup.store.mods['alpha']!;
    final record = setup.store.files[entry.fileKey]!;
    expect(record.lastTry.status, 503);
    expect(record.lastTry.mayPass, isTrue);
    expect(record.good!.ids, ['alpha']);
    expect(record.failedAfterGood, isTrue);
    expect(entry.reads, hasLength(1));
  });

  test('an unreadable mod-files.json stops the job before anything is fetched', () async {
    setup.write({'alpha': (100, [direct(aZip)])});
    File(p.join(setup.data, 'mod-files.json'))
      ..parent.createSync(recursive: true)
      ..writeAsStringSync('{not json');
    final files = web();
    await expectLater(setup.service(KeptWeb(files)).runJob(read), throwsA(anything));
    expect(files.requests, isEmpty);
    expect(File(p.join(setup.data, 'mod-files.json')).readAsStringSync(), '{not json');
  });
}
