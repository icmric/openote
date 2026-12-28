// "Move to my server" (docs/server/14 §3.4, spec 15 §11): fill a new, empty
// server notebook from a notebook folder on this device, then hand the folder
// to a ServerBridge without reading the notebook back.
//
// What is sent:
//  * Every picture in `blobs/` that is what its name says, first, so no op
//    names a picture the server cannot give.
//  * This device's own log as a live log, from seq 1. It must be whole: the
//    server takes a live log only in order, and this device goes on writing it.
//  * Every other log as an imported log, which may have holes. A log whose
//    lines are another device's, a cloud client's conflict copy, and a second
//    version of a seq each go up as "<device> (n)" (spec 15 §2.1), so nothing
//    this device can read is left behind.
//
// Nothing on this device changes here. The caller writes `server.json` only
// after `import/done` answered, and leaves the notebook as it was otherwise.
import 'dart:typed_data';

import 'op.dart';
import 'op_log.dart';
import 'server_account.dart';
import 'server_bridge.dart';
import 'server_client.dart';
import 'server_wire.dart';

/// What an import needs from the server: [ImportAccountLink] in the app, a
/// fake in tests.
abstract interface class ImportLink {
  Future<void> importOpen(String nb);
  Future<List<String>> missing(String nb, List<String> ids);
  Future<void> putFile(String nb, String id, Uint8List bytes,
      {required String mime});

  /// One `push` frame over HTTP; the `ack` or `nack` answer.
  Future<Map<String, dynamic>> push(
      String nb, Map<String, dynamic> header, Uint8List body);

  /// Closes the import. The notebook's new epoch and its last position.
  Future<({String epoch, int lastPos})> importDone(String nb);
}

class ImportAccountLink implements ImportLink {
  ImportAccountLink(this.account) : _files = AccountLink(account);
  final ServerAccount account;
  final AccountLink _files;

  @override
  Future<void> importOpen(String nb) =>
      account.manage('POST', '/api/v1/n/$nb/import', body: const {});
  @override
  Future<List<String>> missing(String nb, List<String> ids) =>
      _files.missing(nb, ids);
  @override
  Future<void> putFile(String nb, String id, Uint8List bytes,
          {required String mime}) =>
      _files.putFile(nb, id, bytes, mime: mime);
  @override
  Future<Map<String, dynamic>> push(
      String nb, Map<String, dynamic> header, Uint8List body) async {
    await account.ensureSession();
    return account.client.push(nb, header, body);
  }

  @override
  Future<({String epoch, int lastPos})> importDone(String nb) async {
    final j = await account
        .manage('POST', '/api/v1/n/$nb/import/done', body: const {});
    final epoch = j['epoch'], lastPos = j['lastPos'];
    if (epoch is! String || lastPos is! int) throw ServerProblem('bad_answer');
    return (epoch: epoch, lastPos: lastPos);
  }
}

/// What the import left on the server, for `server.json`.
/// [held]: the files too big for this server, as `ServerNotebookState.held`
/// keeps them. They stay on this device; everything else went.
typedef ImportResult = ({
  String epoch,
  int lastPos,
  int sent,
  Map<String, String> held
});

/// The most copies of one device's log a server takes (spec 15 §2.1).
const _maxCopies = 999;

/// What the server says when it only wants a pause (not a refusal).
bool _paced(Object? code) => code == 'rate_limited' || code == 'busy';

/// Waits in a row before a push gives up: about ten minutes at the longest wait.
const _maxWaits = 40;

Future<void> _pauseFor(Duration d) => Future<void>.delayed(d);

class ServerImport {
  ServerImport(
      {required this.link,
      required this.notebook,
      required this.store,
      required this.self,
      this.pause = _pauseFor});

  final ImportLink link;

  /// How a wait the server asked for is spent; a test passes one that does not wait.
  final Future<void> Function(Duration) pause;

  /// The server notebook's id.
  final String notebook;
  final OpLogStore store;

  /// This device's id: its own log goes up live.
  final String self;

  /// Read everything, then send it. Throws [ServerProblem] with the server's
  /// own codes.
  ///
  /// **This device's own log goes up live when it is whole.** One with holes
  /// (every log an app before 1.0.4 wrote has some) goes up as imported,
  /// where holes are allowed, and this device then carries it on from its
  /// last seq like any log it wrote before a move (spec 15 §11).
  Future<ImportResult> run(
      {void Function(int done, int all)? onProgress}) async {
    final plan = await planLogs();
    var all = plan.own.length;
    for (final l in plan.copies.values) {
      all += l.length;
    }
    var done = 0;
    await link.importOpen(notebook);
    final mimes = <String, String>{
      ...picturesIn(plan.own),
      for (final l in plan.copies.values) ...picturesIn(l),
    };
    // A full server still refuses the move: room can be made first. A file
    // over its largest size never fits, so the rest goes without it.
    final held = <String, String>{};
    await sendPictures(store, notebook,
        missing: link.missing,
        putFile: link.putFile,
        mimes: mimes,
        known: <String>{},
        held: held,
        holdWhenFull: false);
    var ref = 0;
    Future<void> send(String log, List<Op> ops, bool imported) async {
      var rest = ops;
      // The range a batch covers starts where the last one ended, holes and
      // all: the server lets a device carry on its log only when the ranges
      // meet. A numbered copy is nobody's to carry on.
      final carried = imported && !log.contains(' (');
      var next = 1;
      while (rest.isNotEmpty) {
        final group = groupOps(rest);
        rest = rest.sublist(group.length);
        final b = encodeBatch([for (final o in group) o.line]);
        if (b.body.length > WireLimits.batchBody) {
          throw ServerProblem('too_large');
        }
        final a = await _pushPaced(
            {
              't': 'push',
              'ref': ++ref,
              'log': log,
              'firstSeq': carried ? next : group.first.seq,
              'lastSeq': group.last.seq,
              'codec': b.codec,
              'digest': b.digest,
              'refs': picturesIn(group).keys.toList(),
              'keyId': null,
              'nonce': null,
              'import': imported,
            },
            b.body);
        if (a['t'] != 'ack') {
          throw ServerProblem(a['error'] as String? ?? 'bad_answer');
        }
        next = group.last.seq + 1;
        done += group.length;
        onProgress?.call(done, all);
      }
    }

    final whole = plan.own.isEmpty || plan.own.last.seq == plan.own.length;
    await send(self, plan.own, !whole);
    for (final e in plan.copies.entries) {
      await send(e.key, e.value, true);
    }
    final closed = await link.importDone(notebook);
    return (
      epoch: closed.epoch,
      lastPos: closed.lastPos,
      sent: plan.own.isEmpty ? 0 : plan.own.last.seq,
      held: held,
    );
  }

  /// One push. The server paces pushes (a few every few seconds), and a big notebook is many of them,
  /// so a refusal that says *wait* is waited out and the same batch sent again, as live sync does.
  /// Anything else, or too many waits in a row, ends the move as before.
  Future<Map<String, dynamic>> _pushPaced(
      Map<String, dynamic> header, Uint8List body) async {
    for (var waits = 0;; waits++) {
      int? again;
      try {
        final a = await link.push(notebook, header, body);
        if (a['t'] != 'nack' || !_paced(a['error']) || waits >= _maxWaits) {
          return a;
        }
        again = (a['retryAfter'] as num?)?.toInt();
      } on ServerProblem catch (e) {
        if (!_paced(e.code) || waits >= _maxWaits) rethrow;
        again = e.retryAfter;
      }
      await pause(Duration(seconds: (again ?? 5).clamp(1, 30)));
    }
  }

  /// This device's own log, and every other log by the id it goes up under,
  /// each in seq order with no seq twice. A second version of a seq in this
  /// device's log is one of the others, as a numbered copy.
  Future<({List<Op> own, Map<String, List<Op>> copies})> planLogs() async {
    final (:devices, :strays) = store.logNames();
    // Each device's ops: those in its own log file first, then the rest.
    final main = <String, List<Op>>{};
    final extra = <String, List<Op>>{};
    for (final name in [...devices, ...strays]) {
      final r = await store.readDeviceFrom(name, 0);
      for (final op in r.ops) {
        final home = devices.contains(name) && op.device == name;
        ((home ? main : extra)[op.device] ??= <Op>[]).add(op);
      }
    }

    final own = _layers(main[self] ?? const [], const []);
    final ownOps = own.isEmpty ? <Op>[] : own.first;

    final copies = <String, List<Op>>{};
    final names = {...main.keys, ...extra.keys}.toList()..sort();
    for (final d in names) {
      // The device's own file is its log; a second version of a seq, and
      // anything only a copy has, become numbered copies after it.
      final home = d == self ? own : _layers(main[d] ?? const [], const []);
      final seen = [for (final l in home) ...l];
      final more = _layers(extra[d] ?? const [], seen);
      final logs = [
        if (d != self && home.isNotEmpty) home.first,
        ...home.skip(1),
        ...more,
      ];
      var n = 0;
      for (final (i, ops) in logs.indexed) {
        if (ops.isEmpty) continue;
        final isMain = i == 0 && d != self && main[d] != null;
        if (!isMain) n++;
        if (n > _maxCopies) throw ServerProblem('too_large');
        copies[isMain ? d : '$d ($n)'] = ops;
      }
    }
    return (own: ownOps, copies: copies);
  }

  /// [ops] as logs each in seq order with each seq once: the first version of
  /// every seq in the first, a different second version in the next, and so
  /// on. A line repeated exactly, or already in [have], is left out.
  static List<List<Op>> _layers(List<Op> ops, List<Op> have) {
    final known = <int, Set<String>>{};
    for (final op in have) {
      (known[op.seq] ??= <String>{}).add(op.line);
    }
    final layers = <Map<int, Op>>[];
    for (final op in ops) {
      final lines = known[op.seq] ??= <String>{};
      if (!lines.add(op.line)) continue;
      var placed = false;
      for (final l in layers) {
        if (!l.containsKey(op.seq)) {
          l[op.seq] = op;
          placed = true;
          break;
        }
      }
      if (!placed) layers.add({op.seq: op});
    }
    return [
      for (final l in layers)
        (l.keys.toList()..sort()).map((s) => l[s]!).toList(),
    ];
  }
}
