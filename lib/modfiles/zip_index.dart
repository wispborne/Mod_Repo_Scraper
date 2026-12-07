import 'dart:io';
import 'dart:typed_data';

import 'dart:convert';

/// Somewhere a file's bytes can be read from, a piece at a time.
abstract class ByteSource {
  /// The file's size in bytes.
  int get size;

  /// How many bytes have been fetched so far.
  int get bytesFetched;

  /// Reads [length] bytes starting at [start]. Fewer come back only at the end
  /// of the file.
  Future<Uint8List> read(int start, int length);
}

/// Bytes already in memory. For tests and for a file read whole.
class MemoryByteSource implements ByteSource {
  final Uint8List bytes;
  @override
  int bytesFetched = 0;

  MemoryByteSource(this.bytes);

  @override
  int get size => bytes.length;

  @override
  Future<Uint8List> read(int start, int length) async {
    final end = (start + length).clamp(0, bytes.length);
    final piece = Uint8List.sublistView(bytes, start.clamp(0, bytes.length), end);
    bytesFetched += piece.length;
    return piece;
  }
}

/// A file on disk.
class FileByteSource implements ByteSource {
  final RandomAccessFile _file;
  @override
  final int size;
  @override
  int bytesFetched = 0;

  FileByteSource._(this._file, this.size);

  static Future<FileByteSource> open(File file) async {
    final raf = await file.open();
    return FileByteSource._(raf, await raf.length());
  }

  @override
  Future<Uint8List> read(int start, int length) async {
    await _file.setPosition(start);
    final piece = await _file.read(length.clamp(0, size - start));
    bytesFetched += piece.length;
    return piece;
  }

  Future<void> close() => _file.close();
}

/// A zip that cannot be read, and why, in plain words.
class ZipReadException implements Exception {
  final String reason;
  const ZipReadException(this.reason);

  @override
  String toString() => reason;
}

/// One file in a zip's file list.
class ZipEntry {
  /// The path inside the zip, with forward slashes.
  final String name;

  /// 0 for stored, 8 for deflate.
  final int method;
  final int compressedSize;
  final int uncompressedSize;
  final int localHeaderOffset;

  const ZipEntry({
    required this.name,
    required this.method,
    required this.compressedSize,
    required this.uncompressedSize,
    required this.localHeaderOffset,
  });

  bool get isFolder => name.endsWith('/');
}

/// A zip's file list, read from its end without fetching the rest.
///
/// The end record sits in the last 22 bytes unless the zip has a comment, so
/// the last 4 KB are asked for first and the last 64 KB only when the end
/// record is not in them. Every range names exact byte positions, because
/// some hosts refuse "the last N bytes".
class ZipIndex {
  final List<ZipEntry> entries;

  const ZipIndex(this.entries);

  static const int _endSignature = 0x06054b50;
  static const int _zip64LocatorSignature = 0x07064b50;
  static const int _zip64EndSignature = 0x06064b50;
  static const int _centralSignature = 0x02014b50;
  static const int _localSignature = 0x04034b50;

  /// Reads the file list.
  static Future<ZipIndex> read(ByteSource source) async {
    final size = source.size;
    if (size < 22) throw const ZipReadException('Not a zip file');
    Uint8List tail = Uint8List(0);
    var tailStart = size;
    var endAt = -1;
    for (final want in const [4096, 65536 + 22]) {
      tailStart = (size - want).clamp(0, size);
      tail = await source.read(tailStart, size - tailStart);
      endAt = _lastIndexOf(tail, _endSignature, tail.length - 22);
      if (endAt >= 0 || tailStart == 0) break;
    }
    if (endAt < 0) throw const ZipReadException('Not a zip file: no end record');

    final end = ByteData.sublistView(tail, endAt);
    var count = end.getUint16(10, Endian.little);
    var listSize = end.getUint32(12, Endian.little);
    var listStart = end.getUint32(16, Endian.little);

    if (listStart == 0xffffffff || listSize == 0xffffffff || count == 0xffff) {
      final locatorAt = _lastIndexOf(tail, _zip64LocatorSignature, endAt - 20);
      if (locatorAt < 0) throw const ZipReadException('Large zip with no zip64 locator');
      final recordAt = ByteData.sublistView(tail, locatorAt).getUint64(8, Endian.little);
      final record = recordAt >= tailStart
          ? Uint8List.sublistView(tail, recordAt - tailStart)
          : await source.read(recordAt, 56);
      if (record.length < 56 || ByteData.sublistView(record).getUint32(0, Endian.little) != _zip64EndSignature) {
        throw const ZipReadException('Broken zip64 record');
      }
      final data = ByteData.sublistView(record);
      count = data.getUint64(32, Endian.little);
      listSize = data.getUint64(40, Endian.little);
      listStart = data.getUint64(48, Endian.little);
    }

    if (listStart + listSize > size) throw const ZipReadException('Broken zip: file list past the end');
    final list = listStart >= tailStart
        ? Uint8List.sublistView(tail, listStart - tailStart, listStart - tailStart + listSize)
        : await source.read(listStart, listSize);
    return ZipIndex(_parseList(list, count));
  }

  static List<ZipEntry> _parseList(Uint8List list, int count) {
    final data = ByteData.sublistView(list);
    final entries = <ZipEntry>[];
    var at = 0;
    while (at + 46 <= list.length && data.getUint32(at, Endian.little) == _centralSignature) {
      final method = data.getUint16(at + 10, Endian.little);
      var compressed = data.getUint32(at + 20, Endian.little);
      var uncompressed = data.getUint32(at + 24, Endian.little);
      final nameLength = data.getUint16(at + 28, Endian.little);
      final extraLength = data.getUint16(at + 30, Endian.little);
      final commentLength = data.getUint16(at + 32, Endian.little);
      var offset = data.getUint32(at + 42, Endian.little);
      if (at + 46 + nameLength + extraLength > list.length) break;
      final nameBytes = Uint8List.sublistView(list, at + 46, at + 46 + nameLength);
      // Bit 11 marks UTF-8 names. Older zips use the DOS code page, which
      // reads the same as UTF-8 for the plain ASCII paths that matter here.
      final name = utf8.decode(nameBytes, allowMalformed: true);
      if (compressed == 0xffffffff || uncompressed == 0xffffffff || offset == 0xffffffff) {
        final extra = ByteData.sublistView(list, at + 46 + nameLength, at + 46 + nameLength + extraLength);
        var e = 0;
        while (e + 4 <= extra.lengthInBytes) {
          final id = extra.getUint16(e, Endian.little);
          final length = extra.getUint16(e + 2, Endian.little);
          if (id == 1) {
            var r = e + 4;
            if (uncompressed == 0xffffffff && r + 8 <= e + 4 + length) {
              uncompressed = extra.getUint64(r, Endian.little);
              r += 8;
            }
            if (compressed == 0xffffffff && r + 8 <= e + 4 + length) {
              compressed = extra.getUint64(r, Endian.little);
              r += 8;
            }
            if (offset == 0xffffffff && r + 8 <= e + 4 + length) {
              offset = extra.getUint64(r, Endian.little);
            }
          }
          e += 4 + length;
        }
      }
      entries.add(ZipEntry(
        name: name.replaceAll(r'\', '/'),
        method: method,
        compressedSize: compressed,
        uncompressedSize: uncompressed,
        localHeaderOffset: offset,
      ));
      at += 46 + nameLength + extraLength + commentLength;
    }
    return entries;
  }

  /// Reads one entry into memory. Throws when it is bigger than [cap]
  /// unpacked, uses a compression method other than stored or deflate, or is
  /// broken.
  static Future<Uint8List> readEntry(ByteSource source, ZipEntry entry, {int cap = 1 << 20}) async {
    if (entry.uncompressedSize > cap) {
      throw ZipReadException('${entry.name} is larger than ${cap ~/ 1024} KB');
    }
    if (entry.method != 0 && entry.method != 8) {
      throw ZipReadException('${entry.name} uses compression method ${entry.method}');
    }
    // The local header's own name and extra field can differ from the file
    // list's, so 1 KB of room is asked for and the rest fetched if needed.
    var piece = await source.read(entry.localHeaderOffset, 30 + 1024 + entry.compressedSize);
    if (piece.length < 30 || ByteData.sublistView(piece).getUint32(0, Endian.little) != _localSignature) {
      throw ZipReadException('Broken zip: no file header for ${entry.name}');
    }
    final header = ByteData.sublistView(piece);
    final start = 30 + header.getUint16(26, Endian.little) + header.getUint16(28, Endian.little);
    if (start + entry.compressedSize > piece.length) {
      piece = await source.read(entry.localHeaderOffset, start + entry.compressedSize);
    }
    if (start + entry.compressedSize > piece.length) throw ZipReadException('Broken zip: ${entry.name} is cut short');
    final packed = Uint8List.sublistView(piece, start, start + entry.compressedSize);
    if (entry.method == 0) return Uint8List.fromList(packed);
    final out = _CappedSink(cap, entry.name);
    final inflate = ZLibDecoder(raw: true).startChunkedConversion(out);
    try {
      // Fed a piece at a time so a file that unpacks far beyond its stated
      // size is caught before it fills memory.
      const step = 16 * 1024;
      for (var i = 0; i < packed.length; i += step) {
        inflate.add(Uint8List.sublistView(packed, i, (i + step).clamp(0, packed.length)));
      }
      inflate.close();
    } on FormatException {
      throw ZipReadException('Broken zip: ${entry.name} cannot be unpacked');
    }
    return out.bytes.takeBytes();
  }

  /// Where the 4-byte [signature] last appears in [bytes], at or before [from].
  static int _lastIndexOf(Uint8List bytes, int signature, int from) {
    final b0 = signature & 0xff, b1 = (signature >> 8) & 0xff, b2 = (signature >> 16) & 0xff, b3 = signature >> 24;
    for (var i = from.clamp(-1, bytes.length - 4); i >= 0; i--) {
      if (bytes[i] == b0 && bytes[i + 1] == b1 && bytes[i + 2] == b2 && bytes[i + 3] == b3) return i;
    }
    return -1;
  }
}

/// Collects unpacked bytes and stops at [cap].
class _CappedSink implements Sink<List<int>> {
  final int cap;
  final String name;
  final BytesBuilder bytes = BytesBuilder(copy: false);

  _CappedSink(this.cap, this.name);

  @override
  void add(List<int> data) {
    bytes.add(data);
    if (bytes.length > cap) throw ZipReadException('$name is larger than ${cap ~/ 1024} KB');
  }

  @override
  void close() {}
}
