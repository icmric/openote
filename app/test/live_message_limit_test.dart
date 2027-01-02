import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:openote/sync/server_http_native.dart';

void main() {
  test('a live message over the limit is refused and the connection closed', () async {
    final saved = mostLiveMessage;
    mostLiveMessage = 1 << 20;
    addTearDown(() => mostLiveMessage = saved);
    final server = await HttpServer.bind('127.0.0.1', 0);
    addTearDown(() => server.close(force: true));
    server.listen((r) async {
      final ws = await WebSocketTransformer.upgrade(r);
      ws.add('{"t":"hello"}');
      ws.add(Uint8List(3 << 20));
    });
    final ws = await WebSocket.connect('ws://127.0.0.1:${server.port}');
    final live = LiveSocket.fromSocket(ws);
    final seen = <String>[];
    final ended = Completer<void>();
    live.messages.listen((f) => seen.add(f.header['t'] as String),
        onError: (Object e) => seen.add('error'), onDone: ended.complete);
    await ended.future.timeout(const Duration(seconds: 20));
    expect(seen, ['hello', 'error']);
  });
}
