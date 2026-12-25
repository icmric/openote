// A browser follows a notebook by asking, not over a socket (docs/server/27).
// The channel must look like the live one to the bridge: a welcome once, items
// and caughtUp as they come, a close code when the server refuses, and no way
// to write.
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:openote/sync/server_client.dart';
import 'package:openote/sync/server_http.dart';
import 'package:openote/sync/server_wire.dart';

import 'support/wait.dart';

class _Fake implements ServerHttp {
  _Fake(this.onSend);
  final HttpAnswer Function(String method, Uri url) onSend;
  final calls = <String>[];

  @override
  String get platform => 'web';
  @override
  bool get hasSockets => false;
  @override
  Future<HttpAnswer> send(String method, Uri url, Map<String, String> headers,
      List<int> body, Duration timeout) async {
    calls.add('$method ${url.path}?${url.query}');
    // A real network yields to the event loop; without this a polling loop never lets a timer run.
    await Future<void>.delayed(const Duration(milliseconds: 1)); // sleep-ok: stands in for the network yielding to the event loop
    return onSend(method, url);
  }

  @override
  Future<LiveChannel> openLive(Uri url, List<String> protocols,
          Map<String, String> headers) =>
      throw StateError('a browser has no socket');
  @override
  void close() {}
}

HttpAnswer _frames(List<Frame> fs) => (
      status: 200,
      headers: const {},
      body: Uint8List.fromList([for (final f in fs) ...encodeFrame(f.header, f.body.isEmpty ? null : f.body)]),
    );

HttpAnswer _json(int status, Map<String, dynamic> j) => (
      status: status,
      headers: const {},
      body: Uint8List.fromList(utf8.encode(jsonEncode(j))),
    );

const _nb = '11111111-1111-4111-8111-111111111111';

void main() {
  test('hello starts it: one welcome, the items, caughtUp, then it waits', () async {
    var since = 0;
    final http = _Fake((m, u) {
      if (u.path.endsWith('/since')) {
        since++;
        return _frames([
          Frame({'t': 'welcome', 'epoch': 'e1'}),
          Frame({'t': 'caughtUp', 'pos': since == 1 ? 3 : 4}),
        ]);
      }
      // /wait: nothing new the first time, then something.
      return _json(200, {'pos': 4});
    });
    final c = ServerClient('https://s.example', http: http)..token = 't';
    final ch = await c.live(_nb);
    expect(ch, isA<PollingChannel>());
    final got = <String>[];
    final sub = ch.messages.listen((f) => got.add('${f.type}:${f.header['pos'] ?? ''}'));
    ch.send({'t': 'hello', 'have': 0, 'epoch': null, 'live': true});
    // Wait until the second round has been delivered.
    await eventually(() => got.length >= 3, what: 'the second round');
    await ch.close();
    await sub.cancel();
    // The second welcome is dropped: it would only repeat the first.
    expect(got, ['welcome:', 'caughtUp:3', 'caughtUp:4']);
  });

  test('it never writes: sending a batch is refused here', () async {
    final c = ServerClient('https://s.example', http: _Fake((m, u) => _json(200, {})))..token = 't';
    final ch = await c.live(_nb);
    expect(() => ch.sendFrame({'t': 'push'}, Uint8List(1)), throwsA(isA<ServerProblem>()));
    await ch.close();
  });

  test('a refusal ends it with the close code the bridge understands', () async {
    final http = _Fake((m, u) => _json(404, {'error': 'not_found'}));
    final c = ServerClient('https://s.example', http: http)..token = 't';
    final ch = await c.live(_nb);
    final done = ch.messages.toList();
    ch.send({'t': 'hello', 'have': 0, 'epoch': null});
    await done;
    expect(ch.closeCode, 4404);
  });

  test('without a session it does not even start', () async {
    final c = ServerClient('https://s.example', http: _Fake((m, u) => _json(200, {})));
    await expectLater(c.live(_nb), throwsA(isA<ServerProblem>()));
  });
}
