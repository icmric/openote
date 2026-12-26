/// What changed on a page after it was handed in (feedback design, 25 Dec 2026).
///
/// It compares the page as it was handed in (the kept copy, see `handedInPageBytes`) with the page now, block by block.
/// Blocks are matched by id. Only content counts: moving or resizing a box is not a change. Inside a text block it
/// finds the words that were added and the words that were taken out, so a lead's view can mark only the new words
/// and still show the text as it was handed in.
library;

import 'dart:convert';

enum HandInChangeKind {
  /// A box that was not on the page when it was handed in.
  added,

  /// A box that was there, whose content is different now.
  edited,

  /// A box that was handed in and is gone now.
  removed,
}

/// A stretch of text, from [start] up to but not including [end].
class TextRange {
  const TextRange(this.start, this.end);
  final int start;
  final int end;

  @override
  bool operator ==(Object other) =>
      other is TextRange && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => 'TextRange($start, $end)';
}

class HandInChange {
  const HandInChange(
    this.kind,
    this.blockId, {
    this.addedIn = const [],
    this.removedFrom = const [],
  });
  final HandInChangeKind kind;
  final String blockId;

  /// For an edited text box: the stretches of the text NOW that were not there when it was handed in.
  final List<TextRange> addedIn;

  /// For an edited text box: the stretches of the text AS HANDED IN that are not there now.
  final List<TextRange> removedFrom;
}

/// The text of a block's content, or null when the block holds no text.
String? _text(Map<String, dynamic> block) {
  final c = block['content'];
  if (c is Map && c['text'] is String) return c['text'] as String;
  return null;
}

String _content(Map<String, dynamic> block) => jsonEncode(block['content']);

/// The changes between [handedIn] and [now], both lists of block JSON as `Block.toJson` writes them. In page order:
/// the boxes still there in the order they are now, then the ones taken out.
List<HandInChange> diffHandIn(
  List<Map<String, dynamic>> handedIn,
  List<Map<String, dynamic>> now,
) {
  final before = {for (final b in handedIn) b['id'] as String: b};
  final out = <HandInChange>[];
  final seen = <String>{};
  for (final b in now) {
    final id = b['id'] as String;
    seen.add(id);
    final was = before[id];
    if (was == null) {
      out.add(HandInChange(HandInChangeKind.added, id));
      continue;
    }
    if (was['type'] == b['type'] && _content(was) == _content(b)) continue;
    final oldText = _text(was);
    final newText = _text(b);
    if (oldText != null && newText != null) {
      final d = diffText(oldText, newText);
      out.add(
        HandInChange(
          HandInChangeKind.edited,
          id,
          addedIn: d.added,
          removedFrom: d.removed,
        ),
      );
    } else {
      out.add(HandInChange(HandInChangeKind.edited, id));
    }
  }
  for (final b in handedIn) {
    final id = b['id'] as String;
    if (!seen.contains(id)) out.add(HandInChange(HandInChangeKind.removed, id));
  }
  return out;
}

/// Words, the spaces between them and each mark such as a full stop, each its own piece, so a change is found at a
/// word and "together" does not become a different word because a full stop was taken off it.
final _piece = RegExp(r'\s+|[\p{L}\p{N}_]+|[^\s\p{L}\p{N}_]', unicode: true);
List<String> _pieces(String s) =>
    _piece.allMatches(s).map((m) => m.group(0)!).toList();

/// The words [after] has that [before] does not (ranges in [after]) and the words [before] has that [after] does not
/// (ranges in [before]). Neighbouring ranges are joined. Very long text falls back to the one stretch in the middle
/// that differs, which is never wrong, only less exact.
({List<TextRange> added, List<TextRange> removed}) diffText(
  String before,
  String after,
) {
  if (before == after) return (added: const [], removed: const []);
  final a = _pieces(before);
  final b = _pieces(after);
  // Drop what both start and end with: the work is on the middle.
  var head = 0;
  while (head < a.length && head < b.length && a[head] == b[head]) {
    head++;
  }
  var tail = 0;
  while (tail < a.length - head &&
      tail < b.length - head &&
      a[a.length - 1 - tail] == b[b.length - 1 - tail]) {
    tail++;
  }
  final am = a.sublist(head, a.length - tail);
  final bm = b.sublist(head, b.length - tail);
  final aOff = _offsets(a);
  final bOff = _offsets(b);
  final addedIdx = <int>[];
  final removedIdx = <int>[];
  if (am.length * bm.length > 4000000) {
    for (var i = 0; i < am.length; i++) {
      removedIdx.add(head + i);
    }
    for (var j = 0; j < bm.length; j++) {
      addedIdx.add(head + j);
    }
  } else {
    // The longest run of pieces the two have in common; the rest is what changed.
    final n = am.length;
    final m = bm.length;
    final lcs = List.generate(n + 1, (_) => List<int>.filled(m + 1, 0));
    for (var i = n - 1; i >= 0; i--) {
      for (var j = m - 1; j >= 0; j--) {
        lcs[i][j] = am[i] == bm[j]
            ? lcs[i + 1][j + 1] + 1
            : (lcs[i + 1][j] >= lcs[i][j + 1] ? lcs[i + 1][j] : lcs[i][j + 1]);
      }
    }
    var i = 0;
    var j = 0;
    while (i < n && j < m) {
      if (am[i] == bm[j]) {
        i++;
        j++;
      } else if (lcs[i + 1][j] >= lcs[i][j + 1]) {
        removedIdx.add(head + i);
        i++;
      } else {
        addedIdx.add(head + j);
        j++;
      }
    }
    while (i < n) {
      removedIdx.add(head + i++);
    }
    while (j < m) {
      addedIdx.add(head + j++);
    }
  }
  return (added: _join(addedIdx, b, bOff), removed: _join(removedIdx, a, aOff));
}

List<int> _offsets(List<String> pieces) {
  final out = <int>[];
  var at = 0;
  for (final p in pieces) {
    out.add(at);
    at += p.length;
  }
  return out;
}

/// Pieces at [idx] (in order) as ranges, with pieces that touch joined into one range.
List<TextRange> _join(List<int> idx, List<String> pieces, List<int> offsets) {
  final out = <TextRange>[];
  for (final i in idx) {
    final start = offsets[i];
    final end = start + pieces[i].length;
    if (out.isNotEmpty && out.last.end == start) {
      out[out.length - 1] = TextRange(out.last.start, end);
    } else {
      out.add(TextRange(start, end));
    }
  }
  return out;
}
