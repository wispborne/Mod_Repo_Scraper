import 'dart:convert';
import 'dart:typed_data';

import 'package:mod_repo_scraper/modfiles/mod_file_models.dart';
import 'package:mod_repo_scraper/modfiles/mod_info_reader.dart';
import 'package:mod_repo_scraper/modfiles/seven_zip.dart';
import 'package:test/test.dart';

Uint8List bytes(String text) => Uint8List.fromList(utf8.encode(text));

void main() {
  group('mod_info.json', () {
    test('a version object becomes text', () {
      final info = ModInfoReader.modInfo(
          'a/mod_info.json', bytes('{"id": "x", "version": {"major": 8, "minor": 0, "patch": 0}}'));
      expect(info.version, '8.0.0');
      expect(info.loose, isFalse);
    });

    test('a # comment and a trailing comma are read in full', () {
      final info = ModInfoReader.modInfo('a/mod_info.json', bytes('''
{
  # The mod's id
  "id": "adjustablesmods",
  "name": "Adjustable S-Mods",
  "gameVersion": "0.98a-RC8",
}'''));
      expect(info.id, 'adjustablesmods');
      expect(info.name, 'Adjustable S-Mods');
      expect(info.gameVersion, '0.98a-RC8');
      expect(info.loose, isFalse);
    });

    test('words without quotes, a byte order mark and // comments', () {
      final info = ModInfoReader.modInfo(
          'a/mod_info.json', bytes('﻿{id: my_mod, // a comment\n name: My Mod, utility: "true"}'));
      expect(info.id, 'my_mod');
      expect(info.name, 'My Mod');
      expect(info.utility, isTrue);
      expect(info.loose, isFalse);
    });

    test('dependencies keep their id, name and version', () {
      final info = ModInfoReader.modInfo('a/mod_info.json', bytes('''
{"id": "x", "dependencies": [
  {"id": "lw_lazylib", "name": "LazyLib", "version": {"major": 3}},
  {"id": "MagicLib"}
]}'''));
      expect(info.dependencies.map((d) => d.id), ['lw_lazylib', 'MagicLib']);
      expect(info.dependencies.first.name, 'LazyLib');
      expect(info.dependencies.first.version, '3');
    });

    test('a broken file is read loosely by pattern', () {
      final info = ModInfoReader.modInfo('a/mod_info.json', bytes('{"id": "broken", "name": "Broken" "version": "1"'));
      expect(info.id, 'broken');
      expect(info.name, 'Broken');
      expect(info.loose, isTrue);
    });
  });

  group('Version Checker files', () {
    test('the csv names the .version files after its heading', () {
      expect(ModInfoReader.versionFilePaths(bytes('version file\ndata/config/version/mod.version\n')),
          ['data/config/version/mod.version']);
    });

    test('reads the five fields, with the thread id as TriOS reads it', () {
      final entry = ModInfoReader.versionFile('a/x.version', bytes('''
{
  "masterVersionFile": "https://raw.githubusercontent.com/x/y/master/x.version",
  "modName": "Absolute Movement",
  "modThreadId": "0031467", // a comment the game would refuse
  "modVersion": {"major": 1, "minor": 1, "patch": 0},
  "directDownloadURL": "https://github.com/x/y/releases/latest/download/x.zip"
}'''));
      expect(entry.masterVersionFile, 'https://raw.githubusercontent.com/x/y/master/x.version');
      expect(entry.modThreadId, '0031467');
      expect(entry.modVersion, '1.1.0');
      expect(entry.directDownloadURL, 'https://github.com/x/y/releases/latest/download/x.zip');
    });

    test('every field is kept as the file gives it, including ones Version Checker does not define', () {
      final entry = ModInfoReader.versionFile('a/x.version', bytes('''
{
  "masterVersionFile": "https://example.com/x.version",
  "modName": "Absolute Movement",
  "modThreadId": 31467,
  "modVersion": {"major": 1, "minor": 1, "patch": "0a"},
  "changelogURL": "https://example.com/changelog.txt",
  "someNewField": [1, "two"],
}'''));
      expect(entry.fields, {
        'masterVersionFile': 'https://example.com/x.version',
        'modName': 'Absolute Movement',
        'modThreadId': 31467,
        'modVersion': {'major': 1, 'minor': 1, 'patch': '0a'},
        'changelogURL': 'https://example.com/changelog.txt',
        'someNewField': [1, 'two'],
      });
      // And it survives a save and a load.
      expect(VersionFileEntryMapper.fromMap(entry.toMap()).fields, entry.fields);
    });

    test('a file that cannot be read keeps no fields, and says so', () {
      expect(ModInfoReader.versionFile('a/x.version', bytes('not json at all {')).fields, isEmpty);
    });

    test('a thread id of 0 is no thread id', () {
      expect(ModInfoReader.versionFile('a/x.version', bytes('{"modThreadId": "00"}')).modThreadId, isNull);
    });
  });

  test('7-Zip listings are parsed', () {
    final entries = SevenZip.parseListing('''
7-Zip 23.01

Listing archive: x.7z

--
Path = x.7z
Type = 7z

----------
Path = Audio Plus
Folder = +
Size = 0

Path = Audio Plus\\mod_info.json
Folder = -
Size = 412
''');
    expect(entries.map((e) => e.path), ['Audio Plus', 'Audio Plus/mod_info.json']);
    expect(entries.first.isFolder, isTrue);
    expect(entries.last.size, 412);
  });
}
