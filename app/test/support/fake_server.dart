// A small Openote server in memory, for what a person's own devices say to
// each other through one (docs/server/28). It checks no signatures: the tests
// that use it are about a server that is itself the attacker, so everything it
// passes on can be read and changed by the test ([seen], [onOld], [onNew]).
// The real server's own rules are tested in server/packages/core/test.
import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io' show SocketException;
import 'dart:typed_data';

import 'package:openote/core/bytes.dart';
import 'package:openote/sync/server_client.dart';
import 'package:openote/sync/server_http_types.dart';
import 'package:openote/sync/server_wire.dart';

/// The credential stores of several devices in one test: each reads and
/// writes the one of the zone it runs in ([onDevice]).
class DeviceSecrets extends MapBase<String, String> {
  final _all = <String, Map<String, String>>{};
  Map<String, String> get _mine =>
      _all.putIfAbsent(Zone.current[#device] as String? ?? '', () => {});
  @override
  String? operator [](Object? key) => _mine[key];
  @override
  void operator []=(String key, String value) => _mine[key] = value;
  @override
  void clear() => _mine.clear();
  @override
  Iterable<String> get keys => _mine.keys;
  @override
  String? remove(Object? key) => _mine.remove(key);
}

T onDevice<T>(String name, T Function() run) =>
    runZoned(run, zoneValues: {#device: name});

class FakeServer {
  FakeServer(this.org, this.name, {this.host = 'home.example'});
  final String org, name, host;
  final key = DeviceKey.generate();
  String get orgKey => b64url(key.publicKey);
  String get origin => 'https://$host';

  /// The key it says is its own, when that is not the one it holds.
  String? claims;

  /// Every body that passed through, as sent.
  final seen = <String>[];

  /// What the relay does to a message on its way to the old or new device:
  /// gives back what is delivered instead.
  String Function(String body)? onOld, onNew;

  /// Every device that is on it: id to person.
  final people = <String, String>{};
  final names = <String, String>{};
  final grants = <String, String>{}; // device → key
  final mail = <({int id, String from, String to, String body})>[];
  bool selfAdd = true;

  /// Every path asked for.
  final asked = <String>[];

  /// Cannot be reached.
  bool away = false;
  int _n = 0;

  ({String id, String locator, String device, int tries})? _pairing;
  ({String id, String device, bool open})? _try;
  final _messages = <({int n, bool fromOld, String body})>[];
  String? get tryDevice => _try?.device;

  ServerClient client(String _) =>
      ServerClient(origin, http: _FakeHttp(this), platform: 'linux');

  void drop() {
    _pairing = null;
    _try = null;
  }

  Future<(int, Object)> answer(String method, Uri uri, String? token,
      Map<String, dynamic> body, String? signer) async {
    final path = uri.path, q = uri.queryParameters;
    asked.add('$method $path');
    // `me` calls come from the device whose session it is.
    final me = token;
    (int, Object) no(int s, String e, [Map<String, Object?> x = const {}]) =>
        (s, {'error': e, 'message': e, ...x});
    if (path == '/.well-known/openote') {
      return (200, {'org': org, 'name': name, 'kind': 'personal', 'key': claims ?? orgKey, 'state': 'active', 'protocol': {'min': 1, 'max': 1}, 'features': ['ownDevices']});
    }
    if (path == '/api/v1/org/prove') {
      return (200, {'signature': b64url(key.sign(utf8.encode('openote-org-v1\n$origin\n${body['nonce']}')))});
    }
    if (path == '/api/v1/session/challenge') return (200, {'nonce': body['device'] as Object});
    if (path == '/api/v1/session') {
      final d = body['device'] as String;
      final p = people[d];
      if (p == null) return no(401, 'unknown_device');
      return (200, {
        'token': d, 'expires': DateTime.now().millisecondsSinceEpoch + 3600000,
        'person': {'id': 'p-$p', 'name': p, 'role': 'admin'},
        'org': {'id': org, 'name': name, 'kind': 'personal', 'key': orgKey},
        'devices': {'max': 5, 'mine': [for (final e in people.entries) if (e.value == p) {'id': e.key, 'label': names[e.key] ?? '', 'this': e.key == d}]},
        'spaces': [], 'notebooks': [],
      });
    }
    if (path == '/api/v1/join') {
      final d = body['device'] as String;
      if (body['grant'] == true) {
        if (grants.remove(d) != body['publicKey']) return no(404, 'not_found');
        people[d] = 'Eric';
      } else {
        people[d] = body['name'] as String;
      }
      names[d] = body['label'] as String? ?? '';
      return (200, {'request': 'r', 'state': 'approved', 'as': people[d]!});
    }
    if (path == '/api/v1/me/devices') {
      return (200, {'max': 5, 'selfAdd': selfAdd, 'items': [for (final e in people.entries) if (e.value == people[me]) {'id': e.key, 'label': names[e.key] ?? '', 'platform': 'linux', 'lastSeen': null, 'this': e.key == me}]});
    }
    if (path.startsWith('/api/v1/me/devices/')) {
      final d = path.split('/').last;
      if (people.remove(d) == null) return no(404, 'not_found');
      grants.clear();
      mail.removeWhere((m) => m.to == d || m.from == d);
      return (200, {'revoked': d});
    }
    if (path == '/api/v1/me/grants') {
      if (!selfAdd) return no(403, 'forbidden', {'reason': 'devices_off'});
      seen.add(jsonEncode(body));
      grants[body['device'] as String] = body['publicKey'] as String;
      return (201, {'expires': 0});
    }
    if (path == '/api/v1/me/mail') {
      if (method == 'GET') return (200, {'items': [for (final m in mail) if (m.to == me) {'id': m.id, 'from': m.from, 'body': m.body, 'at': 0}]});
      if (people[body['to']] != people[me]) return no(404, 'not_found');
      seen.add(body['body'] as String);
      mail.add((id: ++_n, from: me!, to: body['to'] as String, body: body['body'] as String));
      return (201, {'ok': true});
    }
    if (path.startsWith('/api/v1/me/mail/')) {
      mail.removeWhere((m) => '${m.id}' == path.split('/').last && m.to == me);
      return (200, {'ok': true});
    }
    // ── Pairing ──
    if (path == '/api/v1/me/pairings') {
      if (!selfAdd) return no(403, 'forbidden', {'reason': 'devices_off'});
      seen.add(jsonEncode(body));
      _pairing = (id: 'pair${++_n}', locator: body['locator'] as String, device: me!, tries: 0);
      return (201, {'id': _pairing!.id, 'expires': DateTime.now().millisecondsSinceEpoch + 900000, 'replaces': null});
    }
    Future<(int, Object)> read(bool old, Object Function() state) async {
      final from = old && q['try'] != (_try?.id ?? '') ? 0 : int.parse(q['after'] ?? '0');
      for (var i = 0; i < 400; i++) {
        final open = _pairing != null && (old || (_try?.open ?? false));
        final m = [if (_try != null && (!old || _try!.open)) for (final m in _messages) if (m.fromOld != old && m.n > from) {'n': m.n, 'body': m.body}];
        final changed = old && (_try?.open == true ? _try!.id : '') != q['try'];
        if (!open || m.isNotEmpty || changed) {
          return (200, {'state': open ? 'open' : 'closed', 'try': _try?.open == true ? {'id': _try!.id, 'device': _try!.device} : null, 'messages': old && _try?.open != true ? [] : m});
        }
        await Future<void>.delayed(const Duration(milliseconds: 5)); // sleep-ok: the server's long wait
      }
      return (200, {'state': 'open', 'try': null, 'messages': []});
    }

    void say(bool fromOld, String b) {
      seen.add(b);
      final change = fromOld ? onNew : onOld;
      _messages.add((n: _messages.length + 1, fromOld: fromOld, body: change == null ? b : change(b)));
    }

    if (path.startsWith('/api/v1/me/pairings/')) {
      if (_pairing == null) return method == 'GET' ? (200, {'state': 'closed'}) : no(404, 'not_found');
      if (method == 'DELETE') {
        drop();
        return (200, {'ok': true});
      }
      if (method == 'GET') return read(true, () => '');
      if (_try == null || !_try!.open || body['try'] != _try!.id) return no(404, 'not_found');
      if (body['body'] is String) say(true, body['body'] as String);
      if (body['close'] == true) _try = (id: _try!.id, device: _try!.device, open: false);
      return (200, {'ok': true});
    }
    if (path == '/api/v1/pair') {
      final p = _pairing;
      seen.add(jsonEncode(body));
      if (p == null || p.locator != body['locator']) return no(404, 'not_found');
      _try = (id: 'try${++_n}', device: body['device'] as String, open: true);
      _messages.clear();
      say(false, body['body'] as String);
      return (201, {'id': _try!.id, 'left': 2});
    }
    if (path.startsWith('/api/v1/pair/')) {
      if (method == 'GET') return read(false, () => '');
      if (method == 'DELETE') {
        if (_try != null) _try = (id: _try!.id, device: _try!.device, open: false);
        return (200, {'ok': true});
      }
      say(false, body['body'] as String);
      return (200, {'ok': true});
    }
    return no(404, 'not_found');
  }
}

class _FakeHttp implements ServerHttp {
  _FakeHttp(this.s);
  final FakeServer s;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
  @override
  void close() {}
  @override
  Future<({int status, Map<String, String> headers, Uint8List body})> send(
      String method, Uri uri, Map<String, String> headers, List<int> body, Duration timeout) async {
    if (s.away) throw const SocketException('away');
    final j = body.isEmpty ? <String, dynamic>{} : jsonDecode(utf8.decode(body)) as Map<String, dynamic>;
    final (status, out) = await s.answer(method, uri, headers['Authorization']?.replaceFirst('Bearer ', ''), j,
        RegExp('d=([^,]+)').firstMatch(headers['Openote-Signature'] ?? '')?.group(1));
    return (status: status, headers: const <String, String>{}, body: Uint8List.fromList(utf8.encode(jsonEncode(out))));
  }
}
