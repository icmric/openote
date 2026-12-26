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
      {required this.accessToken, this.idToken, this.refreshToken});

  /// What the API calls carry, as an ordinary bearer token.
  final String accessToken;

  /// Cloudflare's signed statement of who signed in, when it gave one.
  final String? idToken;
  final String? refreshToken;
}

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
  static Future<(int, Map<String, dynamic>)> Function(
      Map<String, String> body)? debugTokenEndpoint;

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

  Future<CloudflareGrant> signIn({
    List<String> scopes = kCloudflareSetupScopes,
    Duration timeout = const Duration(minutes: 5),
    void Function(String url)? onPrompt,
    required SignInWords words,
  }) async {
    final verifier = _random(64);
    final state = _random(24);
    final server = await _bind();
    _listening = server;
    final redirect = 'http://127.0.0.1:${server.port}/callback';
    try {
      final url = kCloudflareAuthorize.replace(queryParameters: {
        'client_id': clientId,
        'response_type': 'code',
        'redirect_uri': redirect,
        'scope': scopes.join(' '),
        'code_challenge': challengeFor(verifier),
        'code_challenge_method': 'S256',
        'state': state,
      }).toString();
      onPrompt?.call(url);
      final opened = await (debugOpenBrowser ?? PlatformOpen.url)(url);
      if (!opened) {
        throw CloudflareSignInException(CloudflareSignInProblem.noBrowser);
      }
      final code = await _awaitCode(server, state, words).timeout(timeout,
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
      });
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

  Future<String> _awaitCode(HttpServer server, String state,
      SignInWords words) async {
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

  Future<CloudflareGrant> _exchange(Map<String, String> body) async {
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
        refreshToken: j['refresh_token'] as String?);
  }
}
