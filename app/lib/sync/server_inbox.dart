/// **Receiving a server notebook into its log folder** (spec 15 §6.2, §7.3 to
/// §7.7; docs/server/13-app-sync-plan.md §5).
///
/// Only disk, no network: the bridge hands each message here in the order
/// the server sent it, and this writes other devices' lines into
/// `ops/<log>.oplog`, their device documents into `devices/`, and how far it
/// got into `server.json`. From there the app's ordinary pull reads them
/// (`LogDirOpSource`), exactly as for a folder a cloud client fills.
///
/// The rules, held tightly:
///
///  * **Never a hole.** A batch is appended only when it continues its log's
///    file exactly. Anything else is held, not written, and `have` stops
///    there, so the next connection asks for it again. Only a log the server
///    marks `imported` may have holes, because those never fill.
///  * **Never this device's own log.** The recorder alone writes it.
///  * **Every line is checked** before any is written: it parses, it is
///    written by the device the batch names, and the seqs are the batch's.
///  * **`have` moves only after the lines are on disk**, so a crash means
///    reading again, never skipping.
library;

import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../store/atomic_write.dart';
import 'op.dart';
import 'op_log.dart';
import 'server_wire.dart';

/// `server.json`: what this device knows about one server notebook.
class ServerNotebookState {
  ServerNotebookState(this.file);

  final File file;
  String? notebook;
  String? epoch;

  /// The highest position whose item is on disk, everything before it too.
  int have = 0;

  /// The highest seq of this device's log the server holds.
  int sent = 0;
  String level = 'read';
  String state = 'active';
  String? title;
  String? kind;

  /// Device → name, from `welcome.people` (only those this person may see).
  Map<String, String> people = {};

  static ServerNotebookState load(String logDir) {
    final s = ServerNotebookState(File(p.join(logDir, 'server.json')));
    if (!s.file.existsSync()) return s;
    try {
      final j = jsonDecode(s.file.readAsStringSync());
      if (j is Map) {
        s.notebook = j['notebook'] as String?;
        s.epoch = j['epoch'] as String?;
        s.have = j['have'] as int? ?? 0;
        s.sent = j['sent'] as int? ?? 0;
        s.level = j['level'] as String? ?? 'read';
        s.state = j['state'] as String? ?? 'active';
        s.title = j['title'] as String?;
        s.kind = j['kind'] as String?;
        final ppl = j['people'];
        if (ppl is Map) {
          s.people = {
            for (final e in ppl.entries)
              if (e.value is String) '${e.key}': e.value as String
          };
        }
      }
    } catch (_) {
      // Unreadable: start from nothing. Reading again is always safe here;
      // what is already in the files is skipped, never written twice.
    }
    return s;
  }

  void save() => atomicWriteStringSync(
      file.path,
      const JsonEncoder.withIndent('  ').convert({
        'notebook': notebook,
        'epoch': epoch,
        'have': have,
        'sent': sent,
        'level': level,
        'state': state,
        'title': title,
        'kind': kind,
        'people': people,
      }),
      createParent: true);
}

/// What a `welcome` changed.
class WelcomeResult {
  WelcomeResult({required this.reset, required this.serverSeq});

  /// The server's storage went back in time or was re-imported (spec 15 §7.7):
  /// `have` is now 0 and this device must send again what the server lacks.
  final bool reset;

  /// The highest seq of this device's own log the server holds.
  final int serverSeq;
}

/// Why something received was not written.
class InboxProblem {
  const InboxProblem(this.log, this.detail);
  final String log;
  final String detail;
  @override
  // stays-english: a note for the log and Details, not a message
  String toString() => '$log: $detail';
}

/// A device id as the app makes it ([deviceIdPattern]); a log id is one, or
/// one followed by ` (n)` for an imported copy (spec 15 §2.1). Checked before
/// either names a file.
bool _isLogId(String log, String device) =>
    log == device ||
    (log.startsWith('$device (') &&
        RegExp(r'^ \([1-9][0-9]{0,2}\)$').hasMatch(log.substring(device.length)));

class ServerInbox {
  ServerInbox(String logDir, {required this.self})
      : store = OpLogStore(Directory(logDir)),
        state = ServerNotebookState.load(logDir);

  final OpLogStore store;

  /// This device's id on the server.
  final String self;
  final ServerNotebookState state;

  /// Logs whose holes are permanent (`welcome.logs[].imported`).
  final Set<String> _imported = {};

  /// Each log's last seq on disk, read once.
  final Map<String, int> _last = {};

  /// Something was held: `have` may not move past it this connection.
  bool _held = false;
  bool get held => _held;

  final List<InboxProblem> problems = [];

  int _lastOf(String log) => _last[log] ??= store.lastSeq(log);

  /// The server's `welcome`.
  WelcomeResult welcome(Map<String, dynamic> w) {
    _held = false;
    final epoch = w['epoch'] as String?;
    final lastPos = w['lastPos'] as int? ?? 0;
    final reset =
        (state.epoch != null && epoch != state.epoch) || lastPos < state.have;
    if (reset) state.have = 0;
    state.epoch = epoch;
    if (w['level'] is String) state.level = w['level'] as String;
    if (w['state'] is String) state.state = w['state'] as String;
    var serverSeq = 0;
    _imported.clear();
    for (final l in (w['logs'] as List? ?? const [])) {
      if (l is! Map) continue;
      final log = l['log'];
      if (log is! String) continue;
      if (l['imported'] == true) _imported.add(log);
      if (log == self) serverSeq = l['lastSeq'] as int? ?? 0;
    }
    final ppl = w['people'];
    if (ppl is List) {
      state.people = {
        for (final x in ppl)
          if (x is Map && x['device'] is String && x['name'] is String)
            x['device'] as String: x['name'] as String
      };
    }
    state.save();
    return WelcomeResult(reset: reset, serverSeq: serverSeq);
  }

  void _moveHave(int pos) {
    if (_held || pos <= state.have) return;
    state.have = pos;
  }

  /// One `batch`. Returns whether lines were written. Throws [WireError] only
  /// for a body that cannot be read at all (the caller drops the connection).
  bool batch(Frame f) {
    final h = f.header;
    final pos = h['pos'];
    final log = h['log'];
    final device = h['device'];
    final first = h['firstSeq'];
    final last = h['lastSeq'];
    if (pos is! int ||
        log is! String ||
        device is! String ||
        first is! int ||
        last is! int ||
        !deviceIdPattern.hasMatch(device) ||
        !_isLogId(log, device) ||
        last < first) {
      _hold(log is String ? log : '?', 'a batch header that is not valid');
      return false;
    }
    if (pos <= state.have) return false; // had it already
    // This device's own log: the recorder writes it. The server holding it is
    // only news for sending.
    if (log == self || device == self) {
      _moveHave(pos);
      return false;
    }
    final imported = _imported.contains(log);
    final have = _lastOf(log);
    if (last <= have) {
      _moveHave(pos);
      return false; // a repeat
    }
    if (first > have + 1 && !imported) {
      _hold(log, 'waiting for ${have + 1}, the server sent $first');
      return false;
    }

    final List<String> lines;
    try {
      lines = decodeBatch(h['codec'] as String? ?? '', f.body);
    } on WireError catch (e) {
      _hold(log, 'unreadable batch: ${e.code}');
      return false;
    }
    final keep = <String>[];
    var expect = first;
    var prev = 0;
    for (final line in lines) {
      final op = Op.decode(line);
      if (op == null || op.device != device) {
        _hold(log, 'a line not written by $device');
        return false;
      }
      if (imported) {
        if (op.seq <= prev || op.seq < first || op.seq > last) {
          _hold(log, 'seqs out of order');
          return false;
        }
        prev = op.seq;
      } else {
        if (op.seq != expect) {
          _hold(log, 'seq ${op.seq} where $expect belongs');
          return false;
        }
        expect++;
      }
      if (op.seq > have) keep.add(op.line);
    }
    if (!imported && expect != last + 1) {
      _hold(log, 'the batch ends before its last seq');
      return false;
    }
    store.appendLines(log, keep);
    _last[log] = last;
    _moveHave(pos);
    return keep.isNotEmpty;
  }

  /// Another device's document (spec 15 §7.5). Returns whether it was written.
  bool device(Map<String, dynamic> m) {
    final pos = m['pos'];
    final device = m['device'];
    final doc = m['doc'];
    if (pos is! int || pos <= state.have) return false;
    var wrote = false;
    if (device is String &&
        device != self &&
        deviceIdPattern.hasMatch(device) &&
        doc is Map<String, dynamic>) {
      wrote = store.writeDeviceFile(device, doc);
    }
    _moveHave(pos);
    return wrote;
  }

  /// Everything up to `caughtUp`'s position is here (or held). Saved now so a
  /// restart resumes from it.
  void caughtUp() => state.save();

  /// Save how far this got (after a burst, not after every line).
  void save() => state.save();

  void _hold(String log, String why) {
    _held = true;
    problems.add(InboxProblem(log, why));
  }
}
