// Setting up a server from the app (docs/server/14 §3.5): the recovery code
// is made here in the server's own format, and the time zone is only ever
// what the system says outright. No network.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/sync/server_client.dart';
import 'package:openote/sync/server_setup.dart';

/// Answers as a server waiting to be set up, and keeps what setup sent.
class _Waiting extends ServerClient {
  _Waiting(super.origin);
  Map<String, Object>? sent;
  @override
  Future<Map<String, dynamic>> discover() async => {'state': 'setup'};
  @override
  Future<Map<String, dynamic>> setup(Map<String, Object> form) async {
    sent = form;
    return {'address': origin, 'code': 'ABCD-EFGH'};
  }
}

void main() {
  test('a recovery code is six groups of four from the code letters', () {
    final seen = <String>{};
    for (var i = 0; i < 200; i++) {
      final c = newRecoveryCode();
      expect(
          c,
          matches(RegExp(
              r'^([ABCDEFGHJKMNPQRSTUVWXYZ23456789]{4}-){5}[ABCDEFGHJKMNPQRSTUVWXYZ23456789]{4}$')));
      seen.add(c);
    }
    expect(seen.length, 200);
    expect(newRecoveryCode(Random(1)), newRecoveryCode(Random(1)));
  });

  test('the time zone is what the system says, or an offset, never a guess',
      () {
    expect(deviceTimeZone(env: {'TZ': 'Australia/Sydney'}), 'Australia/Sydney');
    expect(
        deviceTimeZone(
            env: {}, localtimeLink: '/usr/share/zoneinfo/Europe/Berlin'),
        'Europe/Berlin');
    // An abbreviation or nothing to go on: the offset, as IANA counts it.
    expect(
        deviceTimeZone(
            env: {'TZ': 'AEST'},
            localtimeLink: '',
            offset: const Duration(hours: 10)),
        'Etc/GMT-10');
    expect(
        deviceTimeZone(
            env: {}, localtimeLink: '', offset: const Duration(hours: -5)),
        'Etc/GMT+5');
    expect(
        deviceTimeZone(
            env: {},
            localtimeLink: '',
            offset: const Duration(hours: 5, minutes: 30)),
        'UTC');
  });

  test('setup says whether the server updates itself: on unless turned off',
      () async {
    Future<Map<String, Object>> sent({bool? auto}) async {
      late _Waiting c;
      final s = await ServerSetup.at('https://notes.example.org',
          clientFor: (o) => c = _Waiting(o));
      if (auto == null) {
        await s.finish(
            code: 'x',
            kind: ServerKind.personal,
            name: 'n',
            adminName: 'a',
            recoveryCode: 'r');
      } else {
        await s.finish(
            code: 'x',
            kind: ServerKind.personal,
            name: 'n',
            adminName: 'a',
            recoveryCode: 'r',
            autoUpdate: auto);
      }
      return c.sent!;
    }

    expect((await sent())['updatesAuto'], isTrue);
    expect((await sent(auto: false))['updatesAuto'], isFalse);
  });

  group('a server just put at a new address', () {
    Future<ServerSetup> go(_Settling Function(String) make,
            {Duration wait = const Duration(seconds: 20)}) =>
        ServerSetup.atNew('https://notes.example.org', 'x',
            clientFor: make, wait: wait, every: Duration.zero);

    test('that goes quiet for a moment after answering is tried again',
        () async {
      final fails = ['offline', 'busy', 'offline'];
      var tries = 0;
      await go((o) {
        tries++;
        return _Settling(o, fails.isEmpty ? null : fails.removeAt(0));
      });
      expect(tries, 4);
    });

    test('is not asked again when it gives a real answer', () async {
      var tries = 0;
      await expectLater(
          go((o) {
            tries++;
            return _Settling(o, 'bad_answer');
          }),
          throwsA(isA<ServerProblem>()
              .having((e) => e.code, 'code', 'bad_answer')));
      expect(tries, 1);
    });

    test('that never answers is said to be out of reach', () async {
      await expectLater(
          go((o) => _Settling(o, 'offline'), wait: Duration.zero),
          throwsA(
              isA<ServerProblem>().having((e) => e.offline, 'offline', true)));
    });
  });
}

/// Answers discovery, then fails the code check with [problem] (null: works).
class _Settling extends _Waiting {
  _Settling(super.origin, this.problem);
  final String? problem;

  @override
  Future<bool> setupCodeWorks(String code) async {
    final p = problem;
    if (p != null) throw ServerProblem(p);
    return true;
  }
}
