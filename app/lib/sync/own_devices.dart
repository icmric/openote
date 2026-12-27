/// **A person's own devices**, as this device knows them (docs/server/28).
///
/// Kept in `<workspace>/servers/devices.json`, and only on the device: no
/// server is given the list, because each would then learn of the others. The
/// two private keys this device is known by to the person's other devices are
/// in the operating system's credential store.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:pinenacl/x25519.dart' show PrivateKey;

import '../core/bytes.dart';
import '../core/secret_store.dart';
import '../store/atomic_write.dart';
import '../store/fs.dart';
import 'server_client.dart' show ServerProblem;
import 'server_wire.dart';

/// What one device tells another about itself, once each knows the other is
/// the person's own.
class DeviceCard {
  const DeviceCard(
      {required this.name,
      required this.platform,
      required this.device,
      required this.link,
      required this.box});

  final String name;
  final String platform;

  /// Its id on the servers it is on.
  final String device;

  /// The key its messages to the others are signed with, and the key they are
  /// sealed to. Base64url.
  final String link, box;

  Map<String, dynamic> toJson() => {
        'name': name,
        'platform': platform,
        'device': device,
        'link': link,
        'box': box,
      };

  /// The card in [j], or null when anything in it is not what a card holds.
  /// What another device sends is never shown or kept without this.
  static DeviceCard? read(Object? j) {
    if (j is! Map) return null;
    final name = j['name'], platform = j['platform'], device = j['device'];
    final link = j['link'], box = j['box'];
    if (name is! String || platform is! String || device is! String)
      return null;
    if (link is! String || box is! String) return null;
    final shown = cleanName(name);
    final key = RegExp(r'^[A-Za-z0-9_-]{43}$');
    if (shown.isEmpty || !RegExp(r'^[0-9a-f-]{36}$').hasMatch(device))
      return null;
    if (!key.hasMatch(link) || !key.hasMatch(box)) return null;
    if (!const ['windows', 'macos', 'linux', 'android', 'ios']
        .contains(platform)) {
      return null;
    }
    return DeviceCard(
        name: shown, platform: platform, device: device, link: link, box: box);
  }

  /// One line, no control or direction marks (a name must not be able to
  /// reorder the words around it), and at most 60 characters.
  static String cleanName(String s) {
    final t = s
        .replaceAll(
            RegExp(
                r'[\u0000-\u001f\u007f-\u009f\u200b-\u200f\u2028-\u202e\u2060-\u206f\ufeff]'),
            ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final r = t.runes;
    return r.length > 60 ? String.fromCharCodes(r.take(60)).trim() : t;
  }
}

/// One of the person's other devices.
class OwnDevice {
  OwnDevice(this.card,
      {this.addedBy,
      this.addedAt,
      Map<String, String>? servers,
      Map<String, String>? people})
      : servers = servers ?? {},
        people = people ?? {};

  DeviceCard card;

  /// The link key of the device that added it; null when this one did.
  final String? addedBy;
  final int? addedAt;

  /// The servers it says it is on: organisation id to name.
  Map<String, String> servers;

  /// Who it is on each of them: organisation id to that server's person id.
  /// This device can be there as someone else.
  Map<String, String> people;

  String get id => card.link;

  Map<String, dynamic> toJson() => {
        ...card.toJson(),
        if (addedBy != null) 'addedBy': addedBy,
        if (addedAt != null) 'addedAt': addedAt,
        'servers': servers,
        'people': people,
      };
}

/// This device's own two keys, for the person's other devices.
class LinkKeys {
  LinkKeys._(this.sign, this.box);
  final DeviceKey sign;
  final PrivateKey box;

  String get link => b64url(sign.publicKey);
  String get boxPublic => b64url(Uint8List.fromList(box.publicKey));

  // stays-english: the name of an entry in the credential store
  static const _name = 'openote.devices';

  /// The keys, made the first time. Throws `no_key_store` when this device
  /// cannot keep them.
  static Future<LinkKeys> ensure() async {
    final have = read();
    if (have != null) return have;
    final s = DeviceKey.generate();
    final b = PrivateKey.generate();
    if (!await SecretStore.write(
        _name, b64url([...s.seed, ...Uint8List.fromList(b)]))) {
      throw ServerProblem('no_key_store');
    }
    return read() ?? (throw ServerProblem('no_key_store'));
  }

  static LinkKeys? read() {
    final kept = SecretStore.read(_name);
    if (kept == null) return null;
    try {
      final b = unb64url(kept);
      if (b.length != 64) return null;
      return LinkKeys._(
          DeviceKey.fromSeed(b.sublist(0, 32)), PrivateKey(b.sublist(32)));
    } catch (_) {
      return null;
    }
  }
}

/// The list.
class OwnDevices {
  OwnDevices(String workspace)
      : _file = File(p.join(workspace, 'servers', 'devices.json')) {
    _load();
  }

  final File _file;
  final List<OwnDevice> all = [];

  /// Devices removed, by link key, and when: nothing from them is listened to
  /// again, and another device still naming them does not bring them back.
  final Map<String, int> removed = {};

  /// Servers never named to the other devices (organisation ids).
  final Set<String> hidden = {};

  /// Servers offered here once and turned down (organisation ids).
  final Set<String> dismissed = {};

  /// Messages already acted on, newest last, so one sent twice does nothing.
  final List<String> _seen = [];

  /// Removed devices still to be signed out of a server that was away.
  final List<({String device, String org})> signOuts = [];

  /// Work under way with the other devices, as plain JSON, so closing Openote
  /// loses none of it: messages to send, what they asked for here, what this
  /// device asked them for, what it offered, and what was last told to whom.
  final List<Map<String, dynamic>> outbox = [];
  final Map<String, Map<String, dynamic>> asks = {}, wants = {}, offers = {};
  final Map<String, String> told = {};
  final List<Map<String, dynamic>> notes = [];

  /// The file is there but could not be read: nothing is written over it.
  bool damaged = false;

  void _load() {
    if (!_file.existsSync()) return;
    try {
      final j = jsonDecode(_file.readAsStringSync()) as Map;
      for (final d in (j['devices'] as List? ?? const [])) {
        final card = DeviceCard.read(d);
        if (card == null) continue;
        final m = d as Map;
        all.add(OwnDevice(card,
            addedBy: m['addedBy'] as String?,
            addedAt: m['addedAt'] as int?,
            servers: readServers(m['servers']),
            people: readServers(m['people'])));
      }
      Iterable<String> list(String k) =>
          (j[k] as List? ?? const []).whereType<String>();
      removed.addAll((j['removed'] as Map? ?? const {}).cast<String, int>());
      hidden.addAll(list('hidden'));
      dismissed.addAll(list('dismissed'));
      _seen.addAll(list('seen'));
      for (final o in (j['signOuts'] as List? ?? const [])) {
        signOuts.add((device: o['device'] as String, org: o['org'] as String));
      }
      List<Map<String, dynamic>> maps(String k) =>
          (j[k] as List? ?? const []).cast<Map<String, dynamic>>();
      Map<String, Map<String, dynamic>> named(String k) =>
          (j[k] as Map? ?? const {}).cast<String, Map<String, dynamic>>();
      outbox.addAll(maps('outbox'));
      notes.addAll(maps('notes'));
      asks.addAll(named('asks'));
      wants.addAll(named('wants'));
      offers.addAll(named('offers'));
      told.addAll((j['told'] as Map? ?? const {}).cast<String, String>());
    } catch (_) {
      damaged = true;
    }
  }

  static Map<String, String> readServers(Object? j) => {
        if (j is Map)
          for (final e in j.entries.take(50))
            if (e.key is String &&
                RegExp(r'^[0-9a-f-]{36}$').hasMatch(e.key as String) &&
                e.value is String &&
                DeviceCard.cleanName(e.value as String).isNotEmpty)
              e.key as String: DeviceCard.cleanName(e.value as String)
      };

  void save() {
    if (damaged) return;
    atomicWriteStringSync(
        _file.path,
        const JsonEncoder.withIndent('  ').convert({
          'devices': [for (final d in all) d.toJson()],
          'removed': removed,
          'hidden': hidden.toList(),
          'dismissed': dismissed.toList(),
          'seen': _seen,
          'signOuts': [
            for (final o in signOuts) {'device': o.device, 'org': o.org}
          ],
          'outbox': outbox,
          'notes': notes,
          'asks': asks,
          'wants': wants,
          'offers': offers,
          'told': told,
        }),
        createParent: true);
  }

  OwnDevice? byLink(String link) => all.where((d) => d.id == link).firstOrNull;
  OwnDevice? byDevice(String device) =>
      all.where((d) => d.card.device == device).firstOrNull;

  /// Adds or brings up to date. One removed since [at] stays removed; one
  /// added after that is wanted again. False when it was not kept.
  bool put(OwnDevice d, {required int at}) {
    if ((removed[d.id] ?? -1) >= at) return false;
    removed.remove(d.id);
    signOuts.removeWhere((o) => o.device == d.card.device);
    told.remove(d.id);
    // One entry for one device: the same id with a new key is the same device
    // set up again and added with a code. (Another device's word for it is not
    // enough: see `OwnDevicesState._act`.)
    all.removeWhere((x) => x.id == d.id || x.card.device == d.card.device);
    all.add(d);
    save();
    return true;
  }

  /// Forgets [link], removed at [at]. One added again after that stays, as
  /// word of a removal can come late.
  void remove(String link, {required int at}) {
    if ((byLink(link)?.addedAt ?? -1) > at) return;
    all.removeWhere((d) => d.id == link);
    removed[link] = at;
    outbox.removeWhere((m) => m['to'] == link);
    asks.removeWhere((_, a) => a['from'] == link);
    offers.removeWhere((_, o) => o['to'] == link);
    told.remove(link);
    save();
  }

  /// True the first time [message] is seen.
  bool firstTime(String message) {
    if (_seen.contains(message)) return false;
    _seen.add(message);
    if (_seen.length > 500) _seen.removeRange(0, _seen.length - 500);
    save();
    return true;
  }
}
