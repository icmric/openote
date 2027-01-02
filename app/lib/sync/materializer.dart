/// Replay an ordered op stream into notebook state (ADR-0006 §3).
///
/// "Merging is then *reading*: concatenate the logs, order the operations,
/// apply." This is that apply step. It must be a **pure function of the ordered
/// op list** — same ops in, same state out, on every device, regardless of the
/// order the logs arrived in. Anything that reads the clock, the filesystem or
/// random state here would break convergence in a way that is very hard to
/// observe.
///
/// **Arrival order cannot change the answer** (sync-core-rework.md D2). Ops
/// reach a running device in arrival order: its own as it writes them, other
/// devices' as transports deliver them. Applying each on top of whatever was
/// there made the result last-writer-wins by ARRIVAL, so a long-running device
/// and a fresh join could show different content for ever (#69). Now every op
/// is routed to the keys it touches (`page:<id>`, `node:<id>`, `meta`; blobs are
/// a set), and each key's state is the fold of that key's ops in total order:
/// an op that sorts after the key's last one is applied directly (every sorted
/// replay is only this), and one that sorts earlier rewinds the key to a
/// checkpoint and replays its tail with the op in its place. No op reads a key
/// it is not routed to, so the per-key folds are the fold of the whole sorted
/// list.
library;

import 'dart:math' as math;

import '../model/models.dart' show Block, PageProps, nodeKindFromWire;
import 'op.dart';

/// A page as the container holds it, in the shape [Materializer.pageMirror]
/// gives, so the two compare directly with `canonicalJson`. One function for
/// every check that asks "does the history reproduce this page?".
Map<String, dynamic> containerPageMirror(
    String pageId, List<Block> blocks, PageProps props) {
  final ids = [for (final b in blocks) b.id]..sort();
  final byId = {for (final b in blocks) b.id: b.toJson()};
  return {
    'schema': 'onote-page/1',
    'pageId': pageId,
    'page': props.toJson(),
    'blocks': [for (final id in ids) byId[id]],
  };
}

/// A node as reconstructed from the log.
class MatNode {
  MatNode(this.id);
  final String id;
  String kind = 'page';
  String? parentId;
  String title = '';
  String position = 'a0';
  String? color;

  /// See [TreeNode.icon]. Empty: taken off again.
  String? icon;

  /// See [TreeNode.divider]. Empty: taken off again.
  String? divider;
  int level = 0;
  int createdAt = 0;
  int updatedAt = 0;

  /// Set by `node.delete`, cleared **only** by `node.restore`.
  int? deletedAt;

  /// Put back into the recycle bin by the device whose work a purge on
  /// another device had not seen (S6, ADR-0009 §4): `node.upsert` with
  /// `afterPurge: true`. Only the recycle bin reads it, to say so. Not in
  /// [toJson], so the state digests (the replay pin) are unchanged.
  bool afterPurge = false;

  /// A detached copy, for a key's checkpoint: apply mutates nodes in place.
  MatNode copy() => MatNode(id)
    ..kind = kind
    ..parentId = parentId
    ..title = title
    ..position = position
    ..color = color
    ..icon = icon
    ..divider = divider
    ..level = level
    ..createdAt = createdAt
    ..updatedAt = updatedAt
    ..deletedAt = deletedAt
    ..afterPurge = afterPurge;

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind,
        'parentId': parentId,
        'title': title,
        'position': position,
        'color': color,
        // Only when there is one: a log from before icons keeps its digest.
        if (icon case final i? when i.isNotEmpty) 'icon': i,
        if (divider case final d? when d.isNotEmpty) 'divider': d,
        'level': level,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
        'deletedAt': deletedAt,
      };
}

/// A page's content as reconstructed from the log.
class MatPage {
  final Map<String, Map<String, dynamic>> blocks = {};
  Map<String, dynamic> props = {};

  /// Per box: the last op each device made on it, and under [_won] the last
  /// op that changed it (a patch whose base did not match changes nothing).
  /// What the author's repair reads (ADR-0009 §3, S9). Not part of the page:
  /// not in the mirror, not in any digest.
  final Map<String, Map<String, BlockMark>> marks = {};

  /// Per box, per device: that device's last edit, which the replay no
  /// longer shows, and the op that hid it (null: the edit was refused, a
  /// patch an earlier op had already changed the text under). Set when an
  /// op that had not seen the edit (its `b` is older) changes the box after
  /// it; cleared by that device's next change to the box (its repair).
  final Map<String, Map<String, ({BlockMark mine, BlockMark? by})>> hidden = {};

  static const String _won = '';

  /// Note [m] on box [id]. Each inner map is replaced, never changed in
  /// place, so a checkpoint's shallow copy stays what it was.
  void mark(String id, BlockMark m, {required bool changed}) {
    final was = marks[id];
    final hid = {...?hidden[id]};
    if (changed) {
      hid.remove(m.device);
      // An op from before `b` (every 1.0.x op) saw everything before it.
      if (was != null && m.hasBase) {
        final b = m.base;
        for (final e in was.entries) {
          if (e.key == _won || e.key == m.device) continue;
          final other = e.value;
          // A removal that a later edit undid is not work to put back.
          if (other.kind == OpKind.blockRemove) continue;
          if (compareStamps(other.stamp, m.stamp) >= 0) continue;
          if (b == null || compareStamps(b, other.stamp) < 0) {
            hid[e.key] = (mine: other, by: m);
          }
        }
      }
    } else if (m.kind != OpKind.blockRemove) {
      hid[m.device] = (mine: m, by: null);
    }
    marks[id] = {
      ...?was,
      m.device: m,
      if (changed) _won: m,
    };
    if (hid.isEmpty) {
      hidden.remove(id);
    } else {
      hidden[id] = hid;
    }
  }

  /// The last op that changed box [id], or null.
  BlockMark? winner(String id) => marks[id]?[_won];

  /// A copy for a key's checkpoint. Shallow on purpose: apply never mutates a
  /// block map or the props map in place, it replaces them, so the copy shares
  /// the values safely.
  MatPage copy() => MatPage()
    ..blocks.addAll(blocks)
    ..props = props
    ..marks.addAll(marks)
    ..hidden.addAll(hidden);
}

/// One op on a box, as the author's repair needs it: its stamp, its kind, and
/// the base it says it was made on (`b`, ADR-0009 §3). [hasBase] is false for
/// an op written before `b` existed (every 1.0.x op), which means "saw
/// everything before it".
class BlockMark {
  BlockMark(
      this.lamport, this.device, this.seq, this.kind, this.base, this.hasBase);

  factory BlockMark.of(Op op) {
    final d = op.map;
    final has = d.containsKey('b');
    return BlockMark(op.lamport, op.device, op.seq, op.kind,
        has ? baseStampOf(d['b']) : null, has);
  }

  final int lamport;
  final String device;
  final int seq;
  final OpKind kind;
  final (int, String, int)? base;
  final bool hasBase;

  (int, String, int) get stamp => (lamport, device, seq);
}

/// The page and box an op on one box acts on, or null for any other op.
({String pageId, String blockId})? boxOf(Op op) {
  final d = op.map;
  final pid = d['pageId'];
  if (pid is! String) return null;
  final Object? bid = switch (op.kind) {
    OpKind.blockSet => d['block'] is Map ? (d['block'] as Map)['id'] : null,
    OpKind.blockPatch ||
    OpKind.inkStrokes ||
    OpKind.blockRemove =>
      d['blockId'],
    _ => null,
  };
  return bid is String ? (pageId: pid, blockId: bid) : null;
}

/// `b` as written: `[lamport, device, seq]`, or null for a box that had no
/// op yet.
(int, String, int)? baseStampOf(Object? b) {
  if (b is! List || b.length != 3) return null;
  final l = b[0], d = b[1], q = b[2];
  if (l is! num || d is! String || q is! num) return null;
  return (l.toInt(), d, q.toInt());
}

/// Total order of two stamps, as [Op.compare] orders ops with distinct ones.
int compareStamps((int, String, int) a, (int, String, int) b) {
  final l = a.$1.compareTo(b.$1);
  if (l != 0) return l;
  final d = a.$2.compareTo(b.$2);
  if (d != 0) return d;
  return a.$3.compareTo(b.$3);
}

/// Every op a key has ever had, from the log, for the slow path: a key is
/// rebuilt from these when an op arrives that sorts before what its tail still
/// holds. See [Materializer.attachHistory].
typedef KeyHistory = Iterable<Op> Function(String key);

/// Which op this is: `(lamport, device, seq)` and its [Op.line], for sets of
/// ops seen. Equality compares the lines themselves, so two different ops
/// under one stamp are never taken for one, whatever their hashes; the order
/// is [Op.compare]'s.
typedef OpStamp = ({int lamport, String device, int seq, String line});

OpStamp stampOf(Op op) =>
    (lamport: op.lamport, device: op.device, seq: op.seq, line: op.line);

/// **Which ops a state has applied, exactly** (conflict copies, 3 December).
///
/// S1 read "at or under the highest seq applied" as applied, which holds while
/// a device's ops are one per seq and arrive without holes. A conflict copy
/// breaks both: it can hold a second, different op under a seq already
/// applied (two installs writing as one device), or the op a 1.0.x log left
/// a hole for. So per device, per seq: the Lamport and fingerprint applied,
/// in two flat lists (a few bytes per op), and the rare second version of a
/// seq beside them.
class _Applied {
  final List<int> lamport = []; // Lamport + 1 at index seq; 0 = none.
  final List<int> fp = [];
}

/// A seq this far past the last one stored goes into the side map instead
/// of growing the lists: a damaged line must not allocate a gigabyte.
const int _appliedStretch = 1 << 16;

/// The keys [op] touches, in the routing of sync-core-rework.md D2. Empty for
/// an op with nothing to apply (a malformed payload, a blob, an unknown kind,
/// an unreadable envelope).
List<String> keysOf(Op op) {
  if (!op.envelopeReadable) return const [];
  final d = op.map;
  switch (op.kind) {
    case OpKind.blockSet:
    case OpKind.blockRemove:
    case OpKind.blockPatch:
    case OpKind.inkStrokes:
    case OpKind.pageProps:
      final pid = d['pageId'];
      return pid is String ? ['page:$pid'] : const [];
    case OpKind.nodeUpsert:
    case OpKind.nodeDelete:
    case OpKind.nodeRestore:
      final id = d['id'];
      return id is String ? ['node:$id'] : const [];
    case OpKind.nodePurge:
      // The one op with an effect on two keys: it removes the node AND the
      // page's content.
      final id = d['id'];
      return id is String ? ['node:$id', 'page:$id'] : const [];
    case OpKind.notebookMeta:
      return const ['meta'];
    case OpKind.blobPut:
    case OpKind.blobForget:
    case OpKind.unknown:
      return const [];
  }
}

/// One key's recent history: its state before [ops] ([checkpoint], taken
/// after the op [since], or from nothing when that is null) and [ops]
/// themselves, sorted.
class _Tail {
  _Tail(this.checkpoint, this.since);
  Object? checkpoint;
  Op? since;
  final List<Op> ops = [];

  /// Encoded size of each op in [ops], for the byte cap.
  final List<int> sizes = [];
  int bytes = 0;

  void add(Op op) => insert(ops.length, op);

  void insert(int i, Op op) {
    ops.insert(i, op);
    final n = op.encode().length;
    sizes.insert(i, n);
    bytes += n;
  }

  void dropFirst(int n) {
    for (var i = 0; i < n; i++) {
      bytes -= sizes[i];
    }
    ops.removeRange(0, n);
    sizes.removeRange(0, n);
  }
}

/// Notebook state rebuilt from ops.
///
/// Two ways to run, and the answer is the same in both:
///
///  * **Self-contained** (the default): every op applied is kept (by
///    reference), so an op in any arrival order is placed exactly, by
///    rebuilding its key from them. What a replay of a list wants, and what a
///    test wants. A sorted replay never rebuilds anything and costs what it did
///    before the rework.
///  * **With a history** ([attachHistory], or [dropTails] and later
///    [rebuildStale]): what the recorder's long-lived state uses. Nothing is
///    kept for the replay at open; a key gets a capped tail at its first op
///    after that, so a cold notebook costs what it did before. An op older than
///    a key's tail rebuilds that key from the log (the slow path). The caps only
///    choose between the fast rebuild and the slow one; they never change the
///    result.
class Materializer {
  /// [keepOps] false skips self-contained mode's record of every op, for a
  /// replay of a sorted list whose caller attaches a history (or calls
  /// [dropTails]) next, as the recorder's open does. Until then an op out of
  /// order waits in [staleKeys].
  Materializer({bool keepOps = true}) : _own = keepOps ? [] : null;

  final Map<String, MatNode> nodes = {};
  final Map<String, MatPage> pages = {};
  /// The files the log says exist: a `blob.put` not since followed by a
  /// `blob.forget` of the same hash, in the total order.
  final Set<String> blobs = {};
  final Map<String, (int, String, int)> _blobPutAt = {};
  final Map<String, (int, String, int)> _blobForgetAt = {};

  /// Files a `blob.forget` has retired and nothing has put back since.
  final Set<String> forgotten = {};
  Map<String, dynamic> meta = {};

  /// Ops this build could not apply because they were written by a newer
  /// version. Retained rather than ignored so the caller can tell "the log
  /// replayed completely" from "the log replayed as far as I understand it" —
  /// a distinction that matters enormously for the rebuild-equals-container
  /// check, which would otherwise report a spurious mismatch as data loss.
  ///
  /// Kept in total order, whatever order they arrived in.
  final List<Op> skipped = [];

  /// The subset of [skipped] this build must not merely ignore: ops whose
  /// **envelope** — not their kind — is beyond it.
  ///
  /// An unknown op *kind* is designed to be skippable ([OpKind.unknown]): a v1
  /// device replaying a newer device's log skips what it cannot apply and
  /// keeps everything it can. An unknown envelope is the opposite. `v: 2` means
  /// the record itself is laid out differently, and `enc` means the payload is
  /// ciphertext — in both cases this build cannot even tell what the op
  /// touched, so anything it writes afterwards is written on top of a history
  /// it has only half read. Callers use a non-empty list here to put the
  /// notebook read-only.
  final List<Op> unsupported = [];

  /// Per key: the last op in its fold (held for its stamp). One map per key
  /// kind ([_page], [_node], [_meta]), keyed by the bare id, so the path every
  /// replay takes builds no strings.
  final List<Map<String, Op>> _last = [{}, {}, {}];

  /// Per key: the recent ops that can be rewound without the log.
  final List<Map<String, _Tail>> _tails = [{}, {}, {}];

  static const int _page = 0, _node = 1, _meta = 2;
  static const List<String> _prefix = ['page:', 'node:', 'meta'];
  static String _keyString(int kind, String id) =>
      kind == _meta ? 'meta' : '${_prefix[kind]}$id';

  /// Per device, the ops applied ([_Applied]): the slow path rebuilds from
  /// those and no others, and an op already among them is not applied again.
  final Map<String, _Applied> _applied = {};

  /// Ops under a `(device, seq)` that already had a different op, and ops
  /// too far past the lists: `device:seq` → (Lamport, fingerprint).
  final Map<String, List<(int, int)>> _appliedExtra = {};

  /// `(device, seq)` with more than one different op applied: two installs
  /// wrote as one device. Where those touch one box, the person chooses
  /// (`SyncRecorder.versionChoices`).
  final Set<(String, int)> divergent = {};

  /// The highest seq applied from each device. Holes below it are possible
  /// (1.0.x logs have them); this is "everything up to here that exists".
  Map<String, int> highestApplied() {
    final out = <String, int>{};
    _applied.forEach((device, a) {
      for (var q = a.lamport.length - 1; q >= 0; q--) {
        if (a.lamport[q] != 0) {
          out[device] = q;
          break;
        }
      }
    });
    for (final key in _appliedExtra.keys) {
      final at = key.lastIndexOf(':');
      final device = key.substring(0, at);
      final q = int.tryParse(key.substring(at + 1));
      if (q != null && q > (out[device] ?? 0)) out[device] = q;
    }
    return out;
  }

  /// Whether this exact op ([Op.compare] equal) has been applied.
  bool hasApplied(Op op) {
    final a = _applied[op.device];
    if (a != null && op.seq >= 0 && op.seq < a.lamport.length) {
      final l = a.lamport[op.seq];
      if (l == op.lamport + 1 && a.fp[op.seq] == op.fingerprint) return true;
      if (l == 0) return false;
    }
    final extra = _appliedExtra['${op.device}:${op.seq}'];
    return extra != null && extra.contains((op.lamport, op.fingerprint));
  }

  void _markApplied(Op op) {
    final a = _applied.putIfAbsent(op.device, _Applied.new);
    final q = op.seq;
    if (q >= 0 && q < a.lamport.length + _appliedStretch) {
      if (q >= a.lamport.length) {
        // Doubling, not one slot at a time: a replay adds every seq in turn.
        final grow = math.max(q + 1 - a.lamport.length, a.lamport.length + 64);
        a.lamport.addAll(List.filled(grow, 0));
        a.fp.addAll(List.filled(grow, 0));
      }
      if (a.lamport[q] == 0) {
        a.lamport[q] = op.lamport + 1;
        a.fp[q] = op.fingerprint;
        return;
      }
      divergent.add((op.device, q));
    }
    (_appliedExtra['${op.device}:$q'] ??= []).add((op.lamport, op.fingerprint));
  }

  /// Whether the op being applied had been applied before.
  bool _redelivered = false;

  /// Self-contained mode: every op applied, the history of last resort.
  List<Op>? _own;

  KeyHistory? _history;

  /// After [attachHistory] or [dropTails]: a key starts a tail at its first op.
  bool _lazyTails = false;

  /// Tail caps per key. Lowered by tests to force the slow path.
  int tailCap = 128;
  int tailBytes = 512 * 1024;

  /// Keys whose state is behind an op that sorts before their tail, waiting
  /// for [rebuildStale]. Only ever non-empty after [dropTails] with no
  /// history attached: every other mode rebuilds at once.
  Set<String> get staleKeys => _stale.keys.toSet();
  final Map<String, List<Op>> _stale = {};

  /// How many keys were rebuilt from the log (the slow path), for tests and
  /// the measurements in the progress log.
  int slowRebuilds = 0;

  /// How many times a key was rewound and replayed from its tail.
  int rewinds = 0;

  /// Rebuild from [history] when a tail is not enough, and keep capped tails
  /// from now on. Drops what self-contained mode kept for the replay so far.
  void attachHistory(KeyHistory history) {
    _history = history;
    dropTails();
  }

  /// Stop keeping ops for the replay so far, without attaching a history: for
  /// a state handed to another isolate, or one whose slow path runs elsewhere.
  /// An op that needs the log then waits in [staleKeys] for [rebuildStale].
  void dropTails() {
    for (final t in _tails) {
      t.clear();
    }
    _own = null;
    _lazyTails = true;
  }

  void applyAll(Iterable<Op> ops) {
    for (final op in ops) {
      apply(op);
    }
  }

  void apply(Op op) {
    // Already applied, by the same record the slow path uses: the pull can
    // hand back ops the replay at open has already folded, and a conflict
    // copy repeats its log. Such an op is not applied again and must not send
    // its keys to the log (see [_place]).
    _redelivered = hasApplied(op);
    if (_redelivered) return;
    _own?.add(op);
    _markApplied(op);

    // **THE ENVELOPE GATE.** `Op.decode` has always read `v` and `enc` into
    // [Op.version] and [Op.encryption], and nothing ever compared either of
    // them to what this build can actually apply. Measured before this line
    // existed: a hand-written `{"v":2,…,"op":"block.set"}` carrying the
    // structured `{nodes:[…]}` model ADR-0006 §4 plans **was applied as if it
    // were a v1 payload, with `skipped=0`** — a v1 device adopting a v2 record
    // and then reporting the notebook as verified. An `{"enc":"aes-gcm"}` op
    // decoded to an empty map and was dropped, also with `skipped=0`, so
    // `SyncRecorder.verifyPage`'s "inconclusive rather than incomplete" escape
    // hatch never fired and a real divergence would have been reported to the
    // user as data loss. The container has had this gate since it existed
    // (`database.dart` throws on `user_version > 1`); the log had none
    // (v0.17 plan, Step 3).
    //
    // Strictly `>`: a v1 op is the entire population of every log on disk
    // today and must go straight through.
    if (!op.envelopeReadable) {
      _insertSorted(unsupported, op);
      _insertSorted(skipped, op);
      return;
    }
    final d = op.map;
    switch (op.kind) {
      case OpKind.unknown:
        _insertSorted(skipped, op);
      case OpKind.blobPut:
        // A set: the order of arrival cannot matter.
        final h = d['hash'] as String?;
        if (h != null) _blobEvent(h, op, put: true);
      case OpKind.blobForget:
        final h = d['hash'] as String?;
        if (h != null) _blobEvent(h, op, put: false);
      case OpKind.blockSet:
      case OpKind.blockRemove:
      case OpKind.blockPatch:
      case OpKind.inkStrokes:
      case OpKind.pageProps:
        final pid = d['pageId'];
        if (pid is String) _place(_page, pid, op);
      case OpKind.nodeUpsert:
        final id = d['id'];
        if (id is! String) return;
        // **An unrecognised kind is recorded, not coerced.** Decided by the
        // op alone, so it is recorded here, once, and not in the fold (which a
        // rewind replays).
        final wireKind = d['kind'] as String?;
        if (wireKind != null && nodeKindFromWire(wireKind) == null) {
          _insertSorted(skipped, op);
        }
        _place(_node, id, op);
      case OpKind.nodeDelete:
      case OpKind.nodeRestore:
        final id = d['id'];
        if (id is String) _place(_node, id, op);
      case OpKind.nodePurge:
        final id = d['id'];
        if (id is! String) return;
        _place(_node, id, op);
        _place(_page, id, op);
      case OpKind.notebookMeta:
        _place(_meta, '', op);
    }
  }

  static void _insertSorted(List<Op> list, Op op) {
    var i = list.length;
    while (i > 0 && Op.compare(list[i - 1], op) > 0) {
      i--;
    }
    list.insert(i, op);
  }

  /// Put [op] into the fold of the key ([kind], [id]) at its place in the
  /// total order.
  void _place(int kind, String id, Op op) {
    if (_stale.isNotEmpty) {
      final parked = _stale[_keyString(kind, id)];
      if (parked != null) {
        // Already waiting for the log; the rebuild includes this op too.
        parked.add(op);
        return;
      }
    }
    final lasts = _last[kind];
    final last = lasts[id];
    if (last == null || Op.compare(op, last) > 0) {
      // In order: the path every sorted replay takes, at today's cost.
      var tail = _tails[kind][id];
      if (tail == null && _lazyTails) {
        // A capped tail starts at the key's first op after open, with a
        // checkpoint of the state that op is applied to.
        tail = _tails[kind][id] = _Tail(_capture(kind, id), last);
      }
      _applyTo(kind, op);
      lasts[id] = op;
      if (tail != null) {
        tail.add(op);
        _trim(kind, id, tail);
      }
      return;
    }
    // Out of order. Rewind to the checkpoint and replay with the op in its
    // place, when the tail reaches back far enough.
    final tail = _tails[kind][id];
    final since = tail?.since;
    if (tail != null && (since == null || Op.compare(op, since) > 0)) {
      var i = tail.ops.length;
      while (i > 0 && Op.compare(tail.ops[i - 1], op) > 0) {
        i--;
      }
      // The same op delivered twice (same device, seq and Lamport) is
      // applied once. Applying it again changed nothing before either: a set,
      // a removal and ink puts are idempotent, and a repeated patch no longer
      // matches its base.
      if (i > 0 && Op.compare(tail.ops[i - 1], op) == 0) return;
      tail.insert(i, op);
      _rebuildFromTail(kind, id, tail);
      rewinds++;
      _trim(kind, id, tail);
      return;
    }
    if (since != null && Op.compare(op, since) == 0) return;
    if (Op.compare(op, last) == 0) return;
    // Older than anything a tail holds: the slow path.
    final key = _keyString(kind, id);
    _stale[key] = [op];
    final own = _own;
    final history = _history ??
        (own == null
            ? null
            : (String k) => own.where((o) => keysOf(o).contains(k)));
    if (history != null) _rebuildFromHistory(key, history(key));
  }

  void _rebuildFromTail(int kind, String id, _Tail tail) {
    _restore(kind, id, tail.checkpoint);
    for (final o in tail.ops) {
      _applyTo(kind, o);
    }
    _last[kind][id] = tail.ops.last;
  }

  /// Keep a tail within its caps by folding its oldest half into the
  /// checkpoint. Never below one op.
  void _trim(int kind, String id, _Tail tail) {
    if (tail.ops.length <= tailCap && tail.bytes <= tailBytes) return;
    if (tail.ops.length <= 1) return;
    final keep = (tail.ops.length / 2).floor().clamp(1, tailCap);
    final fold = tail.ops.length - keep;
    final current = _capture(kind, id);
    _restore(kind, id, tail.checkpoint);
    for (final o in tail.ops.take(fold)) {
      _applyTo(kind, o);
    }
    tail.checkpoint = _capture(kind, id);
    tail.since = tail.ops[fold - 1];
    tail.dropFirst(fold);
    _restore(kind, id, current);
  }

  /// Rebuild [key] from every op [all] holds for it that this state has
  /// applied (an op on disk that was never applied here stays out: the caller
  /// has not been told about it), plus the ops parked for it.
  void _rebuildFromHistory(String key, Iterable<Op> all) {
    final kind =
        key == 'meta' ? _meta : (key.startsWith('page:') ? _page : _node);
    final id = kind == _meta ? '' : key.substring(5);
    final parked = _stale.remove(key) ?? const <Op>[];
    final seen = <OpStamp>{};
    final ops = <Op>[];
    for (final o in [...parked, ...all]) {
      if (!keysOf(o).contains(key)) continue;
      if (!hasApplied(o)) continue;
      if (!seen.add(stampOf(o))) continue;
      ops.add(o);
    }
    ops.sort(Op.compare);
    _restore(kind, id, null);
    final tail = _Tail(null, null);
    for (final o in ops) {
      _applyTo(kind, o);
      tail.add(o);
    }
    if (ops.isEmpty) {
      _last[kind].remove(id);
      _tails[kind].remove(id);
    } else {
      _last[kind][id] = ops.last;
      _tails[kind][id] = tail;
      _trim(kind, id, tail);
    }
    slowRebuilds++;
  }

  /// Rebuild every key in [staleKeys] from [history]: the slow path for a
  /// state with no history attached, whose caller fetched the ops elsewhere
  /// (off the UI thread) and hands them in here.
  void rebuildStale(KeyHistory history) {
    for (final key in staleKeys) {
      _rebuildFromHistory(key, history(key));
    }
  }

  /// A detached copy of a key's state, or null when there is none.
  Object? _capture(int kind, String id) => switch (kind) {
        _page => pages[id]?.copy(),
        _node => nodes[id]?.copy(),
        _ => meta,
      };

  void _restore(int kind, String id, Object? snapshot) {
    switch (kind) {
      case _page:
        if (snapshot == null) {
          pages.remove(id);
        } else {
          pages[id] = (snapshot as MatPage).copy();
        }
      case _node:
        if (snapshot == null) {
          nodes.remove(id);
        } else {
          nodes[id] = (snapshot as MatNode).copy();
        }
      default:
        meta = (snapshot as Map<String, dynamic>?) ?? {};
    }
  }

  /// [op]'s effect on the key of [kind], and nothing else; for an op on a
  /// box, also which op each device last made on it and which op last
  /// changed it ([MatPage.marks], for the author's repair, ADR-0009 §3).
  void _applyTo(int kind, Op op) {
    final k = op.kind;
    if (kind != _page ||
        !(k == OpKind.blockSet ||
            k == OpKind.blockPatch ||
            k == OpKind.inkStrokes ||
            k == OpKind.blockRemove)) {
      _applyOp(kind, op);
      return;
    }
    final target = boxOf(op);
    final pid = target?.pageId, bid = target?.blockId;
    final was = pid == null || bid == null ? null : pages[pid]?.blocks[bid];
    final had = pid != null &&
        bid != null &&
        (pages[pid]?.blocks.containsKey(bid) ?? false);
    _applyOp(kind, op);
    if (pid == null || bid == null) return;
    final page = pages[pid];
    if (page == null) return;
    final now = page.blocks[bid];
    final changed = k == OpKind.blockRemove ? had : !identical(was, now);
    page.mark(bid, BlockMark.of(op), changed: changed);
  }

  void _applyOp(int kind, Op op) {
    final d = op.map;
    switch (op.kind) {
      case OpKind.nodeUpsert:
        final id = d['id'] as String?;
        if (id == null) return;
        final n = nodes.putIfAbsent(id, () => MatNode(id));
        // NOTE: `deletedAt` is deliberately NOT touched here. This single
        // omission is what implements delete-wins (ADR-0006 §6a.3): an edit
        // that raced a delete cannot resurrect the node, no matter which one
        // sorts later. Only an explicit restore brings it back.
        // The kind string is kept verbatim (an unknown one is in [skipped]),
        // so a re-serialised node still says what the writer said. The fold
        // in `AppState._syncPullLocked` used to map any unknown word to
        // `NodeKind.page`, which is how `sectionGroup` turned six section
        // groups per notebook into pages (v0.17 plan, Step 3).
        final wireKind = d['kind'] as String?;
        n.kind = wireKind ?? n.kind;
        n.parentId =
            d.containsKey('parentId') ? d['parentId'] as String? : n.parentId;
        n.title = d['title'] as String? ?? n.title;
        n.position = d['position'] as String? ?? n.position;
        n.color = d.containsKey('color') ? d['color'] as String? : n.color;
        // Absent from every op by a build before icons, so such a device
        // renaming a page leaves its icon alone.
        if (d['icon'] case final String i) n.icon = i;
        if (d['divider'] case final String v) n.divider = v;
        n.level = (d['level'] as num?)?.toInt() ?? n.level;
        n.createdAt = (d['createdAt'] as num?)?.toInt() ?? n.createdAt;
        n.updatedAt = (d['updatedAt'] as num?)?.toInt() ?? n.updatedAt;
        if (d.containsKey('afterPurge')) n.afterPurge = d['afterPurge'] == true;

      case OpKind.nodeDelete:
        final id = d['id'] as String?;
        if (id == null) return;
        final n = nodes.putIfAbsent(id, () => MatNode(id));
        n.deletedAt = (d['deletedAt'] as num?)?.toInt() ?? op.timestamp;

      case OpKind.nodeRestore:
        final id = d['id'] as String?;
        nodes[id]?.deletedAt = null;

      case OpKind.nodePurge:
        final id = d['id'] as String?;
        if (id == null) return;
        if (kind == _node) nodes.remove(id);
        if (kind == _page) pages.remove(id);

      case OpKind.blockSet:
        final pid = d['pageId'] as String?;
        final b = d['block'];
        if (pid == null || b is! Map) return;
        final bid = b['id'] as String?;
        if (bid == null) return;
        pages.putIfAbsent(pid, MatPage.new).blocks[bid] =
            b.cast<String, dynamic>();

      case OpKind.blockPatch:
        final pid = d['pageId'] as String?;
        final bid = d['blockId'] as String?;
        final k = d['k'] as String?;
        if (pid == null || bid == null || k == null) return;
        final block = pages[pid]?.blocks[bid];
        // Absent page or block → drop it, for the same reasons as the ink op
        // below: a concurrent `block.remove` ordered earlier, or an op from a
        // device that never saw the creation.
        if (block == null) return;
        final content = <String, dynamic>{
          ...?(block['content'] as Map?)?.cast<String, dynamic>()
        };
        final old = content[k];
        if (old is! String) return;
        // **A patch against text this is not.** See [applyTextPatch]: refusing
        // is not a lost edit so much as the last-writer-wins resolution this
        // collision has always had.
        final next = applyTextPatch(old, d);
        if (next == null) return;
        content[k] = next;
        final patched = <String, dynamic>{...block, 'content': content};
        final movedTo = (d['rect'] as Map?)?.cast<String, dynamic>();
        if (movedTo != null) {
          for (final g in const ['x', 'y', 'w', 'h']) {
            if (movedTo[g] != null) patched[g] = movedTo[g];
          }
        }
        if (d['updatedAt'] != null) patched['updatedAt'] = d['updatedAt'];
        pages[pid]!.blocks[bid] = patched;

      case OpKind.inkStrokes:
        final pid = d['pageId'] as String?;
        final bid = d['blockId'] as String?;
        if (pid == null || bid == null) return;
        final block = pages[pid]?.blocks[bid];
        // Absent page or block → drop the op. Either a concurrent
        // `block.remove` ordered earlier (and resurrecting it would break
        // delete-wins), or an op from a device that never saw the creation.
        if (block == null) return;
        // Rebuild with fresh untyped maps rather than writing through `cast`
        // views — a view is backed by the ORIGINAL map, and if that map arrived
        // with a narrower inferred type (a decoded op, a test literal), the
        // write-back throws a cast error at runtime.
        final content = <String, dynamic>{
          ...?(block['content'] as Map?)?.cast<String, dynamic>()
        };
        final strokes = [...((content['strokes'] as List?) ?? const [])];
        final del = ((d['del'] as List?) ?? const []).cast<String>().toSet();
        final puts = ((d['put'] as List?) ?? const [])
            .whereType<Map>()
            .map((p) => p.cast<String, dynamic>())
            .toList();
        // Upsert semantics: a put replaces the stroke wherever it was, so
        // remove both deleted ids and re-put ids first…
        final putIds = {
          for (final p in puts)
            if (p['s'] is Map) (p['s'] as Map)['id']
        };
        strokes.removeWhere((s) =>
            s is Map && (del.contains(s['id']) || putIds.contains(s['id'])));
        // …then insert at the recorded positions, ascending. This reproduces
        // the after-list exactly as long as unchanged strokes kept their
        // relative order — which every current editor operation does, and the
        // shadow verification would expose if one stopped doing.
        puts.sort((a, b) =>
            ((a['i'] as num?) ?? 0).compareTo(((b['i'] as num?) ?? 0)));
        for (final p in puts) {
          final i = ((p['i'] as num?)?.toInt() ?? strokes.length)
              .clamp(0, strokes.length);
          strokes.insert(i, p['s']);
        }
        content['strokes'] = strokes;
        final updated = <String, dynamic>{...block, 'content': content};
        final rect = (d['rect'] as Map?)?.cast<String, dynamic>();
        if (rect != null) {
          for (final k in const ['x', 'y', 'w', 'h']) {
            if (rect[k] != null) updated[k] = rect[k];
          }
        }
        if (d['updatedAt'] != null) updated['updatedAt'] = d['updatedAt'];
        pages[pid]!.blocks[bid] = updated;

      case OpKind.blockRemove:
        final pid = d['pageId'] as String?;
        final bid = d['blockId'] as String?;
        if (pid == null || bid == null) return;
        // Blocks are last-writer-wins by total order, NOT tombstoned. Removing
        // a block is an ordinary edit within a page, and tombstoning would
        // break undo — which legitimately re-adds a block under its own id.
        pages[pid]?.blocks.remove(bid);

      case OpKind.pageProps:
        final pid = d['pageId'] as String?;
        final props = d['props'];
        if (pid == null || props is! Map) return;
        pages.putIfAbsent(pid, MatPage.new).props =
            props.cast<String, dynamic>();

      case OpKind.notebookMeta:
        meta = {...meta, ...d};

      case OpKind.blobPut:
      case OpKind.blobForget:
      case OpKind.unknown:
        break;
    }
  }

  /// Put or forget of [hash]: the later in the total order decides, whatever
  /// order the ops arrive in.
  void _blobEvent(String raw, Op op, {required bool put}) {
    final hash = raw.replaceFirst('sha256:', '');
    final stamp = (op.lamport, op.device, op.seq);
    final into = put ? _blobPutAt : _blobForgetAt;
    final old = into[hash];
    if (old == null || compareStamps(stamp, old) > 0) into[hash] = stamp;
    final p = _blobPutAt[hash], f = _blobForgetAt[hash];
    final live = p != null && (f == null || compareStamps(p, f) > 0);
    if (live) {
      blobs.add(raw);
      forgotten.remove(hash);
    } else {
      blobs
        ..remove(hash)
        ..remove('sha256:$hash');
      if (f != null) forgotten.add(hash);
    }
  }

  /// The page mirror JSON this page would have, in the same shape
  /// `Repository.writePage` persists — so the two can be compared directly.
  ///
  /// Blocks are emitted **sorted by id**, not in insertion order. The container
  /// stores whatever order the app's list happened to be in, which carries no
  /// meaning (render order is the `z` field), so comparing insertion order
  /// would produce differences that are not differences.
  Map<String, dynamic> pageMirror(String pageId) {
    final page = pages[pageId];
    final ids = (page?.blocks.keys.toList() ?? <String>[])..sort();
    return {
      'schema': 'onote-page/1',
      'pageId': pageId,
      'page': page?.props ?? {},
      'blocks': [for (final id in ids) page!.blocks[id]],
    };
  }

  /// Live (non-deleted) nodes, ordered as the navigator orders them.
  List<MatNode> liveNodes() {
    final live = nodes.values.where((n) => n.deletedAt == null).toList();
    live.sort((a, b) {
      final p = a.position.compareTo(b.position);
      return p != 0 ? p : a.id.compareTo(b.id);
    });
    return live;
  }
}
