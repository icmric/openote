import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:openote/sync/cloudflare_oauth.dart';

const _words = (
  done: 'Signed in',
  failed: 'Failed',
  doneBody: 'Back',
  failedBody: 'Retry',
  open: 'Open'
);

/// Plays the browser: opens the sign-in address's redirect with [answer].
Future<bool> Function(String) _browser(
    Map<String, String> Function(Uri sent) answer,
    {void Function(Uri sent)? seen}) {
  return (url) async {
    final sent = Uri.parse(url);
    seen?.call(sent);
    final back = Uri.parse(sent.queryParameters['redirect_uri']!)
        .replace(queryParameters: answer(sent));
    unawaited(Future(() async {
      final c = HttpClient();
      final r = await (await c.getUrl(back)).close();
      await r.drain<void>();
      c.close(force: true);
    }));
    return true;
  };
}

void main() {
  tearDown(() {
    CloudflareOAuth.debugOpenBrowser = null;
    CloudflareOAuth.debugTokenEndpoint = null;
  });

  test('PKCE challenge matches the RFC 7636 example', () {
    expect(
        CloudflareOAuth.challengeFor(
            'dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk'),
        'E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM');
  });

  test('making a server asks for Admin, updating one only for Editor', () {
    expect(kCloudflareSetupScopes, contains('workers-scripts.admin'));
    expect(kCloudflareSetupScopes, isNot(contains('workers-scripts.edit')));
    expect(kCloudflareUpdateScopes, contains('workers-scripts.edit'));
    expect(kCloudflareUpdateScopes, isNot(contains('workers-scripts.admin')));
    expect(kCloudflareUpdateScopes.length, kCloudflareSetupScopes.length);
  });

  test('asks with PKCE, a loopback address, and exchanges the code', () async {
    Uri? sent;
    Map<String, String>? exchanged;
    CloudflareOAuth.debugOpenBrowser = _browser(
        (s) => {'code': 'the-code', 'state': s.queryParameters['state']!},
        seen: (s) => sent = s);
    CloudflareOAuth.debugTokenEndpoint = (body) async {
      exchanged = body;
      return (200, {'access_token': 'at', 'id_token': 'id'});
    };
    final g = await CloudflareOAuth(clientId: 'cid')
        .signIn(scopes: ['a.read', 'b.write'], words: _words);
    expect(g.accessToken, 'at');
    expect(g.idToken, 'id');
    final q = sent!.queryParameters;
    expect(sent!.host, 'dash.cloudflare.com');
    expect(q['client_id'], 'cid');
    expect(q['response_type'], 'code');
    expect(q['code_challenge_method'], 'S256');
    expect(q['scope'], 'a.read b.write');
    expect(q['redirect_uri'], startsWith('http://127.0.0.1:5368'));
    expect(q['redirect_uri'], endsWith('/callback'));
    expect(exchanged!['code'], 'the-code');
    expect(exchanged!['redirect_uri'], q['redirect_uri']);
    expect(CloudflareOAuth.challengeFor(exchanged!['code_verifier']!),
        q['code_challenge']);
  });

  test('a wrong state is refused and nothing is exchanged', () async {
    var called = false;
    CloudflareOAuth.debugOpenBrowser =
        _browser((_) => {'code': 'c', 'state': 'someone-else'});
    CloudflareOAuth.debugTokenEndpoint = (_) async {
      called = true;
      return (200, {'access_token': 'at'});
    };
    await expectLater(
        CloudflareOAuth().signIn(words: _words),
        throwsA(isA<CloudflareSignInException>().having(
            (e) => e.problem, 'problem', CloudflareSignInProblem.mismatch)));
    expect(called, isFalse);
  });

  test('Cloudflare refusing is reported, and no browser is reported', () async {
    CloudflareOAuth.debugOpenBrowser = _browser(
        (s) => {'error': 'access_denied', 'state': s.queryParameters['state']!});
    await expectLater(
        CloudflareOAuth().signIn(words: _words),
        throwsA(isA<CloudflareSignInException>().having(
            (e) => e.problem, 'problem', CloudflareSignInProblem.refused)));
    CloudflareOAuth.debugOpenBrowser = (_) async => false;
    await expectLater(
        CloudflareOAuth().signIn(words: _words),
        throwsA(isA<CloudflareSignInException>().having(
            (e) => e.problem, 'problem', CloudflareSignInProblem.noBrowser)));
  });

  test('the next registered port is used when one is busy', () async {
    final busy = await HttpServer.bind(
        InternetAddress.loopbackIPv4, kCloudflareLoopbackPorts.first);
    addTearDown(() => busy.close(force: true));
    Uri? sent;
    CloudflareOAuth.debugOpenBrowser = _browser(
        (s) => {'code': 'c', 'state': s.queryParameters['state']!},
        seen: (s) => sent = s);
    CloudflareOAuth.debugTokenEndpoint =
        (_) async => (200, {'access_token': 'at'});
    await CloudflareOAuth().signIn(words: _words);
    expect(sent!.queryParameters['redirect_uri'],
        isNot(contains(':${kCloudflareLoopbackPorts.first}/')));
  });
}
