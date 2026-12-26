/// **Adding a device**: the two sides of one code (docs/server/28).
///
/// The device already here makes the code ([DevicePairing]); the new one is
/// typed it ([DeviceAnswer]). They talk through the server, which is not
/// trusted: it passes on messages it cannot read, and a server that tries to
/// stand between them has one guess in 28 million for each of three tries.
///
///     new  → old   its half of the exchange
///     old  → new   its half
///     new  → old   proof that it knows the letters
///     old  → new   proof, and its card (sealed)       "Are you Eric?"
///     new  → old   its card, and its key here (sealed)  "Is this your device?"
///     old  → new   yes (sealed), once the server lets that key in
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' show Hmac, sha256;
import 'package:pinenacl/x25519.dart' show EncryptedMessage, SecretBox;

import '../core/bytes.dart';
import 'device_code.dart';
import 'own_devices.dart';
import 'server_account.dart';
import 'server_client.dart';
import 'server_wire.dart';
import 'spake2.dart';

/// Tries at one code, counted here whatever the server says.
const pairingTries = 3;

/// What one exchange agreed on: a key each for proving and for sealing, one
/// per direction, so nothing said by one side can be played back to it.
class _Agreed {
  _Agreed(Uint8List key)
      : _k = {
          for (final use in const ['prove', 'seal'])
            for (final side in const ['old', 'new'])
              // stays-english: a label inside the key derivation
              '$use $side': hkdf(key, 'openote-devices-v1 $use $side', 32)
        };
  final Map<String, Uint8List> _k;

  List<int> proof(String side) =>
      Hmac(sha256, _k['prove $side']!).convert(utf8.encode(side)).bytes;

  /// Padded, so its length says nothing about the names in it.
  String seal(String side, Map<String, dynamic> what) =>
      b64url(SecretBox(_k['seal $side']!).encrypt(padded(what, 1024)).toList());

  Map<String, dynamic> open(String side, Object? sealed) {
    try {
      final clear = SecretBox(_k['seal $side']!)
          .decrypt(EncryptedMessage.fromList(unb64url(sealed as String)));
      return jsonDecode(utf8.decode(clear)) as Map<String, dynamic>;
    } catch (_) {
      throw ServerProblem('bad_answer');
    }
  }
}

/// [what] as JSON, filled out with spaces to a multiple of [block] bytes.
Uint8List padded(Map<String, dynamic> what, int block) {
  final b = utf8.encode(jsonEncode(what));
  final out = Uint8List((b.length + block - 1) ~/ block * block)
    ..fillRange(0, (b.length + block - 1) ~/ block * block, 0x20);
  return out..setRange(0, b.length, b);
}

/// A server that answers a long wait at once is not asked again at once.
Future<void> _breathe() => Future<void>.delayed(
    const Duration(milliseconds: 250)); // sleep-ok: see above

String _pack(Map<String, dynamic> m) => b64url(utf8.encode(jsonEncode(m)));

/// What a message says. One that is not a message says nothing, and is then
/// refused where its half, proof or sealed part is looked for.
Map<String, dynamic> _unpack(Object? s) {
  try {
    return jsonDecode(utf8.decode(unb64url(s as String)))
        as Map<String, dynamic>;
  } catch (_) {
    return const {};
  }
}

/// Who each side is meant to be, bound into the key: the roles, the server,
/// and the server's own signing key, so a server that names another key than the
/// real one gets nowhere. One that names the real key has to prove it holds it
/// before the code is used ([ServerAccount.proveServer]).
List<int> _id(String side, String org, String orgKey) =>
    utf8.encode('openote-devices-v1|$side|$org|$orgKey');

Spake2 _side(bool old, DeviceCode9 code, String org, String orgKey) => Spake2(
    password: utf8.encode(code.secret),
    first: old,
    idFirst: _id('old', org, orgKey),
    idSecond: _id('new', org, orgKey));

/// The key [k] as one of the two halves on the wire, or a refusal.
Uint8List _finish(Spake2 s, Object? theirs) {
  try {
    return s.finish(unb64url(theirs as String));
  } catch (_) {
    throw ServerProblem('wrong_code');
  }
}

/// Whether [theirs] is the proof [ours]. What is not even a proof is not one.
bool _proves(Object? theirs, List<int> ours) {
  try {
    return theirs is String && sameBytes(unb64url(theirs), ours);
  } on FormatException {
    return false;
  }
}

/// The new device, as the old one has just heard from it.
///
/// [key] is what it will join with; null when it is on this server already and
/// only the two devices are getting to know each other.
typedef NewDevice = ({DeviceCard card, String? key});

/// The side that is already here.
class DevicePairing {
  DevicePairing._(this.account, this.code, this._me, this._orgKey,
      this._pairing, this.expires, this.replaces);

  final ServerAccount account;
  final DeviceCode9 code;
  final DeviceCard _me;
  final String _orgKey;
  final String _pairing;
  final DateTime expires;

  /// The device signed out when the new one joins, when this person is at
  /// their limit.
  final ({String device, String label})? replaces;

  String get _path => '/api/v1/me/pairings/$_pairing';
  bool _closed = false;
  String? _try;
  _Agreed? _agreed;
  NewDevice? _found;

  /// Makes a code on [account]'s server. Throws `not_found` where the server
  /// is too old for this, and `forbidden` (`devices_off`) where its admin has
  /// turned adding devices off.
  static Future<DevicePairing> open(
      ServerAccount account, DeviceCard me) async {
    await account.ensureSession();
    final orgKey = account.orgKey;
    if (orgKey == null) throw ServerProblem('no_server_key');
    for (var i = 0; i < 20; i++) {
      final code = DeviceCode9.make();
      // stays-english: an HTTP method, never shown
      final a = await account.manage('POST', '/api/v1/me/pairings',
          body: {'locator': code.locator});
      if (a['taken'] == true) continue;
      final id = a['id'], exp = a['expires'], r = a['replaces'];
      if (id is! String || exp is! int) throw ServerProblem('bad_answer');
      return DevicePairing._(
          account,
          code,
          me,
          orgKey,
          id,
          DateTime.fromMillisecondsSinceEpoch(exp),
          r is Map && r['device'] is String && r['label'] is String
              ? (device: r['device'] as String, label: r['label'] as String)
              : null);
    }
    throw ServerProblem('busy');
  }

  /// Waits for a device that knows the code and says who it is. Null when the
  /// code has run out, was used up by wrong tries, or was closed.
  ///
  /// A try that turns out wrong is ended here without a word about why.
  Future<NewDevice?> wait() async {
    var tries = 0;
    while (!_closed) {
      final r = await _read(try_: '', after: 0);
      if (r == null) return null;
      final t = r.try_;
      if (t == null || r.messages.isEmpty) {
        await _breathe();
        continue;
      }
      // Each start gives whoever is there one guess, so each is counted, and
      // the code is dead after the last even if the server would carry on.
      tries++;
      try {
        final found = await _exchange(t, r.messages);
        if (found != null) return _found = found;
      } on ServerProblem catch (e) {
        if (e.code == 'offline') rethrow;
      }
      if (tries >= pairingTries) {
        await close();
        return null;
      }
      try {
        await _send({'try': t, 'close': true});
      } on ServerProblem catch (e) {
        // Closed meanwhile: the next look says so.
        if (e.code != 'not_found') rethrow;
      }
    }
    return null;
  }

  Future<NewDevice?> _exchange(
      String t, List<({int n, Map<String, dynamic> body})> first) async {
    final mine = _side(true, code, account.org, _orgKey);
    final agreed = _Agreed(_finish(mine, first.first.body['p']));
    await _send({
      'try': t,
      'body': _pack({'p': b64url(mine.message)})
    });
    final proof = await _next(t, first.first.n);
    if (proof == null) return null;
    if (!_proves(proof.body['c'], agreed.proof('new'))) return null;
    await _send({
      'try': t,
      'body': _pack({
        'c': b64url(agreed.proof('old')),
        's': agreed.seal('old', {
          'card': _me.toJson(),
          'person': account.name,
          'server': account.orgName,
        }),
      })
    });
    final said = await _next(t, proof.n);
    if (said == null) return null;
    final j = agreed.open('new', said.body['s']);
    final card = DeviceCard.read(j['card']);
    final key = j['key'];
    if (card == null ||
        key != null &&
            (key is! String || !RegExp(r'^[A-Za-z0-9_-]{43}$').hasMatch(key))) {
      return null;
    }
    _try = t;
    _agreed = agreed;
    return (card: card, key: key as String?);
  }

  /// **It's mine**: the server lets that key in as this person, and the
  /// device is told.
  Future<void> accept() async {
    final f = _found;
    if (f == null) throw StateError('no device to accept');
    final key = f.key;
    if (key != null) {
      await account.letIn(f.card.device, key, replaces: replaces?.device);
    }
    await _send({
      'try': _try,
      'body': _pack({
        's': _agreed!.seal('old', {'yes': true})
      })
    });
  }

  /// **Not mine**, Cancel, or done with: the code stops working.
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    try {
      // stays-english: an HTTP method, never shown
      await account.manage('DELETE', _path);
    } on ServerProblem {
      // It runs out by itself in 15 minutes.
    }
  }

  Future<void> _send(Map<String, dynamic> body) =>
      // stays-english: an HTTP method, never shown
      account.manage('POST', _path, body: body);

  Future<({String? try_, List<({int n, Map<String, dynamic> body})> messages})?>
      _read({required String try_, required int after}) async {
    if (_closed || DateTime.now().isAfter(expires)) return null;
    final a = await account.manage(
        // stays-english: an HTTP method, never shown
        'GET',
        '$_path?try=$try_&after=$after&wait=20',
        timeout: const Duration(seconds: 40));
    if (_closed || a['state'] != 'open') return null;
    final t = a['try'];
    return (
      try_: t is Map ? t['id'] as String? : null,
      messages: _messages(a['messages'])
    );
  }

  /// The new device's next message in try [t], or null when it has gone.
  Future<({int n, Map<String, dynamic> body})?> _next(
      String t, int after) async {
    for (;;) {
      final r = await _read(try_: t, after: after);
      if (r == null || r.try_ != t) return null;
      if (r.messages.isNotEmpty) return r.messages.first;
      await _breathe();
    }
  }
}

List<({int n, Map<String, dynamic> body})> _messages(Object? list) => [
      if (list is List)
        for (final m in list)
          if (m is Map && m['n'] is int)
            (n: m['n'] as int, body: _unpack(m['body']))
    ];

/// Who the old device says it is: what **Are you Eric?** shows.
typedef OldDevice = ({DeviceCard card, String person, String server});

/// The side being added.
class DeviceAnswer {
  DeviceAnswer._(this._client, this._id, this._as, this._agreed, this._after,
      this.org, this.orgKey, this.old);

  final ServerClient _client;
  final String _id;
  final ServerIdentity _as;
  final _Agreed _agreed;
  int _after;
  final String org;

  /// The server's own key, as both devices know it.
  final String orgKey;
  final OldDevice old;

  String get origin => _client.origin;

  /// Finds the device waiting with [code] at [address] and proves the code to
  /// it. Throws [ServerProblem]: `not_found` when no device is waiting,
  /// `wrong_code` when the letters differ, `code_closed`, or what stopped it.
  static Future<DeviceAnswer> meet(
      {required String address,
      required DeviceCode9 code,
      required String device,
      ServerClient Function(String origin)? clientFor}) async {
    final origin = serverOrigin(address);
    if (origin == null) throw ServerProblem('bad_address');
    final client = (clientFor ?? ServerClient.new)(origin);
    final about = await client.discover();
    final org = about['org'], orgKey = about['key'];
    if (org is! String || !RegExp(r'^[0-9a-f-]{36}$').hasMatch(org)) {
      throw ServerProblem('bad_answer');
    }
    // Every server new enough for this has a key to say it is itself.
    if (orgKey is! String) throw ServerProblem('server_too_old');
    await ServerAccount.proveServer(client, orgKey);
    final as = await ServerAccount.identityFor(org, device);
    final mine = _side(false, code, org, orgKey);
    final began = await client.pair('', as, body: {
      'locator': code.locator,
      'device': device,
      'publicKey': b64url(as.key.publicKey),
      'body': _pack({'p': b64url(mine.message)}),
    });
    final id = began['id'];
    if (id is! String) throw ServerProblem('bad_answer');
    try {
      final half = await _next(client, as, id, 0);
      final agreed = _Agreed(_finish(mine, half.body['p']));
      await _say(client, as, id, {'c': b64url(agreed.proof('new'))});
      // A wrong code shows here: the other device ends the try.
      final proof = await _next(client, as, id, half.n, closed: 'wrong_code');
      if (!_proves(proof.body['c'], agreed.proof('old'))) {
        throw ServerProblem('wrong_code');
      }
      final j = agreed.open('old', proof.body['s']);
      final card = DeviceCard.read(j['card']);
      if (card == null) throw ServerProblem('bad_answer');
      String name(Object? s) => s is String ? DeviceCard.cleanName(s) : '';
      return DeviceAnswer._(client, id, as, agreed, proof.n, org, orgKey,
          (card: card, person: name(j['person']), server: name(j['server'])));
    } catch (_) {
      await _giveUp(client, as, id);
      rethrow;
    }
  }

  /// **I'm Eric**: tells the other device what this one is, and waits for its
  /// person to say it is theirs. False when they said it is not, or the code
  /// was closed. [already] when this device is on the server, so there is
  /// nothing to let in.
  Future<bool> ask(DeviceCard me, {bool already = false}) async {
    await _say(_client, _as, _id, {
      's': _agreed.seal('new',
          {'card': me.toJson(), if (!already) 'key': b64url(_as.key.publicKey)})
    });
    try {
      final m = await _next(_client, _as, _id, _after, closed: 'code_closed');
      _after = m.n;
      return _agreed.open('old', m.body['s'])['yes'] == true;
    } on ServerProblem catch (e) {
      if (e.code == 'code_closed') return false;
      rethrow;
    }
  }

  Future<void> cancel() => _giveUp(_client, _as, _id);

  static Future<void> _giveUp(
      ServerClient c, ServerIdentity as, String id) async {
    try {
      await c.pair('/$id', as, method: 'DELETE');
    } on ServerProblem {
      // The other device's code runs out by itself.
    }
  }

  static Future<void> _say(ServerClient c, ServerIdentity as, String id,
          Map<String, dynamic> what) =>
      c.pair('/$id', as, body: {'body': _pack(what)});

  static Future<({int n, Map<String, dynamic> body})> _next(
      ServerClient c, ServerIdentity as, String id, int after,
      {String closed = 'code_closed'}) async {
    // The other device's code lasts 15 minutes; so does this.
    final until = DateTime.now().add(const Duration(minutes: 15));
    while (DateTime.now().isBefore(until)) {
      final a = await c.pair('/$id?after=$after&wait=20', as,
          method: 'GET', timeout: const Duration(seconds: 40));
      final m = _messages(a['messages']);
      if (m.isNotEmpty) return m.first;
      if (a['state'] != 'open') throw ServerProblem(closed);
      await _breathe();
    }
    throw ServerProblem('code_closed');
  }
}
