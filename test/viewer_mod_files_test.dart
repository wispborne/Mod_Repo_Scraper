import 'dart:convert';
import 'dart:io';

import 'package:mod_repo_scraper/modfiles/mod_file_models.dart';
import 'package:mod_repo_scraper/viewer/api.dart';
import 'package:mod_repo_scraper/viewer/data_access.dart';
import 'package:path/path.dart' as p;
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

/// `GET /api/mod-files` and the `modFile` part of `GET /api/mods/<id>`: how
/// each mod's mod id was decided, read from saved files only.
void main() {
  late Directory tmp;
  late String dataDir;
  late String outputsDir;
  late Handler handler;

  const builtAt = '2026-12-01T00:00:00.000Z';
  final at = DateTime.utc(2026, 11, 30);

  void writeJson(String path, Object value) {
    File(path)
      ..parent.createSync(recursive: true)
      ..writeAsStringSync(jsonEncode(value));
  }

  void writeCatalog({String lastUpdated = builtAt}) {
    writeJson(p.join(outputsDir, 'mod-catalog.json'), {
      'items': [
        for (final id in ['alpha', 'beta', 'gamma'])
          {
            'id': id,
            'name': id[0].toUpperCase() + id.substring(1),
            'authorsList': ['Someone'],
            'sourcePosts': [
              {'kind': 'forum', 'id': '${id.length}'},
            ],
            if (id == 'alpha') 'gameModId': 'alpha_mod',
          },
      ],
      'collections': [],
      'lastUpdated': lastUpdated,
    });
  }

  void writeReport() {
    writeJson(p.join(dataDir, 'game-mod-ids-report.json'), {
      'builtAt': builtAt,
      'mods': [
        {
          'mod': 'alpha',
          'name': 'Alpha',
          'status': 'matched',
          'gameModId': 'alpha_mod',
          'checkedBy': 'name',
          'checkedId': 'alpha_mod',
          'fileId': 'alpha_mod',
          'fileKey': 'https://example.com/alpha.zip',
          'modInfos': [
            {'path': 'Alpha/mod_info.json', 'id': 'alpha_mod', 'name': 'Alpha'},
            {'path': '__MACOSX/Alpha/._mod_info.json', 'skipped': 'Mac copy'},
          ],
        },
        {
          'mod': 'beta',
          'name': 'Beta',
          'status': 'review',
          'fileId': 'shared_id',
          'reason': 'Nothing confirms this id',
          'modInfos': [
            {'path': 'B/mod_info.json', 'id': 'shared_id', 'name': 'Something else'},
          ],
        },
        {
          'mod': 'gamma',
          'name': 'Gamma',
          'status': 'cannotRead',
          'reason': 'The server answered 404',
        },
      ],
      'sharedIds': {
        'shared_id': ['beta', 'gamma'],
      },
      'goneEntries': [],
    });
  }

  void writeModFiles() {
    final file = ModFilesFile(
      files: {
        'https://example.com/alpha.zip': ModFileRecord(
          key: 'https://example.com/alpha.zip',
          lastTry: ModFileTry(
            at: at,
            address: 'https://example.com/alpha.zip',
            fileUrl: 'https://example.com/alpha.zip',
            result: ReadResult.read,
            readerVersion: 1,
          ),
          good: ModFileRead(
            at: at,
            fileUrl: 'https://example.com/alpha.zip',
            fileType: 'zip',
            fileName: 'alpha.zip',
            size: 1000,
            partial: true,
            bytesFetched: 300,
          ),
        ),
        'https://files.example.org/gamma.zip': ModFileRecord(
          key: 'https://files.example.org/gamma.zip',
          lastTry: ModFileTry(
            at: at,
            address: 'https://files.example.org/gamma.zip',
            result: ReadResult.failed,
            reason: 'The server answered 404',
            status: 404,
            readerVersion: 1,
          ),
        ),
      },
      mods: {
        'alpha': ModFileModEntry(
          fileKey: 'https://example.com/alpha.zip',
          addresses: const ['https://example.com/alpha.zip'],
          reason: ReadReason.newMod,
          at: at,
          reads: [
            ModReadHistoryItem(at: at, fileKey: 'https://example.com/alpha.zip', size: 1000, ids: const ['alpha_mod']),
          ],
        ),
        'gamma': ModFileModEntry(
          addresses: const ['https://files.example.org/gamma.zip'],
          reason: ReadReason.retry,
          at: at,
        ),
      },
    );
    writeJson(p.join(dataDir, 'mod-files.json'), file.toMap());
  }

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('viewer_mod_files');
    dataDir = p.join(tmp.path, 'qb_data');
    outputsDir = p.join(tmp.path, 'outputs');
    Directory(dataDir).createSync(recursive: true);
    Directory(outputsDir).createSync(recursive: true);
    handler = ViewerApi(DataAccess(dataDir: dataDir, outputsDir: outputsDir, rootDir: tmp.path)).router;
  });

  tearDown(() => tmp.deleteSync(recursive: true));

  Future<Map<String, dynamic>> get(String path) async {
    final res = await handler(Request('GET', Uri.parse('http://localhost/$path')));
    expect(res.statusCode, 200);
    return jsonDecode(await res.readAsString()) as Map<String, dynamic>;
  }

  List<String> idsOf(Map<String, dynamic> body) => [for (final row in body['items'] as List) (row as Map)['id'] as String];

  test('no report yet: says which file is missing', () async {
    writeCatalog();
    final body = await get('mod-files');
    expect(body['missing'], isTrue);
    expect(body['file'], 'game-mod-ids-report');
  });

  test('lists every mod with counts, shared ids and failures', () async {
    writeCatalog();
    writeReport();
    writeModFiles();

    final body = await get('mod-files');
    expect(idsOf(body), ['alpha', 'beta', 'gamma']);
    expect((body['counts'] as Map)['matched'], 1);
    expect((body['counts'] as Map)['review'], 1);
    expect((body['counts'] as Map)['cannotRead'], 1);
    expect((body['counts'] as Map)['total'], 3);
    expect(body['outOfDate'], isFalse);
    expect(body['sharedIds'], [
      {
        'gameModId': 'shared_id',
        'sameName': false,
        'mods': [
          {'id': 'beta', 'name': 'Beta', 'status': 'review'},
          {'id': 'gamma', 'name': 'Gamma', 'status': 'cannotRead'},
        ],
      },
    ]);
    expect(body['review'], {
      'ids': ['beta'],
      'sameAuthor': 0,
    });
    final failures = body['failures'] as Map;
    expect(failures['byReason'], [
      {'value': 'The server answered 404', 'count': 1},
    ]);
    expect(failures['byHost'], [
      {'value': 'files.example.org', 'count': 1},
    ]);

    final alpha = (body['items'] as List).first as Map;
    expect(alpha['gameModId'], 'alpha_mod');
    expect(alpha['idsFound'], ['alpha_mod']);
    expect((alpha['file'] as Map)['host'], 'example.com');
    expect((alpha['file'] as Map)['partial'], isTrue);
    expect((alpha['file'] as Map)['readReason'], 'new');
    final gamma = (body['items'] as List).last as Map;
    expect((gamma['file'] as Map)['result'], 'failed');
    expect((gamma['file'] as Map)['status'], 404);
  });

  test('filters by status, reason, host and search, while counts cover every mod', () async {
    writeCatalog();
    writeReport();
    writeModFiles();

    final review = await get('mod-files?status=review');
    expect(idsOf(review), ['beta']);
    expect((review['counts'] as Map)['total'], 3);

    expect(idsOf(await get('mod-files?reason=${Uri.encodeQueryComponent('The server answered 404')}')), ['gamma']);
    expect(idsOf(await get('mod-files?host=files.example.org')), ['gamma']);
    expect(idsOf(await get('mod-files?q=shared_id')), ['beta']);
    expect(idsOf(await get('mod-files?q=Something%20else')), ['beta']);
  });

  test('names sort by their letters, so punctuation at the start does not put a mod first', () async {
    writeCatalog();
    writeJson(p.join(dataDir, 'game-mod-ids-report.json'), {
      'builtAt': builtAt,
      'mods': [
        for (final (id, name) in [('alpha', 'Bravo'), ('beta', '!! OUTDATED !! Charlie'), ('gamma', '"Alpha"')])
          {'mod': id, 'name': name, 'status': 'notRead'},
      ],
      'sharedIds': <String, dynamic>{},
      'goneEntries': [],
    });
    expect(idsOf(await get('mod-files')), ['gamma', 'alpha', 'beta']);
  });

  test("the file's author is set beside the mod's, and mods to review whose file names the same author come first", () async {
    writeCatalog();
    writeJson(p.join(outputsDir, 'site', 'mods.json'), {
      'mods': [
        {'id': 'alpha', 'name': 'Alpha', 'authors': ['Histidine']},
        {'id': 'beta', 'name': 'Beta', 'authors': ['Someone Else']},
        {'id': 'gamma', 'name': 'Gamma', 'authors': ['Histidine']},
      ],
    });
    ModFileRecord record(String key, String author) => ModFileRecord(
          key: key,
          lastTry: ModFileTry(at: at, address: key, fileUrl: key, result: ReadResult.read, readerVersion: 1),
          good: ModFileRead(
            at: at,
            fileUrl: key,
            fileType: 'zip',
            fileName: p.url.basename(key),
            size: 1000,
            partial: true,
            bytesFetched: 300,
            modInfos: [ModInfoEntry(path: 'M/mod_info.json', id: '${p.url.basenameWithoutExtension(key)}_id', author: author, version: '1.2')],
          ),
        );
    writeJson(
      p.join(dataDir, 'mod-files.json'),
      ModFilesFile(files: {
        'https://example.com/beta.zip': record('https://example.com/beta.zip', 'Nobody'),
        'https://example.com/gamma.zip': record('https://example.com/gamma.zip', 'histidine_my'),
      }, mods: const {}).toMap(),
    );
    Map<String, dynamic> review(String id) => {
          'mod': id,
          'name': id[0].toUpperCase() + id.substring(1),
          'status': 'review',
          'fileKey': 'https://example.com/$id.zip',
          'reason': 'Nothing confirms this id',
          'modInfos': [
            // Gamma's file gives the mod's own name; Beta's gives another.
            {'path': 'M/mod_info.json', 'id': '${id}_id', 'name': id == 'gamma' ? 'Gamma' : 'Something else'},
          ],
        };
    writeJson(p.join(dataDir, 'game-mod-ids-report.json'), {
      'builtAt': builtAt,
      'mods': [
        review('beta'),
        review('gamma'),
        // Another mod going by the same name as Beta.
        {'mod': 'alpha', 'name': 'Beta', 'status': 'notRead'},
      ],
      'sharedIds': {
        'a_same': ['alpha', 'beta'],
        'z_different': ['beta', 'gamma'],
      },
      'goneEntries': [],
    });

    final body = await get('mod-files?status=review');
    expect(idsOf(body), ['gamma', 'beta']);
    final gamma = (body['items'] as List).first as Map;
    expect(gamma['authors'], ['Histidine']);
    expect(gamma['sameAuthor'], isTrue);
    expect((gamma['modInfos'] as List).single, {
      'path': 'M/mod_info.json',
      'id': 'gamma_id',
      'name': 'Gamma',
      'sameName': true,
      'author': 'histidine_my',
      'version': '1.2',
      'sameAuthor': true,
    });
    final beta = (body['items'] as List).last as Map;
    expect(beta.containsKey('sameAuthor'), isFalse);
    expect(((beta['modInfos'] as List).single as Map).containsKey('sameName'), isFalse);
    expect(((beta['modInfos'] as List).single as Map)['author'], 'Nobody');
    expect(body['review'], {
      'ids': ['beta', 'gamma'],
      'sameAuthor': 1,
    });

    // Groups whose mods go by different names come first.
    final shared = body['sharedIds'] as List;
    expect([for (final g in shared) (g as Map)['gameModId']], ['z_different', 'a_same']);
    expect([for (final g in shared) (g as Map)['sameName']], [false, true]);
    final mods = (shared.first as Map)['mods'] as List;
    expect((mods.first as Map)['authors'], ['Someone Else']);
    expect((mods.first as Map)['fileName'], 'beta.zip');
  });

  test('a report from an older build is marked out of date', () async {
    writeCatalog(lastUpdated: '2026-12-02T00:00:00.000Z');
    writeReport();
    expect((await get('mod-files'))['outOfDate'], isTrue);
  });

  test("a mod's answer carries its mod file part with the last reads and hand entry", () async {
    writeCatalog();
    writeReport();
    writeModFiles();
    writeJson(p.join(dataDir, 'game-mod-ids.json'), {
      'entries': [
        {'mod': 'alpha', 'gameModId': 'alpha_mod', 'checkedId': 'alpha_mod', 'on': '2026-11-30'},
      ],
    });

    final body = await get('mods/alpha');
    final modFile = body['modFile'] as Map;
    expect(modFile['status'], 'matched');
    expect(modFile['builtAt'], builtAt);
    expect((modFile['reads'] as List).single['ids'], ['alpha_mod']);
    expect((modFile['hand'] as Map)['gameModId'], 'alpha_mod');
    expect((modFile['modInfos'] as List).last['skipped'], 'Mac copy');
  });

  test('the Mods list shows the mod id and filters mods to check', () async {
    writeCatalog();
    writeReport();

    final body = await get('mods');
    final alpha = (body['items'] as List).firstWhere((row) => (row as Map)['id'] == 'alpha') as Map;
    expect(alpha['gameModId'], 'alpha_mod');
    expect(alpha['modFileStatus'], 'matched');
    expect((body['counts'] as Map)['modFileReview'], 1);
    expect(idsOf(await get('mods?modFile=review')), ['beta']);
    expect(idsOf(await get('mods?q=alpha_mod')), ['alpha']);
  });

  test('the search box finds a mod by its mod id, saying why', () async {
    writeCatalog();
    writeReport();

    final mods = (await get('search?q=alpha_mod'))['mods'] as Map;
    final first = (mods['items'] as List).first as Map;
    expect(first['id'], 'alpha');
    expect(first['detail'], 'mod id: alpha_mod');
  });
}
