import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// 7-Zip could not be run.
class SevenZipMissing implements Exception {
  @override
  String toString() => '7-Zip not installed';
}

/// 7-Zip ran but could not read the archive.
class SevenZipFailed implements Exception {
  final String reason;
  const SevenZipFailed(this.reason);

  @override
  String toString() => reason;
}

/// One file in an archive, as 7-Zip lists it.
class SevenZipEntry {
  final String path;
  final int? size;
  final bool isFolder;

  const SevenZipEntry({required this.path, this.size, this.isFolder = false});
}

/// Lists archives and reads single files out of them with 7-Zip, into memory.
/// Nothing is unpacked to disk: a path inside an archive is only ever passed
/// to 7-Zip as text, never used as a path here.
class SevenZip {
  final String program;

  const SevenZip(this.program);

  /// True when [program] can be run.
  Future<bool> isInstalled() async {
    try {
      final result = await Process.run(program, const ['i'], stdoutEncoding: null);
      return result.exitCode == 0 || result.exitCode == 7 || result.exitCode == 1 || result.exitCode == 2;
    } on ProcessException {
      return false;
    }
  }

  /// Lists every file in [archive].
  Future<List<SevenZipEntry>> list(File archive) async {
    ProcessResult result;
    try {
      result = await Process.run(program, ['l', '-slt', '-sccUTF-8', '-pnone', archive.path],
          stdoutEncoding: utf8, stderrEncoding: utf8);
    } on ProcessException {
      throw SevenZipMissing();
    }
    if (result.exitCode != 0) {
      throw SevenZipFailed('7-Zip could not list the archive: ${_firstLine(result.stderr as String)}');
    }
    return parseListing(result.stdout as String);
  }

  /// Parses the output of `7z l -slt`.
  static List<SevenZipEntry> parseListing(String output) {
    final entries = <SevenZipEntry>[];
    // The archive's own block comes first, ended by a line of dashes.
    final start = output.indexOf('\n----------');
    final body = start < 0 ? output : output.substring(start);
    for (final block in body.split(RegExp(r'\r?\n\r?\n'))) {
      String? path;
      int? size;
      var folder = false;
      for (final line in const LineSplitter().convert(block)) {
        final cut = line.indexOf(' = ');
        if (cut < 0) continue;
        final key = line.substring(0, cut);
        final value = line.substring(cut + 3);
        switch (key) {
          case 'Path':
            path = value.replaceAll(r'\', '/');
          case 'Size':
            size = int.tryParse(value);
          case 'Folder':
            folder = value == '+';
          case 'Attributes':
            if (value.startsWith('D')) folder = true;
        }
      }
      if (path != null) entries.add(SevenZipEntry(path: path, size: size, isFolder: folder));
    }
    return entries;
  }

  /// Reads one file out of [archive] into memory, stopping past [cap] bytes.
  Future<Uint8List> read(File archive, String path, {int cap = 1 << 20}) async {
    Process process;
    try {
      process = await Process.start(program, ['e', '-so', '-pnone', '-sccUTF-8', archive.path, path]);
    } on ProcessException {
      throw SevenZipMissing();
    }
    // An encrypted archive must fail, not wait for a password to be typed.
    await process.stdin.close();
    unawaited(process.stderr.drain<void>());
    final out = BytesBuilder(copy: false);
    var tooBig = false;
    await for (final chunk in process.stdout) {
      out.add(chunk);
      if (out.length > cap) {
        tooBig = true;
        process.kill();
        break;
      }
    }
    final code = await process.exitCode;
    if (tooBig) throw SevenZipFailed('$path is larger than ${cap ~/ 1024} KB');
    if (code != 0) throw SevenZipFailed('7-Zip could not read $path');
    return out.takeBytes();
  }

  static String _firstLine(String text) {
    final lines = text.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty);
    return lines.isEmpty ? 'no reason given' : lines.last;
  }
}
