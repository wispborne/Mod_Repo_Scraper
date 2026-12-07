import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

/// One thing the fake web serves at an address.
class FakeFile {
  final Uint8List body;
  final String contentType;
  final int status;
  final Map<String, String> headers;

  /// False for a host that ignores `Range` and always sends the whole file.
  final bool ranges;

  FakeFile.bytes(this.body,
      {this.contentType = 'application/octet-stream', this.status = 200, this.headers = const {}, this.ranges = true});

  FakeFile.html(String html, {this.status = 200, this.headers = const {}})
      : body = Uint8List.fromList(utf8.encode(html)),
        contentType = 'text/html; charset=utf-8',
        ranges = false;

  FakeFile.json(Object json, {this.status = 200, this.headers = const {}})
      : body = Uint8List.fromList(utf8.encode(jsonEncode(json))),
        contentType = 'application/json',
        ranges = false;

  FakeFile.status(this.status, {this.headers = const {}})
      : body = Uint8List(0),
        contentType = 'text/plain',
        ranges = false;
}

/// A web of fake hosts for tests. Answers byte ranges like a real file host
/// and records every request it is sent.
class FakeWeb extends http.BaseClient {
  final Map<String, FakeFile> files;
  final List<http.BaseRequest> requests = [];

  FakeWeb(this.files);

  /// The requests sent to [url].
  List<http.BaseRequest> to(String url) => [for (final r in requests) if (r.url.toString() == url) r];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requests.add(request);
    final file = files[request.url.toString()];
    if (file == null) {
      return http.StreamedResponse(Stream.value(utf8.encode('not found')), 404, request: request);
    }
    if (file.status != 200) {
      return http.StreamedResponse(Stream.value(file.body), file.status,
          headers: {'content-type': file.contentType, ...file.headers}, request: request);
    }
    final range = request.headers['Range'];
    final match = range == null ? null : RegExp(r'bytes=(\d+)-(\d+)').firstMatch(range);
    if (match != null && file.ranges) {
      final start = int.parse(match.group(1)!);
      final end = int.parse(match.group(2)!).clamp(start, file.body.length - 1);
      final part = file.body.sublist(start, end + 1);
      return http.StreamedResponse(Stream.value(part), 206,
          contentLength: part.length,
          headers: {
            'content-type': file.contentType,
            'content-range': 'bytes $start-$end/${file.body.length}',
            ...file.headers,
          },
          request: request);
    }
    return http.StreamedResponse(Stream.value(file.body), 200,
        contentLength: file.body.length,
        headers: {
          'content-type': file.contentType,
          'content-length': '${file.body.length}',
          ...file.headers,
        },
        request: request);
  }
}
