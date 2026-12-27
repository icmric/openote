// A server that has moved to a new address (docs/server/05 §8.2a): the device
// carries on there only when the server shows it is the same organisation,
// with a signature over that very address. Anything else changes nothing.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/core/bytes.dart';
import 'package:openote/core/secret_store.dart';
import 'package:openote/sync/server_account.dart';
import 'package:openote/sync/server_client.dart';
import 'package:openote/sync/server_wire.dart';

const _org = '0198f3c2-0000-7000-8000-00000000e001';
const _device = '0198f3c2-0000-7000-8000-00000000d001';

/// What a server at one address says and does.
class _Fake extends ServerClient {
  _Fake(super.origin,
      {required this.org,
      required this.orgKey,
      this.signWith,
      this.knowsDevice = true});
  final String org;
  final DeviceKey orgKey;

  /// The key it signs the proof with (a fake server has not got the real one).
  final DeviceKey? signWith;
  final bool knowsDevice;
  final String state = 'active';
  final calls = <String>[];

  String get _pub => b64url(orgKey.publicKey);

  @override
  Future<Map<String, dynamic>> discover() async {
    calls.add('discover');
    return {'org': org, 'key': _pub, 'state': state};
  }

  @override
  Future<String> prove(String nonce) async {
    calls.add('prove');
    // Signs for the address that answers, as the real server does.
    final text = utf8.encode('openote-org-v1\n$origin\n$nonce');
    return b64url((signWith ?? orgKey).sign(text));
  }

  @override
  Future<ServerSession> signIn(ServerIdentity as) async {
    calls.add('signIn');
    if (!knowsDevice) throw ServerProblem('unknown_device');
    return ServerSession({
      'token': 'v1.x.y',
      'expires': 4102444800000,
      'person': {'id': 'p1', 'name': 'Sam', 'role': 'member'},
      'org': {'id': org, 'name': 'Riverside', 'key': _pub},
    });
  }
}

void main() {
  late Directory ws;
  late DeviceKey orgKey;
  late ServerAccount account;

  setUp(() {
    SecretStore.debugBackend = {};
    ws = Directory.systemTemp.createTempSync('onote_server_move_');
    orgKey = DeviceKey.generate();
    final dir = Directory('${ws.path}/servers/$_org')..createSync(recursive: true);
    File('${dir.path}/account.json').writeAsStringSync(jsonEncode({
      'origin': 'https://old.example',
      'org': _org,
      'orgKey': b64url(orgKey.publicKey),
      'orgName': 'Riverside',
      'kind': 'school',
      'device': _device,
      'name': 'Sam',
      'state': 'approved',
    }));
    SecretStore.debugBackend![ServerAccount.keyName(_org)] =
        b64url(DeviceKey.generate().seed);
    account = ServerAccount.all(ws.path).single;
  });
  tearDown(() {
    SecretStore.debugBackend = null;
    ws.deleteSync(recursive: true);
  });

  Future<void> move(_Fake Function(String) make) =>
      account.changeAddress('https://new.example', clientFor: make);

  test('the same organisation, proving itself at the new address, is carried on with', () async {
    late _Fake used;
    await move((o) => used = _Fake(o, org: _org, orgKey: orgKey));
    expect(account.origin, 'https://new.example');
    expect(account.client, same(used));
    expect(used.calls, ['discover', 'prove', 'signIn']);
    // Kept for the next start.
    expect(ServerAccount.all(ws.path).single.origin, 'https://new.example');
  });

  test('a fake server that repeats the organisation id and key cannot sign for it', () async {
    await expectLater(
        move((o) => _Fake(o,
            org: _org, orgKey: orgKey, signWith: DeviceKey.generate())),
        throwsA(isA<ServerProblem>().having((e) => e.code, 'code', 'wrong_server')));
    expect(account.origin, 'https://old.example');
  });

  test('a fake server with its own key, or another organisation, is refused before anything is sent', () async {
    late _Fake used;
    await expectLater(
        move((o) => used = _Fake(o, org: _org, orgKey: DeviceKey.generate())),
        throwsA(isA<ServerProblem>().having((e) => e.code, 'code', 'wrong_server')));
    expect(used.calls, ['discover']);
    await expectLater(
        move((o) => used = _Fake(o, org: 'other', orgKey: orgKey)),
        throwsA(isA<ServerProblem>().having((e) => e.code, 'code', 'wrong_server')));
    expect(used.calls, ['discover']);
    expect(account.origin, 'https://old.example');
  });

  test('a server that does not know this device changes nothing', () async {
    await expectLater(
        move((o) => _Fake(o, org: _org, orgKey: orgKey, knowsDevice: false)),
        throwsA(isA<ServerProblem>().having((e) => e.code, 'code', 'unknown_device')));
    expect(account.origin, 'https://old.example');
  });

  test('a device that never saw the server key cannot tell, and says so', () async {
    account.orgKey = null;
    await expectLater(
        move((o) => _Fake(o, org: _org, orgKey: orgKey)),
        throwsA(isA<ServerProblem>().having((e) => e.code, 'code', 'no_server_key')));
  });

  test('a bad address is refused, and the same address is nothing to do', () async {
    await expectLater(account.changeAddress(''),
        throwsA(isA<ServerProblem>().having((e) => e.code, 'code', 'bad_address')));
    await account.changeAddress('https://old.example');
    expect(account.origin, 'https://old.example');
  });
}
