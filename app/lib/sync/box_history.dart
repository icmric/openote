// One box's history in the log, read through the base stamps (`b`) its ops
// carry (S9, ADR-0009 §3).
//
// Each op on a box names the op it was made on, so the ops on one box form a
// tree: two devices editing at once branch it. What the author's repair needs
// is each branch's box as its writer had it, and the op both branches grew
// from. Neither is a prefix of the sorted log: an op from the other branch can
// sort before mine without my device ever having seen it.
import 'materializer.dart';
import 'op.dart';

typedef Stamp = (int, String, int);

Stamp stampOfOp(Op o) => (o.lamport, o.device, o.seq);

class BoxHistory {
  /// The history of box [blockId] on page [pageId], from [pageOps] (every op
  /// for the page key, in any order).
  BoxHistory(Iterable<Op> pageOps, this.pageId, this.blockId) {
    for (final o in pageOps) {
      final box = boxOf(o);
      if (box == null || box.pageId != pageId || box.blockId != blockId) {
        continue;
      }
      _ops.add(o);
    }
    _ops.sort(Op.compare);
    for (var i = 0; i < _ops.length; i++) {
      _at.putIfAbsent(stampOfOp(_ops[i]), () => i);
      _index[_ops[i]] = i;
    }
  }

  final String pageId, blockId;
  final List<Op> _ops = [];
  final Map<Stamp, int> _at = {};

  /// By the op itself: two different ops can share one stamp (a conflict
  /// copy), and each has its own place.
  final Map<Op, int> _index = Map.identity();

  /// The op with [stamp], or null.
  Op? find(Stamp stamp) {
    final i = _at[stamp];
    return i == null ? null : _ops[i];
  }

  /// The op [op] was made on: the one its `b` names, or none for a new box.
  /// An op from before `b` (every 1.0.x op), or one whose `b` names an op
  /// not here yet, saw everything before it: the op just before it.
  Op? parentOf(Op op) {
    final d = op.map;
    if (d.containsKey('b')) {
      if (d['b'] == null) return null;
      final b = baseStampOf(d['b']);
      final named = b == null ? null : find(b);
      if (named != null) return named;
    }
    final i = _index[op];
    return i == null || i == 0 ? null : _ops[i - 1];
  }

  /// The box as [op]'s writer left it: [op] applied to the box as the op it
  /// was made on left it. Null when that is no box (removed, or never made).
  Map<String, dynamic>? boxAfter(Op op) {
    final chain = <Op>[];
    Op? cur = op;
    Map<String, dynamic>? box;
    // Back to the nearest op that holds the whole box.
    var steps = 0;
    while (cur != null && steps++ <= _ops.length) {
      if (cur.kind == OpKind.blockSet) {
        final b = cur.map['block'];
        box = b is Map ? b.cast<String, dynamic>() : null;
        break;
      }
      if (cur.kind == OpKind.blockRemove) break;
      chain.add(cur);
      cur = parentOf(cur);
    }
    for (final o in chain.reversed) {
      box = _apply(box, o);
    }
    return box;
  }

  /// The op both [a] and [b] were made from, or null when they share none
  /// (two devices made a box with one id).
  Op? common(Op a, Op b) {
    // Each walk is capped at the number of ops: a `b` can only name an op
    // that sorts earlier, but a damaged log is not trusted to keep that.
    final mine = Set<Op>.identity();
    var steps = 0;
    for (Op? c = a; c != null && steps++ <= _ops.length; c = parentOf(c)) {
      mine.add(c);
    }
    steps = 0;
    for (Op? c = b; c != null && steps++ <= _ops.length; c = parentOf(c)) {
      if (mine.contains(c)) return c;
    }
    return null;
  }

  /// [box] with [op] applied, as the materialiser applies it.
  Map<String, dynamic>? _apply(Map<String, dynamic>? box, Op op) {
    final m = Materializer();
    if (box != null) {
      m.apply(Op(
          device: '',
          seq: 0,
          lamport: 0,
          timestamp: 0,
          kind: OpKind.blockSet,
          data: {'pageId': pageId, 'block': box}));
    }
    m.apply(op);
    return m.pages[pageId]?.blocks[blockId];
  }
}
