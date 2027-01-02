import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:openote/sync/server_client.dart' show ServerProblem;
import 'package:openote/sync/server_http_native.dart';

/// A server that answers with more than the app can hold must be cut off, not
/// held in memory until the device runs out.
void main() {
  late HttpServer server;
  late Uri base;
  var sent = 0;
  setUp(() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    base = Uri.parse('http://127.0.0.1:${server.port}');
    sent = 0;
    server.listen((r) async {
      try {
        if (r.uri.path == '/endless') {
          r.response.statusCode = 200; // no length: it just never stops
          final chunk = Uint8List(1 << 20);
          while (true) {
            r.response.add(chunk);
            sent += chunk.length;
            await r.response.flush();
            if (sent > (64 << 20)) break; // the test failed to cut it off
          }
        } else if (r.uri.path == '/declared') {
          r.response.headers.contentLength = 1 << 30;
          r.response.statusCode = 200;
          r.response.add(Uint8List(10));
          await r.response.flush();
          await Future<void>.delayed(const Duration(seconds: 5)); // sleep-ok: a server that drips slowly on purpose
        } else {
          r.response.write('{"ok":true}');
        }
      } catch (_) {}
      try {
        await r.response.close();
      } catch (_) {}
    });
  });
  tearDown(() => server.close(force: true));

  test('an answer that never stops is cut off at the limit', () async {
    mostAnswerBytes = 4 << 20;
    addTearDown(() => mostAnswerBytes = 512 << 20);
    final http = createServerHttp();
    await expectLater(
        http.send('GET', base.replace(path: '/endless'), {}, const [], const Duration(seconds: 20)),
        throwsA(isA<ServerProblem>()));
    expect(sent, lessThan(40 << 20));
    http.close();
  });

  test('an answer that says it is enormous is refused before it is read', () async {
    mostAnswerBytes = 4 << 20;
    addTearDown(() => mostAnswerBytes = 512 << 20);
    final http = createServerHttp();
    final sw = Stopwatch()..start();
    await expectLater(
        http.send('GET', base.replace(path: '/declared'), {}, const [], const Duration(seconds: 20)),
        throwsA(isA<ServerProblem>()));
    expect(sw.elapsedMilliseconds, lessThan(3000));
    http.close();
  });

  test('an ordinary answer still arrives', () async {
    final http = createServerHttp();
    final a = await http.send('GET', base.replace(path: '/x'), {}, const [], const Duration(seconds: 20));
    expect(a.status, 200);
    expect(String.fromCharCodes(a.body), '{"ok":true}');
    http.close();
  });
}
