/// **Two devices' changes to one drawing, put together** (S7, sync-core-rework.md
/// finding J).
///
/// An ink block's strokes are stored in a blob (`InkStorage`), so the block in
/// the log holds a reference, not strokes. The field-level merge `recordEdit`
/// uses for every other block ([mergeJson]) sees two different references and
/// keeps mine: the other device's strokes vanished from the page (they stayed
/// in the history, but nobody could see them). Here the three versions are
/// opened, merged stroke by stroke, and written back as one new blob.
///
/// **Strokes are matched by what they are, not by id.** A stroke decoded from
/// a blob gets an id derived from that blob, so the same stroke has a
/// different id in each version. Its key is instead its own bytes in the blob
/// format (geometry quantised as stored, pen, colour, size), which is the same
/// in every version that holds it. Mine minus base is what I drew, base minus
/// mine is what I rubbed out; both are applied to theirs, counting duplicates,
/// so two identical strokes stay two.
///
/// **Fail safe.** If any of the three cannot be opened (a blob that has not
/// arrived, bytes that do not match their hash, an overlay this build does not
/// merge), [mergeInk] returns null and the caller keeps both drawings rather
/// than guess.
library;

import 'dart:convert';
import 'dart:typed_data';

import '../ink/ink_codec.dart';
import '../ink/ink_storage.dart';
import '../model/models.dart';
import '../store/notebook_writer.dart' show sha256Hex;
import 'op.dart';

/// Whether [block] is a drawing whose strokes are kept in a blob.
bool inkInBlob(Map<String, dynamic>? block) =>
    block != null &&
    block['type'] == 'ink' &&
    (block['content'] as Map?)?[kInkKey] is Map;

/// The strokes of an ink block, opened, or null when they cannot all be read.
///
/// [read] gives a blob's bytes by hash, or null. Bytes that do not hash to
/// their name are treated as absent: a cloud client may still be copying them.
List<Map<String, dynamic>>? strokesOfInk(
    Map<String, dynamic> block, Uint8List? Function(String hash) read) {
  final content = (block['content'] as Map?)?.cast<String, dynamic>() ??
      const <String, dynamic>{};
  final inline = content[kStrokesKey];
  final ink = content[kInkKey];
  if (ink is! Map) {
    if (inline is! List) return const [];
    if (inline.any((s) => s is! Map)) return null;
    return [for (final s in inline) (s as Map).cast<String, dynamic>()];
  }
  final add = ink['add'];
  final gone = ink['gone'];
  // Overlays are reserved and never written today. A build that meets one
  // does not know how to merge it, so it does not try.
  if ((add is List && add.isNotEmpty) || (gone is String && gone.isNotEmpty)) {
    return null;
  }
  final base = ink['base'];
  if (base is! String || base.isEmpty) return const [];
  final bytes = read(base);
  if (bytes == null) return null;
  if (sha256Hex(bytes) != base.replaceFirst('sha256:', '').toLowerCase()) {
    return null;
  }
  final working = InkStorage.toWorking(content, (_) => bytes);
  final strokes = working[kStrokesKey];
  final n = (ink['n'] as num?)?.toInt();
  if (strokes is! List || (n != null && strokes.length != n)) return null;
  return [for (final s in strokes) (s as Map).cast<String, dynamic>()];
}

/// What makes two strokes the same stroke: its bytes as the blob stores it.
String _keyOf(Map<String, dynamic> stroke) {
  try {
    return base64.encode(InkCodec.encode([Stroke.fromJson(stroke)],
        originX: 0, originY: 0, deflate: false));
  } catch (_) {
    final rest = Map<String, dynamic>.of(stroke)..remove('id');
    return canonicalJson(rest);
  }
}

/// [base], [mine] and [theirs] (whole blocks, one of them at least with its
/// strokes in a blob) merged into one block whose strokes are written with
/// [write] (bytes in, hash out). Null when any of the three cannot be opened.
///
/// Everything but the strokes merges field by field ([mergeJson]). A loose
/// block's rectangle is then fitted to the strokes it holds, as the editor
/// fits it.
Map<String, dynamic>? mergeInk(
  Map<String, dynamic> base,
  Map<String, dynamic> mine,
  Map<String, dynamic> theirs, {
  required Uint8List? Function(String hash) read,
  required String Function(Uint8List bytes) write,
}) {
  final b = strokesOfInk(base, read);
  final m = strokesOfInk(mine, read);
  final t = strokesOfInk(theirs, read);
  if (b == null || m == null || t == null) return null;

  Map<String, int> count(List<Map<String, dynamic>> l) {
    final out = <String, int>{};
    for (final s in l) {
      final k = _keyOf(s);
      out[k] = (out[k] ?? 0) + 1;
    }
    return out;
  }

  final inBase = count(b), inMine = count(m);
  // Rubbed out by me: in base more often than in mine.
  final removed = <String, int>{
    for (final e in inBase.entries)
      if (e.value > (inMine[e.key] ?? 0)) e.key: e.value - (inMine[e.key] ?? 0)
  };
  // Drawn by me: in mine more often than in base.
  final added = <String, int>{
    for (final e in inMine.entries)
      if (e.value > (inBase[e.key] ?? 0)) e.key: e.value - (inBase[e.key] ?? 0)
  };
  final strokes = <Map<String, dynamic>>[];
  for (final s in t) {
    final k = _keyOf(s);
    final left = removed[k] ?? 0;
    if (left > 0) {
      removed[k] = left - 1;
      continue;
    }
    strokes.add(s);
  }
  for (final s in m) {
    final k = _keyOf(s);
    final left = added[k] ?? 0;
    if (left == 0) continue;
    added[k] = left - 1;
    strokes.add(s);
  }

  Map<String, dynamic> envelope(Map<String, dynamic> block) {
    final c = Map<String, dynamic>.of(
        (block['content'] as Map?)?.cast<String, dynamic>() ?? const {})
      ..remove(kInkKey)
      ..remove(kStrokesKey)
      ..remove(kInkFromKey);
    return Map<String, dynamic>.of(block)..['content'] = c;
  }

  final merged = (mergeJson(envelope(base), envelope(mine), envelope(theirs))
          as Map)
      .cast<String, dynamic>();
  final content = <String, dynamic>{
    ...((merged['content'] as Map?)?.cast<String, dynamic>() ?? const {}),
    kStrokesKey: strokes,
  };
  merged['content'] = InkStorage.toPersisted(content, write);
  if (content[kLooseKey] == true && strokes.isNotEmpty) {
    final box = _bounds(strokes);
    if (box != null) {
      merged['x'] = box.$1;
      merged['y'] = box.$2;
      merged['w'] = box.$3 - box.$1;
      merged['h'] = box.$4 - box.$2;
    }
  }
  return merged;
}

(double, double, double, double)? _bounds(List<Map<String, dynamic>> strokes) {
  var mnx = double.infinity, mny = double.infinity;
  var mxx = -double.infinity, mxy = -double.infinity;
  for (final sj in strokes) {
    final bb = Stroke.fromJson(sj).bounds();
    if (bb.minX < mnx) mnx = bb.minX;
    if (bb.minY < mny) mny = bb.minY;
    if (bb.maxX > mxx) mxx = bb.maxX;
    if (bb.maxY > mxy) mxy = bb.maxY;
  }
  if (!mnx.isFinite || !mxx.isFinite) return null;
  return (mnx, mny, mxx, mxy);
}
