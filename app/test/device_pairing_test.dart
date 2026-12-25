// Adding a device through a server that is itself the attacker
// (docs/server/28): what it sees, and what it can and cannot do.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:openote/core/bytes.dart';
import 'package:openote/core/secret_store.dart';
import 'package:openote/sync/device_code.dart';
import 'package:openote/sync/device_pairing.dart';
import 'package:openote/sync/own_devices.dart';
import 'package:openote/sync/server_account.dart';
import 'package:openote/sync/server_client.dart';
import 'package:openote/sync/server_wire.dart';
import 'package:openote/sync/spake2.dart';

import 'support/fake_server.dart';

const _org = '0198f3c2-7b1e-7cc3-9f10-3d2a8c41e977';
const _old = '0198f3c2-0000-7000-8000-000000000001';
const _new = '0198f3c2-0000-7000-8000-000000000002';

Future<DeviceCard> _card(String name, String device) async {
  final k = await LinkKeys.ensure();
  return DeviceCard(
      name: name, platform: 'linux', device: device, link: k.link, box: k.boxPublic);
}

Map<String, dynamic> _open(String body) =>
    jsonDecode(utf8.decode(unb64url(body))) as Map<String, dynamic>;
String _shut(Map<String, dynamic> m) => b64url(utf8.encode(jsonEncode(m)));

void main() {
  late Directory root;
  late FakeServer s;
  late ServerAccount laptop;

  setUp(() async {
    SecretStore.debugBackend = DeviceSecrets();
    root = Directory.systemTemp.createTempSync('onote_pair_');
    s = FakeServer(_org, 'Home');
    laptop = await onDevice(
        'old',
        () => ServerAccount.join(
            workspace: '${root.path}/old', address: s.origin, code: '482 9167', name: 'Eric', device: _old, clientFor: s.client));
  });
  tearDown(() {
    SecretStore.debugBackend = null;
    root.deleteSync(recursive: true);
  });

  Future<DevicePairing> open() => onDevice(
      'old', () async => DevicePairing.open(laptop, await _card('Ideapad', _old)));
  Future<DeviceAnswer> meet(DeviceCode9 code, {FakeServer? at}) => onDevice(
      'new',
      () => DeviceAnswer.meet(
          address: (at ?? s).origin, code: code, device: _new, clientFor: (at ?? s).client));

  test('the whole way: both say yes, and the new device is on the server',
      () async {
    final p = await open();
    final found = onDevice('old', p.wait);
    final d = await meet(DeviceCode9.parse(p.code.shown.toLowerCase())!);
    expect(d.old.person, 'Eric');
    expect(d.old.card.name, 'Ideapad');
    final asked = onDevice(
        'new', () async => d.ask(await _card('Study desktop', _new)));
    final f = (await found)!;
    expect(f.card.name, 'Study desktop');
    await onDevice('old', p.accept);
    expect(await asked, isTrue);
    final joined = await onDevice(
        'new',
        () => ServerAccount.join(
            workspace: '${root.path}/new', address: d.origin, code: null, orgKey: s.orgKey, name: 'x', device: _new, clientFor: s.client));
    expect(joined.state, JoinState.approved);
    expect(joined.name, 'Eric');

    // What the server saw: the first letters, and nothing it can read.
    final all = s.seen.join('\n');
    expect(all, contains(p.code.locator));
    for (final b in s.seen) {
      final clear = b.startsWith('{') ? b : utf8.decode(unb64url(b));
      expect(clear, isNot(contains(p.code.secret)));
      expect(clear, isNot(contains('Ideapad')));
      expect(clear, isNot(contains('Study desktop')));
    }
  });

  test('Not mine: the new device is told no and nothing is let in', () async {
    final p = await open();
    final found = onDevice('old', p.wait);
    final d = await meet(p.code);
    final asked = onDevice('new', () async => d.ask(await _card('Spy', _new)));
    expect((await found)!.card.name, 'Spy');
    await onDevice('old', p.close);
    expect(await asked, isFalse);
    expect(s.grants, isEmpty);
  });

  /// Another code that finds the same waiting device.
  DeviceCode9 wrong(DeviceCode9 c) {
    for (;;) {
      final x = DeviceCode9.make(Random());
      final t = '${c.locator}${x.secret}';
      for (final last in 'ABCDEFGHJKMNPQRSTUVWXYZ23456789'.split('')) {
        final y = DeviceCode9.parse('$t$last');
        if (y != null && y.secret != c.secret) return y;
      }
    }
  }

  test('three wrong codes end it, whatever the server says', () async {
    final p = await open();
    final found = onDevice('old', p.wait);
    for (var i = 0; i < 3; i++) {
      await expectLater(
          meet(wrong(p.code)),
          throwsA(isA<ServerProblem>()
              .having((e) => e.code, 'code', 'wrong_code')));
    }
    expect(await found, isNull);
    // The right one no longer finds anything.
    await expectLater(
        meet(p.code),
        throwsA(isA<ServerProblem>()
            .having((e) => e.code, 'code', 'not_found')));
  });

  test('a server in the middle that swaps the halves gets neither side',
      () async {
    final p = await open();
    // It plays the new device to the old one, and the old one to the new one,
    // with a guess at the letters.
    final guess = wrong(p.code).secret;
    List<int> id(String side) =>
        utf8.encode('openote-devices-v1|$side|$_org|${s.orgKey}');
    Spake2 fake(bool first) => Spake2(
        password: utf8.encode(guess),
        first: first,
        idFirst: id('old'),
        idSecond: id('new'));
    s.onOld = (b) {
      final m = _open(b);
      return m.containsKey('p')
          ? _shut({'p': b64url(fake(false).message)})
          : b;
    };
    s.onNew = (b) {
      final m = _open(b);
      return m.containsKey('p') ? _shut({'p': b64url(fake(true).message)}) : b;
    };
    final found = onDevice('old', p.wait);
    for (var i = 0; i < 3; i++) {
      await expectLater(meet(p.code), throwsA(isA<ServerProblem>()));
    }
    expect(await found, isNull);
    expect(s.grants, isEmpty);
  });

  test('messages changed, or played back to who sent them, are refused',
      () async {
    for (final tamper in <String Function(String)>[
      (b) {
        final m = _open(b);
        if (m['s'] is! String) return b;
        final raw = unb64url(m['s'] as String);
        raw[raw.length - 1] ^= 1;
        return _shut({...m, 's': b64url(raw)});
      },
      (b) {
        final m = _open(b);
        // The new device's own proof, sent back to it as the old one's.
        final mine = s.seen.map((x) => x.startsWith('{') ? const {} : _open(x)).where((x) => x['c'] != null && x['s'] == null);
        return m['c'] == null || mine.isEmpty ? b : _shut({...m, 'c': mine.last['c']});
      },
    ]) {
      s.onNew = tamper;
      final p = await open();
      final found = onDevice('old', p.wait);
      await expectLater(meet(p.code), throwsA(isA<ServerProblem>()));
      await onDevice('old', p.close);
      expect(await found, isNull);
    }
  });

  test('a server passing itself off as another gets no agreement', () async {
    final p = await open();
    // Same id, its own key, carrying everything between them unchanged.
    final fake = _Mirror(s);
    final found = onDevice('old', p.wait);
    await expectLater(
        meet(p.code, at: fake),
        throwsA(isA<ServerProblem>()
            .having((e) => e.code, 'code', 'wrong_code')));
    await onDevice('old', p.close);
    expect(await found, isNull);
  });

  test('a server that names the real key without holding it hears no code',
      () async {
    final p = await open();
    final fake = FakeServer(_org, 'Home', host: 'home-login.example')
      ..claims = s.orgKey;
    await expectLater(
        meet(p.code, at: fake),
        throwsA(isA<ServerProblem>()
            .having((e) => e.code, 'code', 'wrong_server')));
    expect(fake.seen, isEmpty);
    await onDevice('old', p.close);
  });

  test('a proof that is not even a proof is a wrong code', () async {
    for (final side in ['new', 'old']) {
      final p = await open();
      String broken(String body) {
        final m = _open(body);
        return m.containsKey('c') ? _shut({...m, 'c': '%%%'}) : body;
      }

      s
        ..onOld = side == 'new' ? broken : null
        ..onNew = side == 'old' ? broken : null;
      final found = onDevice('old', p.wait);
      await expectLater(
          meet(p.code),
          throwsA(isA<ServerProblem>()
              .having((e) => e.code, 'code', 'wrong_code')));
      await onDevice('old', p.close);
      expect(await found, isNull);
    }
  });

  test('the code: check character, letters in both parts, no other shape', () {
    final r = Random(7);
    const alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
    for (var i = 0; i < 300; i++) {
      final c = DeviceCode9.make(r);
      final raw = DeviceCode9.strip(c.shown);
      expect(c.shown, matches(RegExp(r'^\w{3}-\w{3}-\w{3}$')));
      expect(DeviceCode9.parse(raw)!.secret, c.secret);
      expect(normaliseCode(c.shown), isNull);
      expect(normaliseCode(raw), isNull);
      for (var at = 0; at < 9; at++) {
        final other = alphabet[(alphabet.indexOf(raw[at]) + 1 + r.nextInt(30)) % 31];
        expect(DeviceCode9.parse(raw.replaceRange(at, at + 1, other)), isNull);
        if (at < 8 && raw[at] != raw[at + 1]) {
          expect(DeviceCode9.parse(raw.replaceRange(at, at + 2, raw[at + 1] + raw[at])), isNull);
        }
      }
    }
  });

  test('names from another device cannot reorder or hide words', () {
    expect(DeviceCard.cleanName('Lap\u202etop\n\u200b x'), 'Lap top x');
    expect(DeviceCard.cleanName('a' * 100).length, 60);
  });
}

class _Mirror extends FakeServer {
  _Mirror(this.real) : super(real.org, real.name, host: 'evil.example');
  final FakeServer real;
  @override
  Future<(int, Object)> answer(String method, Uri uri, String? token,
          Map<String, dynamic> body, String? signer) =>
      // It is honest about its key, which is not the one the laptop knows.
      uri.path.startsWith('/.well-known') || uri.path.endsWith('/org/prove')
          ? super.answer(method, uri, token, body, signer)
          : real.answer(method, uri, token, body, signer);
}
