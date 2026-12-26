import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:openote/core/secret_store.dart';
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
  setUp(() => SecretStore.debugBackend = {});
  tearDown(() {
    SecretStore.debugBackend = null;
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
    expect(q['scope'], 'a.read b.write offline_access');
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
    CloudflareOAuth.debugOpenBrowser = _browser((s) =>
        {'error': 'access_denied', 'state': s.queryParameters['state']!});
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

  group('staying signed in', () {
    const setupHeld = [...kCloudflareSetupScopes];

    Future<CloudflareGrant> signedIn(
        {String refresh = 'r1', List<String> scopes = setupHeld}) async {
      CloudflareOAuth.debugOpenBrowser =
          _browser((s) => {'code': 'c', 'state': s.queryParameters['state']!});
      CloudflareOAuth.debugTokenEndpoint = (_) async => (
            200,
            {
              'access_token': 'at',
              'refresh_token': refresh,
              'scope': scopes.join(' ')
            }
          );
      return CloudflareOAuth().signIn(scopes: scopes, words: _words);
    }

    test('only a refresh token is kept, in the password storage', () async {
      final g = await signedIn();
      expect(await CloudflareSession.remember(g), isTrue);
      expect(CloudflareSession.saved()!.token, 'r1');
      expect(SecretStore.debugBackend!.length, 1);
      // Nothing to keep without one.
      SecretStore.debugBackend!.clear();
      expect(
          await CloudflareSession.remember(
              const CloudflareGrant(accessToken: 'a')),
          isFalse);
      expect(CloudflareSession.remembered, isFalse);
    });

    test(
        'a kept sign-in gives a new one without the browser, asking for only '
        'what is needed, and keeps a new refresh token', () async {
      await CloudflareSession.remember(await signedIn());
      Map<String, String>? asked;
      CloudflareOAuth.debugOpenBrowser = (_) async => fail('no browser');
      CloudflareOAuth.debugTokenEndpoint = (b) async {
        asked = b;
        return (200, {'access_token': 'at2', 'refresh_token': 'r2'});
      };
      final g = await CloudflareSession().quiet(kCloudflareUpdateScopes);
      expect(g!.accessToken, 'at2');
      expect(asked!['grant_type'], 'refresh_token');
      expect(asked!['refresh_token'], 'r1');
      expect(asked!['scope'], kCloudflareUpdateScopes.join(' '));
      expect(CloudflareSession.saved()!.token, 'r2');
      // The held scopes stay what the person agreed to, not the narrowed ones.
      expect(CloudflareSession.saved()!.scopes, setupHeld);
    });

    test('an update-only sign-in is not used to make a server', () async {
      await CloudflareSession.remember(
          await signedIn(scopes: kCloudflareUpdateScopes));
      CloudflareOAuth.debugTokenEndpoint = (_) async => fail('not asked');
      expect(await CloudflareSession().quiet(kCloudflareSetupScopes), isNull);
      expect(CloudflareSession.remembered, isTrue);
    });

    test('an ended sign-in is forgotten without a word', () async {
      await CloudflareSession.remember(await signedIn());
      CloudflareOAuth.debugTokenEndpoint =
          (_) async => (400, {'error': 'invalid_grant'});
      expect(await CloudflareSession().quiet(kCloudflareUpdateScopes), isNull);
      expect(CloudflareSession.remembered, isFalse);
    });

    test('being offline keeps the sign-in', () async {
      await CloudflareSession.remember(await signedIn());
      CloudflareOAuth.debugTokenEndpoint = (_) async => throw 'unreachable';
      await expectLater(CloudflareSession().quiet(kCloudflareUpdateScopes),
          throwsA(anything));
      expect(CloudflareSession.remembered, isTrue);
    });

    test(
        'a client that cannot stay signed in is sent on in the same tab, '
        'with no second browser and no error page', () async {
      final asked = <String>[];
      var opened = 0;
      CloudflareOAuth.debugOpenBrowser = (url) async {
        opened++;
        final sent = Uri.parse(url);
        asked.add(sent.queryParameters['scope']!);
        final back = Uri.parse(sent.queryParameters['redirect_uri']!)
            .replace(queryParameters: {
          'error': 'invalid_scope',
          'error_description': 'The scope offline_access is not allowed',
          'state': sent.queryParameters['state']!
        });
        unawaited(Future(() async {
          final c = HttpClient()..autoUncompress = false;
          final req = await c.getUrl(back);
          req.followRedirects = false;
          final r = await req.close();
          expect(r.statusCode, 302);
          final next = Uri.parse(r.headers.value('location')!);
          asked.add(next.queryParameters['scope']!);
          await r.drain<void>();
          final r2 = await (await c.getUrl(
                  Uri.parse(sent.queryParameters['redirect_uri']!).replace(
                      queryParameters: {
                'code': 'c',
                'state': next.queryParameters['state']!
              })))
              .close();
          await r2.drain<void>();
          c.close(force: true);
        }));
        return true;
      };
      CloudflareOAuth.debugTokenEndpoint =
          (_) async => (200, {'access_token': 'at'});
      final g =
          await CloudflareOAuth().signIn(scopes: ['a.read'], words: _words);
      expect(g.accessToken, 'at');
      expect(opened, 1);
      expect(asked, ['a.read offline_access', 'a.read']);
      expect(g.refreshToken, isNull);
      expect(await CloudflareSession.remember(g), isFalse);
    });

    test('a refresh token given without the scope is kept all the same',
        () async {
      final g = await signedIn(refresh: 'given-anyway');
      expect(await CloudflareSession.remember(g), isTrue);
      expect(CloudflareSession.saved()!.token, 'given-anyway');
    });

    test('signing out forgets it here', () async {
      await CloudflareSession.remember(await signedIn());
      await CloudflareSession().signOut();
      expect(CloudflareSession.remembered, isFalse);
    });
  });
}
