import 'dart:convert';
import 'dart:io';

import 'package:mod_repo_scraper/modfiles/json_file.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  late Directory dir;

  setUp(() async => dir = await Directory.systemTemp.createTemp('json-file-test'));
  tearDown(() async => dir.delete(recursive: true));

  test('many saves of one file at once all finish, and the last one asked for wins', () async {
    // Reads of several hosts at once can save the same file together. On
    // Windows the second rename used to fail while the first was going.
    final file = File(p.join(dir.path, 'download-page-picks.json'));
    await Future.wait([
      for (var i = 0; i < 20; i++) writeJsonAtomically(file, {'save': i}),
    ]);
    expect(jsonDecode(file.readAsStringSync()), {'save': 19});
    expect(File('${file.path}.tmp').existsSync(), isFalse);
  });
}
