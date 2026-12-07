import 'dart:io';

import 'package:path/path.dart' as p;

import 'json_file.dart';
import 'mod_file_models.dart';

/// `<qb_data_path>/mod-files.json`: what was read from each mod file, and
/// what was true of each mod when its file was last read.
///
/// A missing file is empty. A file that exists but cannot be read throws
/// [UnreadableFile], so the job stops before anything is fetched and the
/// file is never written over by an empty one.
class ModFileStore {
  static const String fileName = 'mod-files.json';

  final File file;
  final Map<String, ModFileRecord> files;
  final Map<String, ModFileModEntry> mods;

  ModFileStore._(this.file, this.files, this.mods);

  /// An empty store that saves to [file], for tests.
  ModFileStore.empty(this.file)
      : files = {},
        mods = {};

  factory ModFileStore.load(String dataPath) {
    final file = File(p.join(dataPath, fileName));
    final json = readJsonObject(file);
    if (json == null) return ModFileStore.empty(file);
    try {
      final saved = ModFilesFileMapper.fromMap(json);
      return ModFileStore._(file, Map.of(saved.files), Map.of(saved.mods));
    } on Object catch (e) {
      throw UnreadableFile(file.path, e);
    }
  }

  /// Records a try. A failed try changes only the last try; the last good
  /// read stays as it was.
  ModFileRecord recordTry(String key, ModFileTry attempt, ModFileRead? read) {
    final old = files[key];
    final record = ModFileRecord(key: key, lastTry: attempt, good: read ?? old?.good);
    files[key] = record;
    return record;
  }

  Future<void> save() => writeJsonAtomically(file, ModFilesFile(files: files, mods: mods).toMap());
}
