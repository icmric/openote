/// Another device's copy of the open page, taken into the editor in place
/// (sync-core-rework.md D5, S4).
///
/// The pull used to hand the editor the whole page and bump `docRevision`,
/// which every block widget is keyed by: the box being typed in was rebuilt,
/// the caret went to the end and an IME composition was lost. Here the
/// editor's own `Block` objects are brought up to the incoming copy one by
/// one, so nothing is rebuilt that did not change, and nothing holding a block
/// (an editing session, the active-editor registration) is left with a dead
/// one.
///
/// What makes taking a block safe: the pull records the editor's unsaved
/// edits before it rewrites the page (`pull_pipeline.dart`), so the incoming
/// copy already holds them. The exceptions are widgets that keep state outside
/// the block (an IME composition, an equation or code editor, a drag): the
/// caller says which blocks are [held], and those keep the editor's copy until
/// the gesture ends.
library;

import '../model/models.dart';
import 'op.dart';

/// What [reconcileBlocks] did.
class RemoteApplyResult {
  RemoteApplyResult(this.blocks);

  /// The editor's new block list, in the incoming order. Existing blocks are
  /// the same objects.
  final List<Block> blocks;

  /// Taken in place, replaced, or added.
  final Set<String> changed = {};

  /// Gone from the editor.
  final Set<String> removed = {};

  /// Kept as the editor has them; the incoming copy is in [parked].
  final Map<String, Block> parked = {};

  /// Removed by the other device, kept here because they are being edited.
  final Set<String> kept = {};
}

/// Bring [current] (the editor's blocks, changed in place) up to [incoming].
///
/// [held] blocks keep the editor's copy and the incoming one is parked.
/// [keepWhenRemoved] blocks stay when the incoming copy has no such block.
/// [taken] runs after a block was taken in place, for the caller to update a
/// widget that shows it (the open text box's caret).
RemoteApplyResult reconcileBlocks({
  required List<Block> current,
  required List<Block> incoming,
  required bool Function(Block b) held,
  required bool Function(Block b) keepWhenRemoved,
  void Function(Block b)? taken,
}) {
  final byId = {for (final b in current) b.id: b};
  final incomingIds = {for (final b in incoming) b.id};
  final out = <Block>[];
  final result = RemoteApplyResult(out);
  for (final next in incoming) {
    final mine = byId[next.id];
    if (mine == null) {
      out.add(next);
      result.changed.add(next.id);
      continue;
    }
    if (canonicalJson(mine.toJson()) == canonicalJson(next.toJson())) {
      out.add(mine);
      continue;
    }
    if (held(mine)) {
      out.add(mine);
      result.parked[mine.id] = next;
      continue;
    }
    if (mine.takeFrom(next)) {
      out.add(mine);
      taken?.call(mine);
    } else {
      // A different type under the same id: nothing to keep in place.
      out.add(next);
    }
    result.changed.add(next.id);
  }
  // Removed over there. One being edited here stays, where it was.
  for (var i = 0; i < current.length; i++) {
    final b = current[i];
    if (incomingIds.contains(b.id)) continue;
    if (keepWhenRemoved(b)) {
      // After the block that came before it here, or first.
      var at = 0;
      for (var j = i - 1; j >= 0; j--) {
        final k = out.indexWhere((o) => o.id == current[j].id);
        if (k >= 0) {
          at = k + 1;
          break;
        }
      }
      out.insert(at, b);
      result.kept.add(b.id);
    } else {
      result.removed.add(b.id);
    }
  }
  return result;
}
