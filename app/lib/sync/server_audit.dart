/// The admin audit trail as an admin's device sees it (docs/server/23 §9).
///
/// The server chains every entry to the one before it and signs the newest
/// with the organisation's key. This device keeps the newest signed head it
/// has seen, and each time the log is opened asks for what came after. If the
/// entries do not continue from what is held, or a hash does not match, or
/// the signature is wrong, the log was changed, cut or rolled back, and the
/// answer says so.
library;

import 'dart:convert';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:path/path.dart' as p;

import '../core/bytes.dart';
import '../store/fs.dart';
import 'server_account.dart';
import 'server_client.dart' show ServerProblem;
import 'server_wire.dart' show DeviceKey;

/// One entry of the log, as the server wrote it.
class AuditEntry {
  AuditEntry(this.json);
  final Map<String, dynamic> json;

  int get id => json['id'] as int;
  int get at => json['at'] as int;
  String? get actor => json['actor'] as String?;

  /// Who it was, when the server says (from 1.1.5). Not part of the chain.
  String? get actorName => json['actorName'] as String?;

  /// The names of the people it is about, by id, when the server says. Not
  /// part of the chain.
  Map<String, String> get names => {
        if (json['names'] case final Map<Object?, Object?> m)
          for (final e in m.entries)
            if (e.value is String) '${e.key}': e.value! as String
      };
  String get action => json['action'] as String;
  String get target => json['target'] as String;
  String get prev => (json['prev'] as String?) ?? genesis;
  String? get hash => json['hash'] as String?;

  /// Done on the web page that manages the server (docs/server/31).
  bool get inBrowser => json['browser'] == true;

  /// The facts kept with it (never note content).
  Map<String, dynamic> get detail {
    try {
      final d = jsonDecode(json['detail'] as String? ?? '{}');
      return d is Map ? d.cast<String, dynamic>() : const {};
    } catch (_) {
      return const {};
    }
  }

  /// What the hash covers. The same lines the server builds.
  String get hashed => [
        prev,
        id,
        at,
        actor ?? '',
        json['device'] as String? ?? '',
        action,
        target,
        json['detail'] as String? ?? '{}',
      ].join('\n');
}

const genesis =
    '0000000000000000000000000000000000000000000000000000000000000000';

/// What looking at the log came to.
class AuditCheck {
  const AuditCheck.ok(this.upTo, this.newEntries) : problem = null;
  const AuditCheck.broken(this.problem)
      : upTo = 0,
        newEntries = 0;

  /// The number of the newest entry this device has now checked.
  final int upTo;

  /// How many entries were new to this device.
  final int newEntries;

  /// Set when the log cannot be trusted: `cut`, `changed` or `signature`.
  final String? problem;
  bool get intact => problem == null;
}

class ServerAudit {
  ServerAudit(ServerAccount account)
      : this.with_(
            call: (m, path) => account.manage(m, path),
            dir: account.dir,
            orgKey: account.orgKey);

  /// For tests and callers that hold the pieces: how to ask the server, where
  /// to keep the head, and the organisation's public key (null skips the
  /// signature check).
  @visibleForTesting
  ServerAudit.with_({required this.call, required this.dir, this.orgKey});

  final Future<Map<String, dynamic>> Function(String method, String path) call;
  final Directory dir;
  final String? orgKey;

  File get _held => File(p.join(dir.path, 'audit-head.json'));

  ({int n, String hash}) _heldHead() {
    try {
      final j = jsonDecode(_held.readAsStringSync()) as Map;
      return (n: j['n'] as int, hash: j['hash'] as String);
    } catch (_) {
      return (n: 0, hash: genesis);
    }
  }

  void _hold(int n, String hash) {
    _held.parent.createSync(recursive: true);
    _held.writeAsStringSync(jsonEncode({'n': n, 'hash': hash}));
  }

  /// Fetches what came after the head held here, checks it, and holds the
  /// new head. Throws [ServerProblem] when the server cannot be asked.
  Future<AuditCheck> check() async {
    final held = _heldHead();
    var n = held.n;
    var hash = held.hash;
    var added = 0;
    // Whether the chain has begun: this device has held a head, or the first chained entry has been read.
    var chained = n > 0;
    Map<String, dynamic>? head;
    while (true) {
      final got =
          await call('GET', '/api/v1/org/audit/chain?after=$n&limit=200');
      head = (got['head'] as Map?)?.cast<String, dynamic>();
      final items = [
        for (final x in (got['items'] as List? ?? const []))
          if (x is Map) AuditEntry(x.cast<String, dynamic>())
      ];
      for (final e in items) {
        if (e.hash == null) {
          // Entries from before the log was chained have no hash, but only
          // below the first chained one. After that, a blank hash is an edit.
          if (chained) return const AuditCheck.broken('changed');
          continue;
        }
        if (chained) {
          // Numbers run on one by one, and each entry holds the hash of the
          // one before: a gap or a different past means a cut.
          if (e.id != n + 1 || e.prev != hash) {
            return const AuditCheck.broken('cut');
          }
        } else if (e.prev != genesis) {
          // The first chained entry starts from nothing.
          return const AuditCheck.broken('cut');
        }
        if (sha256Hex(utf8.encode(e.hashed)) != e.hash) {
          return const AuditCheck.broken('changed');
        }
        n = e.id;
        hash = e.hash!;
        chained = true;
        added++;
      }
      if (got['more'] != true || items.isEmpty) break;
    }
    // What was held must still be the log's own: the head says where it ends.
    if (head == null) return const AuditCheck.broken('cut');
    if (head['n'] != n || head['hash'] != hash) {
      return const AuditCheck.broken('cut');
    }
    final key = head['key'] as String?;
    final sig = head['signature'] as String?;
    if (orgKey != null &&
        (key != orgKey || sig == null || !_signed(orgKey!, head, sig))) {
      return const AuditCheck.broken('signature');
    }
    if (n < held.n) return const AuditCheck.broken('cut');
    _hold(n, hash);
    return AuditCheck.ok(n, added);
  }

  /// Whether the organisation signed this head.
  static bool _signed(String orgKey, Map<String, dynamic> head, String sig) {
    try {
      return DeviceKey.verify(
          unb64url(orgKey),
          utf8.encode(
              'openote-audit-v1\n${head['n']}\n${head['hash']}\n${head['at']}'),
          unb64url(sig));
    } catch (_) {
      return false;
    }
  }

  /// The whole log and the newest signed head, as one file an admin can keep
  /// or give to someone investigating. It checks itself with
  /// `openote-audit-v1` lines and the organisation's public key.
  Future<String> exportFile() async {
    final all = <Map<String, dynamic>>[];
    var after = 0;
    Map<String, dynamic>? head;
    while (true) {
      final got =
          await call('GET', '/api/v1/org/audit/chain?after=$after&limit=500');
      head = (got['head'] as Map?)?.cast<String, dynamic>();
      final items = [
        for (final x in (got['items'] as List? ?? const []))
          if (x is Map) x.cast<String, dynamic>()
      ];
      all.addAll(items);
      if (got['more'] != true || items.isEmpty) break;
      after = items.last['id'] as int;
    }
    return const JsonEncoder.withIndent('  ')
        .convert({'format': 'openote-audit-1', 'head': head, 'entries': all});
  }

  /// The newest entries first, for the Activity list.
  Future<List<AuditEntry>> latest({int limit = 100}) async {
    final got = await call('GET', '/api/v1/org/audit?limit=$limit');
    return [
      for (final x in (got['items'] as List? ?? const []))
        if (x is Map) AuditEntry(_fromList(x.cast<String, dynamic>()))
    ];
  }

  Map<String, dynamic> _fromList(Map<String, dynamic> x) => {
        'id': x['id'] ?? 0,
        'at': x['at'],
        'actor': x['actor'],
        'actorName': x['actorName'],
        'names': x['names'],
        'action': x['action'],
        'target': x['target'],
        'detail': jsonEncode(x['detail'] ?? const {}),
      };
}
