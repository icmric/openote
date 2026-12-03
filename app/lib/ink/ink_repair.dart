import 'dart:convert';

import '../model/models.dart';
import 'ink_storage.dart' show kInkFromKey, kInkKey;

/// Putting right a page whose handwriting has been repeated.
///
/// One build wrote each stroke of a closed page back with the reference to the
/// whole drawing, so 20 strokes became 400 and then 8,000, and the page
/// crawled. That cause is fixed (see `ink_off_screen_save_test.dart`); this is
/// the recovery for a page that already has the repeats, whatever put them
/// there (an older build on another device, a paste, an import).
///
/// **What counts as a repeat.** An ink block that is identical to an earlier
/// one on the same page in everything that is drawn or placed: its position,
/// size, rotation, and every stroke's tool, colour, size, opacity, points,
/// pressure, tilt and times. Not compared: the ids and the timestamps, which
/// is exactly what a copy differs by, and the reference to the stored blob,
/// which says where the strokes came from and not what they are.
///
/// **What never counts.** A stroke that differs in anything, by however
/// little, is a different stroke. Whole blocks are dropped, never a stroke out
/// of a group, so no group is ever changed.
abstract final class InkRepair {
  static const _notCompared = {'id', 'createdAt', 'updatedAt'};
  static const _fromWhere = {kInkKey, kInkFromKey};

  /// [blocks] without the ink blocks that exactly repeat an earlier one, or
  /// the same list when nothing repeats.
  static List<Block> collapseRepeats(List<Block> blocks) {
    final seen = <String>{};
    List<Block>? out;
    for (var i = 0; i < blocks.length; i++) {
      final b = blocks[i];
      if (b.type != BlockType.ink || !_drawsSomething(b)) {
        out?.add(b);
        continue;
      }
      if (seen.add(_key(b))) {
        out?.add(b);
      } else {
        out ??= List<Block>.of(blocks.sublist(0, i));
      }
    }
    return out ?? blocks;
  }

  static bool _drawsSomething(Block b) {
    final s = b.content['strokes'];
    return s is List && s.isNotEmpty;
  }

  static String _key(Block b) {
    final j = b.toJson();
    for (final k in _notCompared) {
      j.remove(k);
    }
    final content = Map<String, dynamic>.of(j['content'] as Map<String, dynamic>);
    for (final k in _fromWhere) {
      content.remove(k);
    }
    content['strokes'] = [
      for (final s in content['strokes'] as List)
        if (s is Map)
          (Map<String, dynamic>.of(s.cast<String, dynamic>())..remove('id'))
        else
          s
    ];
    j['content'] = content;
    return jsonEncode(j);
  }
}
