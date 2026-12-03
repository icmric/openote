/// **Undo takes back my changes, not another device's** (sync-core-rework.md
/// D6, S5; #61).
///
/// An undo step on a page is the page as it was before the person's action:
/// its props and blocks ([PageStep]). Undo puts that back. On its own that
/// also takes back everything another device did to the page since, because
/// the step was taken before it arrived: undo after a pull removed the other
/// device's new boxes and its typing, and the next save recorded the removal
/// as the person's own.
///
/// So every step on the stacks is kept up to date with the other devices:
/// each time another device's change lands in the open page ([RemoteChange]:
/// the blocks it changed, as they were just before and just after), every
/// step takes the same change ([PageStep.rebase]). A step then always says
/// "the page as it is now, minus what I did since", and undo stays a plain
/// "put the step back". Per block:
///
/// - the step holds what the editor held before the change (I have not
///   changed that block since the step): it takes the other device's copy;
/// - I changed it since: the two are merged ([mergeJson]: text spliced, ink by
///   stroke id, another field changed on both sides keeps the step's value,
///   which is what the person is asking undo for);
/// - added by the other device: added to the step, after the block it follows;
/// - removed by the other device: removed from the step, so undo never brings
///   back a box someone else deleted (S6 owns delete and restore);
/// - absent from the step (I added it since): stays absent, so undo still
///   takes my new box away.
///
/// The block order follows the other device's when I have not reordered the
/// blocks it moved since the step, and the step's otherwise. Page props are
/// merged the same way as a block.
///
/// Redo steps are the same kind of thing and take the same change.
library;

import 'dart:convert';

import 'op.dart';

/// One undo or redo step for the open page: its props and blocks, each as
/// its JSON text, in page order.
///
/// Held as text, one string per block, so a step costs what the old
/// whole-page snapshot string did, and a remote change re-reads only the
/// blocks it touched.
class PageStep {
  PageStep(
      {required this.page,
      required List<String> ids,
      required Map<String, String> blocks})
      : _ids = ids,
        _blocks = blocks;

  /// From the editor's state: `pageProps.toJson()` and each block's
  /// `toJson()`, in order. [previous] lends its strings for blocks that have
  /// not changed, so consecutive steps share them.
  factory PageStep.of(Map<String, dynamic> page,
      Iterable<({String id, Map<String, dynamic> json})> blocks,
      {PageStep? previous}) {
    final ids = <String>[];
    final map = <String, String>{};
    for (final b in blocks) {
      var text = jsonEncode(b.json);
      final had = previous?._blocks[b.id];
      if (had != null && had == text) text = had;
      ids.add(b.id);
      map[b.id] = text;
    }
    return PageStep(page: jsonEncode(page), ids: ids, blocks: map);
  }

  /// The page props, as JSON text.
  String page;
  List<String> _ids;
  final Map<String, String> _blocks;

  /// The block ids, in page order.
  List<String> get ids => List.unmodifiable(_ids);

  /// Block [id]'s JSON text, or null when the step has no such block.
  String? blockText(String id) => _blocks[id];

  /// The props, decoded.
  Map<String, dynamic> get pageJson =>
      (jsonDecode(page) as Map).cast<String, dynamic>();

  /// The blocks, decoded, in page order.
  List<Map<String, dynamic>> get blockJson => [
        for (final id in _ids)
          (jsonDecode(_blocks[id]!) as Map).cast<String, dynamic>()
      ];

  /// The whole step as one JSON text, in the shape the old snapshot string
  /// had (`{"page": ..., "blocks": [...]}`). For readers that only search it
  /// (the media collector's roots).
  String encode() {
    final sb = StringBuffer('{"page":')
      ..write(page)
      ..write(',"blocks":[');
    for (var i = 0; i < _ids.length; i++) {
      if (i > 0) sb.write(',');
      sb.write(_blocks[_ids[i]]);
    }
    sb.write(']}');
    return sb.toString();
  }

  /// Take another device's [change], as the editor just did (see the library
  /// doc for the rules).
  void rebase(RemoteChange change) {
    final pb = change.pageBefore, pa = change.pageAfter;
    if (pb != null && pa != null && pb != pa) {
      page = page == pb ? pa : _merged(pb, page, pa);
    }
    for (final e in change.blocksAfter.entries) {
      final id = e.key;
      final before = change.blocksBefore[id];
      final after = e.value;
      final mine = _blocks[id];
      if (after == null) {
        // Removed over there: gone from the step too.
        _blocks.remove(id);
        continue;
      }
      if (mine == null) {
        // New over there: added. A block the step has no copy of that the
        // editor did have was added here since the step: undo still takes
        // it away.
        if (before == null) _blocks[id] = after;
        continue;
      }
      if (mine == before) {
        _blocks[id] = after;
      } else {
        _blocks[id] = _merged(before, mine, after);
      }
    }
    _ids = _order(change);
  }

  /// The step's order after [change]: the other device's order where the
  /// step agrees with the editor's order before it, the step's own
  /// otherwise; blocks the template lacks go after the block they follow.
  List<String> _order(RemoteChange change) {
    final have = _blocks.keys.toSet();
    final stepOrder = [
      for (final id in _ids)
        if (have.contains(id)) id
    ];
    final shared = stepOrder.toSet();
    final before = [
      for (final id in change.orderBefore)
        if (shared.contains(id)) id
    ];
    final inBefore = before.toSet();
    final mineOrder = [
      for (final id in stepOrder)
        if (inBefore.contains(id)) id
    ];
    final untouched = _sameList(before, mineOrder);
    final template = untouched
        ? [
            for (final id in change.orderAfter)
              if (have.contains(id)) id
          ]
        : stepOrder;
    // What the template lacks, placed by the other list's order.
    final reference = untouched ? _ids : change.orderAfter;
    final out = [...template];
    final placed = out.toSet();
    for (var i = 0; i < reference.length; i++) {
      final id = reference[i];
      if (placed.contains(id) || !have.contains(id)) continue;
      var at = 0;
      for (var j = i - 1; j >= 0; j--) {
        if (!placed.contains(reference[j])) continue;
        final k = out.indexOf(reference[j]);
        if (k >= 0) {
          at = k + 1;
          break;
        }
      }
      out.insert(at, id);
      placed.add(id);
    }
    // Anything still missing (it follows nothing in either list): at the end.
    for (final id in _ids) {
      if (have.contains(id) && placed.add(id)) out.add(id);
    }
    return out;
  }

  static bool _sameList(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  static String _merged(String? base, String mine, String theirs) {
    final merged = mergeJson(
      base == null ? null : jsonDecode(base),
      jsonDecode(mine),
      jsonDecode(theirs),
    );
    return jsonEncode(merged);
  }
}

/// Another device's change to the open page, as it landed in the editor:
/// the blocks it changed, each as JSON text just before and just after (null
/// for absent), the props before and after, and the block order around it.
class RemoteChange {
  RemoteChange({
    this.pageBefore,
    this.pageAfter,
    required this.blocksBefore,
    required this.blocksAfter,
    required this.orderBefore,
    required this.orderAfter,
  });

  final String? pageBefore;
  final String? pageAfter;

  /// Each changed block as the editor held it before (null: it had none).
  final Map<String, String?> blocksBefore;

  /// Each changed block as the editor holds it now (null: removed). Its keys
  /// are the blocks the change touched.
  final Map<String, String?> blocksAfter;

  final List<String> orderBefore;
  final List<String> orderAfter;

  bool get isEmpty =>
      blocksAfter.isEmpty && (pageBefore == pageAfter) && _sameOrder;

  bool get _sameOrder => PageStep._sameList(orderBefore, orderAfter);

  /// The change between two states of the open page, each given as the
  /// props' JSON text and the blocks' JSON texts in order.
  static RemoteChange between({
    required String pageBefore,
    required List<({String id, String json})> before,
    required String pageAfter,
    required List<({String id, String json})> after,
  }) {
    final was = {for (final b in before) b.id: b.json};
    final now = {for (final b in after) b.id: b.json};
    final blocksBefore = <String, String?>{};
    final blocksAfter = <String, String?>{};
    for (final e in now.entries) {
      final old = was[e.key];
      if (old == e.value) continue;
      blocksBefore[e.key] = old;
      blocksAfter[e.key] = e.value;
    }
    for (final e in was.entries) {
      if (now.containsKey(e.key)) continue;
      blocksBefore[e.key] = e.value;
      blocksAfter[e.key] = null;
    }
    return RemoteChange(
      pageBefore: pageBefore,
      pageAfter: pageAfter,
      blocksBefore: blocksBefore,
      blocksAfter: blocksAfter,
      orderBefore: [for (final b in before) b.id],
      orderAfter: [for (final b in after) b.id],
    );
  }
}
