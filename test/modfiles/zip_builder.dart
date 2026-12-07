import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// Builds small zips for tests: stored or deflated entries, an optional
/// comment, and an optional zip64 end record and zip64 extra fields, the way
/// big zips are written.
Uint8List buildZip(Map<String, String> files,
    {bool deflate = true, String comment = '', bool zip64 = false, int padBefore = 0}) {
  final out = BytesBuilder();
  // Something before the first entry, to push offsets around.
  out.add(Uint8List(padBefore));
  final central = BytesBuilder();
  for (final entry in files.entries) {
    final name = utf8.encode(entry.key);
    final raw = utf8.encode(entry.value);
    final packed = deflate ? ZLibEncoder(raw: true).convert(raw) : raw;
    final method = deflate ? 8 : 0;
    final offset = out.length;
    final local = ByteData(30);
    local.setUint32(0, 0x04034b50, Endian.little);
    local.setUint16(4, 20, Endian.little);
    local.setUint16(8, method, Endian.little);
    local.setUint32(18, packed.length, Endian.little);
    local.setUint32(22, raw.length, Endian.little);
    local.setUint16(26, name.length, Endian.little);
    out
      ..add(local.buffer.asUint8List())
      ..add(name)
      ..add(packed);

    final extra = BytesBuilder();
    if (zip64) {
      final e = ByteData(28);
      e.setUint16(0, 1, Endian.little);
      e.setUint16(2, 24, Endian.little);
      e.setUint64(4, raw.length, Endian.little);
      e.setUint64(12, packed.length, Endian.little);
      e.setUint64(20, offset, Endian.little);
      extra.add(e.buffer.asUint8List());
    }
    final extraBytes = extra.takeBytes();
    final c = ByteData(46);
    c.setUint32(0, 0x02014b50, Endian.little);
    c.setUint16(4, 45, Endian.little);
    c.setUint16(6, 20, Endian.little);
    c.setUint16(8, 0x800, Endian.little);
    c.setUint16(10, method, Endian.little);
    c.setUint32(20, zip64 ? 0xffffffff : packed.length, Endian.little);
    c.setUint32(24, zip64 ? 0xffffffff : raw.length, Endian.little);
    c.setUint16(28, name.length, Endian.little);
    c.setUint16(30, extraBytes.length, Endian.little);
    c.setUint32(42, zip64 ? 0xffffffff : offset, Endian.little);
    central
      ..add(c.buffer.asUint8List())
      ..add(name)
      ..add(extraBytes);
  }
  final listStart = out.length;
  final list = central.takeBytes();
  out.add(list);
  if (zip64) {
    final recordAt = out.length;
    final r = ByteData(56);
    r.setUint32(0, 0x06064b50, Endian.little);
    r.setUint64(4, 44, Endian.little);
    r.setUint64(24, files.length, Endian.little);
    r.setUint64(32, files.length, Endian.little);
    r.setUint64(40, list.length, Endian.little);
    r.setUint64(48, listStart, Endian.little);
    out.add(r.buffer.asUint8List());
    final locator = ByteData(20);
    locator.setUint32(0, 0x07064b50, Endian.little);
    locator.setUint64(8, recordAt, Endian.little);
    locator.setUint32(16, 1, Endian.little);
    out.add(locator.buffer.asUint8List());
  }
  final commentBytes = utf8.encode(comment);
  final end = ByteData(22);
  end.setUint32(0, 0x06054b50, Endian.little);
  end.setUint16(8, zip64 ? 0xffff : files.length, Endian.little);
  end.setUint16(10, zip64 ? 0xffff : files.length, Endian.little);
  end.setUint32(12, zip64 ? 0xffffffff : list.length, Endian.little);
  end.setUint32(16, zip64 ? 0xffffffff : listStart, Endian.little);
  end.setUint16(20, commentBytes.length, Endian.little);
  out
    ..add(end.buffer.asUint8List())
    ..add(commentBytes);
  return out.takeBytes();
}
