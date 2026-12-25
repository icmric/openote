// Carrying a setup on after the connection is lost at any step: a server that
// is only ever tried again, never set up twice, never left out of the list.
// No network: a made-up server that can drop any one answer.
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/sync/server_carry_on.dart';
import 'package:openote/sync/server_client.dart';
import 'package:openote/sync/server_setup.dart';

/// A server that is waiting for its setup, then set up, with the recovery
/// code that only changes when it is used. [cut] names calls that fail with
/// no answer; `lost` names calls the server DID act on whose answer is lost.
class _Fake extends ServerClient {
  _Fake(super.origin, {this.cut = const {}, this.lost = const {}});
  Set<String> cut, lost;
  bool setUp = false;
  String? recovery;
  int signIns = 0;
  final codes = <String>{};
  int setups = 0;

  void _maybe(String call) {
    if (cut.contains(call)) throw ServerProblem('offline');
  }

  void _lose(String call) {
    if (lost.contains(call)) {
      lost = {...lost}..remove(call);
      throw ServerProblem('offline');
    }
  }

  @override
  Future<Map<String, dynamic>> discover() async {
    _maybe('discover');
    return {'state': setUp ? 'active' : 'setup'};
  }

  @override
  Future<bool> setupCodeWorks(String code) async {
    _maybe('check');
    return code == 'SETUP';
  }

  @override
  Future<Map<String, dynamic>> setup(Map<String, Object> form) async {
    _maybe('setup');
    if (setUp) throw ServerProblem('not_found');
    setUp = true;
    setups++;
    recovery = form['recoveryCode'] as String;
    final c = 'IN${++signIns}';
    codes.add(c);
    _lose('setup');
    return {'address': origin, 'code': c};
  }

  @override
  Future<Map<String, dynamic>> recover(String code) async {
    _maybe('recover');
    if (!setUp || code != recovery) throw ServerProblem('forbidden');
    final fresh = newRecoveryCode();
    recovery = fresh;
    final c = 'IN${++signIns}';
    codes.add(c);
    _lose('recover');
    return {'address': origin, 'code': c, 'recoveryCode': fresh};
  }
}

void main() {
  final first = newRecoveryCode();

  CarryOn make(_Fake f) => CarryOn(
      address: 'https://x.example',
      setupCode: 'SETUP',
      recoveryCode: first,
      kind: ServerKind.personal,
      name: 'Mine',
      adminName: 'Me',
      locale: 'en-AU',
      together: false,
      clientFor: (_) => f);

  /// A join that fails as told, the first [lose] times, with the code spent
  /// when [spend] (the server took it, the answer was lost).
  Future<String> Function(String, String) joiner(_Fake f,
      {int lose = 0, bool spend = false, List<String>? log}) {
    var n = 0;
    return (address, code) async {
      log?.add(code);
      if (!f.codes.contains(code)) throw ServerProblem('bad_code');
      if (n++ < lose) {
        if (spend) f.codes.remove(code);
        throw ServerProblem('offline');
      }
      f.codes.remove(code);
      return 'joined';
    };
  }

  /// Calls [run] again until it works, as pressing Try again does.
  Future<CarriedOn<String>> again(
      CarryOn c, Future<String> Function(String, String) join,
      {void Function(int)? between}) async {
    for (var i = 0; i < 6; i++) {
      try {
        return await c.run(join);
      } on ServerProblem catch (e) {
        expect(e.code, anyOf('offline', 'bad_code'));
        between?.call(i);
      }
    }
    fail('never finished');
  }

  test('all goes well: set up once, joined, the first recovery code stands',
      () async {
    final f = _Fake('https://x.example');
    final r = await make(f).run(joiner(f));
    expect(r.joined, 'joined');
    expect(r.newRecoveryCode, isNull);
    expect(f.setups, 1);
    expect(f.recovery, first);
  });

  for (final step in ['discover', 'check', 'setup']) {
    test('the connection is cut at $step: nothing is lost, trying again works',
        () async {
      final f = _Fake('https://x.example', cut: {step});
      final c = make(f);
      await expectLater(c.run(joiner(f)),
          throwsA(isA<ServerProblem>().having((e) => e.code, 'code', 'offline')));
      expect(f.setUp, isFalse);
      f.cut = {};
      final r = await c.run(joiner(f));
      expect(r.joined, 'joined');
      expect(f.setups, 1);
      expect(r.newRecoveryCode, isNull);
    });
  }

  test('the server set itself up but its answer was lost: the recovery code '
      'carries on and the new one is handed over', () async {
    final f = _Fake('https://x.example', lost: {'setup'});
    final c = make(f);
    final kept = <String>[];
    c.kept = (code) async => kept.add(code);
    final r = await again(c, joiner(f));
    expect(r.joined, 'joined');
    expect(f.setups, 1);
    expect(r.newRecoveryCode, isNotNull);
    expect(r.newRecoveryCode, isNot(first));
    expect(kept, [r.newRecoveryCode]);
    expect(f.recovery, r.newRecoveryCode);
  });

  test('the join failed after the server was made: the same code is tried '
      'again, the recovery code is not used up', () async {
    final f = _Fake('https://x.example');
    final r = await again(make(f), joiner(f, lose: 2));
    expect(r.joined, 'joined');
    expect(r.newRecoveryCode, isNull);
    expect(f.recovery, first);
    expect(f.setups, 1);
  });

  test('the server took the join but the answer was lost: the used code is '
      'refused, the recovery code gets in, the new one is handed over',
      () async {
    final f = _Fake('https://x.example');
    final c = make(f);
    final kept = <String>[];
    c.kept = (code) async => kept.add(code);
    final r = await again(c, joiner(f, lose: 1, spend: true));
    expect(r.joined, 'joined');
    expect(r.newRecoveryCode, isNotNull);
    expect(kept.length, 1);
    expect(f.recovery, kept.single);
    expect(f.setups, 1);
  });

  test('the recovery answer is lost: the next try uses the code it holds, '
      'not a third recovery code', () async {
    final f = _Fake('https://x.example', lost: {'setup', 'recover'});
    final c = make(f);
    final kept = <String>[];
    c.kept = (code) async => kept.add(code);
    // The recovery code in force is the one the server last made, so a lost
    // recover answer makes the next try fail until it is told; the person is
    // sent to the server's own recover page, never to a made-up success.
    Object? last;
    for (var i = 0; i < 4; i++) {
      try {
        await c.run(joiner(f));
        last = null;
        break;
      } on ServerProblem catch (e) {
        last = e;
      }
    }
    // The first recover's answer was lost, so the server's recovery code is
    // one this device never saw: it must say so, not pretend.
    expect(last, isA<ServerProblem>());
    expect((last as ServerProblem).code, 'bad_recovery_code');
  });

  test('a recovery code that is not one, or not this server’s, is refused',
      () async {
    final f = _Fake('https://x.example')..setUp = true;
    await expectLater(
        ServerSetup.recover('https://x.example', 'nope', clientFor: (_) => f),
        throwsA(isA<ServerProblem>()
            .having((e) => e.code, 'code', 'bad_recovery_code')));
    await expectLater(
        ServerSetup.recover('https://x.example', newRecoveryCode(),
            clientFor: (_) => f),
        throwsA(isA<ServerProblem>()
            .having((e) => e.code, 'code', 'bad_recovery_code')));
  });

  test('a recovery code is accepted however it is typed', () {
    final c = newRecoveryCode();
    expect(normaliseRecoveryCode(c.toLowerCase().replaceAll('-', ' ')), c);
    expect(normaliseRecoveryCode(c.replaceAll('-', '')), c);
    expect(normaliseRecoveryCode('${c}x'), isNull);
  });
}
