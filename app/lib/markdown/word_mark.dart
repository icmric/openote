/// A highlight behind ONE word of a rendered line, found by asking the line's
/// own text layout where the word is.
///
/// Used by Review writing to show which word is being looked at on the page. The
/// review knows the word and where it starts in the raw text; the page shows the
/// text without its Markdown marks, so offsets do not carry across. What does
/// carry is "the Nth time this word appears in this line", which is how the
/// widget is told: it finds that occurrence in the rendered paragraph and paints
/// a soft rounded fill under it. Nothing about the text or its layout changes.
library;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Whole-word occurrences of [word] in [text] that start before [limit] (all of
/// them when null).
int wholeWordCount(String text, String word, {int? limit}) {
  var n = 0;
  var from = 0;
  while (true) {
    final i = text.indexOf(word, from);
    if (i < 0 || (limit != null && i >= limit)) return n;
    if (_isWholeWord(text, i, word.length)) n++;
    from = i + word.length;
  }
}

final RegExp _letter = RegExp(r"[\p{L}\p{N}'’]", unicode: true);

/// Is the occurrence of a [len]-long mark at [i] in [t] free at its edges?
///
/// Only an edge that IS a letter needs a non-letter beside it: `Its` must not
/// match inside `Itself`, but `Done ,` ends in a comma and is followed by the
/// word the comma was glued to, which is the whole point of marking it.
bool _isWholeWord(String t, int i, int len) {
  if (len == 0) return false;
  final before = i == 0 ? '' : t[i - 1];
  final after = i + len >= t.length ? '' : t[i + len];
  final startsWord = _letter.hasMatch(t[i]);
  final endsWord = _letter.hasMatch(t[i + len - 1]);
  return !(startsWord && before.isNotEmpty && _letter.hasMatch(before)) &&
      !(endsWord && after.isNotEmpty && _letter.hasMatch(after));
}

/// What to mark on the page for a finding at [range] of [text]: the raw text to
/// look for and where it starts, or null when the finding no longer fits.
///
/// A spelling or wording finding covers a word, and that word is the mark. A
/// **punctuation** finding often covers no letters at all — the space before a
/// comma in `Done ,really` is `" ,"`, a space before nothing is `" "` — and a
/// mark made of that is either invisible or impossible to find again in the
/// rendered line, which is why the highlight never showed for them. So such a
/// span takes in the word it is attached to (the one before, else the one
/// after) and, if it is only space, the punctuation mark that follows: `Done ,`
/// and `slow ,`, which are both visible and findable.
///
/// [word] is the finding's own idea of its text. When it is a real word and the
/// text at [range] is no longer that word, the note has changed under the
/// finding and nothing is marked rather than the wrong thing.
({int start, String word})? markTarget(String text, TextRange range, String word) {
  if (range.start < 0 || range.end > text.length || range.end <= range.start) {
    return null;
  }
  final span = text.substring(range.start, range.end);
  if (span.contains('\n')) return null;
  if (span.split('').any(_letter.hasMatch)) {
    if (word.split('').any(_letter.hasMatch) && word != span) return null;
    return (start: range.start, word: span);
  }
  bool isLetterAt(int k) =>
      k >= 0 && k < text.length && _letter.hasMatch(text[k]);
  var s = range.start, e = range.end;
  if (isLetterAt(s - 1)) {
    while (isLetterAt(s - 1)) {
      s--;
    }
  } else if (isLetterAt(e)) {
    while (isLetterAt(e)) {
      e++;
    }
  }
  if (span.trim().isEmpty &&
      e < text.length &&
      text[e] != '\n' &&
      text[e].trim().isNotEmpty &&
      !_letter.hasMatch(text[e])) {
    e++;
  }
  return (start: s, word: text.substring(s, e));
}

class WordMark extends SingleChildRenderObjectWidget {
  const WordMark({
    super.key,
    required this.word,
    required this.occurrence,
    required this.color,
    this.outline = true,
    super.child,
  });

  final String word;

  /// Which whole-word occurrence of [word] in the line, from zero.
  final int occurrence;
  final Color color;

  /// A solid edge as well as the fill. Off for a quiet mark that only tints the words (what was added after a hand-in).
  final bool outline;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderWordMark(word, occurrence, color, outline);

  @override
  void updateRenderObject(BuildContext context, _RenderWordMark r) {
    r
      ..word = word
      ..occurrence = occurrence
      ..color = color
      ..outline = outline;
  }
}

class _RenderWordMark extends RenderProxyBox {
  _RenderWordMark(this._word, this._occurrence, this._color, this._outline);

  bool _outline;
  set outline(bool v) {
    if (v == _outline) return;
    _outline = v;
    markNeedsPaint();
  }

  String _word;
  int _occurrence;
  Color _color;

  set word(String v) {
    if (v == _word) return;
    _word = v;
    markNeedsPaint();
  }

  set occurrence(int v) {
    if (v == _occurrence) return;
    _occurrence = v;
    markNeedsPaint();
  }

  set color(Color v) {
    if (v == _color) return;
    _color = v;
    markNeedsPaint();
  }

  void _paragraphs(RenderObject node, List<RenderParagraph> out) {
    if (node is RenderParagraph) {
      out.add(node);
      return;
    }
    node.visitChildren((c) => _paragraphs(c, out));
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child != null && _word.isNotEmpty) {
      final found = <RenderParagraph>[];
      _paragraphs(child!, found);
      var left = _occurrence;
      for (final p in found) {
        if (!p.hasSize) continue;
        final plain = p.text.toPlainText();
        var from = 0;
        while (true) {
          final i = plain.indexOf(_word, from);
          if (i < 0) break;
          from = i + _word.length;
          if (!_isWholeWord(plain, i, _word.length)) continue;
          if (left-- > 0) continue;
          final boxes = p.getBoxesForSelection(
              TextSelection(baseOffset: i, extentOffset: i + _word.length));
          final to = p.getTransformTo(this);
          // A strong fill and a solid outline in the finding's colour, so the
          // word stands out from the page at a glance, not just on looking.
          final fill = Paint()
            ..color = _color.withValues(alpha: _outline ? .42 : .3);
          final edge = Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = _color;
          for (final b in boxes) {
            final r = MatrixUtils.transformRect(to, b.toRect()).inflate(3);
            final rr = RRect.fromRectAndRadius(
                r.shift(offset), const Radius.circular(5));
            context.canvas.drawRRect(rr, fill);
            if (_outline) context.canvas.drawRRect(rr, edge);
          }
          left = -1;
          break;
        }
        if (left < 0) break;
      }
    }
    super.paint(context, offset);
  }
}
