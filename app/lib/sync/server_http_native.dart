/// How the app talks to a server on a device: HTTP and the live connection, over
/// `dart:io`. The web's version of the same two things is chosen in its place
/// when Openote runs in a browser.
library;

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'dart:convert';

import 'package:flutter/foundation.dart' show visibleForTesting;

import 'server_client.dart' show LiveChannel, ServerProblem;
import 'server_wire.dart';
import 'server_http_types.dart';

ServerHttp createServerHttp() => _NativeHttp(HttpClient());

/// The most one answer may hold. A server that sends more (or never stops)
/// is not a server whose answer can be held in memory: the biggest thing it
/// legitimately sends is a file (at most 200 MB unless its owner said more,
/// and a batch is at most 64 MiB), so this is a little over double that.
@visibleForTesting
int mostAnswerBytes = 512 << 20;

String _platform() {
  if (Platform.isWindows) return 'windows';
  if (Platform.isMacOS) return 'macos';
  if (Platform.isAndroid) return 'android';
  if (Platform.isIOS) return 'ios';
  return 'linux';
}

class _NativeHttp implements ServerHttp, ServerHttpDownloads {
  _NativeHttp(this._http) {
    _http.connectionTimeout = const Duration(seconds: 15);
  }

  final HttpClient _http;

  @override
  String get platform => _platform();

  @override
  bool get hasSockets => true;

  @override
  Future<HttpAnswer> send(String method, Uri url, Map<String, String> headers,
      List<int> body, Duration timeout) async {
    final req =
        await _http.openUrl(method, url).timeout(const Duration(seconds: 20));
    req.followRedirects = false;
    for (final h in headers.entries) {
      req.headers.set(h.key, h.value);
    }
    req.contentLength = body.length;
    if (body.isNotEmpty) req.add(body);
    final res = await req.close().timeout(timeout);
    if (res.contentLength > mostAnswerBytes) {
      res.detachSocket().then((s) => s.destroy(), onError: (_) {});
      throw ServerProblem('bad_answer', status: res.statusCode);
    }
    final b = BytesBuilder(copy: false);
    await for (final chunk in res.timeout(timeout)) {
      b.add(chunk);
      if (b.length > mostAnswerBytes) {
        // Not asked to stop by the server's own length: cut off here.
        unawaited(res.detachSocket().then((s) => s.destroy(), onError: (_) {}));
        throw ServerProblem('bad_answer', status: res.statusCode);
      }
    }
    final hs = <String, String>{};
    res.headers.forEach((k, v) => hs[k.toLowerCase()] = v.join(','));
    return (status: res.statusCode, headers: hs, body: b.takeBytes());
  }

  @override
  Future<HttpAnswer> download(String method, Uri url,
      Map<String, String> headers, Duration timeout, String toPath,
      int most) async {
    final req =
        await _http.openUrl(method, url).timeout(const Duration(seconds: 20));
    req.followRedirects = false;
    for (final h in headers.entries) {
      req.headers.set(h.key, h.value);
    }
    req.contentLength = 0;
    final res = await req.close().timeout(timeout);
    final hs = <String, String>{};
    res.headers.forEach((k, v) => hs[k.toLowerCase()] = v.join(','));
    if (res.statusCode != 200) {
      // Only ever a short message; read with the ordinary limit.
      final b = BytesBuilder(copy: false);
      await for (final chunk in res.timeout(timeout)) {
        b.add(chunk);
        if (b.length > (1 << 20)) break;
      }
      return (status: res.statusCode, headers: hs, body: b.takeBytes());
    }
    // A length the server declared is what it may send; without one, [most].
    final declared = res.contentLength;
    final allowed = declared >= 0 ? declared : most;
    if (declared > most) {
      res.detachSocket().then((s) => s.destroy(), onError: (_) {});
      throw ServerProblem('bad_answer', status: 200);
    }
    final out = File(toPath).openWrite();
    var n = 0;
    final done = Completer<void>();
    late final StreamSubscription<List<int>> sub;
    void stop(Object e) {
      if (done.isCompleted) return;
      // Not waited for: a server that never stops would never finish a cancel.
      unawaited(sub.cancel().catchError((_) {}));
      unawaited(res.detachSocket().then((s) => s.destroy(), onError: (_) {}));
      done.completeError(e);
    }

    sub = res.timeout(timeout).listen((chunk) {
      n += chunk.length;
      if (n > allowed) return stop(ServerProblem('bad_answer', status: 200));
      out.add(chunk);
    },
        onError: stop,
        onDone: () {
          if (!done.isCompleted) done.complete();
        },
        cancelOnError: true);
    try {
      await done.future;
      await out.flush();
      await out.close();
    } catch (_) {
      try {
        await out.close().timeout(const Duration(seconds: 10));
      } catch (_) {}
      try {
        File(toPath).deleteSync();
      } catch (_) {}
      rethrow;
    }
    return (status: 200, headers: hs, body: Uint8List(0));
  }

  @override
  Future<LiveChannel> openLive(
      Uri url, List<String> protocols, Map<String, String> headers) async {
    final s = await WebSocket.connect(url.toString(),
            protocols: protocols, headers: headers)
        .timeout(const Duration(seconds: 20));
    s.pingInterval = const Duration(seconds: 25);
    return LiveSocket.fromSocket(s);
  }

  @override
  void close() => _http.close(force: true);
}

/// The live connection's raw messages: JSON text messages as maps, binary
/// frames as [Frame]s. Closed with the server's close code.
/// The longest message taken from a live socket. The largest a server sends
/// is a batch (at most 1 MiB deflated, [WireLimits.batchBody]) with a header
/// of at most 16 KiB; this is sixteen times that. `dart:io` builds a whole
/// message before handing it over, so this cannot stop the memory a huge one
/// takes, but it stops anything being done with one.
@visibleForTesting
int mostLiveMessage = 16 * WireLimits.batchBody;

class LiveSocket implements LiveChannel {
  LiveSocket.fromSocket(this._ws) {
    _sub = _ws.listen((m) {
      try {
        final size = m is String ? m.length : (m is List<int> ? m.length : 0);
        if (size > mostLiveMessage) throw ServerProblem('bad_answer');
        if (m is String) {
          final j = jsonDecode(m);
          if (j is Map<String, dynamic>) _in.add(Frame(j));
        } else if (m is List<int>) {
          for (final f in decodeFrames(Uint8List.fromList(m))) {
            _in.add(f);
          }
        }
      } on Object catch (e) {
        // A message the app cannot read: the connection is not trusted any
        // more. Closing makes the bridge reconnect from what it has written.
        _in.addError(e);
        unawaited(close(e is ServerProblem ? 1009 : 4400));
      }
    }, onDone: () {
      _closeCode = _ws.closeCode;
      _in.close();
    }, onError: (Object e) {
      _in.addError(e);
    });
  }

  final WebSocket _ws;
  late final StreamSubscription<dynamic> _sub;
  final StreamController<Frame> _in = StreamController<Frame>();
  int? _closeCode;

  @override
  Stream<Frame> get messages => _in.stream;

  @override
  int? get closeCode => _closeCode;

  @override
  void send(Map<String, dynamic> message) => _ws.add(jsonEncode(message));

  @override
  void sendFrame(Map<String, dynamic> header, Uint8List body) =>
      _ws.add(encodeFrame(header, body));

  @override
  Future<void> close([int code = 1000]) async {
    try {
      await _ws.close(code);
    } catch (_) {}
    await _sub.cancel();
    if (!_in.isClosed) {
      _closeCode ??= code;
      await _in.close();
    }
  }
}
