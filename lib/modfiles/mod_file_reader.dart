import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

import '../manager/cancel_token.dart';
import 'fetcher.dart';
import 'mod_file_models.dart';
import 'mod_info_reader.dart';
import 'seven_zip.dart';
import 'zip_index.dart';

/// What reading one file address gave.
sealed class FileOutcome {
  const FileOutcome();
}

/// The file was read.
class FileGood extends FileOutcome {
  final ModFileRead read;
  const FileGood(this.read);
}

/// The address gave a web page. [html] is the page, for the second-step rules.
class FilePage extends FileOutcome {
  final String html;
  final Uri url;
  const FilePage(this.html, this.url);
}

/// The address could not be read.
class FileBad extends FileOutcome {
  final ReadResult result;
  final String reason;
  final int? status;
  final bool mayPass;
  const FileBad(this.result, this.reason, {this.status, this.mayPass = false});
}

/// What is known of a file before it is read.
typedef _FileBase = ({
  String url,
  FoundBy foundBy,
  String? page,
  String fileType,
  String? fileName,
  int? size,
  String? etag,
  String? lastModified
});

/// What one run has fetched so far, and its limit on whole downloads.
class ReadTotals {
  final int maxDownloadBytes;
  int partialReads = 0;
  int wholeDownloads = 0;
  int bytesDownloaded = 0;
  int wholeBytes = 0;
  bool limitReached = false;

  ReadTotals({required this.maxDownloadBytes});

  bool get wholeDownloadsAllowed => maxDownloadBytes > 0 && wholeBytes < maxDownloadBytes;
}

/// A range request the host answered with the whole file instead.
class _RangeRefused implements Exception {}

/// Reads byte ranges of one file over HTTP, always from its original address.
class _HttpByteSource implements ByteSource {
  final Fetcher fetcher;
  final String url;
  @override
  final int size;
  @override
  int bytesFetched = 0;

  _HttpByteSource(this.fetcher, this.url, this.size);

  @override
  Future<Uint8List> read(int start, int length) async {
    if (length <= 0) return Uint8List(0);
    final end = (start + length - 1).clamp(start, size - 1);
    final answer = await fetcher.get(url, range: 'bytes=$start-$end', maxBytes: end - start + 1);
    bytesFetched += answer.body.length;
    if (answer.status != 206) throw _RangeRefused();
    return answer.body;
  }
}

/// Reads one mod file: its `mod_info.json` files and Version Checker files.
///
/// A zip on a host that answers range requests is read in part. Anything else
/// is downloaded whole to one temporary file, read and deleted. Nothing in an
/// archive is run or unpacked to disk.
class ModFileReader {
  /// Saved on every record. Raise it when the reader starts keeping a new
  /// field or reads files differently: every file then counts as due.
  static const int version = 1;

  /// The most `mod_info.json` files read from one archive.
  static const int maxModInfos = 30;

  /// The largest web page kept for the second-step rules.
  static const int maxPageBytes = 2 * 1024 * 1024;

  final Fetcher fetcher;
  final SevenZip sevenZip;
  final Directory downloadDir;
  final int maxFileBytes;
  final ReadTotals totals;

  ModFileReader({
    required this.fetcher,
    required this.sevenZip,
    required this.downloadDir,
    required this.maxFileBytes,
    required this.totals,
  });

  /// Deletes anything a stopped run left in [downloadDir].
  void emptyDownloadDir() {
    if (!downloadDir.existsSync()) return;
    for (final entity in downloadDir.listSync()) {
      try {
        entity.deleteSync(recursive: true);
      } on FileSystemException {
        // Still open somewhere; the next run tries again.
      }
    }
  }

  /// True for a status worth trying again on the next run.
  static bool statusMayPass(int status, Map<String, String> headers) =>
      status >= 500 || status == 429 || (status == 403 && headers['x-ratelimit-remaining'] == '0');

  static String statusReason(int status) => switch (status) {
        400 => '400 Bad Request',
        401 => '401 Unauthorized',
        403 => '403 Forbidden',
        404 => '404 Not Found',
        410 => '410 Gone',
        429 => '429 Too Many Requests',
        500 => '500 Server Error',
        502 => '502 Bad Gateway',
        503 => '503 Service Unavailable',
        504 => '504 Gateway Timeout',
        _ => 'Status $status',
      };

  /// What kind of file the first bytes say this is: `zip`, `7z`, `rar`,
  /// `html`, `json`, `image` or `other`.
  static String fileType(Uint8List head, String contentType) {
    if (head.length >= 4 && head[0] == 0x50 && head[1] == 0x4b && (head[2] == 3 || head[2] == 5 || head[2] == 7)) {
      return 'zip';
    }
    if (head.length >= 6 &&
        head[0] == 0x37 &&
        head[1] == 0x7a &&
        head[2] == 0xbc &&
        head[3] == 0xaf &&
        head[4] == 0x27 &&
        head[5] == 0x1c) {
      return '7z';
    }
    if (head.length >= 4 && head[0] == 0x52 && head[1] == 0x61 && head[2] == 0x72 && head[3] == 0x21) return 'rar';
    final text = String.fromCharCodes(head.take(300)).trimLeft().toLowerCase();
    final type = contentType.toLowerCase();
    if (text.startsWith('<!doctype') || text.startsWith('<html') || type.contains('html')) return 'html';
    if (text.startsWith('{') || type.contains('json')) return 'json';
    if (type.startsWith('image/') || type.startsWith('video/') || type.startsWith('audio/')) return 'image';
    if (type.startsWith('text/')) return 'json';
    return 'other';
  }

  /// The file's name, from `Content-Disposition` or the address.
  static String? fileNameOf(FetchAnswer answer, String url) {
    final disposition = answer.headers['content-disposition'] ?? '';
    final star = RegExp(r"filename\*=(?:UTF-8'')?([^;]+)", caseSensitive: false).firstMatch(disposition);
    if (star != null) return Uri.decodeComponent(star.group(1)!.trim().replaceAll('"', ''));
    final plain = RegExp(r'filename="?([^";]+)"?', caseSensitive: false).firstMatch(disposition);
    if (plain != null) return plain.group(1)!.trim();
    for (final uri in [answer.finalUrl, Uri.tryParse(url)]) {
      final last = uri?.pathSegments.where((s) => s.isNotEmpty).lastOrNull;
      if (last != null && last.contains('.')) return Uri.decodeComponent(last);
    }
    return null;
  }

  /// Reads the file at [url].
  Future<FileOutcome> read(String url, {FoundBy foundBy = FoundBy.direct, String? page, CancelToken? cancel}) async {
    FetchAnswer head;
    try {
      head = await fetcher.get(url, range: 'bytes=0-511', maxBytes: 512);
    } on FetchFailure catch (e) {
      return FileBad(ReadResult.failed, e.reason, mayPass: true);
    }
    totals.bytesDownloaded += head.body.length;
    if (head.status != 200 && head.status != 206) {
      return FileBad(ReadResult.failed, statusReason(head.status),
          status: head.status, mayPass: statusMayPass(head.status, head.headers));
    }
    final type = fileType(head.body, head.contentType);
    if (type == 'html') {
      try {
        final whole = await fetcher.get(url, maxBytes: maxPageBytes);
        totals.bytesDownloaded += whole.body.length;
        return FilePage(String.fromCharCodes(whole.body), whole.finalUrl);
      } on FetchFailure catch (e) {
        return FileBad(ReadResult.failed, e.reason, mayPass: true);
      }
    }
    if (type == 'json' || type == 'image') {
      return FileBad(ReadResult.notArchive, 'Not an archive (${head.contentType.isEmpty ? type : head.contentType})',
          status: head.status);
    }
    final size = head.totalSize;
    final name = fileNameOf(head, url);
    final base = (
      url: url,
      foundBy: foundBy,
      page: page,
      fileType: type,
      fileName: name,
      size: size,
      etag: head.etag,
      lastModified: head.lastModified,
    );

    if (type == 'zip' && head.status == 206 && size != null) {
      final source = _HttpByteSource(fetcher, url, size);
      try {
        final index = await ZipIndex.read(source);
        final found = await _readEntries(
            [for (final e in index.entries) if (!e.isFolder) e.name],
            (path) => ZipIndex.readEntry(source, index.entries.firstWhere((e) => e.name == path)));
        totals.bytesDownloaded += source.bytesFetched;
        totals.partialReads++;
        return _outcome(base, found, partial: true, bytes: head.body.length + source.bytesFetched);
      } on _RangeRefused {
        totals.bytesDownloaded += source.bytesFetched;
        // The host stopped answering ranges part-way: read it whole instead.
      } on ZipReadException catch (e) {
        totals.bytesDownloaded += source.bytesFetched;
        return FileBad(ReadResult.notArchive, e.reason);
      } on FetchFailure catch (e) {
        totals.bytesDownloaded += source.bytesFetched;
        return FileBad(ReadResult.failed, e.reason, mayPass: true);
      }
    }
    return _readWhole(base, cancel);
  }

  Future<FileOutcome> _readWhole(
    _FileBase base,
    CancelToken? cancel,
  ) async {
    final size = base.size;
    if (size != null && size > maxFileBytes) {
      return FileBad(ReadResult.failed, 'larger than ${maxFileBytes ~/ (1024 * 1024)} MB');
    }
    if (!totals.wholeDownloadsAllowed) {
      totals.limitReached = true;
      return const FileBad(ReadResult.failed, 'Run download limit reached', mayPass: true);
    }
    if (base.fileType != 'zip' && !await sevenZip.isInstalled()) {
      return const FileBad(ReadResult.failed, '7-Zip not installed', mayPass: true);
    }
    downloadDir.createSync(recursive: true);
    final file = File(p.join(downloadDir.path, 'mod-file.download'));
    try {
      final answer = await fetcher.download(base.url, file,
          maxBytes: maxFileBytes, cancel: cancel, onBytes: (n) {
        totals.bytesDownloaded += n;
        totals.wholeBytes += n;
      });
      if (answer.status != 200) {
        return FileBad(ReadResult.failed, statusReason(answer.status),
            status: answer.status, mayPass: statusMayPass(answer.status, answer.headers));
      }
      totals.wholeDownloads++;
      final bytes = file.lengthSync();
      if (base.fileType == 'zip') {
        final source = await FileByteSource.open(file);
        try {
          final index = await ZipIndex.read(source);
          final found = await _readEntries([for (final e in index.entries) if (!e.isFolder) e.name],
              (path) => ZipIndex.readEntry(source, index.entries.firstWhere((e) => e.name == path)));
          return _outcome((
            url: base.url,
            foundBy: base.foundBy,
            page: base.page,
            fileType: 'zip',
            fileName: base.fileName,
            size: base.size ?? bytes,
            etag: base.etag,
            lastModified: base.lastModified,
          ), found, partial: false, bytes: bytes);
        } on ZipReadException catch (e) {
          return FileBad(ReadResult.notArchive, e.reason);
        } finally {
          await source.close();
        }
      }
      try {
        final listing = await sevenZip.list(file);
        final found = await _readEntries([for (final e in listing) if (!e.isFolder) e.path],
            (path) => sevenZip.read(file, path));
        return _outcome((
          url: base.url,
          foundBy: base.foundBy,
          page: base.page,
          fileType: base.fileType,
          fileName: base.fileName,
          size: base.size ?? bytes,
          etag: base.etag,
          lastModified: base.lastModified,
        ), found, partial: false, bytes: bytes);
      } on SevenZipMissing {
        return const FileBad(ReadResult.failed, '7-Zip not installed', mayPass: true);
      } on SevenZipFailed catch (e) {
        return FileBad(ReadResult.notArchive, base.fileType == 'other' ? 'Not an archive' : e.reason);
      }
    } on FetchFailure catch (e) {
      final lasting = e.reason.startsWith('larger than');
      return FileBad(ReadResult.failed, e.reason, mayPass: !lasting);
    } finally {
      if (file.existsSync()) {
        try {
          file.deleteSync();
        } on FileSystemException {
          // Emptied at the start of the next run.
        }
      }
    }
  }

  FileOutcome _outcome(
    _FileBase base,
    ({List<ModInfoEntry> modInfos, List<VersionFileEntry> versionFiles, String? error}) found, {
    required bool partial,
    required int bytes,
  }) {
    final readable = found.modInfos.where((m) => !m.loose || m.id != null).toList();
    if (found.modInfos.isEmpty) {
      return FileBad(found.error == null ? ReadResult.noModInfo : ReadResult.failed, found.error ?? 'No mod_info.json');
    }
    if (readable.isEmpty && found.error != null) return FileBad(ReadResult.failed, found.error!);
    return FileGood(ModFileRead(
      at: DateTime.now().toUtc(),
      fileUrl: base.url,
      foundBy: base.foundBy,
      page: base.page,
      fileType: base.fileType,
      fileName: base.fileName,
      size: base.size,
      etag: base.etag,
      lastModified: base.lastModified,
      partial: partial,
      bytesFetched: bytes,
      modInfos: found.modInfos,
      versionFiles: found.versionFiles,
    ));
  }

  /// True for a path that is not a real file of the mod: a Mac copy.
  static bool isMacJunk(String path) =>
      path.startsWith('__MACOSX/') || path.contains('/__MACOSX/') || path.split('/').last.startsWith('._');

  /// Finds and reads every `mod_info.json` among [paths], and each one's
  /// Version Checker files. [readFile] reads one path into memory.
  static Future<({List<ModInfoEntry> modInfos, List<VersionFileEntry> versionFiles, String? error})> _readEntries(
      List<String> paths, Future<Uint8List> Function(String path) readFile) async {
    final byLower = {for (final path in paths) path.toLowerCase(): path};
    final modInfoPaths = [for (final path in paths) if (ModInfoReader.isModInfo(path)) path]
      ..sort((a, b) => a.split('/').length.compareTo(b.split('/').length));
    final modInfos = <ModInfoEntry>[];
    final versionFiles = <VersionFileEntry>[];
    String? error;
    for (final path in modInfoPaths.take(maxModInfos)) {
      if (isMacJunk(path)) {
        modInfos.add(ModInfoEntry(path: path));
        continue;
      }
      try {
        final info = ModInfoReader.modInfo(path, await readFile(path));
        modInfos.add(info);
        final csvPath = byLower[ModInfoReader.versionCsvPath(info.folder).toLowerCase()];
        if (csvPath == null) continue;
        final named = ModInfoReader.versionFilePaths(await readFile(csvPath));
        for (final relative in named.take(5)) {
          final full = byLower['${info.folder}$relative'.toLowerCase()];
          if (full == null) continue;
          try {
            versionFiles.add(ModInfoReader.versionFile(full, await readFile(full)));
          } on ZipReadException {
            continue;
          } on SevenZipFailed {
            continue;
          }
        }
      } on ZipReadException catch (e) {
        error ??= e.reason;
      } on SevenZipFailed catch (e) {
        error ??= e.reason;
      }
    }
    return (modInfos: modInfos, versionFiles: versionFiles, error: error);
  }
}
