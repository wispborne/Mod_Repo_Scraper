import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:synchronized/synchronized.dart';

/// A saved file that exists but cannot be read. The job stops before writing
/// anything, so the file is never written over by an empty one.
class UnreadableFile implements Exception {
  final String path;
  final Object cause;
  const UnreadableFile(this.path, this.cause);

  @override
  String toString() => 'Unable to read $path: $cause';
}

/// Reads a JSON object from [file]. Null when the file does not exist; throws
/// [UnreadableFile] when it exists but is not a JSON object.
Map<String, dynamic>? readJsonObject(File file) {
  if (!file.existsSync()) return null;
  try {
    final decoded = jsonDecode(file.readAsStringSync());
    if (decoded is Map<String, dynamic>) return decoded;
    throw const FormatException('not a JSON object');
  } on FormatException catch (e) {
    throw UnreadableFile(file.path, e.message);
  } on FileSystemException catch (e) {
    throw UnreadableFile(file.path, e.message);
  }
}

/// One lock per file, so two saves of the same file take turns. Reads of
/// several hosts at once can finish together, and on Windows a second rename
/// over a file the first is still renaming fails.
final Map<String, Lock> _fileLocks = {};

/// Writes [json] to a `.tmp` file beside [file] and renames it over [file],
/// so a run that dies part-way never leaves half a file. Saves of the same
/// file run one after another, in the order they were asked for.
Future<void> writeJsonAtomically(File file, Object json) {
  final text = const JsonEncoder.withIndent('  ').convert(json);
  final lock = _fileLocks.putIfAbsent(p.canonicalize(file.path), Lock.new);
  return lock.synchronized(() async {
    file.parent.createSync(recursive: true);
    final temp = File('${file.path}.tmp');
    await temp.writeAsString(text, flush: true);
    await temp.rename(file.path);
  });
}
