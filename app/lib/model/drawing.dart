/// A picture made of a few kinds of mark, before anybody has drawn it.
///
/// A chart is worked out once, as one of these, and then put on the page, into
/// an SVG or onto paper by whoever is asked. So what is saved is what was on
/// the screen, and there is one place that decides where a bar goes.
library;

import 'dart:typed_data';
import 'dart:ui';

/// A colour by what it is for, so that each theme (and paper) has its own.
///
/// One of the app's eight by name, a `RRGGBB` of somebody's own, or one of:
/// [text], [soft], [faint], [page], [accent] (the app's own colour).
abstract final class Tint {
  static const text = 'text', soft = 'soft', faint = 'faint', page = 'page', accent = 'accent';
}

sealed class Mark {
  const Mark();
}

/// How long the dashes of a line are, and the gaps between them.
typedef Dash = (double on, double off);
const Dash kDash = (6, 5);

class PathMark extends Mark {
  const PathMark(this.path,
      {this.fill,
      this.alpha = 1,
      this.stroke,
      this.width = 1.5,
      this.dash});
  final Path path;
  final String? fill, stroke;

  /// How much of [fill] there is over the page: 1 is all of it.
  final double alpha;
  final double width;
  final Dash? dash;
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
  const Drawing(this.size, this.marks,
      [this.spots = const [], this.parts = const [], this.grips = const [], this.scale = const []]);
  final Size size;
  final List<Mark> marks;
  final List<Spot> spots;

  /// What can have a colour of its own, by the name it is kept under.
  final List<({Path area, String name})> parts;
  final List<Grip> grips;

  /// The lines of its scales, up and then across, for [drawChart] to keep to
  /// while a part of it is being pulled: one that changed under the pointer
  /// would run from it.
  final List<List<double>> scale;
}

/// Which way a [Grip] goes.
enum GripWay { up, along, any }

/// Somewhere a part of a chart can be taken hold of and pulled, which changes
/// the number behind it.
class Grip {
  const Grip(this.at, this.area, this.way, this.pull, {this.dot = true});
  final Offset at;
  final Rect area;
  final GripWay way;

  /// Whether it is marked. What is as wide as what it moves needs no mark.
  final bool dot;

  /// What the cells (row, column) say with it pulled this far.
  final Map<(int, int), String> Function(Offset by) pull;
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

/// A picture of something words alone cannot say, such as an equation, inside
/// a drawing. [png] is drawn over [at].
class PictureMark extends Mark {
  const PictureMark(this.png, this.at);
  final Uint8List png;
  final Rect at;
}

/// [path] as points to be joined with straight lines, close enough that nobody
/// can tell: for paper and for files, neither of which can be handed a [Path].
/// Its corners are where they were.
List<({List<Offset> points, bool closed})> tracedPath(Path path) => [
      for (final m in path.computeMetrics())
        (points: _traced(m), closed: m.isClosed)
    ];

List<Offset> _traced(PathMetric m) {
  final out = <Offset>[];
  void add(Offset p) {
    // A point on the line between its neighbours says nothing.
    while (out.length > 1) {
      final a = out[out.length - 2], b = out.last;
      final along = p - a, off = b - a;
      final far = along.distance;
      if (far > 0 &&
          (along.dx * off.dy - along.dy * off.dx).abs() / far < .02 &&
          along.dx * off.dx + along.dy * off.dy >= 0 &&
          far >= off.distance) {
        out.removeLast();
      } else {
        break;
      }
    }
    out.add(p);
  }

  var was = m.getTangentForOffset(0);
  if (was == null) return const [];
  add(was.position);
  final steps = m.length.ceil().clamp(1, 20000);
  for (var i = 1; i <= steps; i++) {
    final now = m.getTangentForOffset(m.length * i / steps)!;
    final a = was!.vector, b = now.vector;
    final turn = a.dx * b.dy - a.dy * b.dx;
    // A corner between two steps is where the two lines meet.
    if (turn.abs() > .25 || a.dx * b.dx + a.dy * b.dy < 0) {
      final gap = now.position - was.position;
      if (turn.abs() > 1e-6) {
        final t = (gap.dx * b.dy - gap.dy * b.dx) / turn;
        final meets = was.position + a * t;
        if (t >= 0 &&
            (meets - was.position).distance <= 2 * m.length / steps &&
            (meets - now.position).distance <= 2 * m.length / steps) {
          add(meets);
        }
      }
    }
    add(now.position);
    was = now;
  }
  return out;
}
