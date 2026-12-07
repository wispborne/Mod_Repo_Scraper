import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:synchronized/synchronized.dart';

import '../manager/cancel_token.dart';

/// What one request got back.
class FetchAnswer {
  final int status;

  /// Header names in lower case.
  final Map<String, String> headers;

  /// The body, cut at the size asked for.
  final Uint8List body;

  /// The address the answer came from after redirects.
  final Uri finalUrl;

  const FetchAnswer({required this.status, required this.headers, required this.body, required this.finalUrl});

  /// The whole file's size, from `Content-Range` on a 206 or `Content-Length`
  /// on a 200. Null when the host does not say.
  int? get totalSize {
    if (status == 206) {
      final match = RegExp(r'/(\d+)\s*$').firstMatch(headers['content-range'] ?? '');
      return match == null ? null : int.tryParse(match.group(1)!);
    }
    return int.tryParse(headers['content-length'] ?? '');
  }

  String? get etag => headers['etag'];
  String? get lastModified => headers['last-modified'];
  String get contentType => headers['content-type'] ?? '';
}

/// A request that could not be sent or answered at all: a time-out, a dropped
/// connection, a name that does not resolve.
class FetchFailure implements Exception {
  final String reason;
  const FetchFailure(this.reason);

  @override
  String toString() => reason;
}

/// Keeps the reader polite: one request at a time to each host, a wait between
/// two requests to one host, and at most [maxHosts] hosts being asked at once.
class HostQueue {
  final Duration delay;
  final int maxHosts;
  final Map<String, Lock> _locks = {};
  final Map<String, DateTime> _lastDone = {};
  int _busy = 0;
  final List<Completer<void>> _waiting = [];

  HostQueue({this.delay = const Duration(milliseconds: 500), this.maxHosts = 4});

  /// Runs [work] when [host] is free and its wait has passed.
  Future<T> run<T>(String host, Future<T> Function() work) {
    final lock = _locks.putIfAbsent(host, Lock.new);
    return lock.synchronized(() async {
      await _takeTurn();
      try {
        final last = _lastDone[host];
        if (last != null) {
          final wait = delay - DateTime.now().difference(last);
          if (wait > Duration.zero) await Future<void>.delayed(wait);
        }
        return await work();
      } finally {
        _lastDone[host] = DateTime.now();
        _giveTurn();
      }
    });
  }

  Future<void> _takeTurn() async {
    if (_busy < maxHosts) {
      _busy++;
      return;
    }
    final turn = Completer<void>();
    _waiting.add(turn);
    await turn.future;
  }

  void _giveTurn() {
    if (_waiting.isNotEmpty) {
      _waiting.removeAt(0).complete();
    } else {
      _busy--;
    }
  }
}

/// Sends the reader's requests. Every request goes through [queue], carries a
/// generic user agent that names no person, and is given up on after
/// [timeout] with nothing new arriving.
class Fetcher {
  /// A browser's user agent: some file hosts answer a program with a page.
  static const String userAgent = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36';

  final http.Client client;
  final HostQueue queue;
  final Duration timeout;

  Fetcher({required this.client, HostQueue? queue, this.timeout = const Duration(seconds: 60)})
      : queue = queue ?? HostQueue();

  static String hostOf(String url) => Uri.tryParse(url)?.host.toLowerCase() ?? '';

  /// Fetches [url], reading at most [maxBytes] of the body. [range] is sent as
  /// a `Range` header (`bytes=0-511`).
  Future<FetchAnswer> get(String url,
      {String? range, int maxBytes = 1 << 20, Map<String, String> headers = const {}, CancelToken? cancel}) {
    return _send('GET', url, range: range, maxBytes: maxBytes, headers: headers, cancel: cancel);
  }

  /// Sends a form (for Google Drive's "can't scan this file" page).
  Future<FetchAnswer> getForm(String url, Map<String, String> fields, {String? range, int maxBytes = 1 << 20}) {
    final uri = Uri.parse(url);
    final merged = Uri(
      scheme: uri.scheme,
      host: uri.host,
      port: uri.hasPort ? uri.port : null,
      path: uri.path,
      queryParameters: {...uri.queryParameters, ...fields},
    );
    return get(merged.toString(), range: range, maxBytes: maxBytes);
  }

  Future<FetchAnswer> _send(String method, String url,
      {String? range, required int maxBytes, Map<String, String> headers = const {}, CancelToken? cancel}) {
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      return Future.error(FetchFailure('Not a web address: $url'));
    }
    return queue.run(uri.host.toLowerCase(), () async {
      final request = http.Request(method, uri)
        ..headers['User-Agent'] = userAgent
        ..headers.addAll(headers);
      if (range != null) request.headers['Range'] = range;
      http.StreamedResponse response;
      try {
        response = await client.send(request).timeout(timeout);
      } on TimeoutException {
        throw const FetchFailure('Timed out');
      } on SocketException catch (e) {
        throw FetchFailure('Connection failed: ${e.message}');
      } on http.ClientException catch (e) {
        throw FetchFailure('Connection failed: ${e.message}');
      } on HandshakeException catch (e) {
        throw FetchFailure('Secure connection failed: ${e.message}');
      }
      final body = BytesBuilder(copy: false);
      final finished = Completer<void>();
      late StreamSubscription<List<int>> sub;
      sub = response.stream.listen(
        (chunk) {
          final room = maxBytes - body.length;
          if (room <= 0) return;
          body.add(chunk.length <= room ? chunk : chunk.sublist(0, room));
          if (body.length >= maxBytes || (cancel?.isCancelled ?? false)) {
            sub.cancel();
            if (!finished.isCompleted) finished.complete();
          }
        },
        onError: (Object e) {
          if (!finished.isCompleted) finished.completeError(FetchFailure('Connection dropped: $e'));
        },
        onDone: () {
          if (!finished.isCompleted) finished.complete();
        },
        cancelOnError: true,
      );
      try {
        await finished.future.timeout(timeout);
      } on TimeoutException {
        await sub.cancel();
        throw const FetchFailure('Timed out');
      }
      return FetchAnswer(
        status: response.statusCode,
        headers: {for (final e in response.headers.entries) e.key.toLowerCase(): e.value},
        body: body.takeBytes(),
        finalUrl: response is http.BaseResponseWithUrl ? (response as http.BaseResponseWithUrl).url : uri,
      );
    });
  }

  /// Downloads [url] whole into [to]. Stops, deletes [to] and throws when the
  /// file passes [maxBytes] or [cancel] is set. [onBytes] hears how many
  /// bytes arrived, as they arrive.
  Future<FetchAnswer> download(String url, File to,
      {required int maxBytes, CancelToken? cancel, void Function(int bytes)? onBytes}) {
    final uri = Uri.parse(url);
    return queue.run(uri.host.toLowerCase(), () async {
      final request = http.Request('GET', uri)..headers['User-Agent'] = userAgent;
      http.StreamedResponse response;
      try {
        response = await client.send(request).timeout(timeout);
      } on TimeoutException {
        throw const FetchFailure('Timed out');
      } on SocketException catch (e) {
        throw FetchFailure('Connection failed: ${e.message}');
      } on http.ClientException catch (e) {
        throw FetchFailure('Connection failed: ${e.message}');
      }
      final headers = {for (final e in response.headers.entries) e.key.toLowerCase(): e.value};
      final finalUrl = response is http.BaseResponseWithUrl ? (response as http.BaseResponseWithUrl).url : uri;
      if (response.statusCode != 200) {
        await response.stream.listen(null).cancel();
        return FetchAnswer(status: response.statusCode, headers: headers, body: Uint8List(0), finalUrl: finalUrl);
      }
      final sink = to.openWrite();
      var written = 0;
      String? stopped;
      try {
        await for (final chunk in response.stream.timeout(timeout)) {
          if (cancel?.isCancelled ?? false) {
            stopped = 'Stopped';
            break;
          }
          written += chunk.length;
          if (written > maxBytes) {
            stopped = 'larger than ${maxBytes ~/ (1024 * 1024)} MB';
            break;
          }
          sink.add(chunk);
          onBytes?.call(chunk.length);
        }
      } on TimeoutException {
        stopped = 'Timed out';
      } catch (e) {
        stopped = 'Connection dropped: $e';
      } finally {
        await sink.close();
      }
      if (stopped != null) {
        if (to.existsSync()) to.deleteSync();
        throw FetchFailure(stopped);
      }
      return FetchAnswer(status: 200, headers: headers, body: Uint8List(0), finalUrl: finalUrl);
    });
  }
}
