/// Where the wires of a logic diagram run once Tidy has put its gates in
/// columns: each up or down in a lane of its own, so that two that have nothing
/// to do with each other never lie on one another.
library;

import 'dart:math' as math;
import 'dart:ui';

/// A wire [from] a way out [to] a way in. All those with one [net] carry the
/// same thing, and can share a line.
typedef Wire = ({String net, String a, String b, Offset from, Offset to});

/// How far a wire runs straight before it can turn.
const double _kOut = 10;

/// The whole line of each of [wires] among [shapes]. Null for one there is no
/// way for that is clear of them all.
List<List<Offset>?> wireLanes(List<Wire> wires, Map<String, Rect> shapes) {
  final out = List<List<Offset>?>.filled(wires.length, null);
  if (wires.length > 300) return out;
  // Between the columns and between the rows is where there is room to turn.
  final xs = _between([for (final r in shapes.values) (r.left, r.right)]);
  final ys = _between([for (final r in shapes.values) (r.top, r.bottom)]);
  var laid = <(String, Offset, Offset)>[];

  double cost(Wire w, List<Offset> pts) {
    var sum = 0.0;
    for (var i = 0; i + 1 < pts.length; i++) {
      final p = pts[i], q = pts[i + 1];
      if ((p - q).distance < .5) continue;
      sum += (p - q).distance * .02;
      final run = Rect.fromPoints(p, q);
      for (final MapEntry(key: id, value: r) in shapes.entries) {
        // It has to touch the two it joins, but only as it leaves and arrives.
        if (i == 0 && id == w.a || i == pts.length - 2 && id == w.b) continue;
        if (run.inflate(5).overlaps(r)) sum += 10000;
      }
      for (final (net, a, b) in laid) {
        if (net == w.net) continue;
        final other = Rect.fromPoints(a, b);
        final flat = p.dy == q.dy;
        if (flat == (a.dy == b.dy)) {
          final apart = flat ? (p.dy - a.dy).abs() : (p.dx - a.dx).abs();
          final long = flat
              ? math.min(run.right, other.right) - math.max(run.left, other.left)
              : math.min(run.bottom, other.bottom) - math.max(run.top, other.top);
          if (apart < 7 && long > -3) sum += 400 - apart * 20;
        } else if (run.inflate(.5).overlaps(other.inflate(.5))) {
          sum += 12;
        }
      }
    }
    return sum;
  }

  // The nearest first: they have the fewest ways to go.
  final order = [for (var i = 0; i < wires.length; i++) i]..sort((x, y) {
      double far(int i) => (wires[i].to.dx - wires[i].from.dx).abs();
      final d = far(x).compareTo(far(y));
      return d != 0 ? d : x - y;
    });
  // Again once they are all there: the first ones did not know of the last.
  final turns = wires.length > 60 ? 2 : 4;
  for (final i in [for (var n = 0; n < turns; n++) ...order]) {
    laid = [
      for (final (k, way) in out.indexed)
        if (way != null && k != i)
          for (var j = 0; j + 1 < way.length; j++) (wires[k].net, way[j], way[j + 1])
    ];
    final w = wires[i], p = w.from, q = w.to;
    var least = double.infinity;
    List<Offset>? best;
    void could(List<Offset> pts) {
      final c = cost(w, pts);
      if (c < least - .01) {
        least = c;
        best = pts;
      }
    }

    if ((p.dy - q.dy).abs() < 1 && q.dx > p.dx) could([p, q]);
    for (final x in xs) {
      if (x < p.dx + _kOut || x > q.dx - _kOut) continue;
      could([p, Offset(x, p.dy), Offset(x, q.dy), q]);
    }
    if (least >= 400) {
      // Along a row between the shapes, for one that goes past some of them
      // or back to the left.
      final out = [for (final x in xs) if (x >= p.dx + _kOut) x].take(5);
      final into = [for (final x in xs.reversed) if (x <= q.dx - _kOut) x].take(5);
      final rows = [...ys]..sort((a, b) {
          double far(double y) => (y - p.dy).abs() + (y - q.dy).abs();
          return far(a).compareTo(far(b));
        });
      for (final y in rows.take(24)) {
        for (final x in out) {
          for (final z in into) {
            could([p, Offset(x, p.dy), Offset(x, y), Offset(z, y), Offset(z, q.dy), q]);
          }
        }
      }
    }
    out[i] = least < 10000 ? best : null;
  }
  return out;
}

/// Places a wire can be along one way of the page: in what none of [taken] has
/// there, nearest its middle first in each, and outside them all.
List<double> _between(List<(double, double)> taken) {
  taken.sort((a, b) => a.$1.compareTo(b.$1));
  final out = <double>[];
  void room(double from, double to) {
    final n = math.min(9, ((to - from - 12) / 9).floor() + 1);
    if (n < 1) return;
    final mid = (from + to) / 2;
    for (var i = 0; i < n; i++) {
      out.add(mid + (i - (n - 1) / 2) * 9);
    }
  }

  room(taken.first.$1 - 50, taken.first.$1);
  var end = taken.first.$2;
  for (final (a, b) in taken) {
    if (a > end) room(end, a);
    end = math.max(end, b);
  }
  room(end, end + 50);
  return out..sort();
}
