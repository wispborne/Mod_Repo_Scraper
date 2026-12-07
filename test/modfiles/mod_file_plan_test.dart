import 'package:mod_repo_scraper/modfiles/mod_file_models.dart';
import 'package:mod_repo_scraper/modfiles/mod_file_plan.dart';
import 'package:mod_repo_scraper/modfiles/mod_file_reader.dart';
import 'package:test/test.dart';

final _at = DateTime.utc(2026, 12, 1);

ModFileTry _try(String address, {ReadResult result = ReadResult.read, bool mayPass = false, int? version}) =>
    ModFileTry(
        at: _at,
        address: address,
        result: result,
        mayPass: mayPass,
        readerVersion: version ?? ModFileReader.version);

ModFileRead _good(String url) => ModFileRead(
    at: _at,
    fileUrl: url,
    fileType: 'zip',
    partial: true,
    bytesFetched: 100,
    size: 1000,
    etag: '"e1"',
    modInfos: const [ModInfoEntry(path: 'A/mod_info.json', id: 'a')]);

void main() {
  const url = 'https://x.example.com/a.zip';
  final downloads = ModFilePlan.downloadsOf([
    {'url': url, 'directUrl': url, 'type': 'direct'},
  ]);
  final key = downloads.toTry.single.key;
  final entry = ModFileModEntry(
      fileKey: key, addresses: [url], postFingerprints: const {'100': 'f1'}, reason: ReadReason.newMod, at: _at);

  ReadReason? due({ModFileModEntry? e, Map<String, String> fingerprints = const {'100': 'f1'}, ModFileRecord? record}) =>
      ModFilePlan.dueReason(
        entry: e,
        downloads: downloads,
        fingerprints: fingerprints,
        records: (k) => k == key ? record : null,
      );

  final goodRecord = ModFileRecord(key: key, lastTry: _try(url), good: _good(url));

  group('Due rules', () {
    test('a mod never read is due', () => expect(due(), ReadReason.newMod));
    test('nothing changed is not due', () => expect(due(e: entry, record: goodRecord), isNull));
    test('a changed post is due',
        () => expect(due(e: entry, fingerprints: const {'100': 'f2'}, record: goodRecord), ReadReason.postChanged));
    test('a changed address is due', () {
      final moved = entry.copyWith(addresses: ['https://x.example.com/old.zip']);
      expect(due(e: moved, record: goodRecord), ReadReason.addressChanged);
    });
    test('an older reader version is due', () {
      final old = goodRecord.copyWith(lastTry: _try(url, version: ModFileReader.version - 1));
      expect(due(e: entry, record: old), ReadReason.readerVersion);
    });
    group('a read made before every .version field was kept', () {
      const oldVersionFile = VersionFileEntry(path: 'A/a.version', modThreadId: '1');
      test('is due when the file was read in part', () {
        final old = goodRecord.copyWith(good: _good(url).copyWith(versionFiles: const [oldVersionFile]));
        expect(due(e: entry, record: old), ReadReason.readerVersion);
      });
      test('waits when the file had to be downloaded whole', () {
        final old = goodRecord.copyWith(good: _good(url).copyWith(partial: false, versionFiles: const [oldVersionFile]));
        expect(due(e: entry, record: old), isNull);
      });
      test('is not due once its fields are kept, even when the file could not be read', () {
        for (final fields in const [
          {'modThreadId': '1'},
          <String, dynamic>{},
        ]) {
          final read = goodRecord.copyWith(
              good: _good(url).copyWith(versionFiles: [VersionFileEntry(path: 'A/a.version', fields: fields)]));
          expect(due(e: entry, record: read), isNull);
        }
      });
    });
    test('a failure that may pass is tried again', () {
      final failed = ModFileRecord(key: key, lastTry: _try(url, result: ReadResult.failed, mayPass: true));
      expect(due(e: entry.copyWith(fileKey: null), record: failed), ReadReason.retry);
    });
    test('a lasting failure waits for a change', () {
      final failed = ModFileRecord(key: key, lastTry: _try(url, result: ReadResult.failed));
      expect(due(e: ModFileModEntry(addresses: [url], postFingerprints: const {'100': 'f1'}, reason: ReadReason.newMod, at: _at), record: failed),
          isNull);
    });
  });

  group('One-byte check', () {
    final good = _good(url);
    test('same ETag and size is the same file', () => expect(ModFilePlan.sameFile(good, etag: '"e1"', size: 1000), isTrue));
    test('a different size is a new file', () => expect(ModFilePlan.sameFile(good, etag: '"e1"', size: 1001), isFalse));
    test('a host that says nothing proves nothing', () => expect(ModFilePlan.sameFile(good), isFalse));
  });

  group('Downloads to try', () {
    test('a TriOS link is read through its file, and Discord attachments are passed over', () {
      final plan = ModFilePlan.downloadsOf([
        {'url': 'https://cdn.discordapp.com/attachments/1/2/mod.zip?ex=1', 'type': 'direct'},
        {
          'url': 'https://trilink.wispborne.com/open.html?mod=${Uri.encodeComponent('{"url":"https://x/m.zip","id":"m"}')}',
          'type': 'trios',
        },
        {'url': 'https://a/1.zip', 'type': 'direct'},
        {'url': 'https://a/2.zip', 'type': 'direct'},
        {'url': 'https://a/3.zip', 'type': 'direct'},
      ]);
      expect(plan.addresses, ['https://x/m.zip', 'https://a/1.zip', 'https://a/2.zip']);
      expect(plan.triosId, 'm');
      expect(plan.toTry.first.foundBy, FoundBy.triosLink);
      expect(plan.passedOver.values.single, 'Discord attachment');
    });
  });

  group('Read history', () {
    ModReadHistoryItem item(String fileKey, List<String> ids, {int size = 10}) =>
        ModReadHistoryItem(at: _at, fileKey: fileKey, size: size, ids: ids);

    test('the same file read again adds nothing', () {
      final e = entry.copyWith(reads: [item('k', ['a'])]);
      expect(e.withRead(item('k', ['a'])), hasLength(1));
    });
    test('a new id goes first', () {
      final e = entry.copyWith(reads: [item('k', ['foo'])]);
      expect(e.withRead(item('k', ['foo_core'])).map((r) => r.ids.single), ['foo_core', 'foo']);
    });
    test('only five are kept', () {
      var e = entry;
      for (var i = 0; i < 7; i++) {
        e = e.copyWith(reads: e.withRead(item('k$i', ['a'])));
      }
      expect(e.reads, hasLength(5));
      expect(e.reads.first.fileKey, 'k6');
    });
  });
}
