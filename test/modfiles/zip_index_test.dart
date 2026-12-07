import 'dart:convert';
import 'dart:typed_data';

import 'package:mod_repo_scraper/modfiles/zip_index.dart';
import 'package:test/test.dart';

import 'zip_builder.dart';

void main() {
  const modInfo = '{"id": "adversary", "name": "Adversary", "version": "1.0"}';

  Future<String> readNamed(Uint8List zip, String name) async {
    final source = MemoryByteSource(zip);
    final index = await ZipIndex.read(source);
    final entry = index.entries.firstWhere((e) => e.name == name);
    return utf8.decode(await ZipIndex.readEntry(source, entry));
  }

  test('reads the file list and a deflated entry', () async {
    final zip = buildZip({'Adversary/mod_info.json': modInfo, 'Adversary/jars/a.jar': 'x' * 5000});
    final index = await ZipIndex.read(MemoryByteSource(zip));
    expect(index.entries.map((e) => e.name), ['Adversary/mod_info.json', 'Adversary/jars/a.jar']);
    expect(await readNamed(zip, 'Adversary/mod_info.json'), modInfo);
  });

  test('reads a stored entry', () async {
    final zip = buildZip({'a/mod_info.json': modInfo}, deflate: false);
    expect(await readNamed(zip, 'a/mod_info.json'), modInfo);
  });

  test('finds the end record behind a long comment', () async {
    final zip = buildZip({'a/mod_info.json': modInfo}, comment: 'c' * 10000);
    expect(await readNamed(zip, 'a/mod_info.json'), modInfo);
  });

  test('reads a zip64 file', () async {
    final zip = buildZip({'a/mod_info.json': modInfo, 'b/x.txt': 'y'}, zip64: true, padBefore: 100);
    final index = await ZipIndex.read(MemoryByteSource(zip));
    expect(index.entries.first.localHeaderOffset, 100);
    expect(await readNamed(zip, 'a/mod_info.json'), modInfo);
  });

  test('fetches only the end and the entry from a big zip', () async {
    final zip = buildZip({'a/mod_info.json': modInfo, 'a/big.bin': 'z' * 200000}, deflate: false);
    final source = MemoryByteSource(zip);
    final index = await ZipIndex.read(source);
    await ZipIndex.readEntry(source, index.entries.first);
    expect(source.bytesFetched, lessThan(10000));
  });

  test('lists Mac junk entries like any other', () async {
    final zip = buildZip({
      'Exerelin_0.644/mod_info.json': modInfo,
      '__MACOSX/Exerelin_0.644/._mod_info.json': 'junk',
    });
    final index = await ZipIndex.read(MemoryByteSource(zip));
    expect(index.entries, hasLength(2));
  });

  test('refuses an entry bigger than the cap', () async {
    final zip = buildZip({'a/mod_info.json': 'x' * 3000});
    final source = MemoryByteSource(zip);
    final index = await ZipIndex.read(source);
    expect(() => ZipIndex.readEntry(source, index.entries.first, cap: 1000), throwsA(isA<ZipReadException>()));
  });

  test('says when a file is not a zip', () async {
    expect(() => ZipIndex.read(MemoryByteSource(Uint8List.fromList(List.filled(5000, 7)))),
        throwsA(isA<ZipReadException>()));
  });
}
