/// Moving a picture's line to another place in the same text (#121).
///
/// A picture in a box is a line of its own, `![](sha256:…)`, so moving it is
/// moving a line. [gap] is the gap between lines to drop it in: 0 is above the
/// first line and the number of lines is below the last.
///
/// Returns the new text and where the moved line now starts, or null when it
/// would land exactly where it already is (no edit, no undo step).
({String text, int lineStart})? movePictureLine(
    String text, int start, int end, int gap) {
  final lines = text.split('\n');
  var at = 0;
  var index = -1;
  for (var i = 0; i < lines.length; i++) {
    if (at == start && at + lines[i].length == end) {
      index = i;
      break;
    }
    at += lines[i].length + 1;
  }
  if (index < 0 || gap < 0 || gap > lines.length) return null;
  if (gap == index || gap == index + 1) return null;
  final line = lines.removeAt(index);
  final into = gap > index ? gap - 1 : gap;
  lines.insert(into, line);
  var pos = 0;
  for (var i = 0; i < into; i++) {
    pos += lines[i].length + 1;
  }
  return (text: lines.join('\n'), lineStart: pos);
}

/// The gap a drop at text offset [offset] means: above its line when
/// [upperHalf], else below it.
int gapAt(String text, int offset, {required bool upperHalf}) {
  final before = text.substring(0, offset.clamp(0, text.length));
  final line = '\n'.allMatches(before).length;
  return upperHalf ? line : line + 1;
}
