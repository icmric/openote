/// **Talking to an Openote Server** over HTTPS and one WebSocket per open
/// notebook (spec 15; docs/server/13-app-sync-plan.md §3).
///
/// Only calls: no state about notebooks, no files on disk. [ServerAccount]
/// keeps the sign-in; `ServerBridge` keeps a notebook. Every answer that is
/// not a success becomes a [ServerProblem] carrying the spec's error code,
/// never the server's `message` (spec 15 §13: the app says things in its own
/// words).
library;

import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import '../core/bytes.dart';
import 'server_http.dart';
import 'server_wire.dart';

/// What this device runs, as servers and the person's other devices are told
/// (`windows`, `macos`, `linux`, `android`, `ios`, `web`).
final String devicePlatform = () {
  final h = createServerHttp();
  final p = h.platform;
  h.close();
  return p;
}();

/// A refusal or a failure to reach the server.
class ServerProblem implements Exception {
  ServerProblem(this.code, {this.status = 0, this.extra = const {}});

  /// The spec's error code (spec 15 §13), or `offline` when the server could
  /// not be reached, or `bad_answer` when it answered with something the app
  /// cannot read.
  final String code;
  final int status;
  final Map<String, dynamic> extra;

  /// Seconds the server asked to wait, when it said.
  int? get retryAfter {
    final r = extra['retryAfter'];
    return r is int ? r : null;
  }

  bool get offline => code == 'offline';

  /// What the server (or Cloudflare in front of it) said, for a details line:
  /// the status, the code, the reason and a Cloudflare error number when its
  /// page carried one. Nothing secret is ever in these.
  String get said => [
        // stays-english: a details line for whoever looks into it
        if (status > 0) 'status $status',
        code,
        if (extra['why'] is String) extra['why'] as String,
        if (extra['reason'] is String) extra['reason'] as String,
        if (extra['message'] is String &&
            (extra['message'] as String).isNotEmpty)
          extra['message'] as String,
        // stays-english: a details line for whoever looks into it
        if (extra['cf'] is String) 'Cloudflare error ${extra['cf']}',
      ].join(', ');

  /// A failure with no readable answer, as a crashed Worker or a Cloudflare
  /// limit gives: not the server asking the app to wait.
  bool get unreadable => extra['unreadable'] == true;

  @override
  // stays-english: a note for the log and Details, not a message
  String toString() => 'ServerProblem($code, $status)';
}

/// The session answer (spec 15 §4.3).
class ServerSession {
  ServerSession(this.raw)
      : token = raw['token'] as String,
        expires = raw['expires'] as int? ?? 0;
  final Map<String, dynamic> raw;
  final String token;
  final int expires;

  Map<String, dynamic> get person =>
      (raw['person'] as Map?)?.cast<String, dynamic>() ?? const {};
  Map<String, dynamic> get org =>
      (raw['org'] as Map?)?.cast<String, dynamic>() ?? const {};
  List<Map<String, dynamic>> get notebooks => [
        for (final n in (raw['notebooks'] as List? ?? const []))
          if (n is Map) n.cast<String, dynamic>()
      ];
  List<Map<String, dynamic>> get spaces => [
        for (final s in (raw['spaces'] as List? ?? const []))
          if (s is Map) s.cast<String, dynamic>()
      ];
}

/// One device's identity on one server, for signing.
class ServerIdentity {
  const ServerIdentity(this.device, this.key);
  final String device;
  final DeviceKey key;
}

/// One live connection, as the bridge uses it (a fake in tests).
abstract interface class LiveChannel {
  /// Everything the server sends, in order: text messages as a [Frame] with
  /// an empty body. Ends when the connection closes.
  Stream<Frame> get messages;

  /// The close code, once closed (4401 token, 4403 no access, 4404 no
  /// notebook).
  int? get closeCode;
  void send(Map<String, dynamic> message);
  void sendFrame(Map<String, dynamic> header, Uint8List body);
  Future<void> close([int code = 1000]);
}

/// A notebook followed by asking, for a browser (which has no raw socket) and
/// as the fallback of spec 15 §6.6. It looks like a live connection to the
/// bridge: the `hello` starts it, frames come out of [messages], and it ends
/// with a close code. It only reads: a browser never writes, so any attempt to
/// send ops is refused here as well as by the server.
class PollingChannel implements LiveChannel {
  PollingChannel(this._c, this._nb);

  final ServerClient _c;
  final String _nb;
  final StreamController<Frame> _in = StreamController<Frame>();
  int? _closeCode;
  bool _closed = false;
  bool _started = false;

  @override
  Stream<Frame> get messages => _in.stream;

  @override
  int? get closeCode => _closeCode;

  @override
  void send(Map<String, dynamic> message) {
    // Only the `hello` means anything: where to start. Presence and the rest
    // are live-only and a viewer needs none of it.
    if (message['t'] != 'hello' || _started) return;
    _started = true;
    unawaited(_run(
        (message['have'] as num?)?.toInt() ?? 0, message['epoch'] as String?));
  }

  @override
  void sendFrame(Map<String, dynamic> header, Uint8List body) =>
      throw ServerProblem('forbidden', status: 403);

  Future<void> _run(int have, String? epoch) async {
    var first = true;
    try {
      while (!_closed) {
        final frames = await _c.since(_nb, have, epoch);
        if (_closed) return;
        var pos = have;
        for (final f in frames) {
          // One `welcome`, the first; a later one would only repeat it.
          if (f.type == 'welcome') {
            epoch = f.header['epoch'] as String? ?? epoch;
            if (!first) continue;
          }
          if (f.type == 'caughtUp') {
            pos = (f.header['pos'] as num?)?.toInt() ?? pos;
          }
          _in.add(f);
        }
        first = false;
        final more = pos > have;
        have = pos;
        // More than one page waiting: ask again at once; otherwise wait.
        if (more && frames.length >= 500) continue;
        // Ask again only when the server says something newer exists.
        while (!_closed) {
          if (await _c.waitAfter(_nb, have) > have) break;
        }
      }
    } on ServerProblem catch (e) {
      await _end(e.status == 401
          ? 4401
          : e.status == 403
              ? 4403
              : e.status == 404
                  ? 4404
                  : 1006);
    } on Object catch (e) {
      if (!_closed && !_in.isClosed) _in.addError(e);
      await _end(1006);
    }
  }

  Future<void> _end(int code) async {
    _closeCode ??= code;
    _closed = true;
    if (!_in.isClosed) unawaited(_in.close());
  }

  @override
  Future<void> close([int code = 1000]) => _end(code);
}

class ServerClient {
  ServerClient(this.origin,
      {ServerHttp? http,
      int Function()? now,
      this.appVersion = '1.1.0',
      String? platform})
      : _http = http ?? createServerHttp(),
        _now = now ?? (() => DateTime.now().millisecondsSinceEpoch) {
    this.platform = platform ?? _http.platform;
  }

  /// `https://host[:port]` (or plain http for a private address), from
  /// [serverOrigin]. Signatures are made for exactly this.
  final String origin;
  final ServerHttp _http;
  final int Function() _now;
  final String appVersion;
  late final String platform;

  /// The session token, when signed in. Sent on every call but the open ones.
  String? token;

  /// How far each server's clock is from this device's, in milliseconds, as
  /// the server last said (spec 15 §3.2). Signatures carry a time the server
  /// checks to within a minute; a device clock that is minutes out would
  /// otherwise have every signed call refused. Kept for the app's life, by
  /// address, so a second client for the same server starts corrected.
  static final Map<String, int> _clockOffsets = {};

  /// The time a signature carries: this device's clock, corrected.
  int _signedNow() => _now() + (_clockOffsets[origin] ?? 0);

  /// The server's own time from a refusal that says the signature's time was
  /// outside its window, or null for any other answer.
  static int? _serverTimeIn(int status, Uint8List body) {
    if (status != 401 || body.isEmpty || body.length > 4096) return null;
    try {
      final j = jsonDecode(utf8.decode(body));
      if (j is Map &&
          j['error'] == 'bad_signature' &&
          j['reason'] == 'clock' &&
          j['serverTime'] is int) {
        return j['serverTime'] as int;
      }
    } catch (_) {}
    return null;
  }

  void close() => _http.close();

  // ── The plumbing ──────────────────────────────────────────────────────────

  Future<({int status, Map<String, String> headers, Uint8List body})> _send(
    String method,
    String path, {
    List<int>? body,
    String? contentType,
    ServerIdentity? signAs,
    bool session = true,
    Map<String, String> headers = const {},
    Duration timeout = const Duration(seconds: 60),
  }) async {
    final bytes = body ?? const <int>[];
    final first = await _sendOnce(method, path,
        bytes: bytes,
        contentType: contentType,
        signAs: signAs,
        session: session,
        headers: headers,
        timeout: timeout);
    if (signAs == null) return first;
    // A device clock out by minutes: the server says its own time, so the
    // difference is added and the call signed again, once. Times are
    // milliseconds since 1970 in UTC on both sides, so time zones never
    // matter here.
    final serverTime = _serverTimeIn(first.status, first.body);
    if (serverTime == null) return first;
    _clockOffsets[origin] = serverTime - _now();
    return _sendOnce(method, path,
        bytes: bytes,
        contentType: contentType,
        signAs: signAs,
        session: session,
        headers: headers,
        timeout: timeout);
  }

  Future<({int status, Map<String, String> headers, Uint8List body})> _sendOnce(
    String method,
    String path, {
    required List<int> bytes,
    String? contentType,
    ServerIdentity? signAs,
    required bool session,
    required Map<String, String> headers,
    required Duration timeout,
  }) async {
    try {
      final hs = <String, String>{
        'Openote-Protocol': '1',
        'Openote-App': '$appVersion $platform',
        if (contentType != null) 'Content-Type': contentType,
        ...headers,
        if (signAs != null)
          'Openote-Signature': signatureHeader(signAs.key, signAs.device,
              origin, method, path, _signedNow(), bytes),
      };
      final t = token;
      if (session && t != null) hs['Authorization'] = 'Bearer $t';
      return await _http.send(
          method, Uri.parse('$origin$path'), hs, bytes, timeout);
    } on ServerProblem {
      rethrow;
    } on Object {
      // Not reached, cut off or timed out: all the same to the caller, who
      // keeps everything and tries again later.
      throw ServerProblem('offline');
    }
  }

  /// The JSON answer of a call that succeeded, or the problem it reported.
  Future<Map<String, dynamic>> _json(
    String method,
    String path, {
    Object? body,
    ServerIdentity? signAs,
    bool session = true,
    Map<String, String> headers = const {},
    Duration timeout = const Duration(seconds: 60),
  }) async {
    final r = await _send(method, path,
        headers: headers,
        body: body == null ? null : utf8.encode(jsonEncode(body)),
        contentType: body == null ? null : 'application/json',
        signAs: signAs,
        session: session,
        timeout: timeout);
    return _answer(r.status, r.body);
  }

  static Map<String, dynamic> _answer(int status, Uint8List body) {
    Object? j;
    try {
      j = body.isEmpty ? <String, dynamic>{} : jsonDecode(utf8.decode(body));
    } catch (_) {
      j = null;
    }
    if (status >= 200 && status < 300) {
      if (j is Map<String, dynamic>) return j;
      throw ServerProblem('bad_answer', status: status);
    }
    throw _problem(status, j, body);
  }

  static ServerProblem _problem(int status, Object? j, [Uint8List? body]) {
    if (j is Map<String, dynamic> && j['error'] is String) {
      return ServerProblem(j['error'] as String, status: status, extra: j);
    }
    // Cloudflare's own error pages say "error code: 1101" and the like.
    String? cf;
    if (body != null && body.isNotEmpty) {
      final head = utf8.decode(
          body.length > 2000 ? body.sublist(0, 2000) : body,
          allowMalformed: true);
      cf = RegExp(r'error code:?\s*(\d{3,4})', caseSensitive: false)
          .firstMatch(head)?[1];
    }
    return ServerProblem(status >= 500 ? 'busy' : 'bad_answer',
        status: status,
        extra: {
          if (status >= 500) 'unreadable': true,
          if (cf != null) 'cf': cf
        });
  }

  // ── Discovery, joining and signing in (spec 15 §4, §5) ────────────────────

  Future<Map<String, dynamic>> discover() =>
      _json('GET', '/.well-known/openote', session: false);

  /// Whether [code] is this new server's setup code: true, false, or a
  /// [ServerProblem] (`not_found` once the server is set up).
  Future<bool> setupCodeWorks(String code) async {
    final r =
        await _send('GET', '/setup?code=${Uri.encodeQueryComponent(code)}',
            session: false,
            // stays-english: an HTTP header, never shown
            headers: {'Accept': 'application/json'});
    if (r.status == 200) return true;
    if (r.status == 403) return false;
    return _answer(r.status, r.body).isEmpty;
  }

  /// Sets the server up (server design 07 §6); its first admin's sign-in
  /// code and the address it gives for itself.
  Future<Map<String, dynamic>> setup(Map<String, Object> form) async {
    final r = await _send('POST', '/setup',
        body: utf8.encode(jsonEncode(form)),
        contentType: 'application/json',
        session: false,
        // stays-english: an HTTP header, never shown
        headers: {'Accept': 'application/json'});
    return _answer(r.status, r.body);
  }

  /// Uses the server's recovery code (`POST /recover`, the server's own page
  /// for it, asked for as data). The answer has a sign-in code for this
  /// device, and a NEW recovery code: the one given stops working. The new
  /// one is made here and sent along ([next]), so asking again with the same
  /// two codes gets the same answer when the first answer was lost. A server
  /// that does not know `newRecoveryCode` makes its own and says so.
  Future<Map<String, dynamic>> recover(String recoveryCode, String next) async {
    final r = await _send('POST', '/recover',
        body: utf8.encode(jsonEncode(
            {'recoveryCode': recoveryCode, 'newRecoveryCode': next})),
        contentType: 'application/json',
        session: false,
        // stays-english: an HTTP header, never shown
        headers: {'Accept': 'application/json'});
    return _answer(r.status, r.body);
  }

  /// Whether this server carries the web viewer: it answers `/web/` with the page, and a server without one with a 404.
  Future<bool> hasViewer() async =>
      (await _send('GET', '/web/', session: false)).status == 200;

  /// Whether the server offers sign-in with Google or Microsoft (`provider`
  /// is null when it does not), and whether new people must use it.
  Future<Map<String, dynamic>> signinOptions() =>
      _json('GET', '/api/v1/signin/options', session: false);

  /// Starts a sign-in with Google or Microsoft for this device. The answer
  /// has the address to open in the person's browser.
  Future<Map<String, dynamic>> signinStart(ServerIdentity as,
          {String? label, int? port}) =>
      _json('POST', '/api/v1/signin/start',
          body: {
            'device': as.device,
            'publicKey': b64url(as.key.publicKey),
            'platform': platform,
            'appVersion': appVersion,
            if (port != null) 'port': port,
            if (label != null && label.trim().isNotEmpty)
              'label': label.trim().length > 120
                  ? label.trim().substring(0, 120)
                  : label.trim(),
          },
          signAs: as,
          session: false);

  /// The accounts this server can sign people in with, with nothing set up
  /// by its owner (`providers`: each with Openote's public `clientId`).
  Future<Map<String, dynamic>> signinAppOptions() =>
      _json('GET', '/api/v1/signin/app/options', session: false);

  /// Asks for a one-off `nonce` to put in this device's own sign-in at the
  /// provider; the signed token that comes back is handed to
  /// [signinAppFinish].
  Future<Map<String, dynamic>> signinAppStart(ServerIdentity as,
          {String? label}) =>
      _json('POST', '/api/v1/signin/app/start',
          body: {
            'device': as.device,
            'publicKey': b64url(as.key.publicKey),
            'platform': platform,
            'appVersion': appVersion,
            if (label != null && label.trim().isNotEmpty)
              'label': label.trim().length > 120
                  ? label.trim().substring(0, 120)
                  : label.trim(),
          },
          signAs: as,
          session: false);

  /// Hands the provider's signed token to the server, which answers at once:
  /// `done` with a one-use device `code`, or `failed` with a `reason`.
  Future<Map<String, dynamic>> signinAppFinish(
          ServerIdentity as, String id, String provider, String idToken) =>
      _json('POST', '/api/v1/signin/app/finish',
          body: {'id': id, 'provider': provider, 'idToken': idToken},
          signAs: as,
          session: false);

  /// Asks how a sign-in is going (`waiting`, `done` with a one-use `code`, or
  /// `failed` with a `reason`).
  ///
  /// [secret] is what this device's own browser was handed at the end (see
  /// [ServerSignIn]); without it the server says `waiting`.
  Future<Map<String, dynamic>> signinPoll(String id, ServerIdentity as,
          {String? secret}) =>
      _json(
          'GET',
          secret == null || secret.isEmpty
              ? '/api/v1/signin/$id'
              : '/api/v1/signin/$id?secret=${Uri.encodeQueryComponent(secret)}',
          signAs: as,
          session: false);

  /// One page of an archive into this new server (docs/server/05 §8). The
  /// server opens it with [key] and holds neither.
  Future<Map<String, dynamic>> archiveImport(
          {required String code,
          required String key,
          required Map<String, dynamic> line}) =>
      _json('POST', '/api/v1/org/archive/import',
          body: {'code': code.trim(), 'key': key, 'line': line},
          session: false,
          timeout: const Duration(minutes: 5));

  /// What [code] joins. Signed when [as] is given, so that a device trying
  /// wrong codes over and over is stopped by itself and not the network it
  /// shares (docs/server/10 §3.4). Only the key and platform go with it: the
  /// device's name is sent when it joins, not before.
  ///
  /// A [token] is the secret at the end of a view link: it stands for the
  /// code, and a view link lets people in without asking.
  Future<Map<String, dynamic>> lookup(String? code,
          {ServerIdentity? as, String? token}) =>
      _json('POST', '/api/v1/join/lookup',
          body: {
            if (token != null) 'token': token else 'code': code,
            if (as != null) 'publicKey': b64url(as.key.publicKey),
            if (as != null) 'platform': platform,
          },
          signAs: as,
          session: false);

  /// Ask to join with [code]. Signed with the new key, whose public half is
  /// in the body (spec 15 §5.2).
  ///
  /// No [code] when one of the person's own devices has already let this
  /// device's key in (docs/server/28).
  Future<Map<String, dynamic>> join(
          {required String? code,
          required ServerIdentity as,
          required String name,
          String? memberId,
          String? email,
          String? label,
          String? token,
          String? passcode,
          bool panel = false,
          Map<String, String>? passkey,
          bool withSession = false}) =>
      _json('POST', '/api/v1/join',
          body: {
            if (token != null)
              'token': token
            else if (code != null)
              'code': code
            else if (passkey != null)
              'passkey': passkey
            else
              'grant': true,
            if (passcode != null && passcode.trim().isNotEmpty)
              'passcode': passcode.trim(),
            // A browser that manages the server (docs/server/31).
            if (panel) 'panel': true,
            'device': as.device,
            'publicKey': b64url(as.key.publicKey),
            'boxKey': null,
            'name': name,
            if (memberId != null) 'memberId': memberId,
            'email': email,
            'platform': platform,
            'appVersion': appVersion,
            // This device's own name, for Your devices (servers before 1.0
            // ignore it and name the device by its platform).
            if (label != null && label.trim().isNotEmpty)
              'label': label.trim().length > 120
                  ? label.trim().substring(0, 120)
                  : label.trim(),
          },
          signAs: as,
          // Joining a space as someone already on this server (spec 15 §5.2).
          session: withSession);

  /// The state of a request, waiting up to [wait] seconds for it to change.
  Future<String> joinState(String request, ServerIdentity as,
      {int wait = 25}) async {
    final j = await _json('GET', '/api/v1/join/$request?wait=$wait',
        signAs: as, session: false, timeout: Duration(seconds: wait + 15));
    return j['state'] as String? ?? 'pending';
  }

  Future<void> withdraw(String request, ServerIdentity as) =>
      _json('DELETE', '/api/v1/join/$request', signAs: as, session: false);

  /// Something new for [device] to sign, or for a passkey to sign in with.
  Future<String> challenge(String device, {bool passkey = false}) async {
    final c = await _json('POST', '/api/v1/session/challenge',
        body: {'device': device, if (passkey) 'passkey': true}, session: false);
    final nonce = c['nonce'];
    if (nonce is! String) throw ServerProblem('bad_answer');
    return nonce;
  }

  /// Challenge, then session. Keeps the token on this client.
  Future<ServerSession> signIn(ServerIdentity as) async {
    final nonce = await challenge(as.device);
    final sig = as.key.sign(utf8.encode(sessionText(origin, nonce)));
    final s = await _json('POST', '/api/v1/session',
        body: {'device': as.device, 'nonce': nonce, 'signature': b64url(sig)},
        session: false);
    if (s['token'] is! String) throw ServerProblem('bad_answer');
    final session = ServerSession(s);
    token = session.token;
    return session;
  }

  /// The organisation's signature over this address and [nonce] (docs/server/05
  /// §8.2a), to check against the key remembered at the first sign-in.
  Future<String> prove(String nonce) async {
    final r = await _json('POST', '/api/v1/org/prove',
        body: {'nonce': nonce}, session: false);
    final s = r['signature'];
    if (s is! String) throw ServerProblem('bad_answer');
    return s;
  }

  /// The new device's side of adding a device (docs/server/28): signed with
  /// its key for this server, and no session, since it is not on it yet.
  Future<Map<String, dynamic>> pair(String path, ServerIdentity as,
          {String method = 'POST',
          Object? body,
          Duration timeout = const Duration(seconds: 60)}) =>
      _json(method, '/api/v1/pair$path',
          body: body, signAs: as, session: false, timeout: timeout);

  /// A management call (spec 15 §11, §12): session and signed.
  ///
  /// A big action by a newly added admin is not done: the server keeps it as
  /// a request for an established admin to approve, and this throws
  /// `needs_approval` so every screen can say so (docs/server/23).
  Future<Map<String, dynamic>> manage(
      String method, String path, ServerIdentity as,
      {Object? body,
      Map<String, String> headers = const {},
      Duration timeout = const Duration(seconds: 60)}) async {
    final r = await _json(method, path,
        body: body, signAs: as, headers: headers, timeout: timeout);
    if (r['state'] == 'open' && r['request'] is String) {
      throw ServerProblem('needs_approval', status: 202);
    }
    return r;
  }

  /// What waits for this person's answer (`/org/waiting`): see
  /// [ServerAccount.waitingMark]. Only the session, so the server writes
  /// nothing down for it.
  Future<String> waitingMark() async =>
      (await _json('GET', '/api/v1/org/waiting'))['mark'] as String;

  // ── A notebook (spec 15 §6.6, §9) ─────────────────────────────────────────

  String _n(String nb) => '/api/v1/n/$nb';

  Future<List<String>> missing(String nb, List<String> ids) async {
    final j =
        await _json('POST', '${_n(nb)}/files/missing', body: {'ids': ids});
    return [for (final x in (j['missing'] as List? ?? const [])) x as String];
  }

  /// Ask the server to let go of files the person deleted on purpose: they
  /// stop counting at once and the server removes the bytes after 30 days.
  /// Returns the ids it let go. [epoch] and [pos] say what this device has
  /// seen, so a file a later edit still uses is left alone.
  Future<List<String>> letGoNow(
      String nb, List<String> ids, String epoch, int pos) async {
    final j = await _json('POST', '${_n(nb)}/files/let-go',
        body: {'ids': ids, 'epoch': epoch, 'pos': pos, 'now': true});
    return [for (final x in (j['letGo'] as List? ?? const [])) x as String];
  }

  /// One upload up to 50 MiB. A blob's id is its SHA-256, sent as
  /// `Openote-Sha256` so the server checks it.
  Future<void> putFile(String nb, String id, Uint8List bytes,
      {required String mime, bool blob = true}) async {
    final r = await _send('PUT', '${_n(nb)}/files/$id',
        body: bytes,
        contentType: mime,
        headers: {if (blob) 'Openote-Sha256': id},
        timeout: const Duration(minutes: 10));
    _answer(r.status, r.body);
  }

  /// A resumable upload, in parts of [WireLimits.uploadPart]. [read] gives
  /// the bytes of one part, so a large video is never all in memory.
  Future<void> putLargeFile(String nb, String id, int size,
      {required String mime,
      required Future<Uint8List> Function(int offset, int length) read}) async {
    final start = await _json('POST', '${_n(nb)}/files/$id/upload',
        body: {'size': size, 'mime': mime});
    final upload = start['upload'] as String;
    final part = start['partSize'] as int? ?? WireLimits.uploadPart;
    final have = await _json('GET', '${_n(nb)}/files/$id/upload/$upload');
    final done = {
      for (final p in (have['parts'] as List? ?? const [])) p as int
    };
    final parts = (size + part - 1) ~/ part;
    for (var i = 1; i <= parts; i++) {
      if (done.contains(i)) continue;
      final off = (i - 1) * part;
      final bytes = await read(off, min(part, size - off));
      final r = await _send('PUT', '${_n(nb)}/files/$id/upload/$upload/$i',
          body: bytes, timeout: const Duration(minutes: 10));
      _answer(r.status, r.body);
    }
    await _json('POST', '${_n(nb)}/files/$id/upload/$upload/done', body: {});
  }

  /// A file's bytes, or null when the server does not have it.
  Future<Uint8List?> getFile(String nb, String id) async {
    final r = await _send('GET', '${_n(nb)}/files/$id',
        timeout: const Duration(minutes: 10));
    if (r.status == 404) return null;
    if (r.status != 200) _answer(r.status, r.body);
    return r.body;
  }

  /// The most one downloaded file may be when the server does not say how long
  /// it is. Files are held in memory by the rest of the app, so this is far
  /// beyond anything owners set (200 MB unless they said more).
  /// Whether this platform can write an answer straight to a file.
  bool get canDownload => _http is ServerHttpDownloads;

  static const int mostFileBytes = 4 << 30;

  /// A file's bytes written to [toPath] as they arrive, so a large one is
  /// never held in memory here. True when it was saved, false when the server
  /// does not have it. Only where [canDownload].
  Future<bool> getFileTo(String nb, String id, String toPath,
      {int most = mostFileBytes}) async {
    if (!canDownload) throw UnsupportedError('no disk here');
    final ServerHttpDownloads h = _http as ServerHttpDownloads;
    final hs = <String, String>{
      'Openote-Protocol': '1',
      'Openote-App': '$appVersion ${_http.platform}',
      if (token != null) 'Authorization': 'Bearer $token',
    };
    try {
      final r = await h.download(
          'GET',
          Uri.parse('$origin${_n(nb)}/files/$id'),
          hs,
          const Duration(minutes: 30),
          toPath,
          most);
      if (r.status == 404) return false;
      if (r.status != 200) _answer(r.status, r.body);
      return true;
    } on ServerProblem {
      rethrow;
    } on Object {
      throw ServerProblem('offline');
    }
  }

  /// A segment file by the `url` a `segment` message gave (spec 15 §8).
  Future<Uint8List> segment(String url) async {
    final path = url.startsWith(origin) ? url.substring(origin.length) : url;
    if (!path.startsWith('/api/v1/n/')) throw ServerProblem('bad_answer');
    final r = await _send('GET', path, timeout: const Duration(minutes: 5));
    if (r.status != 200) _answer(r.status, r.body);
    return r.body;
  }

  /// HTTP fallback: `welcome`, items, `caughtUp`, as frames (spec 15 §6.6).
  Future<List<Frame>> since(String nb, int have, String? epoch,
      {int limit = 500}) async {
    final q = 'have=$have&limit=$limit'
        '${epoch == null ? '' : '&epoch=${Uri.encodeQueryComponent(epoch)}'}';
    final r = await _send('GET', '${_n(nb)}/since?$q',
        timeout: const Duration(minutes: 2));
    if (r.status != 200) _answer(r.status, r.body);
    return decodeFrames(r.body);
  }

  /// HTTP fallback: wait for something after [pos]; the newest position.
  Future<int> waitAfter(String nb, int pos, {int seconds = 25}) async {
    final j = await _json('GET', '${_n(nb)}/wait?pos=$pos&wait=$seconds',
        timeout: Duration(seconds: seconds + 15));
    return j['pos'] as int? ?? pos;
  }

  /// HTTP fallback: one `push` frame; the `ack` or `nack` answer.
  Future<Map<String, dynamic>> push(
      String nb, Map<String, dynamic> header, Uint8List body) async {
    final r = await _send('POST', '${_n(nb)}/push',
        body: encodeFrame(header, body),
        contentType: 'application/x-openote-frames');
    try {
      return _answer(r.status, r.body);
    } on ServerProblem catch (e) {
      // A refusal of the batch itself comes back as a nack, so the caller
      // has one shape to handle on both paths.
      return {'t': 'nack', 'ref': header['ref'], 'error': e.code, ...e.extra};
    }
  }

  Future<Map<String, dynamic>> putDevice(String nb, Map<String, dynamic> doc) =>
      _json('PUT', '${_n(nb)}/device', body: {'doc': doc});

  /// The live connection (spec 15 §6.2). `hello` is the caller's to send.
  Future<LiveChannel> live(String nb) async {
    final t = token;
    if (t == null) throw ServerProblem('unauthorised', status: 401);
    // A browser has no socket: it follows the notebook by asking (spec 15
    // §6.6), through a channel that looks the same to the bridge.
    if (!_http.hasSockets) return PollingChannel(this, nb);
    final ws = origin.replaceFirst(RegExp('^http'), 'ws');
    try {
      return await _http.openLive(Uri.parse('$ws${_n(nb)}/live'), [
        'openote.v1',
        'bearer.$t'
      ], {
        'Openote-Protocol': '1',
        'Openote-App': '$appVersion $platform',
      });
    } on Object {
      throw ServerProblem('offline');
    }
  }
}

/// How long to wait before reconnect attempt [n] (from 0): 1, 2, 4, 8, 16,
/// 30, 60 seconds, then every 60, each times a random 0.5 to 1.5 (spec 15
/// §14). The server's `retryAfter` wins when it gave one.
Duration reconnectWait(int n, {int? retryAfter, Random? random}) {
  if (retryAfter != null && retryAfter > 0) {
    return Duration(seconds: retryAfter);
  }
  const steps = [1, 2, 4, 8, 16, 30, 60];
  final base = steps[min(n, steps.length - 1)];
  final f = 0.5 + (random ?? Random()).nextDouble();
  return Duration(milliseconds: (base * 1000 * f).round());
}
