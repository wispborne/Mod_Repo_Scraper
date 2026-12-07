import 'dart:convert';
import 'dart:io';

import 'package:mod_repo_scraper/catalog/download_key.dart';
import 'package:mod_repo_scraper/catalog/game_mod_ids.dart';
import 'package:mod_repo_scraper/catalog/mod_catalog.dart';
import 'package:mod_repo_scraper/bot/scraper/scraped_mod.dart';
import 'package:mod_repo_scraper/modfiles/json_file.dart';
import 'package:mod_repo_scraper/modfiles/mod_file_models.dart';
import 'package:mod_repo_scraper/site/catalog_extras.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

final _at = DateTime.utc(2026, 12, 1);

/// A mod's file, read, holding [infos] and [versions].
({Map<String, ModFileRecord> files, ModFileModEntry entry}) _read(
  String key,
  List<ModInfoEntry> infos, {
  List<VersionFileEntry> versions = const [],
  String? triosId,
}) {
  final read = ModFileRead(
    at: _at,
    fileUrl: 'https://example.com/$key.zip',
    fileType: 'zip',
    partial: true,
    bytesFetched: 1000,
    modInfos: infos,
    versionFiles: versions,
  );
  return (
    files: {
      key: ModFileRecord(
        key: key,
        lastTry: ModFileTry(at: _at, address: 'https://example.com/$key.zip', result: ReadResult.read, readerVersion: 1),
        good: read,
      ),
    },
    entry: ModFileModEntry(
      fileKey: key,
      addresses: ['https://example.com/$key.zip'],
      reason: ReadReason.newMod,
      at: _at,
      triosId: triosId,
    ),
  );
}

GameModIds _ids(Map<String, ({Map<String, ModFileRecord> files, ModFileModEntry entry})> reads,
    {Map<String, GameModIdHandEntry> hand = const {}}) {
  final files = <String, ModFileRecord>{};
  for (final read in reads.values) {
    files.addAll(read.files);
  }
  return GameModIds(
    files: files,
    readMods: {for (final MapEntry(:key, :value) in reads.entries) key: value.entry},
    hand: GameModIdHandEntries(File('unused'), Map.of(hand)),
  );
}

void main() {
  group('which mod_info.json is the mod\'s', () {
    test('a Mac copy is skipped', () {
      final ids = _ids({
        'nexerelin': _read('exerelin', const [
          ModInfoEntry(path: 'Exerelin_0.644/mod_info.json', id: 'nexerelin', name: 'Nexerelin'),
          ModInfoEntry(path: '__MACOSX/Exerelin_0.644/._mod_info.json'),
        ]),
      });
      final decision = ids.decideOne(const GameModIdSubject(id: 'nexerelin', name: 'Nexerelin'));
      expect(decision.status, GameModIdStatus.matched);
      expect(decision.gameModId, 'nexerelin');
      expect(decision.modInfos.last.skipped, GameModIds.macCopy);
    });

    test('language folders inside a mod are skipped', () {
      final ids = _ids({
        'automated-commands': _read('ac', const [
          ModInfoEntry(path: 'AutomatedCommands/mod_info.json', id: 'automatedcommands', name: 'Automated Commands'),
          ModInfoEntry(path: 'AutomatedCommands/locality/english/mod_info.json', id: 'automatedcommands', name: 'x'),
          ModInfoEntry(path: 'AutomatedCommands/locality/chinese/mod_info.json', id: 'automatedcommands', name: 'y'),
        ]),
      });
      final decision = ids.decideOne(const GameModIdSubject(id: 'automated-commands', name: 'Automated Commands'));
      expect(decision.status, GameModIdStatus.matched);
      expect(decision.gameModId, 'automatedcommands');
      expect([for (final info in decision.modInfos) info.skipped],
          [null, GameModIds.insideAnother, GameModIds.insideAnother]);
    });

    test('a file with two mods gives the one whose name matches', () {
      final ids = _ids({
        'arma-armatura': _read('armaa', const [
          ModInfoEntry(path: 'armaa/mod_info.json', id: 'armaa', name: 'Arma Armatura'),
          ModInfoEntry(path: 'armaa_anime/mod_info.json', id: 'armaa_anime', name: 'Arma Armatura Anime Portraits'),
        ]),
      });
      final decision = ids.decideOne(const GameModIdSubject(id: 'arma-armatura', name: 'Arma Armatura'));
      expect(decision.status, GameModIdStatus.matched);
      expect(decision.gameModId, 'armaa');
    });

    test('a pack the catalog splits gives each mod its own', () {
      const infos = [
        ModInfoEntry(path: 'HorribleWeapons/mod_info.json', id: 'horrible_weapons', name: 'Starsector HORRIBLE WEAPONS pack'),
        ModInfoEntry(path: 'FringeWorlds/mod_info.json', id: 'fringe_worlds', name: 'Starsector PROCGEN overhaul Fringe Worlds'),
        ModInfoEntry(path: 'FeverDreamCore/mod_info.json', id: 'fever_dream_core', name: 'Fever Dream Core'),
      ];
      final ids = _ids({
        'horrible': _read('fever', infos),
        'fringe': _read('fever', infos),
      });
      expect(ids.decideOne(const GameModIdSubject(id: 'horrible', name: 'Starsector HORRIBLE WEAPONS pack')).gameModId,
          'horrible_weapons');
      expect(
          ids.decideOne(const GameModIdSubject(id: 'fringe', name: 'Starsector PROCGEN overhaul Fringe Worlds')).gameModId,
          'fringe_worlds');
    });

    test('two that both match go to review', () {
      final ids = _ids({
        'x': _read('x', const [
          ModInfoEntry(path: 'a/mod_info.json', id: 'adversary', name: 'Adversary'),
          ModInfoEntry(path: 'b/mod_info.json', id: 'adversary_lite', name: 'Adversary'),
        ]),
      });
      final decision = ids.decideOne(const GameModIdSubject(id: 'x', name: 'Adversary'));
      expect(decision.status, GameModIdStatus.review);
      expect(decision.reason, GameModIds.severalMatch);
      expect(decision.gameModId, isNull);
      expect(decision.modInfos, hasLength(2));
    });
  });

  group('checks', () {
    test('names agree', () {
      final ids = _ids({
        'adjustable-s-mods': _read('asm', const [
          ModInfoEntry(path: 'AdjustableSMods/mod_info.json', id: 'adjustablesmods', name: 'Adjustable S-Mods'),
        ]),
      });
      final decision = ids.decideOne(const GameModIdSubject(id: 'adjustable-s-mods', name: 'Adjustable S-Mods'));
      expect(decision.gameModId, 'adjustablesmods');
      expect(decision.checkedBy, GameModIdCheck.name);
    });

    test('names differ but the Version Checker file names the forum topic', () {
      final ids = _ids({
        'xiii': _read('xiii', const [
          ModInfoEntry(path: 'XIII/mod_info.json', id: 'kfp_port_xiii', name: 'Portraits - XIII Battlegroup'),
        ], versions: const [
          VersionFileEntry(path: 'XIII/data/config/xiii.version', modThreadId: '0025912'),
        ]),
      });
      final decision = ids.decideOne(const GameModIdSubject(
          id: 'xiii', name: '13th Battlegroup Player Portraits', forumTopics: {'25912'}));
      expect(decision.status, GameModIdStatus.matched);
      expect(decision.gameModId, 'kfp_port_xiii');
      expect(decision.checkedBy, GameModIdCheck.forumTopic);
    });

    test('a TriOS link with a different id goes to review', () {
      final ids = _ids({
        'ctt': _read('ctt', const [
          ModInfoEntry(path: 'CTT/mod_info.json', id: 'colony_threats_tweaks', name: 'Colony Threats Tweaks'),
        ], triosId: '35899'),
      });
      final decision = ids.decideOne(const GameModIdSubject(id: 'ctt', name: 'Colony Threats Tweaks'));
      expect(decision.status, GameModIdStatus.review);
      expect(decision.reason, GameModIds.triosDiffers);
      expect(decision.fileId, 'colony_threats_tweaks');
      expect(decision.triosId, '35899');
      expect(decision.gameModId, isNull);
    });

    test('nothing agrees: review with no id', () {
      final ids = _ids({
        'political-map': _read('kmu', const [ModInfoEntry(path: 'KMU/mod_info.json', id: 'kmu', name: 'KMU')]),
      });
      final decision = ids.decideOne(const GameModIdSubject(id: 'political-map', name: 'Political Map'));
      expect(decision.status, GameModIdStatus.review);
      expect(decision.reason, GameModIds.nothingConfirms);
      expect(decision.gameModId, isNull);
      expect(decision.fileId, 'kmu');
    });

    test('a TriOS link alone gives the id when the file was not read', () {
      final ids = GameModIds(
        files: {
          'k': ModFileRecord(
            key: 'k',
            lastTry: ModFileTry(at: _at, address: 'a', result: ReadResult.failed, reason: 'Timed out', readerVersion: 1),
          ),
        },
        readMods: {
          'm': ModFileModEntry(addresses: const ['a'], reason: ReadReason.newMod, at: _at, triosId: 'some_mod'),
        },
        hand: GameModIdHandEntries(File('unused')),
      );
      final decision = ids.decideOne(const GameModIdSubject(id: 'm', name: 'Some Mod'));
      expect(decision.status, GameModIdStatus.matched);
      expect(decision.gameModId, 'some_mod');
      expect(decision.checkedBy, GameModIdCheck.triosLink);
    });

    test('a failed later try keeps the good read and says why', () {
      final read = _read('k', const [ModInfoEntry(path: 'A/mod_info.json', id: 'alpha', name: 'Alpha')]);
      final failed = read.files['k']!.copyWith(
          lastTry: ModFileTry(
              at: _at.add(const Duration(days: 1)),
              address: 'a',
              result: ReadResult.failed,
              reason: 'Status 503',
              readerVersion: 1));
      final ids = GameModIds(files: {'k': failed}, readMods: {'alpha': read.entry}, hand: GameModIdHandEntries(File('x')));
      final decision = ids.decideOne(const GameModIdSubject(id: 'alpha', name: 'Alpha'));
      expect(decision.status, GameModIdStatus.matched);
      expect(decision.gameModId, 'alpha');
      expect(decision.lastFailure, 'Status 503');
    });

    test('statuses with nothing read', () {
      final ids = GameModIds(
        files: {
          downloadKey('https://e.com/a.zip')!: ModFileRecord(
            key: downloadKey('https://e.com/a.zip')!,
            lastTry: ModFileTry(
                at: _at, address: 'https://e.com/a.zip', result: ReadResult.noModInfo, reason: 'No mod_info.json', readerVersion: 1),
          ),
        },
        readMods: {
          'none': ModFileModEntry(reason: ReadReason.newMod, at: _at),
          'empty': ModFileModEntry(addresses: const ['https://e.com/a.zip'], reason: ReadReason.newMod, at: _at),
          'broken': ModFileModEntry(
              addresses: const ['https://e.com/b.zip'], reason: ReadReason.newMod, at: _at, skipped: const {'https://e.com/b.zip': 'Status 404'}),
        },
        hand: GameModIdHandEntries(File('x')),
      );
      expect(ids.decideOne(const GameModIdSubject(id: 'none', name: 'N')).status, GameModIdStatus.noDownload);
      expect(ids.decideOne(const GameModIdSubject(id: 'empty', name: 'E')).status, GameModIdStatus.noModInfo);
      final broken = ids.decideOne(const GameModIdSubject(id: 'broken', name: 'B'));
      expect(broken.status, GameModIdStatus.cannotRead);
      expect(broken.reason, 'Status 404');
      expect(ids.decideOne(const GameModIdSubject(id: 'unread', name: 'U')).status, GameModIdStatus.notRead);
    });
  });

  group('hand entries', () {
    final kmu = _read('kmu', const [ModInfoEntry(path: 'KMU/mod_info.json', id: 'kmu', name: 'KMU')]);

    test('an entry wins over a name that does not agree', () {
      final ids = _ids({
        'citadel': _read('citadel', const [
          ModInfoEntry(path: 'Citadel/mod_info.json', id: 'Citadel', name: 'Citadel Conglomerate'),
        ]),
      }, hand: {
        'citadel': const GameModIdHandEntry(mod: 'citadel', gameModId: 'Citadel', on: '2026-12-01'),
      });
      final decision = ids.decideOne(const GameModIdSubject(id: 'citadel', name: 'Citadel Fleet'));
      expect(decision.status, GameModIdStatus.handEntry);
      expect(decision.gameModId, 'Citadel');
      expect(decision.checkedBy, GameModIdCheck.handEntry);
    });

    test('an entry with null publishes no id and does not go to review', () {
      final ids = _ids({'political-map': kmu}, hand: {
        'political-map': const GameModIdHandEntry(mod: 'political-map', on: '2026-12-01'),
      });
      final decision = ids.decideOne(const GameModIdSubject(id: 'political-map', name: 'Political Map'));
      expect(decision.status, GameModIdStatus.handEntry);
      expect(decision.gameModId, isNull);
    });

    test('a new checked id that differs keeps the entry and goes to review, until kept', () {
      final read = _read('new', const [ModInfoEntry(path: 'M/mod_info.json', id: 'new_id', name: 'My Mod')]);
      final subject = const GameModIdSubject(id: 'my-mod', name: 'My Mod');

      final differs = _ids({'my-mod': read}, hand: {
        'my-mod': const GameModIdHandEntry(mod: 'my-mod', gameModId: 'old_id', on: '2026-11-01'),
      }).decideOne(subject);
      expect(differs.status, GameModIdStatus.review);
      expect(differs.reason, GameModIds.entryDiffers);
      expect(differs.gameModId, 'old_id');
      expect(differs.checkedId, 'new_id');

      // "Keep mine" saves the checked id beside the entry.
      final kept = _ids({'my-mod': read}, hand: {
        'my-mod': const GameModIdHandEntry(mod: 'my-mod', gameModId: 'old_id', checkedId: 'new_id', on: '2026-12-01'),
      }).decideOne(subject);
      expect(kept.status, GameModIdStatus.handEntry);
      expect(kept.gameModId, 'old_id');
      expect(kept.reason, isNull);
    });
  });

  test('a shared id is published for both mods and listed, and gone entries are listed', () {
    const infos = [ModInfoEntry(path: 'KR/mod_info.json', id: 'kadur_remnant', name: 'Kadur Remnant')];
    final ids = _ids({
      'kadur-remnant': _read('kr-old', infos),
      'kadur-remnant-2': _read('kr-new', infos),
    }, hand: {
      'gone-mod': const GameModIdHandEntry(mod: 'gone-mod', gameModId: 'gone', on: '2026-12-01'),
    });
    final report = ids.decide(const [
      GameModIdSubject(id: 'kadur-remnant', name: 'Kadur Remnant'),
      GameModIdSubject(id: 'kadur-remnant-2', name: 'Kadur Remnant'),
    ], builtAt: _at);
    expect(report.published, {'kadur-remnant': 'kadur_remnant', 'kadur-remnant-2': 'kadur_remnant'});
    expect(report.sharedIds, {
      'kadur_remnant': ['kadur-remnant', 'kadur-remnant-2'],
    });
    expect([for (final entry in report.goneEntries) entry.mod], ['gone-mod']);
    final map = jsonDecode(jsonEncode(report.toMap())) as Map;
    expect(map['builtAt'], _at.toIso8601String());
  });

  group('the hand entries file', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('game_mod_ids'));
    tearDown(() => dir.deleteSync(recursive: true));

    test('missing is empty, saved is read back', () async {
      final hands = GameModIdHandEntries.read(dir.path);
      expect(hands.entries, isEmpty);
      hands.entries['a'] = const GameModIdHandEntry(mod: 'a', gameModId: 'alpha', checkedId: 'al', on: '2026-12-01');
      hands.entries['b'] = const GameModIdHandEntry(mod: 'b', on: '2026-12-02');
      await hands.save();
      final again = GameModIdHandEntries.read(dir.path);
      expect(again['a']!.gameModId, 'alpha');
      expect(again['a']!.checkedId, 'al');
      expect(again['b']!.gameModId, isNull);
      expect(File(p.join(dir.path, '${GameModIdHandEntries.fileName}.tmp')).existsSync(), isFalse);
    });

    test('unreadable throws', () {
      File(p.join(dir.path, GameModIdHandEntries.fileName)).writeAsStringSync('{not json');
      expect(() => GameModIdHandEntries.read(dir.path), throwsA(isA<UnreadableFile>()));
    });
  });

  test('gameModId is written into the catalog record and read back', () {
    const mod = CatalogMod(id: 'adversary', mod: ScrapedMod(name: 'Adversary'), gameModId: 'adversary');
    final map = mod.toMap();
    expect(map['gameModId'], 'adversary');
    final back = CatalogMod.fromMap(jsonDecode(jsonEncode(map)) as Map<String, dynamic>);
    expect(back.gameModId, 'adversary');
    expect(back.mod.name, 'Adversary');
    expect(const CatalogMod(id: 'x', mod: ScrapedMod(name: 'X')).toMap().containsKey('gameModId'), isFalse);
  });
  test('the extras read what the matched mod_info.json says', () async {
    final dir = Directory.systemTemp.createTempSync('mod_files_extras');
    addTearDown(() => dir.deleteSync(recursive: true));
    final read = _read('k', const [
      ModInfoEntry(
        path: 'Adv/mod_info.json',
        id: 'adversary',
        name: 'Adversary',
        version: '1.2',
        gameVersion: '0.98a',
        dependencies: [ModInfoDependency(id: 'lw_lazylib', name: 'LazyLib')],
      ),
      ModInfoEntry(path: '__MACOSX/Adv/._mod_info.json'),
    ], versions: const [
      VersionFileEntry(path: 'Adv/adv.version', masterVersionFile: 'https://e.com/adv.version'),
    ]);
    File(p.join(dir.path, 'mod-files.json'))
        .writeAsStringSync(jsonEncode(ModFilesFile(files: read.files, mods: {'adversary': read.entry}).toMap()));
    final ids = _ids({'adversary': read}, hand: {
      'hand': const GameModIdHandEntry(mod: 'hand', gameModId: 'hand_id', on: '2026-12-01'),
    });
    ids
        .decide(const [GameModIdSubject(id: 'adversary', name: 'Adversary'), GameModIdSubject(id: 'hand', name: 'Hand')],
            builtAt: _at)
        .write(dir.path);

    final modFiles = readModFilesForExtras(dir.path);
    expect(modFiles.keys, ['adversary']);
    final file = modFiles['adversary']!;
    expect(file.version, '1.2');
    expect(file.gameVersion, '0.98a');
    expect(file.versionFileUrl, 'https://e.com/adv.version');
    expect(file.dependencies!.single.id, 'lw_lazylib');
  });
}
