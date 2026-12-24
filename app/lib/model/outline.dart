/// A list somebody wrote, as things that belong to each other: what a mind map
/// or a flowchart is made from.
library;

import 'page_stats.dart' show plainTextOf;

class Outline {
  const Outline(this.words, this.parents, {required this.numbered});

  /// What each one says, in the order they were written.
  final List<String> words;

  /// Which one each belongs to, by its place in [words]. Null at the top.
  final List<int?> parents;

  /// Written as 1, 2, 3: one after another.
  final bool numbered;

  bool get nested => parents.any((p) => p != null);
}

/// More than this is not read as a list: nobody could follow the diagram.
const int kOutlineMost = 100;

final _item = RegExp(r'^([ \t]*)(?:([-*+•])|(\d+)[.)])[ \t]+(?:\[[ xX]\][ \t]+)?(.+)$');

/// The list in [text], or null when it is not one: every line must be an item.
/// The first may instead be a line of its own over them, and they are then all
/// under it.
Outline? outlineIn(String text) {
  final lines = [
    for (final l in text.split('\n'))
      if (l.trim().isNotEmpty) l
  ];
  if (lines.length < 2 || lines.length > kOutlineMost) return null;
  final words = <String>[], parents = <int?>[];
  // Open items, outermost first: how far in each is, and where in [words].
  final open = <(int, int)>[];
  int? over;
  var numbers = 0;
  for (final (i, line) in lines.indexed) {
    final m = _item.firstMatch(line);
    if (m == null) {
      if (i > 0 || line.trim().length > 80) return null;
      over = 0;
      words.add(_said(line.replaceFirst(RegExp(r'^\s*#+\s*'), '')));
      parents.add(null);
      continue;
    }
    final said = _said(m.group(4)!);
    if (said.isEmpty) return null;
    final deep = m.group(1)!.replaceAll('\t', '    ').length;
    while (open.isNotEmpty && open.last.$1 >= deep) {
      open.removeLast();
    }
    if (open.isEmpty && m.group(3) != null) numbers++;
    words.add(said);
    parents.add(open.isEmpty ? over : open.last.$2);
    open.add((deep, words.length - 1));
  }
  final top = [for (final p in parents) if (p == over) p].length;
  if (words.length - (over == null ? 0 : 1) < 2) return null;
  return Outline(words, parents,
      numbered: numbers == top);
}

String _said(String line) => plainTextOf(line).trim();
