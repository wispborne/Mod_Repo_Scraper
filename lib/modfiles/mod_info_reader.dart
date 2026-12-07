import 'dart:convert';
import 'dart:typed_data';

import 'mod_file_models.dart';
import 'starsector_json/starsector_json.dart';

/// Reads `mod_info.json` and Version Checker files out of their bytes.
class ModInfoReader {
  ModInfoReader._();

  static String _text(Uint8List bytes) {
    final text = utf8.decode(bytes, allowMalformed: true);
    return text.startsWith('﻿') ? text.substring(1) : text;
  }

  /// Reads [text] the way the game does (TriOS's port of it), then, when that
  /// fails, again with `//` and `/* */` comments taken out, which the game
  /// refuses but some authors write. Null when neither works.
  static Map<String, dynamic>? parse(String text) {
    for (final attempt in [() => parseStarsectorJson(text), () => parseStarsectorJson(stripJsonComments(text))]) {
      try {
        return attempt();
      } on Object {
        continue;
      }
    }
    return null;
  }

  /// A value as text: numbers and true/false as written, a version object
  /// (`{"major": 2, "minor": 0, "patch": 0}`) as "2.0.0". Null for nothing.
  static String? asText(Object? value) {
    if (value == null) return null;
    if (value is String) {
      final trimmed = value.trim();
      return trimmed.isEmpty ? null : trimmed;
    }
    if (value is num || value is bool) return value.toString();
    if (value is Map) {
      final parts = [
        for (final key in const ['major', 'minor', 'patch']) ?asText(value[key]),
      ];
      return parts.isEmpty ? null : parts.join('.');
    }
    return null;
  }

  static bool? _asBool(Object? value) {
    if (value is bool) return value;
    if (value is String) {
      final lower = value.trim().toLowerCase();
      if (lower == 'true') return true;
      if (lower == 'false') return false;
    }
    return null;
  }

  /// Reads one `mod_info.json` found at [path].
  static ModInfoEntry modInfo(String path, Uint8List bytes) {
    final text = _text(bytes);
    final parsed = parse(text);
    if (parsed == null) return _looseModInfo(path, text);
    final dependencies = <ModInfoDependency>[];
    if (parsed['dependencies'] case final List list) {
      for (final item in list) {
        if (item is Map) {
          final id = asText(item['id']);
          if (id == null) continue;
          dependencies.add(ModInfoDependency(id: id, name: asText(item['name']), version: asText(item['version'])));
        } else if (asText(item) case final id?) {
          dependencies.add(ModInfoDependency(id: id));
        }
      }
    }
    return ModInfoEntry(
      path: path,
      id: asText(parsed['id']),
      name: asText(parsed['name']),
      version: asText(parsed['version']),
      gameVersion: asText(parsed['gameVersion']),
      author: asText(parsed['author']),
      dependencies: dependencies,
      utility: _asBool(parsed['utility']),
      totalConversion: _asBool(parsed['totalConversion']),
    );
  }

  /// A file nothing can read: `id`, `name` and `version` picked out by
  /// pattern.
  static ModInfoEntry _looseModInfo(String path, String text) {
    String? pick(String key) {
      final match = RegExp('["\']?$key["\']?\\s*[:=]\\s*["\']([^"\'\\n]*)["\']').firstMatch(text);
      final value = match?.group(1)?.trim();
      return (value == null || value.isEmpty) ? null : value;
    }

    return ModInfoEntry(path: path, id: pick('id'), name: pick('name'), version: pick('version'), loose: true);
  }

  /// The `.version` paths named by a `version_files.csv`, each relative to the
  /// mod's folder. The first line is a heading.
  static List<String> versionFilePaths(Uint8List bytes) {
    final lines = const LineSplitter().convert(_text(bytes).replaceFirst('\uFEFF', ''));
    final paths = <String>[];
    for (final (i, line) in lines.indexed) {
      var cell = line.split(',').first.trim();
      if (cell.startsWith('"') && cell.endsWith('"') && cell.length >= 2) cell = cell.substring(1, cell.length - 1);
      if (cell.isEmpty || cell.startsWith('#')) continue;
      if (i == 0 && cell.toLowerCase().contains('version file')) continue;
      paths.add(cell.replaceAll(r'\', '/'));
    }
    return paths;
  }

  /// Reads one Version Checker file found at [path].
  static VersionFileEntry versionFile(String path, Uint8List bytes) {
    final parsed = parse(_text(bytes));
    if (parsed == null) return VersionFileEntry(path: path, fields: const {});
    // As TriOS reads it: digits and dots only, and none at all for "0".
    var threadId = asText(parsed['modThreadId'])?.replaceAll(RegExp(r'[^0-9.]'), '');
    if (threadId != null && threadId.replaceFirst(RegExp('^0+'), '').isEmpty) threadId = null;
    return VersionFileEntry(
      path: path,
      masterVersionFile: asText(parsed['masterVersionFile']),
      modThreadId: threadId,
      modNexusId: asText(parsed['modNexusId']),
      directDownloadURL: asText(parsed['directDownloadURL']),
      modVersion: asText(parsed['modVersion']),
      fields: parsed,
    );
  }

  /// True for a path whose file name is `mod_info.json`, in any case.
  static bool isModInfo(String path) => path.toLowerCase().split('/').last == 'mod_info.json';

  /// The `version_files.csv` belonging to a mod whose folder is [folder].
  static String versionCsvPath(String folder) => '${folder}data/config/version/version_files.csv';
}
