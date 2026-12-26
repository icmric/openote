// Signing in to an Openote Server with an account Openote is registered with
// (Microsoft), on the app's side: what it asks the server, what it hands over,
// and what each answer means. The browser part is faked; the server's checks
// are tested there against a stand-in provider.
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/core/secret_store.dart';
import 'package:openote/sync/server_account.dart';
import 'package:openote/sync/server_client.dart';

const _org = '11111111-2222-3333-4444-555555555555';

class _Server extends ServerClient {
  _Server(super.origin,
      {this.offers = true, this.answer = const {}, this.oidc = false});
  final bool offers;
  final bool oidc;
  final Map<String, dynamic> answer;
  final finished = <List<String>>[];
  @override
  Future<Map<String, dynamic>> discover() async =>
      {'org': _org, 'name': 'Riverside'};
  @override
  Future<Map<String, dynamic>> signinAppOptions() async => {
        'providers': [
          if (offers) {'provider': 'microsoft', 'clientId': 'x'},
          if (oidc)
            {
              'provider': 'oidc',
              'clientId': 'ours',
              'issuer': 'https://idp.example/org'
            },
        ]
      };
  @override
  Future<Map<String, dynamic>> signinAppStart(ServerIdentity as,
          {String? label}) async =>
      {'id': 'attempt-1', 'nonce': 'nonce-from-server', 'expires': 1};
  @override
  Future<Map<String, dynamic>> signinAppFinish(
      ServerIdentity as, String id, String provider, String idToken) async {
    finished.add([id, provider, idToken]);
    return answer;
  }
}

void main() {
  setUp(() => SecretStore.debugBackend = {});
  tearDown(() => SecretStore.debugBackend = null);

  test('hands the server\'s nonce to the sign-in and the signed token back',
      () async {
    final s = _Server('https://notes.example',
        answer: {'state': 'done', 'code': 'ABC123', 'as': 'Amy'});
    String? seen;
    final r = await ServerAccount.signInWithAccount(
      address: 'notes.example',
      device: 'dev-1',
      clientFor: (_) => s,
      signIn: (nonce) async {
        seen = nonce;
        return 'signed.token.here';
      },
    );
    expect(seen, 'nonce-from-server');
    expect(s.finished.single, ['attempt-1', 'microsoft', 'signed.token.here']);
    expect(r.state, 'done');
    expect(r.code, 'ABC123');
    expect(r.as, 'Amy');
  });

  test('says why when the server turns the person away', () async {
    final s = _Server('https://notes.example',
        answer: {'state': 'failed', 'reason': 'wrong_domain'});
    final r = await ServerAccount.signInWithAccount(
      address: 'notes.example',
      device: 'dev-1',
      clientFor: (_) => s,
      signIn: (_) async => 'signed.token.here',
    );
    expect(r.state, 'failed');
    expect(r.reason, 'wrong_domain');
    expect(r.code, isNull);
  });

  test('does not start a browser sign-in when the server does not offer it',
      () async {
    var asked = false;
    await expectLater(
      ServerAccount.signInWithAccount(
        address: 'notes.example',
        device: 'dev-1',
        clientFor: (_) => _Server('https://notes.example', offers: false),
        signIn: (_) async {
          asked = true;
          return 'x';
        },
      ),
      throwsA(isA<ServerProblem>()),
    );
    expect(asked, isFalse);
  });

  test('an organisation\'s own sign-in is offered and finished the same way',
      () async {
    final s = _Server('https://notes.example',
        offers: false,
        oidc: true,
        answer: {'state': 'done', 'code': 'ABC123', 'as': 'Kid'});
    final r = await ServerAccount.signInWithAccount(
      address: 'notes.example',
      device: 'dev-1',
      provider: 'oidc',
      clientFor: (_) => s,
      signIn: (_) async => 'signed.token.here',
    );
    expect(s.finished.single, ['attempt-1', 'oidc', 'signed.token.here']);
    expect(r.code, 'ABC123');
    final listed = await ServerAccount.appSignInProviders('notes.example',
        clientFor: (_) => s);
    expect(listed.single['issuer'], 'https://idp.example/org');
  });

  test('a provider that does not name itself as its address is not signed in to',
      () async {
    await expectLater(
      ServerAccount.organisationIdToken(
          'https://idp.example/org', 'ours', 'n',
          getJson: (_) async => {
                'issuer': 'https://evil.example',
                'authorization_endpoint': 'https://evil.example/a',
                'token_endpoint': 'https://evil.example/t'
              }),
      throwsA(isA<ServerProblem>()),
    );
    await expectLater(
      ServerAccount.organisationIdToken('http://idp.example/org', 'ours', 'n',
          getJson: (_) async => {}),
      throwsA(isA<ServerProblem>()),
    );
  });
}
