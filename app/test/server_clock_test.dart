// A device whose clock is minutes out still gets its signed calls through:
// the server says its own time when it refuses one for the clock (spec 15
// §3.2), and the app adds the difference and signs again, once. Times are
// milliseconds since 1970 in UTC on both sides, so time zones never matter.
// A small stand-in server on this device checks the times; no real server.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/sync/server_client.dart';
import 'package:openote/sync/server_wire.dart';

void main() {
  late HttpServer server;
  late int serverNow;
  final seenTimes = <int>[];
  var alwaysRefuse = false;

  setUp(() async {
    seenTimes.clear();
    alwaysRefuse = false;
    serverNow = 1800000000000;
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((r) async {
      await r.drain<void>();
      final h = r.headers.value('openote-signature') ?? '';
      final t = int.parse(RegExp(r't=(\d+)').firstMatch(h)![1]!);
      seenTimes.add(t);
      final ok = !alwaysRefuse && (t - serverNow).abs() <= 60000;
      r.response
        ..statusCode = ok ? 200 : 401
        ..headers.contentType = ContentType.json
        ..write(jsonEncode(ok
            ? {'people': []}
            : {
                'error': 'bad_signature',
                'message': 'clock',
                'reason': 'clock',
                'serverTime': serverNow,
              }));
      await r.response.close();
    });
  });
  tearDown(() => server.close(force: true));

  String origin() => 'http://127.0.0.1:${server.port}';
  final me = ServerIdentity(
      '0198f3c2-0000-7000-8000-00000000d001', DeviceKey.generate());

  test('ten minutes slow: refused once, then signed with the server time',
      () async {
    final slow = serverNow - 600000;
    final c = ServerClient(origin(), now: () => slow);
    addTearDown(c.close);
    final j = await c.manage('GET', '/api/v1/org/people', me);
    expect(j['people'], isEmpty);
    expect(seenTimes, [slow, serverNow]);

    // A second client for the same server starts corrected: one call.
    seenTimes.clear();
    final c2 = ServerClient(origin(), now: () => slow);
    addTearDown(c2.close);
    await c2.manage('GET', '/api/v1/org/people', me);
    expect(seenTimes, [serverNow]);
  });

  test('a refusal that is not about the clock is not tried again', () async {
    alwaysRefuse = true;
    final c = ServerClient(origin(), now: () => serverNow);
    addTearDown(c.close);
    await expectLater(
        c.manage('GET', '/api/v1/org/people', me),
        throwsA(isA<ServerProblem>()
            .having((e) => e.code, 'code', 'bad_signature')));
    // Signed again once with the server's time, then given up: never a loop.
    expect(seenTimes.length, 2);
  });
}
