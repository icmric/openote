/// Signing in to Cloudflare from the app, in place of a pasted API token
/// (docs/server/ and the design in oauth/sign-in-with-existing-accounts).
///
/// The same round trip as the Microsoft sign-in: the browser opens
/// Cloudflare's own page, the person says yes, and Cloudflare sends the
/// browser back to a loopback address this app is listening on with a
/// one-off code. PKCE (S256) proves the code is being used by the app that
/// asked for it, so there is no secret anywhere.
///
/// Nothing is kept. The grant lives in memory for one setup or update and
/// is thrown away; the server is never given it.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import '../core/bytes.dart';
import '../core/sign_in_page.dart';
import '../core/window_focus.dart';
import '../core/platform_open.dart';
import '../core/secret_store.dart';

/// Openote's own registration with Cloudflare for setting up a server. A
/// public client (no secret), so it is fine to publish.
const kCloudflareClientId = 'a5eb03cd70fd98c23832853fff577674';

/// The sign-in-only registration: asks to know who the person is, nothing
/// else.
const kCloudflareSignInClientId = 'c4d0b00d824572d627a1716bb9fc298e';

/// Where Cloudflare sends the browser back. Cloudflare matches the address
/// exactly, so the ports are a short fixed list rather than any free one;
/// the first one free on this device is used.
const kCloudflareLoopbackPorts = [53682, 53683, 53684, 53685, 53686];

final Uri kCloudflareAuthorize =
    Uri.parse('https://dash.cloudflare.com/oauth2/auth');
final Uri kCloudflareToken =
    Uri.parse('https://dash.cloudflare.com/oauth2/token');
final Uri kCloudflareRevoke =
    Uri.parse('https://dash.cloudflare.com/oauth2/revoke');

/// What a Worker setup asks Cloudflare for. The names are from Cloudflare's
/// own scope catalogue (GET /oauth/scopes), and the client holds them.
const kCloudflareSetupScopes = <String>[
  // Make the Worker, upload the server and its secrets, and turn on its
  // workers.dev address. Editor cannot create a Worker, so this needs Admin.
  'workers-scripts.admin',
  // Put it on the person's own address.
  'workers-routes.write',
  // List the person's domains and see an address is free.
  'zone.read',
  'dns.read',
  // The workers.dev subdomain, and the accounts the person can use.
  'account-settings.read',
  'memberships.read',
  // Who the person is, for recording the owner.
  'user-details.read',
];

/// What updating a server that is already there asks for: the same, with
/// Editor in place of Admin, because an update makes nothing new.
final kCloudflareUpdateScopes = [
  for (final s in kCloudflareSetupScopes)
    s == 'workers-scripts.admin' ? 'workers-scripts.edit' : s
];

/// A server on Docker reached through a Cloudflare tunnel: the tunnel and its
/// web address instead of a Worker.
const kCloudflareDockerScopes = <String>[
  'argotunnel.write',
  'dns.write',
  'zone.read',
  'dns.read',
  'account-settings.read',
  'memberships.read',
  'user-details.read',
];

/// What went wrong, in terms the setup screen can word.
enum CloudflareSignInProblem {
  /// No browser could be opened.
  noBrowser,

  /// The person did not finish in the browser in time, or closed it.
  unfinished,

  /// Cloudflare (or the person) refused.
  refused,

  /// The answer did not come back from the sign-in this app started.
  mismatch,

  /// Cloudflare could not be reached.
  offline,
}

class CloudflareSignInException implements Exception {
  CloudflareSignInException(this.problem, {this.details});
  final CloudflareSignInProblem problem;

  /// Cloudflare's own word, for the log only.
  final String? details;

  @override
  // stays-english: a note for the log, not a message
  String toString() => 'CloudflareSignInException($problem, $details)';
}

/// The result of a sign-in. Held in memory only.
class CloudflareGrant {
  const CloudflareGrant(
      {required this.accessToken,
      this.idToken,
      this.refreshToken,
      this.scopes = const []});

  /// What the API calls carry, as an ordinary bearer token.
  final String accessToken;

  /// Cloudflare's signed statement of who signed in, when it gave one.
  final String? idToken;
  final String? refreshToken;

  /// The scopes Cloudflare says it granted, when it says.
  final List<String> scopes;
}

/// Asks for a longer sign-in. Cloudflare lists it among its scopes; a client
/// without it is refused, and the sign-in is then asked for without it.
const kCloudflareOfflineScope = 'offline_access';

class CloudflareOAuth {
  CloudflareOAuth({this.clientId = kCloudflareClientId, HttpClient? client})
      : _client = client ?? HttpClient();

  final String clientId;
  final HttpClient _client;
  HttpServer? _listening;

  /// Test seams: no browser, and the token call answered by the test.
  @visibleForTesting
  static Future<bool> Function(String url)? debugOpenBrowser;
  @visibleForTesting
  static Future<(int, Map<String, dynamic>)> Function(Map<String, String> body)?
      debugTokenEndpoint;

  @visibleForTesting
  static String challengeFor(String verifier) =>
      b64url(sha256.convert(ascii.encode(verifier)).bytes);

  static String _random(int bytes) {
    final r = Random.secure();
    return b64url(List<int>.generate(bytes, (_) => r.nextInt(256)));
  }

  /// Stop waiting for the browser; the sign-in ends as unfinished.
  void cancel() {
    final s = _listening;
    _listening = null;
    s?.close(force: true);
  }

  /// Signs in, asking to stay signed in when [remember] is set. A client that
  /// cannot be given that is sent on, in the same browser tab, to the same
  /// request without it: the person sees nothing of it.
  Future<CloudflareGrant> signIn({
    List<String> scopes = kCloudflareSetupScopes,
    Duration timeout = const Duration(minutes: 5),
    void Function(String url)? onPrompt,
    required SignInWords words,
    bool remember = true,
  }) async {
    final verifier = _random(64);
    final state = _random(24);
    final server = await _bind();
    _listening = server;
    final redirect = 'http://127.0.0.1:${server.port}/callback';
    String urlFor(List<String> sc) =>
        kCloudflareAuthorize.replace(queryParameters: {
          'client_id': clientId,
          'response_type': 'code',
          'redirect_uri': redirect,
          'scope': sc.join(' '),
          'code_challenge': challengeFor(verifier),
          'code_challenge_method': 'S256',
          'state': state,
        }).toString();
    try {
      final first = remember ? [...scopes, kCloudflareOfflineScope] : scopes;
      final url = urlFor(first);
      onPrompt?.call(url);
      final opened = await (debugOpenBrowser ?? PlatformOpen.url)(url);
      if (!opened) {
        throw CloudflareSignInException(CloudflareSignInProblem.noBrowser);
      }
      final code = await _awaitCode(server, state, words,
              retryWithout: remember ? urlFor(scopes) : null)
          .timeout(timeout,
              onTimeout: () => throw CloudflareSignInException(
                  CloudflareSignInProblem.unfinished));
      // Closed before the exchange: a browser holding the redirect open
      // would otherwise keep the exchange waiting.
      _listening = null;
      await server.close(force: true);
      return await _exchange({
        'client_id': clientId,
        'grant_type': 'authorization_code',
        'code': code,
        'redirect_uri': redirect,
        'code_verifier': verifier,
      }, asked: scopes);
    } finally {
      if (identical(_listening, server)) _listening = null;
      await server.close(force: true);
    }
  }

  Future<HttpServer> _bind() async {
    for (final p in kCloudflareLoopbackPorts) {
      try {
        return await HttpServer.bind(InternetAddress.loopbackIPv4, p);
      } on SocketException {
        continue;
      }
    }
    // Every registered port is busy: nothing is guessed past them.
    throw CloudflareSignInException(CloudflareSignInProblem.refused,
        details: 'no free loopback port');
  }

  Future<String> _awaitCode(HttpServer server, String state, SignInWords words,
      {String? retryWithout}) async {
    var retry = retryWithout;
    await for (final request in server) {
      if (request.uri.path != '/callback') {
        request.response.statusCode = HttpStatus.notFound;
        await request.response.close();
        continue;
      }
      final q = request.uri.queryParameters;
      final error = q['error'];
      final said = error == null
          ? null
          : [error, q['error_description']]
              .whereType<String>()
              .where((e) => e.isNotEmpty)
              .join(': ');
      final code = q['code'];
      // A client that cannot give a longer sign-in refuses the scope for it:
      // the same browser tab goes on to the request without it, once.
      if (error == 'invalid_scope' &&
          retry != null &&
          q['state'] == state) {
        request.response
          ..statusCode = HttpStatus.found
          ..headers.set(HttpHeaders.locationHeader, retry)
          ..headers.set(HttpHeaders.connectionHeader, 'close')
          ..persistentConnection = false;
        await request.response.close();
        retry = null;
        continue;
      }
      final ok = error == null && code != null && q['state'] == state;
      request.response
        ..statusCode = HttpStatus.ok
        ..headers.contentType = ContentType.html
        ..headers.set(HttpHeaders.connectionHeader, 'close')
        ..persistentConnection = false
        ..write(signInPage(
            ok: ok,
            heading: ok ? words.done : words.failed,
            body: ok ? words.doneBody : words.failedBody,
            openLabel: words.open,
            said: said));
      await request.response.close();
      // Bring Openote forward. Windows may only flash its taskbar button;
      // the page has a button that does the rest.
      WindowFocus.raiseSelf();
      if (error != null) {
        throw CloudflareSignInException(CloudflareSignInProblem.refused,
            details: said);
      }
      // The state is the check that stops another program on this device
      // firing a request at the port mid-sign-in.
      if (!ok) {
        throw CloudflareSignInException(CloudflareSignInProblem.mismatch);
      }
      return code;
    }
    throw CloudflareSignInException(CloudflareSignInProblem.unfinished);
  }

  Future<CloudflareGrant> _exchange(Map<String, String> body,
      {List<String> asked = const []}) async {
    final int status;
    final Map<String, dynamic> j;
    final seam = debugTokenEndpoint;
    if (seam != null) {
      (status, j) = await seam(body);
    } else {
      try {
        final req = await _client
            .postUrl(kCloudflareToken)
            .timeout(const Duration(seconds: 30));
        // stays-english: an HTTP header
        req.headers.contentType = ContentType(
            'application', 'x-www-form-urlencoded',
            charset: 'utf-8');
        req.write(Uri(queryParameters: body).query);
        final res = await req.close().timeout(const Duration(seconds: 30));
        final text = await res.transform(utf8.decoder).join();
        status = res.statusCode;
        j = (jsonDecode(text) as Map).cast<String, dynamic>();
      } on Object {
        throw CloudflareSignInException(CloudflareSignInProblem.offline);
      }
    }
    final token = j['access_token'];
    if (status != 200 || token is! String) {
      throw CloudflareSignInException(CloudflareSignInProblem.refused,
          details: [j['error'], j['error_description']]
              .whereType<String>()
              .join(': '));
    }
    return CloudflareGrant(
        accessToken: token,
        idToken: j['id_token'] as String?,
        refreshToken: j['refresh_token'] as String?,
        scopes: j['scope'] is String && (j['scope'] as String).isNotEmpty
            ? (j['scope'] as String).split(' ')
            : [
                for (final a in asked)
                  if (a != kCloudflareOfflineScope) a
              ]);
  }

  /// A new access token from a saved refresh token, with [scopes] if that is
  /// less than was granted. Null when Cloudflare no longer accepts it
  /// (expired or revoked): the caller signs in again. Throws `offline` when
  /// Cloudflare cannot be reached, which says nothing about the token.
  Future<CloudflareGrant?> refresh(String refreshToken,
      {List<String>? scopes}) async {
    try {
      final g = await _exchange({
        'client_id': clientId,
        'grant_type': 'refresh_token',
        'refresh_token': refreshToken,
        if (scopes != null) 'scope': scopes.join(' '),
      }, asked: scopes ?? const []);
      return CloudflareGrant(
          accessToken: g.accessToken,
          idToken: g.idToken,
          // A refresh may hand out a new one: the old may then be dead.
          refreshToken: g.refreshToken ?? refreshToken,
          scopes: g.scopes);
    } on CloudflareSignInException catch (e) {
      if (e.problem == CloudflareSignInProblem.offline) rethrow;
      return null;
    }
  }

  /// Tells Cloudflare to stop honouring [token]. Best effort: a device that
  /// is offline still forgets it.
  Future<void> revoke(String token) async {
    try {
      final req = await _client
          .postUrl(kCloudflareRevoke)
          .timeout(const Duration(seconds: 15));
      // stays-english: an HTTP header
      req.headers.contentType =
          ContentType('application', 'x-www-form-urlencoded', charset: 'utf-8');
      req.write(
          Uri(queryParameters: {'client_id': clientId, 'token': token}).query);
      await (await req.close().timeout(const Duration(seconds: 15)))
          .drain<void>();
    } on Object {
      // Nothing more to do: the saved copy is removed either way.
    }
  }
}

/// The remembered sign-in: only a refresh token, only in the operating
/// system's password storage. Never in a file, never on a server. Without
/// such a storage nothing is remembered and every sign-in is a new one.
class CloudflareSession {
  CloudflareSession({CloudflareOAuth? oauth}) : _oauth = oauth;
  final CloudflareOAuth? _oauth;
  CloudflareOAuth get _o => _oauth ?? CloudflareOAuth();

  static const _key = 'cloudflare-sign-in';

  /// The scopes a stored sign-in holds, null when there is none.
  static ({String token, List<String> scopes})? saved() {
    final raw = SecretStore.read(_key);
    if (raw == null) return null;
    try {
      final j = jsonDecode(raw) as Map;
      final t = j['token'];
      if (t is! String || t.isEmpty) return null;
      return (token: t, scopes: [...(j['scopes'] as List).cast<String>()]);
    } on Object {
      return null;
    }
  }

  static bool get remembered => saved() != null;

  /// Admin includes Edit: a sign-in that can make a Worker can update one.
  static bool covers(List<String> held, List<String> need) {
    bool has(String s) =>
        held.contains(s) ||
        (s == 'workers-scripts.edit' && held.contains('workers-scripts.admin'));
    return need.every(has);
  }

  /// Remember [grant]; false when there is nowhere safe to keep it.
  static Future<bool> remember(CloudflareGrant grant) async {
    final t = grant.refreshToken;
    if (t == null || t.isEmpty) return false;
    return SecretStore.write(
        _key, jsonEncode({'token': t, 'scopes': grant.scopes}));
  }

  /// A working sign-in for [need] without asking the person, or null when
  /// there is none (nothing kept, kept for less, or no longer accepted).
  /// Asks for only [need], so an update takes no more than updating needs.
  Future<CloudflareGrant?> quiet(List<String> need) async {
    final s = saved();
    if (s == null || !covers(s.scopes, need)) return null;
    // Narrowed first; a Cloudflare that will not narrow gives the whole grant.
    final g =
        await _o.refresh(s.token, scopes: need) ?? await _o.refresh(s.token);
    if (g == null) {
      SecretStore.delete(_key);
      return null;
    }
    if (g.refreshToken != s.token) {
      await SecretStore.write(
          _key, jsonEncode({'token': g.refreshToken, 'scopes': s.scopes}));
    }
    return g;
  }

  /// Forget the sign-in here and at Cloudflare.
  Future<void> signOut() async {
    final s = saved();
    SecretStore.delete(_key);
    if (s != null) await _o.revoke(s.token);
  }
}
