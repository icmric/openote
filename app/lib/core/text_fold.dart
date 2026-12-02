/// Case-insensitive matching that reports positions in the ORIGINAL text.
///
/// `text.toLowerCase().indexOf(needle)` gives a position in the lowercased
/// copy, and that copy is not always the same length: in a browser, `İ`
/// (Turkish capital dotted I) lowercases to two code units, `i` plus a
/// combining dot (the Dart VM keeps it to one). Using
/// such a position in the original text lands one character off for every
/// `İ` before it, so a Replace cut a letter and left half the word behind.
/// This maps each lowercased code unit back to the character it came from.
library;

String _lower(String s) => s.toLowerCase();

/// Each place [needle] occurs in [text], ignoring case, as `(start, end)`
/// offsets into [text] itself. Matches do not overlap, and a match never
/// starts or ends partway through a character whose lowercase is longer.
///
/// [lower] is only for tests, which imitate the browser's longer lowercase.
List<(int, int)> caseInsensitiveMatches(String text, String needle,
    {String Function(String) lower = _lower}) {
  if (needle.isEmpty || text.isEmpty) return const [];
  final want = lower(needle);
  final folded = StringBuffer();
  // origin[k] is the offset in [text] of the character that folded code unit
  // k came from; one extra entry marks the end.
  final origin = <int>[];
  for (var i = 0; i < text.length;) {
    final u = text.codeUnitAt(i);
    final width = (u >= 0xD800 &&
            u <= 0xDBFF &&
            i + 1 < text.length &&
            (text.codeUnitAt(i + 1) & 0xFC00) == 0xDC00)
        ? 2
        : 1;
    final low = lower(text.substring(i, i + width));
    folded.write(low);
    for (var k = 0; k < low.length; k++) {
      origin.add(i);
    }
    i += width;
  }
  origin.add(text.length);
  final f = folded.toString();

  final out = <(int, int)>[];
  var from = 0;
  while (from <= f.length - want.length) {
    final at = f.indexOf(want, from);
    if (at < 0) break;
    final end = at + want.length;
    final startsClean = at == 0 || origin[at - 1] != origin[at];
    final endsClean = origin[end] != origin[end - 1];
    if (startsClean && endsClean) {
      out.add((origin[at], origin[end]));
      from = end;
    } else {
      from = at + 1;
    }
  }
  return out;
}

/// Whether [needle] occurs in [text], ignoring case.
bool containsIgnoringCase(String text, String needle) =>
    caseInsensitiveMatches(text, needle).isNotEmpty;
