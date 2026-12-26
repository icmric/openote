/// The page as it was handed in, set against the page now (feedback design, 25 Dec 2026). What a lead's view is built
/// from: the kept copy, the changes since, and for each box that was edited the words as they were handed in.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'handin_diff.dart';
import 'models.dart';

class HandInView {
  const HandInView(this.submitted, this.changes);

  /// The boxes as they were handed in, in the order they were on the page.
  final List<Block> submitted;

  /// What is different now, in the order of [diffHandIn].
  final List<HandInChange> changes;

  /// How box [id] changed, or null when it did not.
  HandInChange? changeOf(String id) {
    for (final c in changes) {
      if (c.blockId == id) return c;
    }
    return null;
  }

  /// Boxes added since, edited since and taken out since.
  int get count => changes.length;
}

/// Reads a kept copy ([bytes], as `handedInPageBytes` wrote it) and compares it with [now]. Null when the copy is not
/// one this build understands (a later format version, or damaged): say so, never guess what was handed in.
HandInView? readHandInView(Uint8List bytes, List<Block> now) {
  try {
    final j = jsonDecode(utf8.decode(bytes));
    if (j is! Map || j['v'] != 1 || j['blocks'] is! List) return null;
    final raw = [
      for (final b in (j['blocks'] as List))
        if (b is Map) b.cast<String, dynamic>()
    ];
    return HandInView(
      [for (final b in raw) Block.fromJson(b)],
      diffHandIn(raw, [for (final b in now) b.toJson()]),
    );
  } catch (_) {
    return null;
  }
}
