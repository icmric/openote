/// Boxes with two versions the history cannot put together (owner,
/// 3 December; sync-core-progress.md "Conflict copies are merged").
///
/// Two installs writing as one device give two different ops one
/// `(device, seq)`; a cloud client then keeps one log and a conflict copy.
/// Both ops are history, folded in the total order. Where they change
/// different boxes, or the same box in ways that land alike, that is the
/// merge and nothing is asked. Where they leave one box different, the
/// person chooses: the choice is recorded as an ordinary `block.set` later
/// than both, so every replay of every version ends at the same box and the
/// box is no longer listed on any device.
library;

import '../core/ids.dart';
import 'materializer.dart';
import 'op.dart';

/// One box and its versions. [current] is what the page shows now; [others]
/// are the other versions, each a box or null (that version removed it).
class BoxVersions {
  const BoxVersions({
    required this.pageId,
    required this.blockId,
    required this.current,
    required this.others,
  });

  final String pageId;
  final String blockId;
  final Map<String, dynamic>? current;
  final List<Map<String, dynamic>?> others;
}

/// The box an op changes, or null for an op that changes no box.
String? _boxOf(Op op) {
  final d = op.map;
  switch (op.kind) {
    case OpKind.blockSet:
      final b = d['block'];
      return b is Map ? b['id'] as String? : null;
    case OpKind.blockRemove:
    case OpKind.blockPatch:
    case OpKind.inkStrokes:
      return d['blockId'] as String?;
    default:
      return null;
  }
}

/// The boxes [state] holds two irreconcilable versions of, from [all] (the
/// whole history, as `OpLogStore.readAll` gives it). Cheap when nothing is
/// divergent, which is every notebook nobody cloned.
List<BoxVersions> findBoxVersions(Materializer state, List<Op> all) {
  if (state.divergent.isEmpty) return const [];
  final groups = <(String, int), List<Op>>{};
  for (final op in all) {
    final k = (op.device, op.seq);
    if (!state.divergent.contains(k)) continue;
    final g = groups.putIfAbsent(k, () => []);
    if (!g.any((o) => Op.compare(o, op) == 0)) g.add(op);
  }
  final out = <BoxVersions>[];
  final done = <(String, String)>{};
  for (final g in groups.values) {
    if (g.length < 2) continue;
    // Boxes two or more of the versions change.
    final count = <(String, String), int>{};
    for (final v in g) {
      final pid = v.map['pageId'];
      final bid = _boxOf(v);
      if (pid is! String || bid == null) continue;
      count.update((pid, bid), (n) => n + 1, ifAbsent: () => 1);
    }
    for (final e in count.entries) {
      if (e.value < 2 || !done.add(e.key)) continue;
      final (pid, bid) = e.key;
      final history = [
        for (final o in all)
          if (keysOf(o).contains('page:$pid')) o
      ];
      // The page as if only that version had been written.
      final versions = <String, Map<String, dynamic>?>{};
      for (final v in g) {
        final alone = Materializer()
          ..applyAll(history.where((o) =>
              !g.any((x) => Op.compare(x, o) == 0) ||
              Op.compare(o, v) == 0));
        final box = alone.pages[pid]?.blocks[bid];
        versions[box == null ? '' : canonicalJson(box)] = box;
      }
      if (versions.length < 2) continue;
      final now = state.pages[pid]?.blocks[bid];
      final nowKey = now == null ? '' : canonicalJson(now);
      out.add(BoxVersions(
        pageId: pid,
        blockId: bid,
        current: now,
        others: [
          for (final v in versions.entries)
            if (v.key != nowKey) v.value
        ],
      ));
    }
  }
  return out;
}

/// [box] as a second box beside the first, for *Keep both*: a new id, no
/// group, and moved down and right as Duplicate moves a copy. Drawing whose
/// strokes are inline moves with it; drawing kept in a blob stays where it
/// was, over the first (its strokes are not decoded here).
Map<String, dynamic> besideCopy(Map<String, dynamic> box) {
  final copy = Map<String, dynamic>.from(box)
    ..['id'] = newId()
    ..remove('groupId');
  const step = 24;
  final strokes = (box['content'] as Map?)?['strokes'];
  final inBlob = box['type'] == 'ink' && strokes is! List;
  if (!inBlob) {
    copy['x'] = ((box['x'] as num?) ?? 0) + step;
    copy['y'] = ((box['y'] as num?) ?? 0) + step;
  }
  if (strokes is List) {
    copy['content'] = Map<String, dynamic>.from(box['content'] as Map)
      ..['strokes'] = [
        for (final st in strokes)
          if (st is Map)
            {
              ...st,
              'id': newId(),
              if (st['x'] is List)
                'x': [for (final v in st['x'] as List) (v as num) + step],
              if (st['y'] is List)
                'y': [for (final v in st['y'] as List) (v as num) + step],
            }
          else
            st
      ];
  }
  return copy;
}
