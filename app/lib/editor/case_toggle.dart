/// **Change the case of some text** — the one chord behind Ctrl+Shift+U.
///
/// Pure: text and a range in, text out. The chord's wiring is
/// `AppState.toggleCase`; this is the part that has to be right about what
/// may be touched.
///
/// A paragraph's source is not all words. It carries link addresses, page
/// titles in `[[ ]]`, equations, code, table references, web addresses and
/// colour codes, and changing the case of any of those changes what the note
/// IS (a link stops going anywhere, a colour code is read wrongly). So the
/// letters that may change are found with the editor's own grammar
/// ([mdInlineRe]) and everything else is left exactly as it was. When the
/// grammar is nested deeper than the editor itself looks, the run is left
/// alone too: it does not guess.
///
/// **What the chord does.** If any letter in the range is lowercase, every
/// letter becomes uppercase. Otherwise (all of it is already uppercase, which
/// includes text this chord just uppercased) every letter becomes lowercase.
/// So one key walks Hello → HELLO → hello → HELLO.
///
/// **What it never does.** A letter whose other case is not one letter (the
/// German ß, the ligature ﬁ, a dotted İ) is left as it is, because turning it
/// into two letters would shift the caret and could not be turned back.
library;

import '../markdown/md_syntax.dart';

/// The result: the new text, and where the range ends now.
class CaseChange {
  const CaseChange(this.text, this.upper);

  /// The whole text after the change. Same length as before, always.
  final String text;

  /// True when the letters went to uppercase, false when to lowercase.
  final bool upper;
}

/// [text] with the letters in `[start, end)` changed as described above, or
/// null when there is nothing in the range that can change.
CaseChange? changeCase(String text, int start, int end) {
  if (start < 0 || end > text.length || start >= end) return null;
  final protect = List<bool>.filled(text.length, false);
  // Whole lines that hold the range: inline runs never cross a line.
  var lineStart = start;
  while (lineStart > 0 && text[lineStart - 1] != '\n') {
    lineStart--;
  }
  var pos = lineStart;
  while (pos < end) {
    var lineEnd = text.indexOf('\n', pos);
    if (lineEnd < 0 || lineEnd > text.length) lineEnd = text.length;
    _protectLine(text, pos, lineEnd, protect);
    pos = lineEnd + 1;
  }

  var anyLower = false;
  for (var i = start; i < end; i++) {
    if (protect[i]) continue;
    final ch = text[i];
    if (ch != ch.toUpperCase() && ch.toUpperCase().length == 1) {
      anyLower = true;
      break;
    }
  }
  final upper = anyLower;
  final out = StringBuffer(text.substring(0, start));
  var changed = false;
  for (var i = start; i < end; i++) {
    final ch = text[i];
    if (protect[i]) {
      out.write(ch);
      continue;
    }
    final to = upper ? ch.toUpperCase() : ch.toLowerCase();
    if (to.length == 1 && to != ch) {
      out.write(to);
      changed = true;
    } else {
      out.write(ch);
    }
  }
  if (!changed) return null;
  out.write(text.substring(end));
  return CaseChange(out.toString(), upper);
}

/// The word under (or touching) [caret] as `[start, end)`, or null when the
/// caret is among spaces and symbols.
(int, int)? wordAt(String text, int caret) {
  final letter = RegExp(r'[\p{L}\p{N}]', unicode: true);
  bool isLetter(int i) => letter.hasMatch(text[i]);

  var s = caret.clamp(0, text.length);
  var e = s;
  while (s > 0 && isLetter(s - 1)) {
    s--;
  }
  while (e < text.length && isLetter(e)) {
    e++;
  }
  return s == e ? null : (s, e);
}

/// Marks, in [protect], every character of `text[from, to)` that is not
/// plain words.
void _protectLine(String text, int from, int to, List<bool> protect) {
  var bodyFrom = from;
  // `- [x] ` — the tick is part of the list marker, not a word.
  final box = mdCheckboxRe.firstMatch(text.substring(from, to));
  if (box != null) {
    final tail = box.group(3) ?? '';
    bodyFrom = to - tail.length;
    _all(protect, from, bodyFrom);
  }
  _protectRuns(text.substring(bodyFrom, to), bodyFrom, protect, 0);
}

void _all(List<bool> protect, int from, int to) {
  for (var i = from; i < to; i++) {
    protect[i] = true;
  }
}

void _protectRuns(String s, int base, List<bool> protect, int depth) {
  for (final m in mdInlineRe.allMatches(s)) {
    final k = classifyInline(m);
    final a = base + m.start;
    final b = base + m.end;
    final nests = inlineKindNests(k.kind) && depth < kInlineNestDepth;
    if (!nests || k.openLen < 0 || k.inner.isEmpty) {
      _all(protect, a, b);
      continue;
    }
    // The opening marker is never a word: `{{#e53935 ` carries a colour code.
    _all(protect, a, a + k.openLen);
    final innerStart = a + k.openLen;
    final innerEnd = innerStart + k.inner.length;
    if (innerEnd > b) {
      _all(protect, a, b);
      continue;
    }
    // Whatever follows the words (`}}`, `**`, `](address)`) is not a word.
    _all(protect, innerEnd, b);
    _protectRuns(k.inner, innerStart, protect, depth + 1);
  }
}
