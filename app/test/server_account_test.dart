// Joining a server and signing in, against a small stand-in server on this
// device that checks what the app sends (step 7b of
// docs/server/13-app-sync-plan.md). Temp folders only; the key store is the
// test map, never the real credential store.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/core/bytes.dart';
import 'package:openote/core/secret_store.dart';
import 'package:openote/sync/server_account.dart';
import 'package:openote/sync/server_client.dart';
import 'package:openote/sync/server_wire.dart';

const _org = '0198f3c2-0000-7000-8000-00000000e001';
const _device = '0198f3c2-0000-7000-8000-00000000d001';

/// Answers spec 15 calls from a script, and checks signatures as a server
/// would.
class _Stand {
  late HttpServer server;
  String get origin => 'http://127.0.0.1:${server.port}';
  final List<String> seen = [];
  Uint8List? publicKey;
  String org = _org;
  String joinAnswer = 'pending';
  String waitAnswer = 'approved';
  int sessions = 0;
  bool badSignatures = false;
  final Map<String, ({int status, Object body})> override = {};
  ({int status, Object body}) Function(String? signature, Map<String, dynamic>)?
      onLookup;

  Future<void> start() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen(_handle);
  }

  bool _signed(HttpRequest r, List<int> body) {
    final h = r.headers.value('openote-signature');
    final k = publicKey;
    if (h == null || k == null) return false;
    final m = RegExp(r'^t=(\d+),d=([0-9a-f-]+),s=(.+)$').firstMatch(h);
    if (m == null) return false;
    final text = signedRequestText(origin, r.method,
        r.uri.toString(), int.parse(m[1]!), body);
    return DeviceKey.verify(k, utf8.encode(text), unb64url(m[3]!));
  }

  Future<void> _handle(HttpRequest r) async {
    final body = await r.fold<List<int>>([], (a, b) => a..addAll(b));
    final path = r.uri.path;
    seen.add('${r.method} $path');
    expect(r.headers.value('openote-protocol'), '1');
    void send(int status, Object j) {
      r.response
        ..statusCode = status
        ..headers.contentType = ContentType.json
        ..write(jsonEncode(j));
      r.response.close();
    }

    if (path == '/api/v1/join/lookup' && onLookup != null) {
      final a = onLookup!(r.headers.value('openote-signature'),
          jsonDecode(utf8.decode(body)) as Map<String, dynamic>);
      return send(a.status, a.body);
    }
    final o = override[path];
    if (o != null) return send(o.status, o.body);
    Map<String, dynamic> j() => jsonDecode(utf8.decode(body)) as Map<String, dynamic>;
    switch ((r.method, path)) {
      case ('GET', '/.well-known/openote'):
        return send(200, {
          'org': org,
          'name': 'Riverside',
          'kind': 'school',
          'protocol': {'min': 1, 'max': 1},
          'state': 'active',
        });
      case ('POST', '/api/v1/join'):
        publicKey = unb64url(j()['publicKey'] as String);
        if (!_signed(r, body) || badSignatures) {
          return send(401, {'error': 'bad_signature', 'message': 'no'});
        }
        expect(j()['code'], 'KQ7M2XHP');
        return send(200, {'request': '0198f3c2-0000-7000-8000-00000000f001', 'state': joinAnswer});
      case ('GET', '/api/v1/join/0198f3c2-0000-7000-8000-00000000f001'):
        if (!_signed(r, body)) return send(401, {'error': 'bad_signature'});
        return send(200, {'state': waitAnswer});
      case ('POST', '/api/v1/session/challenge'):
        return send(200, {'nonce': 'bm9uY2Utbm9uY2Utbm9uY2U', 'expires': 0});
      case ('POST', '/api/v1/session'):
        final s = j();
        final ok = DeviceKey.verify(
            publicKey!,
            utf8.encode(sessionText(origin, s['nonce'] as String)),
            unb64url(s['signature'] as String));
        if (!ok) return send(401, {'error': 'bad_signature'});
        sessions++;
        return send(200, {
          'token': 'v1.x.y',
          'expires': DateTime.now().millisecondsSinceEpoch + 3600000,
          'person': {'id': '0198f3c2-0000-7000-8000-00000000a001', 'name': 'Sam', 'role': 'member'},
          'org': {'id': org, 'name': 'Riverside High', 'kind': 'school'},
          'notebooks': [
            {'id': '0198f3c2-0000-7000-8000-00000000b001', 'title': 'Physics', 'kind': 'shared', 'level': 'write', 'state': 'active'}
          ],
        });
    }
    send(404, {'error': 'not_found'});
  }
}

void main() {
  test('plain http is for private addresses only, by the whole address', () {
    for (final h in ['localhost', '127.0.0.1', '10.1.2.3', '192.168.0.9', '172.16.0.1', '172.31.9.9', 'nas.local']) {
      expect(plainHttpAllowed(h), isTrue, reason: h);
    }
    for (final h in ['10.example.com', '192.168.evil.org', '172.32.0.1', '11.0.0.1', '10.0.0.256', 'example.com']) {
      expect(plainHttpAllowed(h), isFalse, reason: h);
    }
  });

  late _Stand stand;
  late Directory ws;

  setUp(() async {
    SecretStore.debugBackend = {};
    SecretStore.debugRefuseWrites = false;
    stand = _Stand();
    await stand.start();
    ws = Directory.systemTemp.createTempSync('onote_server_account_');
  });
  tearDown(() async {
    SecretStore.debugBackend = null;
    SecretStore.debugRefuseWrites = false;
    await stand.server.close(force: true);
    ws.deleteSync(recursive: true);
  });

  Future<ServerAccount> join() => ServerAccount.join(
      workspace: ws.path,
      address: stand.origin,
      code: 'kq7m-2xhp',
      name: 'Sam',
      device: _device);

  test('join, wait for approval, sign in: signed with a key kept only in the '
      'key store', () async {
    final a = await join();
    expect(a.state, JoinState.pending);
    expect(a.org, _org);
    // The key is in the key store, and nowhere in the account file.
    final seed = SecretStore.debugBackend![ServerAccount.keyName(_org)];
    expect(seed, isNotNull);
    final file = File('${ws.path}/servers/$_org/account.json').readAsStringSync();
    expect(file.contains(seed!), isFalse);
    expect(file.contains('token'), isFalse);

    expect(await a.waitForAnswer(), JoinState.approved);
    final s = await a.ensureSession();
    expect(s.notebooks.single['title'], 'Physics');
    expect(a.orgName, 'Riverside High');
    // Kept while fresh: no second sign-in.
    await a.ensureSession();
    expect(stand.sessions, 1);

    // Read back from disk as the app would at its next start.
    final again = ServerAccount.all(ws.path).single;
    expect(again.state, JoinState.approved);
    expect(again.device, _device);
    expect(again.person, '0198f3c2-0000-7000-8000-00000000a001');
  });

  test('no key store: joining stops, nothing is asked of the server', () async {
    SecretStore.debugRefuseWrites = true;
    await expectLater(join(),
        throwsA(isA<ServerProblem>().having((e) => e.code, 'code', 'no_key_store')));
    expect(stand.seen.where((s) => s.contains('/join')), isEmpty);
  });

  test('a public http address is refused before anything is sent', () async {
    await expectLater(
        ServerAccount.join(
            workspace: ws.path,
            address: 'http://notes.school.example',
            code: 'KQ7M2XHP',
            name: 'Sam',
            device: _device),
        throwsA(isA<ServerProblem>().having((e) => e.code, 'code', 'bad_address')));
    await expectLater(
        ServerAccount.join(
            workspace: ws.path,
            address: stand.origin,
            code: 'KQ7',
            name: 'Sam',
            device: _device),
        throwsA(isA<ServerProblem>().having((e) => e.code, 'code', 'bad_code')));
    expect(stand.seen, isEmpty);
  });

  test('the same address answering as another organisation is refused',
      () async {
    await join();
    stand.org = '0198f3c2-0000-7000-8000-00000000e002';
    await expectLater(join(),
        throwsA(isA<ServerProblem>().having((e) => e.code, 'code', 'wrong_server')));
    expect(ServerAccount.all(ws.path).single.org, _org);
  });

  test("the server's refusals come back as its codes, never its message",
      () async {
    stand.override['/api/v1/join'] = (
      status: 409,
      body: {'error': 'code_closed', 'message': 'English words', 'reason': 'full'}
    );
    final e = await join().then<Object?>((_) => null, onError: (Object e) => e);
    expect(e, isA<ServerProblem>());
    final p = e as ServerProblem;
    expect(p.code, 'code_closed');
    expect(p.extra['reason'], 'full');
    expect(p.toString().contains('English words'), isFalse);
  });

  test('a server that cannot be reached is "offline"', () async {
    final port = stand.server.port;
    await stand.server.close(force: true);
    final c = ServerClient('http://127.0.0.1:$port');
    await expectLater(
        c.discover(), throwsA(isA<ServerProblem>().having((e) => e.offline, 'offline', isTrue)));
  });

  test('a lost key means joining again, not a guess', () async {
    final a = await join();
    await a.waitForAnswer();
    SecretStore.debugBackend!.clear();
    a.session = null;
    await expectLater(a.ensureSession(),
        throwsA(isA<ServerProblem>().having((e) => e.code, 'code', 'no_key')));
  });

  test('a notebook id from the server is checked before it names a folder',
      () async {
    final a = await join();
    expect(a.notebookDir('0198f3c2-0000-7000-8000-00000000b001'),
        endsWith('0198f3c2-0000-7000-8000-00000000b001.onotebook'));
    expect(() => a.notebookDir('../../evil'), throwsA(isA<ServerProblem>()));
  });

  test('reconnect waits grow to a minute, with jitter, and retryAfter wins',
      () {
    final waits = [for (var i = 0; i < 9; i++) reconnectWait(i).inMilliseconds];
    expect(waits.first, inInclusiveRange(500, 1500));
    expect(waits.last, inInclusiveRange(30000, 90000));
    expect(reconnectWait(3, retryAfter: 42), const Duration(seconds: 42));
  });

  test('a code is looked up before joining: what it joins, who is asked, '
      'what the server needs', () async {
    stand.override['/api/v1/join/lookup'] = (
      status: 200,
      body: {
        'scope': 'space',
        'org': 'Riverside High School',
        'space': {'name': 'Year 10 Physics', 'color': 'fern', 'leads': ['Ms Patel']},
        'mode': 'approve',
        'needs': {
          'memberId': {'pattern': r'^[0-9]{7}$', 'example': '1234567'},
          'email': false
        },
        'open': true,
      }
    );
    final f = await ServerAccount.lookup(address: stand.origin, code: 'kq7m 2xhp');
    expect(f.origin, stand.origin);
    expect(f.title, 'Year 10 Physics');
    expect(f.orgName, 'Riverside High School');
    expect(f.isSpace, isTrue);
    expect(f.needsApproval, isTrue);
    expect(f.approver, 'Ms Patel');
    expect(f.needsMemberId, isTrue);
    expect(f.memberIdExample, '1234567');
    expect(f.needsEmail, isFalse);
    // Nothing was sent that names this device.
    expect(stand.seen, ['POST /api/v1/join/lookup']);
    expect(stand.publicKey, isNull);
  });

  test('a try can be signed, with the key and platform and no name, and an '
      'odd key does not stop a good code', () async {
    final heard = <Map<String, dynamic>>[];
    var refuse = false;
    final signs = <String?>[];
    stand.onLookup = (h, b) {
      signs.add(h);
      heard.add(b);
      return refuse && h != null
          ? (status: 401, body: {'error': 'bad_signature'})
          : (
              status: 200,
              body: {'scope': 'staff', 'org': 'Riverside', 'mode': 'open',
                'needs': {'memberId': null, 'email': false}, 'open': true}
            );
    };
    const me = '0198f3c2-0000-7000-8000-00000000d00a';
    await ServerAccount.lookup(
        address: stand.origin, code: 'KQ7M2XHP', device: me);
    expect(signs.single, contains('d=$me'));
    expect(heard.single.keys, unorderedEquals(['code', 'publicKey', 'platform']));
    refuse = true;
    final f = await ServerAccount.lookup(
        address: stand.origin, code: 'KQ7M2XHP', device: me);
    expect(f.title, 'Riverside');
    expect(signs.last, isNull);
  });

  test('a staff code joins the organisation; a closed code is refused before '
      'anything else is asked', () async {
    stand.override['/api/v1/join/lookup'] = (
      status: 200,
      body: {'scope': 'staff', 'org': 'Riverside', 'mode': 'open',
        'needs': {'memberId': null, 'email': true}, 'open': true}
    );
    final f = await ServerAccount.lookup(address: stand.origin, code: 'KQ7M2XHP');
    expect(f.title, 'Riverside');
    expect(f.isSpace, isFalse);
    expect(f.needsApproval, isFalse);
    expect(f.approver, isNull);
    expect(f.needsMemberId, isFalse);
    expect(f.needsEmail, isTrue);

    stand.override['/api/v1/join/lookup'] = (
      status: 200,
      body: {'scope': 'space', 'org': 'Riverside', 'open': false, 'reason': 'paused'}
    );
    await expectLater(
        ServerAccount.lookup(address: stand.origin, code: 'KQ7M2XHP'),
        throwsA(isA<ServerProblem>().having((e) => e.code, 'code', 'code_closed')));
    // A typo never reaches the server.
    await expectLater(ServerAccount.lookup(address: stand.origin, code: 'KQ7'),
        throwsA(isA<ServerProblem>().having((e) => e.code, 'code', 'bad_code')));
    await expectLater(ServerAccount.lookup(address: 'http://example.com', code: 'KQ7M2XHP'),
        throwsA(isA<ServerProblem>().having((e) => e.code, 'code', 'bad_address')));
  });
}
