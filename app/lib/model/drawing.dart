/// A picture made of a few kinds of mark, before anybody has drawn it.
///
/// A chart is worked out once, as one of these, and then put on the page, into
/// an SVG or onto paper by whoever is asked. So what is saved is what was on
/// the screen, and there is one place that decides where a bar goes.
library;

import 'dart:ui';

/// A colour by what it is for, so that each theme (and paper) has its own.
///
/// One of the app's eight by name, a `RRGGBB` of somebody's own, or one of:
/// [text], [soft], [faint], [page].
abstract final class Tint {
  static const text = 'text', soft = 'soft', faint = 'faint', page = 'page';
}

sealed class Mark {
  const Mark();
}

class PathMark extends Mark {
  const PathMark(this.path,
      {this.fill,
      this.alpha = 1,
      this.stroke,
      this.width = 1.5,
      this.dash = false});
  final Path path;
  final String? fill, stroke;

  /// How much of [fill] there is over the page: 1 is all of it.
  final double alpha;
  final double width;
  final bool dash;
}

/// Words on one line. [at] is where they are lined up to: [align] of -1 puts
/// their left there, 0 their middle and 1 their right. Up and down, it is
/// always their middle.
class WordMark extends Mark {
  const WordMark(this.words, this.at,
      {this.size = 11,
      this.align = 0,
      this.color = Tint.text,
      this.bold = false,
      this.turn = 0});
  final String words;
  final Offset at;
  final double size;
  final int align;
  final String color;
  final bool bold;

  /// Radians, about [at].
  final double turn;
}

/// How wide some words are.
typedef Measure = double Function(String words, double size, bool bold);

/// A part of a drawing that says what it is when it is pointed at.
typedef Spot = ({Path area, String says});

class Drawing {
  const Drawing(this.size, this.marks, [this.spots = const []]);
  final Size size;
  final List<Mark> marks;
  final List<Spot> spots;
}

/// [words] cut to fit in [room], with an ellipsis where they were cut.
String cutToFit(String words, double room, double size, Measure measure,
    {bool bold = false}) {
  if (measure(words, size, bold) <= room) return words;
  final letters = words.runes.toList();
  var lo = 0, hi = letters.length;
  while (lo < hi) {
    final mid = (lo + hi + 1) >> 1;
    final t = '${String.fromCharCodes(letters.take(mid)).trimRight()}…';
    measure(t, size, bold) <= room ? lo = mid : hi = mid - 1;
  }
  return lo == 0
      ? ''
      : '${String.fromCharCodes(letters.take(lo)).trimRight()}…';
}
