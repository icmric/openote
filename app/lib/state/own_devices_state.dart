/// **Your devices** (docs/server/28): what this device does with the person's
/// other ones. Adding one with a code, signing one out everywhere, and, where
/// [crossServer] is on, asking the others to let this one onto the servers
/// they are on.
///
/// The one rule: a device gets onto a server only when a device already on it
/// says yes, and that yes goes straight to the server it is about. What the
/// devices say to each other goes through whatever server they share, signed
/// and sealed, so that server learns nothing and can change nothing.
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:pinenacl/x25519.dart' show Box, EncryptedMessage, PublicKey;
import 'package:uuid/uuid.dart';

import '../core/bytes.dart';
import '../model/models.dart' show nowMs;
import '../sync/device_code.dart';
import '../sync/device_pairing.dart';
import '../sync/own_devices.dart';
import '../sync/server_account.dart';
import '../sync/server_client.dart' 
    show ServerClient, ServerProblem, devicePlatform;
import '../sync/server_wire.dart';

/// What this class needs of the app.
abstract interface class OwnDevicesHost {
  List<ServerAccount> serverAccounts();
  String get thisDeviceName;
  String localDeviceId();
  Future<ServerAccount> joinLetIn(
      {required String address, required String org, required String orgKey});
  Future<int> addServerNotebooks(ServerAccount a, {bool joined});
}

/// One of the person's devices, as the Your devices window lists it.
typedef DeviceEntry = ({
  String device,
  String name,
  String? platform,
  bool here,

  /// When a server last heard from it, where one has said.
  DateTime? lastSeen,

  /// Where it is known to be: organisation id to name.
  Map<String, String> servers,

  /// The name of the device that added it, when that was not this one.
  String? addedBy,

  /// Null for one that is only known from a server's own list: it joined
  /// before devices knew each other.
  OwnDevice? own
});

/// How signing a removed device out of one server went.
enum SignedOut { yes, away, notHere }

/// Where asking to join one of the others' servers has got to.
enum WantState { asked, joining, refused, off, notThere, signedOut, failed }

/// A server the person's other devices are on and this one is not.
typedef OtherServer = ({
  String org,
  String name,
  List<String> on,
  WantState? state,
  bool dismissed
});

/// Another of the person's devices asking to be let onto a server.
typedef DeviceAsk = ({
  String id,
  String device,
  ServerAccount account,

  /// The device signed out there for it, once the server has said so.
  ({String device, String label})? replaces,

  /// The servers that have to be asked about the device first and could not
  /// be reached, once Allow has been tried.
  List<String> unasked
});

/// A small note that a device was added, or that this one joined a server.
typedef DeviceNote = ({String id, String kind, String name, String? link});

/// One of the person's devices as a server lists it.
typedef _Listed = ({String name, String? platform, DateTime? lastSeen});

class OwnDevicesState extends ChangeNotifier {
  OwnDevicesState(this._host, String workspace) : list = OwnDevices(workspace);

  final OwnDevicesHost _host;
  final OwnDevices list;

  /// Whether devices tell each other about their other servers. Off in
  /// releases until somebody outside the project has checked it.
  static bool crossServer = !kReleaseMode;

  /// How often waiting messages are fetched, and while something is asked.
  static const every = Duration(seconds: 20), soon = Duration(seconds: 3);
  static const _keep = Duration(days: 14);

  Timer? _timer;
  bool _gone = false;
  Future<void>? _round;
  bool _again = false;
  DateTime _soonUntil = DateTime(0);

  /// The device that has just added this one, and until when that is news.
  String? _broughtBy;
  DateTime _newUntil = DateTime(0);

  /// The devices each server last listed for this person: organisation id to
  /// (device id to what is known of it there).
  final Map<String, Map<String, _Listed>> _on = {};

  /// Servers too old to carry messages, this time the app is open.
  final _tooOld = <String>{};
  final Map<String, ({String device, String label})> _replaces = {};
  final Map<String, List<String>> _unasked = {};

  List<ServerAccount> get _mine => [
        for (final a in _host.serverAccounts())
          if (a.state == JoinState.approved) a
      ];

  /// What this device runs, as a card and a server name it.
  String get platform => devicePlatform;

  static String nameOf(ServerAccount a) =>
      a.orgName.isEmpty ? Uri.parse(a.origin).host : a.orgName;

  Future<DeviceCard> card() async {
    final k = await LinkKeys.ensure();
    final name = DeviceCard.cleanName(_host.thisDeviceName);
    return DeviceCard(
        name: name.isEmpty ? platform : name,
        platform: platform,
        device: _host.localDeviceId(),
        link: k.link,
        box: k.boxPublic);
  }

  void _changed() {
    if (!_gone) notifyListeners();
  }

  @override
  void dispose() {
    _gone = true;
    _timer?.cancel();
    super.dispose();
  }

  // ── Adding one with a code ────────────────────────────────────────────

  /// Makes a code on [a]'s server.
  Future<DevicePairing> open(ServerAccount a) async =>
      DevicePairing.open(a, await card());

  /// **It's mine**: lets the device [p] found in, and keeps it.
  Future<void> accept(DevicePairing p, NewDevice d) async {
    await p.accept();
    final a = p.account;
    final person = a.person;
    final others = [...list.all.where((o) => o.id != d.card.link)];
    final now = nowMs();
    list.put(
        OwnDevice(d.card,
            addedAt: now,
            servers: {a.org: nameOf(a)},
            people: {if (person != null) a.org: person}),
        at: now);
    (_on[a.org] ??= {})[d.card.device] =
        (name: d.card.name, platform: d.card.platform, lastSeen: null);
    // Each of the others is told of it, and it of them.
    for (final o in others) {
      _post(o.id, 'added', {
        'card': d.card.toJson(),
        'servers': _named({a.org: nameOf(a)}),
      });
      _post(d.card.link, 'added',
          {'card': o.card.toJson(), 'servers': _named(o.servers), 'was': true});
    }
    _changed();
    poke();
  }

  /// The new device's side, once the other has said yes: joins, and keeps the
  /// other as this person's.
  Future<ServerAccount> finish(DeviceAnswer d) async {
    var a = _mine.where((a) => a.org == d.org).firstOrNull;
    a ??= await _host.joinLetIn(
        address: d.origin, org: d.org, orgKey: d.orgKey);
    final now = nowMs();
    final person = a.person;
    _broughtBy = d.old.card.link;
    _newUntil = DateTime.now().add(const Duration(minutes: 10));
    list.put(
        OwnDevice(d.old.card,
            addedAt: now,
            servers: {a.org: nameOf(a)},
            people: {if (person != null) a.org: person}),
        at: now);
    _changed();
    poke();
    return a;
  }

  Future<DeviceAnswer> meet(String address, DeviceCode9 code) =>
      DeviceAnswer.meet(
          address: address,
          code: code,
          device: _host.localDeviceId(),
          clientFor: debugClient);

  @visibleForTesting
  ServerClient Function(String origin)? debugClient;

  Future<bool> askToBeAdded(DeviceAnswer d) async =>
      d.ask(await card(), already: _mine.any((a) => a.org == d.org));

  // ── The list ──────────────────────────────────────────────────────────

  /// Asks each server for this person's devices there. One that is away keeps
  /// what it last said.
  Future<void> refresh() async {
    await Future.wait([
      for (final a in _mine)
        () async {
          try {
            await _readDevices(a);
          } on ServerProblem {
            // Away: what is shown is what it last said.
          }
        }()
    ]);
    _changed();
  }

  Future<Map<String, _Listed>> _readDevices(ServerAccount a) async {
    // stays-english: an HTTP method, never shown
    final r = await a.manage('GET', '/api/v1/me/devices');
    return _on[a.org] = _devicesIn(r['items']);
  }

  /// A web browser signed in as this person is listed too: this is the one
  /// place it can be signed out from.
  static Map<String, _Listed> _devicesIn(Object? items) => {
        if (items is List)
          for (final d in items)
            if (d is Map && d['id'] is String)
              d['id'] as String: (
                name: DeviceCard.cleanName(d['label'] as String? ?? ''),
                platform: d['platform'] as String?,
                lastSeen: d['lastSeen'] is int
                    ? DateTime.fromMillisecondsSinceEpoch(d['lastSeen'] as int)
                    : null
              )
      };

  Map<String, _Listed> _listed(ServerAccount a) {
    final known = _on[a.org];
    if (known != null) return known;
    final devices = a.session?.raw['devices'];
    return devices is Map ? _devicesIn(devices['mine']) : const {};
  }

  /// This device first, then the others by name.
  List<DeviceEntry> entries() {
    final here = _host.localDeviceId();
    final mine = _mine;
    final servers = <String, Map<String, String>>{};
    final seen = <String, _Listed>{};
    for (final a in mine) {
      for (final e in _listed(a).entries) {
        if (e.key == here) continue;
        final was = seen[e.key]?.lastSeen, now = e.value.lastSeen;
        if (!seen.containsKey(e.key) ||
            (now != null && (was == null || now.isAfter(was)))) {
          seen[e.key] = e.value;
        }
        (servers[e.key] ??= {})[a.org] = nameOf(a);
      }
    }
    for (final d in list.all) {
      final id = d.card.device;
      final at = servers[id] ??= {};
      for (final s in d.servers.entries) {
        // A server this device can ask is believed over what was once said.
        if (!mine.any((a) => a.org == s.key && _on.containsKey(s.key))) {
          at.putIfAbsent(s.key, () => s.value);
        }
      }
    }
    final others = <DeviceEntry>[
      for (final id in servers.keys)
        () {
          final own = list.byDevice(id);
          final by = own?.addedBy;
          return (
            device: id,
            name: own?.card.name ?? seen[id]?.name ?? '',
            platform: own?.card.platform ?? seen[id]?.platform,
            here: false,
            lastSeen: seen[id]?.lastSeen,
            servers: servers[id]!,
            addedBy: by == null ? null : list.byLink(by)?.card.name,
            own: own
          );
        }()
    ]..sort((a, b) {
        final n = a.name.toLowerCase().compareTo(b.name.toLowerCase());
        return n != 0 ? n : a.device.compareTo(b.device);
      });
    return [
      (
        device: here,
        name: _host.thisDeviceName,
        platform: platform,
        here: true,
        lastSeen: null,
        servers: {for (final a in mine) a.org: nameOf(a)},
        addedBy: null,
        own: null
      ),
      ...others
    ];
  }

  /// The devices [d] added, still here: offered with it when it is removed.
  List<DeviceEntry> addedByIt(DeviceEntry d) => [
        for (final e in entries())
          if (d.own != null && e.own?.addedBy == d.own!.id) e
      ];

  /// The servers this device is on too that [d] can be signed out of one at a
  /// time. On only one, that is what **Remove device** does.
  List<ServerAccount> canSignOutOf(DeviceEntry d) {
    final both = [
      for (final a in _mine)
        if (d.servers.containsKey(a.org)) a
    ];
    return both.length > 1 ? both : const [];
  }

  /// Signs [d] out of [a] alone. False when the server was away.
  Future<bool> signOutOf(DeviceEntry d, ServerAccount a) async {
    final r = await _signOut(a, d.device);
    _changed();
    return r.$1 == SignedOut.yes;
  }

  /// **Remove device**: signs it out of every server this device is on too,
  /// itself, and tells the others to forget it. What each server answered is
  /// given back; one that was away is tried again until it is done.
  Future<Map<String, SignedOut>> remove(DeviceEntry d) async {
    final result = <String, SignedOut>{};
    final mine = _mine;
    for (final s in d.servers.keys) {
      if (!mine.any((a) => a.org == s)) result[s] = SignedOut.notHere;
    }
    final own = d.own;
    if (own != null) {
      final now = nowMs();
      for (final o in [...list.all]) {
        if (o.id != own.id) _post(o.id, 'removed', {'link': own.id});
      }
      list.remove(own.id, at: now);
    }
    await Future.wait([
      for (final a in mine)
        // Every one of them, not only where it is known to be: what is known
          // can be out of date.
          () async {
            final known = d.servers.containsKey(a.org) ||
                (own?.servers.containsKey(a.org) ?? false);
            final r = await _signOut(a, d.device);
            if (known || r.$2) result[a.org] = r.$1;
            if (r.$1 == SignedOut.away) {
              list.signOuts.add((device: d.device, org: a.org));
              list.save();
            }
          }()
    ]);
    _changed();
    poke();
    return result;
  }

  /// How it went, and whether the device was there.
  Future<(SignedOut, bool)> _signOut(ServerAccount a, String device) async {
    try {
      // stays-english: an HTTP method, never shown
      await a.manage('DELETE', '/api/v1/me/devices/$device');
    } on ServerProblem catch (e) {
      if (e.code != 'not_found') return (SignedOut.away, false);
      _on[a.org]?.remove(device);
      return (SignedOut.yes, false);
    }
    _on[a.org]?.remove(device);
    return (SignedOut.yes, true);
  }

  // ── Hiding a server from the others ───────────────────────────────────

  bool isHidden(String org) => list.hidden.contains(org);

  void setHidden(String org, bool hidden) {
    hidden ? list.hidden.add(org) : list.hidden.remove(org);
    list.save();
    _changed();
    poke();
  }

  Map<String, String> _named(Map<String, String> servers) => {
        for (final e in servers.entries)
          if (!list.hidden.contains(e.key)) e.key: e.value
      };

  // ── The others' servers ───────────────────────────────────────────────

  /// Servers the person's other devices are on and this one is not.
  List<OtherServer> otherServers() {
    if (!crossServer) return const [];
    final here = {for (final a in _host.serverAccounts()) a.org};
    final found = <String, ({String name, List<String> on})>{};
    for (final d in list.all) {
      for (final s in d.servers.entries) {
        if (here.contains(s.key)) continue;
        (found[s.key] ??= (name: s.value, on: [])).on.add(d.card.name);
      }
    }
    return [
      for (final f in found.entries)
        (
          org: f.key,
          name: f.value.name,
          on: f.value.on,
          state: wantState(f.key),
          dismissed: list.dismissed.contains(f.key)
        )
    ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  WantState? wantState(String org) {
    final w = list.wants[org];
    return w == null
        ? null
        : WantState.values.where((s) => s.name == w['state']).firstOrNull;
  }

  /// Servers both are on where [d] is another person than this device: the
  /// name of the server, by organisation.
  Set<String> asSomeoneElse() => {
        for (final a in _mine)
          for (final d in list.all)
            if (a.person != null &&
                d.people[a.org] != null &&
                d.people[a.org] != a.person)
              a.org
      };

  void dismiss(String org) {
    list.dismissed.add(org);
    list.save();
    _changed();
  }

  /// **Join**: asks the devices that are on [org] to let this one in.
  Future<void> want(String org, {String? to, String? offer}) async {
    final there = [
      for (final d in list.all)
        if (to == null ? d.servers.containsKey(org) : d.id == to) d
    ];
    if (there.isEmpty) return;
    final id = const Uuid().v4();
    final as = await ServerAccount.identityFor(org, _host.localDeviceId());
    list.wants[org] = {
      'state': WantState.asked.name,
      'id': id,
      'at': nowMs(),
      'to': [for (final d in there) d.id],
    };
    list.dismissed.remove(org);
    for (final d in there) {
      _post(d.id, 'ask', {
        'org': org,
        'ask': id,
        'key': b64url(as.key.publicKey),
        if (offer != null) 'offer': offer,
      });
    }
    list.save();
    _hurry();
    _changed();
    poke();
  }

  void cancelWant(String org) {
    final w = list.wants.remove(org);
    if (w != null) _withdraw(org, w);
    list.save();
    _changed();
  }

  /// Takes the question [w] about [org] back from every device still holding
  /// it, so none of them is left with a card nobody is waiting on.
  void _withdraw(String org, Map<String, dynamic> w) {
    for (final to in (w['to'] as List).cast<String>()) {
      // One not sent yet need not be.
      final waiting = list.outbox.length;
      list.outbox.removeWhere((m) =>
          m['type'] == 'ask' && (m['data'] as Map)['ask'] == w['id'] && m['to'] == to);
      if (list.outbox.length == waiting) {
        _post(to, 'cancel', {'org': org, 'ask': w['id']});
      }
    }
  }

  /// This device's servers [d] is not on, for **Add to “Riverside”**.
  List<ServerAccount> canOffer(OwnDevice d) => !crossServer
      ? const []
      : [
          for (final a in _mine)
            if (!isHidden(a.org) &&
                !d.servers.containsKey(a.org) &&
                !_listed(a).containsKey(d.card.device))
              a
        ];

  /// **Add to “Riverside”**, pressed here: [d] joins when it next opens, and
  /// nobody is asked again, because the yes was this.
  void offer(OwnDevice d, ServerAccount a) {
    final id = const Uuid().v4();
    list.offers.removeWhere((_, o) => o['to'] == d.id && o['org'] == a.org);
    list.offers[id] = {'to': d.id, 'org': a.org, 'at': nowMs()};
    _post(d.id, 'offer', {'org': a.org, 'name': nameOf(a), 'offer': id});
    _hurry();
    _changed();
    poke();
  }

  bool isOffered(OwnDevice d, String org) =>
      list.offers.values.any((o) => o['to'] == d.id && o['org'] == org);

  /// Asks waiting for an answer here.
  List<DeviceAsk> asks() => [
        for (final e in list.asks.entries)
          if (list.byLink(e.value['from'] as String) case final d?)
            for (final a in _mine)
              if (a.org == e.value['org'])
                (
                  id: e.key,
                  device: d.card.name,
                  account: a,
                  replaces: _replaces[e.key],
                  unasked: _unasked[e.key] ?? const []
                )
      ];

  /// **Allow** or **Not now**. Null when it is done, or what stopped it. Two
  /// of those [asks] then says more about: `replaces` when the server would
  /// sign another device out for it, so the person can say yes to that too,
  /// and `unasked` when a server that has to be asked first is away.
  Future<String?> answer(String id, bool yes) async {
    final ask = list.asks[id];
    if (ask == null) return null;
    final from = ask['from'] as String, org = ask['org'] as String;
    final d = list.byLink(from);
    final a = _mine.where((a) => a.org == org).firstOrNull;
    void done(Map<String, dynamic> say) {
      list.asks.remove(id);
      _replaces.remove(id);
      _unasked.remove(id);
      _post(from, 'answer', {'org': org, 'ask': id, ...say});
      list.save();
      _changed();
      poke();
    }

    if (d == null || a == null || !yes) {
      done({'state': WantState.refused.name});
      return null;
    }
    // The server's key is what the other device checks the address against.
    try {
      await a.ensureSession();
      final key = a.orgKey;
      if (key == null) return 'no_server_key';
      final asked = await _whereItStands(d);
      if (asked.signedOut) {
        done({'state': WantState.signedOut.name});
        return null;
      }
      if (asked.away.isNotEmpty) {
        _unasked[id] = asked.away;
        _changed();
        return 'unasked';
      }
      _unasked.remove(id);
      await a.letIn(d.card.device, ask['key'] as String,
          replaces: _replaces[id]?.device);
      done({'state': 'yes', 'address': a.origin, 'orgKey': key});
      return null;
    } on ServerProblem catch (e) {
      if (e.code == 'confirm_required' && e.extra['reason'] == 'replaces') {
        final device = e.extra['device'], label = e.extra['label'];
        if (device is String && label is String) {
          _replaces[id] = (device: device, label: DeviceCard.cleanName(label));
        } else {
          _replaces.remove(id);
        }
        _changed();
        return 'replaces';
      }
      if (e.code == 'forbidden') {
        done({'state': WantState.off.name});
        return null;
      }
      return e.code;
    }
  }

  /// Asks every server [d] was on, that this device is on too, whether it
  /// still is. `signedOut` when one no longer lists it: another of the
  /// person's devices may have removed it, and the word of that can be held
  /// back by a server. It is then not let in anywhere until it has been added
  /// again with a code. `away` names the ones that could not be asked, and it
  /// is not let in until they can be: not knowing is not a yes.
  Future<({bool signedOut, List<String> away})> _whereItStands(
      OwnDevice d) async {
    final away = <String>[];
    for (final a in _mine) {
      if (!d.servers.containsKey(a.org)) continue;
      try {
        if (!(await _readDevices(a)).containsKey(d.card.device)) {
          return (signedOut: true, away: const <String>[]);
        }
      } on ServerProblem {
        away.add(nameOf(a));
      }
    }
    return (signedOut: false, away: away);
  }

  // ── Notes ─────────────────────────────────────────────────────────────

  /// Small notes for the corner, oldest first.
  List<DeviceNote> notes() => [
        for (final n in list.notes)
          (
            id: n['id'] as String,
            kind: n['kind'] as String,
            name: n['name'] as String,
            link: n['link'] as String?
          )
      ];

  /// Another device's server not offered here before.
  List<OtherServer> offers() => [
        for (final o in otherServers())
          if (!o.dismissed && o.state == null) o
      ];

  void closeNote(String id) {
    list.notes.removeWhere((n) => n['id'] == id);
    list.save();
    _changed();
  }

  void _note(String kind, String name, [String? link]) {
    list.notes.add({
      'id': const Uuid().v4(),
      'kind': kind,
      'name': name,
      if (link != null) 'link': link
    });
  }

  // ── Messages between the devices ──────────────────────────────────────

  /// Looks now rather than at the next turn.
  void poke() {
    if (_gone) return;
    unawaited(tick());
  }

  void _hurry() => _soonUntil = DateTime.now().add(const Duration(minutes: 5));

  void _plan() {
    _timer?.cancel();
    if (_gone) return;
    if (list.signOuts.isEmpty && (!crossServer || list.all.isEmpty)) return;
    _timer =
        Timer(DateTime.now().isBefore(_soonUntil) ? soon : every, poke);
  }

  void _post(String link, String type, Map<String, dynamic> data) {
    if (!crossServer) return;
    list.outbox.add({
      'to': link,
      'type': type,
      'id': const Uuid().v4(),
      'at': nowMs(),
      'data': data
    });
    list.save();
  }

  /// One round: sign-outs still owed, messages to send, messages waiting.
  /// Asked for during one, it goes round once more.
  Future<void> tick() {
    _again = true;
    return _round ??= _rounds().whenComplete(() => _round = null);
  }

  Future<void> _rounds() async {
    try {
      while (_again && !_gone) {
        _again = false;
        _dropOld();
        await _oweSignOuts();
        if (crossServer && list.all.isNotEmpty) {
          _tellServers();
          await _send();
          await _fetch();
        }
      }
    } catch (e) {
      debugPrint('[openote/devices] $e');
    } finally {
      _plan();
    }
  }

  /// A question is not kept for ever: whoever asked has long stopped waiting.
  void _dropOld() {
    final before = nowMs() - _keep.inMilliseconds;
    final n = list.asks.length;
    list.asks.removeWhere((_, a) => (a['at'] as int? ?? 0) < before);
    if (list.asks.length == n) return;
    list.save();
    _changed();
  }

  Future<void> _oweSignOuts() async {
    for (final o in [...list.signOuts]) {
      final a = _mine.where((a) => a.org == o.org).firstOrNull;
      if (a != null && (await _signOut(a, o.device)).$1 == SignedOut.away) {
        continue;
      }
      if (list.signOuts.remove(o)) list.save();
    }
  }

  /// Every other device is told which servers this one is on, and its name,
  /// whenever that has changed.
  void _tellServers() {
    final mine = _mine;
    final what = {
      'name': DeviceCard.cleanName(_host.thisDeviceName),
      'servers': _named({for (final a in mine) a.org: nameOf(a)}),
      'people': _named({
        for (final a in mine)
          if (a.person != null) a.org: a.person!
      }),
    };
    final now = jsonEncode(what);
    for (final d in [...list.all]) {
      if (list.told[d.id] == now) continue;
      list.told[d.id] = now;
      // Only the newest says anything.
      list.outbox.removeWhere((m) => m['to'] == d.id && m['type'] == 'list');
      _post(d.id, 'list', what);
    }
  }

  /// Leaves each message on every server the two share, so one that holds it
  /// back does not stop it. The device reads it once.
  Future<void> _send() async {
    final keys = LinkKeys.read();
    if (keys == null) return;
    final now = nowMs();
    for (final m in [...list.outbox]) {
      if (_gone) return;
      final d = list.byLink(m['to'] as String);
      var done = d == null || now - (m['at'] as int) > _keep.inMilliseconds;
      if (d != null && !done) {
        final body = _seal(keys, d, m);
        for (final a in _mine) {
          if (_tooOld.contains(a.org) || !_shares(d, a)) continue;
          try {
            // stays-english: an HTTP method, never shown
            await a.manage('POST', '/api/v1/me/mail',
                body: {'to': d.card.device, 'body': body});
            done = true;
          } on ServerProblem {
            // Not there, or away: another server, or the next round.
          }
        }
      }
      if (done) {
        list.outbox.remove(m);
        list.save();
      }
    }
  }

  String _seal(LinkKeys keys, OwnDevice to, Map<String, dynamic> m) {
    final text = jsonEncode({
      'v': 1,
      'from': keys.link,
      'to': to.id,
      'id': m['id'],
      'at': m['at'],
      'type': m['type'],
      'data': m['data'],
    });
    final sig = keys.sign.sign(utf8.encode('$_context$text'));
    return b64url(Box(
            myPrivateKey: keys.box,
            theirPublicKey: PublicKey(unb64url(to.card.box)))
        .encrypt(padded({'m': text, 's': b64url(sig)}, 4096))
        .toList());
  }

  // stays-english: a label inside the signature
  static const _context = 'openote-own-devices-v1\n';

  /// Whether [d] is on [a] too, as far as is known here. A server it is not on
  /// is never asked about it, and so never learns of it.
  bool _shares(OwnDevice d, ServerAccount a) =>
      d.servers.containsKey(a.org) || _listed(a).containsKey(d.card.device);

  Future<void> _fetch() async {
    final keys = LinkKeys.read();
    if (keys == null) return;
    for (final a in _mine) {
      if (_gone || _tooOld.contains(a.org)) continue;
      // Only a server one of the others is on can have anything.
      if (!list.all.any((d) => _shares(d, a))) continue;
      try {
        // stays-english: an HTTP method, never shown
        final r = await a.manage('GET', '/api/v1/me/mail');
        for (final m in (r['items'] as List? ?? const [])) {
          if (m is! Map || _gone) continue;
          final from = m['from'], body = m['body'], id = m['id'];
          if (from is String && body is String) {
            await _hear(keys, from, body);
          }
          // stays-english: an HTTP method, never shown
          await a.manage('DELETE', '/api/v1/me/mail/$id');
        }
      } on ServerProblem catch (e) {
        if (e.code == 'not_found') _tooOld.add(a.org);
      }
    }
  }

  /// Opens one message and acts on it. Anything not signed by a device on the
  /// list, for this one, and new, is dropped without a word.
  Future<void> _hear(LinkKeys keys, String device, String body) async {
    final d = list.byDevice(device);
    if (d == null) return;
    final Map<String, dynamic> j;
    try {
      final clear = Box(
              myPrivateKey: keys.box,
              theirPublicKey: PublicKey(unb64url(d.card.box)))
          .decrypt(EncryptedMessage.fromList(Uint8List.fromList(unb64url(body))));
      final outer = jsonDecode(utf8.decode(clear)) as Map;
      final text = outer['m'] as String;
      if (!DeviceKey.verify(unb64url(d.id), utf8.encode('$_context$text'),
          unb64url(outer['s'] as String))) {
        return;
      }
      j = jsonDecode(text) as Map<String, dynamic>;
    } catch (_) {
      return;
    }
    final at = j['at'], id = j['id'], data = j['data'];
    if (j['v'] != 1 || j['from'] != d.id || j['to'] != keys.link) return;
    if (at is! int || id is! String || data is! Map<String, dynamic>) return;
    final age = nowMs() - at;
    if (age > _keep.inMilliseconds + Duration.millisecondsPerDay ||
        age < -Duration.millisecondsPerDay) {
      return;
    }
    if (!list.firstTime(id)) return;
    try {
      await _act(d, j['type'] as String, at, data);
    } catch (e) {
      debugPrint('[openote/devices] message: $e');
    }
    list.save();
    _changed();
  }

  Future<void> _act(
      OwnDevice d, String type, int at, Map<String, dynamic> data) async {
    switch (type) {
      case 'list':
        final name = DeviceCard.cleanName(data['name'] as String? ?? '');
        if (name.isNotEmpty) {
          d.card = DeviceCard(
              name: name,
              platform: d.card.platform,
              device: d.card.device,
              link: d.card.link,
              box: d.card.box);
        }
        final was = {...d.servers};
        d.servers = OwnDevices.readServers(data['servers']);
        d.people = OwnDevices.readServers(data['people']);
        // A server it no longer names, but this device is on, still counts
        // when it is asked whether the device was signed out there.
        for (final a in _mine) {
          final name = was[a.org];
          if (name != null) d.servers.putIfAbsent(a.org, () => name);
        }
      case 'added':
        final card = DeviceCard.read(data['card']);
        if (card == null || card.link == LinkKeys.read()?.link) return;
        if (card.device == _host.localDeviceId()) return;
        // Known already. Under other keys too: only the code changes what a
        // device is known by, never the word of another one.
        if (list.byLink(card.link) != null ||
            list.byDevice(card.device) != null) {
          return;
        }
        final kept = list.put(
            OwnDevice(card,
                addedBy: d.id,
                addedAt: at,
                servers: OwnDevices.readServers(data['servers'])),
            at: at);
        // What those servers last said is out of date now.
        OwnDevices.readServers(data['servers']).keys.forEach(_on.remove);
        // This device was just added, and is told of the ones there already.
        final news = data['was'] != true ||
            _broughtBy != d.id ||
            DateTime.now().isAfter(_newUntil);
        if (kept && news) _note('added', card.name, card.link);
      case 'removed':
        final link = data['link'];
        if (link is String && link != d.id && link != LinkKeys.read()?.link) {
          list.remove(link, at: at);
          await refresh();
        }
      case 'offer':
        final org = data['org'], offer = data['offer'];
        if (org is String &&
            offer is String &&
            RegExp(r'^[0-9a-f-]{36}$').hasMatch(org) &&
            !_host.serverAccounts().any((a) => a.org == org)) {
          final name = DeviceCard.cleanName(data['name'] as String? ?? '');
          if (name.isNotEmpty) d.servers[org] = name;
          await want(org, to: d.id, offer: offer);
        }
      case 'ask':
        await _asked(d, data);
      case 'cancel':
        final ask = list.asks[data['ask']];
        if (ask != null && ask['from'] == d.id) {
          list.asks.remove(data['ask']);
        }
      case 'answer':
        await _answered(d, data);
    }
  }

  Future<void> _asked(OwnDevice d, Map<String, dynamic> data) async {
    final org = data['org'], ask = data['ask'], key = data['key'];
    if (org is! String || ask is! String || key is! String) return;
    if (!RegExp(r'^[A-Za-z0-9_-]{43}$').hasMatch(key)) return;
    if (!_mine.any((a) => a.org == org) || isHidden(org)) {
      _post(d.id, 'answer',
          {'org': org, 'ask': ask, 'state': WantState.notThere.name});
      return;
    }
    // The newest ask from a device is the one that counts.
    list.asks.removeWhere((_, a) => a['from'] == d.id && a['org'] == org);
    list.asks[ask] = {'from': d.id, 'org': org, 'key': key, 'at': nowMs()};
    final offer = list.offers[data['offer']];
    if (offer != null &&
        offer['to'] == d.id &&
        offer['org'] == org &&
        nowMs() - (offer['at'] as int) < _keep.inMilliseconds) {
      list.offers.remove(data['offer']);
      await answer(ask, true);
    }
  }

  Future<void> _answered(OwnDevice d, Map<String, dynamic> data) async {
    final org = data['org'];
    final w = list.wants[org];
    // Only an answer to what was asked, from a device that was asked.
    if (w == null ||
        org is! String ||
        w['id'] != data['ask'] ||
        !(w['to'] as List).contains(d.id)) {
      return;
    }
    final state = data['state'];
    if (state != 'yes') {
      // One of several said no: the others can still say yes.
      final left = [...(w['to'] as List)]..remove(d.id);
      if (left.isNotEmpty) {
        w['to'] = left;
        return;
      }
      w['state'] = WantState.values
              .where((s) => s.name == state && s != WantState.joining)
              .firstOrNull
              ?.name ??
          WantState.refused.name;
      return;
    }
    w['state'] = WantState.joining.name;
    _changed();
    try {
      final a = await _host.joinLetIn(
          address: data['address'] as String,
          org: org,
          orgKey: data['orgKey'] as String);
      list.wants.remove(org);
      // The others asked need not answer any more.
      _withdraw(org, {
        ...w,
        'to': [...(w['to'] as List)]..remove(d.id)
      });
      _note('joined', nameOf(a));
      _changed();
      await _host.addServerNotebooks(a, joined: true);
    } catch (e) {
      // Joined but the notebooks are still to come: they do next time.
      if (list.wants.containsKey(org)) w['state'] = WantState.failed.name;
      debugPrint('[openote/devices] joining: $e');
    }
  }
}
