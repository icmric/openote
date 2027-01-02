/// **A server whose setup has not finished**, kept on this device from before
/// the first change is made in the hosting account, so a dropped connection,
/// a closed window or a restart never loses it: it is listed in Servers as
/// not finished and carried on from where it stopped.
///
/// The record holds what is needed to carry on and nothing it can do
/// without: the plain facts go in `pending-servers.json` in the workspace
/// folder, and the two secrets (the one-time setup code and the recovery
/// code) go in the device's own password storage, like the Cloudflare key.
/// Where the device has none they are remembered until Openote closes only,
/// and a carried-on setup that needs one it lacks says so.
library;

import 'dart:convert';
import 'dart:io';

import '../core/secret_store.dart';

class PendingServer {
  PendingServer(
      {required this.id,
      required this.worker,
      required this.serverName,
      required this.adminName,
      required this.personal,
      required this.together,
      this.via = 'cloudflare',
      this.through = 'cloudflare',
      this.origin,
      this.accountId,
      this.hostname,
      this.zoneId,
      this.recoverySaved = false,
      this.setupCode,
      this.recoveryCode});

  /// Made once, when the setup starts.
  final String id;

  /// How it is being made: `cloudflare` (a Worker) or `docker` (a container
  /// on this device).
  final String via;

  /// How a Docker server is reached from outside: `cloudflare` (a tunnel) or
  /// `tailscale` (Funnel).
  final String through;

  /// The Worker's name in the hosting account, or the Docker server's name.
  final String worker;

  /// What the person named the server, and their own name.
  final String serverName, adminName;
  final bool personal, together;

  /// The server's address once it is known (null until the address step).
  String? origin;

  /// The hosting account the Worker is in.
  final String? accountId;

  /// An own address, when one was asked for, and its domain's id.
  final String? hostname, zoneId;

  /// The person has kept the recovery code (ticked it as saved).
  bool recoverySaved;

  /// The two secrets. The setup code is only of use until the server is set
  /// up; the recovery code is the one currently valid (it changes each time
  /// it is used).
  String? setupCode, recoveryCode;

  Map<String, Object?> _plain() => {
        'id': id,
        'via': via,
        if (through != 'cloudflare') 'through': through,
        'worker': worker,
        'serverName': serverName,
        'adminName': adminName,
        'personal': personal,
        'together': together,
        if (origin != null) 'origin': origin,
        if (accountId != null) 'accountId': accountId,
        if (hostname != null) 'hostname': hostname,
        if (zoneId != null) 'zoneId': zoneId,
        'recoverySaved': recoverySaved,
      };
}

/// The list of unfinished servers in one workspace folder.
class PendingServers {
  PendingServers(this.folder);
  final String folder;

  // stays-english: a file name in the workspace folder
  File get _file =>
      File('$folder${Platform.pathSeparator}pending-servers.json');
  // stays-english: the entry's name in the password storage
  static String _secretName(String id) => 'openote.pending.$id';

  /// Secrets that could not be put in the password storage.
  static final Map<String, String> _memory = {};

  /// Every unfinished server. A file that cannot be read is no list, never
  /// an error: nothing is lost by it, the servers are still there.
  List<PendingServer> load() {
    final List<Object?> raw;
    try {
      final j = jsonDecode(_file.readAsStringSync());
      raw = j is List ? j : const [];
    } on Object {
      return [];
    }
    final out = <PendingServer>[];
    for (final e in raw) {
      if (e is! Map ||
          e['id'] is! String ||
          e['worker'] is! String ||
          e['serverName'] is! String ||
          e['adminName'] is! String) {
        continue;
      }
      final p = PendingServer(
          id: e['id'] as String,
          via: e['via'] == 'docker' ? 'docker' : 'cloudflare',
          through: e['through'] == 'tailscale' ? 'tailscale' : 'cloudflare',
          worker: e['worker'] as String,
          serverName: e['serverName'] as String,
          adminName: e['adminName'] as String,
          personal: e['personal'] != false,
          together: e['together'] == true,
          origin: e['origin'] as String?,
          accountId: e['accountId'] as String?,
          hostname: e['hostname'] as String?,
          zoneId: e['zoneId'] as String?,
          recoverySaved: e['recoverySaved'] == true);
      final secret = _readSecret(p.id);
      p.setupCode = secret['setup'] as String?;
      p.recoveryCode = secret['recovery'] as String?;
      out.add(p);
    }
    return out;
  }

  Map<String, dynamic> _readSecret(String id) {
    final text = SecretStore.read(_secretName(id)) ?? _memory[id];
    if (text == null) return const {};
    try {
      final j = jsonDecode(text);
      return j is Map<String, dynamic> ? j : const {};
    } on Object {
      return const {};
    }
  }

  /// Keeps [p] (new or changed). The record is on disk when this returns.
  Future<void> save(PendingServer p) async {
    final all = load().where((o) => o.id != p.id).toList()..add(p);
    final text = jsonEncode({
      'setup': p.setupCode,
      'recovery': p.recoveryCode,
    });
    _memory[p.id] = text;
    await SecretStore.write(_secretName(p.id), text);
    await _write(all, keep: p);
  }

  Future<void> _write(List<PendingServer> all, {PendingServer? keep}) async {
    await _file.parent.create(recursive: true);
    final tmp = File('${_file.path}.tmp');
    await tmp.writeAsString(jsonEncode([for (final o in all) o._plain()]),
        flush: true);
    await tmp.rename(_file.path);
  }

  /// Forgets [id]: the server is finished, or the person let it go.
  Future<void> remove(String id) async {
    _memory.remove(id);
    SecretStore.delete(_secretName(id));
    await _write(load().where((o) => o.id != id).toList());
  }
}
