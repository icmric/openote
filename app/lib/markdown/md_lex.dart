/// **One block lexer for every Markdown reader in the app.**
///
/// Several places used to carry their own idea of where a fenced code block
/// starts and ends (backticks only, any fence toggling, a closer with text
/// after it), and they disagreed about the same text: a ```` ```js ```` line
/// inside a longer fence closed it for the clipboard converter and not for
/// the importer; `~~~` was code to one reader and prose to the next. The
/// rules live here, once, and follow CommonMark:
///
///  * an opening fence is up to three spaces, then three or more backticks or
///    tildes, then an info string. A backtick fence's info string cannot hold
///    a backtick (that line is inline code, not a fence);
///  * it is closed by a line of the same character, at least as long, with
///    nothing after it but spaces. A fence never closed runs to the end.
///
/// [startsNewBlock] is the other half: the lines that end a paragraph or a
/// table, so every reader stops in the same places.
///
/// Pure functions over lines; no widgets, so each is testable on its own.
library;

import 'md_syntax.dart' show mdBulletRe, mdDividerRe, mdNumberedRe, mdQuoteRe;

/// An opening fence line, read.
class MdFence {
  const MdFence(this.char, this.length, this.info);

  /// '`' or '~'.
  final String char;

  /// How many of [char] opened it; the closer needs at least this many.
  final int length;

  /// The text after the run, trimmed (`js`, `python title="x"`, or empty).
  final String info;

  /// The opening run itself, e.g. "```" — what the old callers kept.
  String get marker => char * length;
}

final RegExp _openRe = RegExp(r'^ {0,3}(`{3,}|~{3,})(.*)$');

/// The fence [line] opens, or null when it does not open one.
MdFence? openFence(String line) {
  final m = _openRe.firstMatch(line);
  if (m == null) return null;
  final run = m.group(1)!;
  final rest = m.group(2)!;
  if (run[0] == '`' && rest.contains('`')) return null;
  return MdFence(run[0], run.length, rest.trim());
}

/// True when [line] closes [fence]: up to three spaces, the same character at
/// least as many times, then nothing but spaces.
bool closesFence(String line, MdFence fence) {
  var i = 0;
  while (i < line.length && i < 4 && line[i] == ' ') {
    i++;
  }
  if (i > 3) return false;
  var n = 0;
  while (i + n < line.length && line[i + n] == fence.char) {
    n++;
  }
  if (n < fence.length) return false;
  return line.substring(i + n).trim().isEmpty;
}

/// A run of lines: either all prose, or one fenced block.
class MdSpan {
  const MdSpan(this.start, this.end, {this.fence, this.closed = false});

  /// First line, and one past the last. A fenced span includes both fence
  /// lines (just the opener when it was never closed).
  final int start;
  final int end;

  /// Non-null for a fenced block.
  final MdFence? fence;

  /// A fenced block whose closing line was found.
  final bool closed;

  bool get fenced => fence != null;

  /// The code lines of a fenced span, without the fence lines.
  Iterable<int> bodyLines() sync* {
    final to = closed ? end - 1 : end;
    for (var i = start + 1; i < to; i++) {
      yield i;
    }
  }
}

/// Where the fence opened on line [open] ends: one past its closing line, or
/// [lines].length when it is never closed (CommonMark: it runs to the end).
({int end, bool closed}) fenceEnd(List<String> lines, int open, MdFence fence) {
  for (var j = open + 1; j < lines.length; j++) {
    if (closesFence(lines[j], fence)) return (end: j + 1, closed: true);
  }
  return (end: lines.length, closed: false);
}

/// Cut [lines] into prose and fenced spans, in order, covering every line.
List<MdSpan> splitFences(List<String> lines) {
  final out = <MdSpan>[];
  var proseFrom = 0;
  var i = 0;
  while (i < lines.length) {
    final f = openFence(lines[i]);
    if (f == null) {
      i++;
      continue;
    }
    if (i > proseFrom) out.add(MdSpan(proseFrom, i));
    final e = fenceEnd(lines, i, f);
    out.add(MdSpan(i, e.end, fence: f, closed: e.closed));
    i = e.end;
    proseFrom = e.end;
  }
  if (proseFrom < lines.length) out.add(MdSpan(proseFrom, lines.length));
  return out;
}

/// For each line: is it part of a fenced block (fence lines included)?
List<bool> fencedLines(List<String> lines) {
  final mask = List<bool>.filled(lines.length, false);
  for (final s in splitFences(lines)) {
    if (!s.fenced) continue;
    for (var i = s.start; i < s.end; i++) {
      mask[i] = true;
    }
  }
  return mask;
}

final RegExp _headingAny = RegExp(r'^ {0,3}#{1,6}(\s|$)');

/// True when [line] cannot continue a paragraph or a table: a heading, a
/// quote, a rule, a list item or a fence. A blank line is the caller's own
/// test (every reader already has it).
bool startsNewBlock(String line) =>
    _headingAny.hasMatch(line) ||
    mdQuoteRe.hasMatch(line) ||
    mdDividerRe.hasMatch(line) ||
    mdBulletRe.hasMatch(line) ||
    mdNumberedRe.hasMatch(line) ||
    openFence(line) != null;

/// Run [rewrite] over the prose of [text] and leave every fenced block (its
/// fence lines too) exactly as it is. For anything that rewrites text in
/// place: a `[[wiki-link]]` or a `{{#colour …}}` inside a code sample is a
/// code sample, not markup to be projected or stripped.
String mapOutsideFences(String text, String Function(String prose) rewrite) {
  if (!text.contains('```') && !text.contains('~~~')) return rewrite(text);
  final lines = text.split('\n');
  final spans = splitFences(lines);
  if (!spans.any((s) => s.fenced)) return rewrite(text);
  return [
    for (final s in spans)
      s.fenced
          ? lines.sublist(s.start, s.end).join('\n')
          : rewrite(lines.sublist(s.start, s.end).join('\n'))
  ].join('\n');
}

final RegExp _codeSpan = RegExp(r'(?<!`)(`+)(?!`)([\s\S]*?)(?<!`)\1(?!`)');

/// Like [mapOutsideFences], and inline code spans (`` `x` ``) come through
/// untouched as well. Each span is held aside as a placeholder while
/// [rewrite] runs, so markup that wraps a span (a colour round `code`) still
/// matches as one piece.
String mapOutsideCode(String text, String Function(String prose) rewrite) =>
    mapOutsideFences(text, (prose) {
      if (!prose.contains('`')) return rewrite(prose);
      final held = <String>[];
      final masked = prose.replaceAllMapped(_codeSpan, (m) {
        held.add(m.group(0)!);
        return '\u0000${held.length - 1}\u0000';
      });
      if (held.isEmpty) return rewrite(prose);
      return rewrite(masked).replaceAllMapped(
          RegExp('\u0000(\\d+)\u0000'), (m) => held[int.parse(m[1]!)]);
    });
