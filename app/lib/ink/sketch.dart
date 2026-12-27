/// **Reading a rough drawing as a shape.**
///
/// The first half of turning ink into something else: points in, a shape out,
/// and nothing about pages, blocks or pens. `state/sketch_ops.dart` is the
/// other half, which puts the answer on the page in the strokes' place, and is
/// where any later reader (writing, maths) hands its answer too.
///
/// **It says nothing rather than guess.** Every reading has to pass a limit on
/// how far the drawing strays from the shape, so a letter, a scribble or a
/// cloud comes back null and the ink is left alone.
///
/// Plain geometry, worked out here on the device. Lengths are in screen pixels
/// at 100%; a caller at another zoom scales the points first.
library;

import 'dart:math' as math;
import 'dart:ui' show Offset, Rect;

import '../canvas/ink_shapes.dart';

enum SketchKind { line, arrow, ellipse, rectangle, diamond, triangle, polygon }

/// The neat version of a drawing.
class SketchShape {
  const SketchShape._(this.kind, this.corners,
      {this.rx = 0, this.ry = 0, this.angle = 0, this.upright = false});

  /// From [from] to [to], in the order it was drawn. An arrow's head is at
  /// [to].
  factory SketchShape.line(Offset from, Offset to, {bool arrow = false}) =>
      SketchShape._(
          arrow ? SketchKind.arrow : SketchKind.line, [from, to]);

  final SketchKind kind;

  /// The ends of a line, the corners of anything with corners, or the middle
  /// of an ellipse.
  final List<Offset> corners;

  /// An ellipse's two half-widths, and how far it is turned.
  final double rx, ry, angle;

  /// Its sides (a rectangle), or its points (a diamond), are square to the
  /// page. Always so for an ellipse that is not turned.
  final bool upright;

  bool get isLine => kind == SketchKind.line || kind == SketchKind.arrow;

  /// What the pen draws: one run of points, closed when the shape is.
  List<Offset> get outline {
    if (isLine) {
      return shapePoints(
          kind == SketchKind.arrow ? InkShape.arrow : InkShape.line,
          corners.first,
          corners.last);
    }
    if (kind != SketchKind.ellipse) return [...corners, corners.first];
    final c = corners.single, r = Offset(rx, ry);
    return [
      for (final p in shapePoints(InkShape.ellipse, c - r, c + r))
        c + _turned(p - c, angle)
    ];
  }

  Rect get bounds => _boundsOf(outline);

  /// The same shape [by] times the size about [about].
  SketchShape scaled(double by, [Offset about = Offset.zero]) => SketchShape._(
      kind, [for (final p in corners) about + (p - about) * by],
      rx: rx * by, ry: ry * by, angle: angle, upright: upright);

  /// A line or an arrow, ending at [to] instead.
  SketchShape endingAt(Offset to) => SketchShape._(kind, [corners.first, to]);
}

/// One reading of a drawing of several strokes: which strokes it is made of,
/// by their places in the list, and what they are.
typedef SketchFind = ({List<int> strokes, SketchShape shape});

/// Smaller than this from corner to corner and it is a dot, a full stop or a
/// letter, whatever its shape.
const double kSketchMinSize = 28;

/// One stroke, read by itself. Null when it is not clearly any shape.
SketchShape? readStroke(List<Offset> points) {
  final p = _settled(points);
  if (p.length < 2) return null;
  final size = _diagonal(p);
  if (size < kSketchMinSize) return null;
  return _line(p) ?? _arrow(p, size) ?? _closed(p, size);
}

/// Everything there is in [strokes], some of it drawn a stroke at a time: an
/// arrow and its head, a box made of four lines. A stroke that is no part of a
/// shape is in none of them.
///
/// [minSize] keeps small round and straight letters out of it, for somebody
/// who has chosen a sketch with its labels.
List<SketchFind> readSketch(List<List<Offset>> strokes, {double minSize = 40}) {
  final pts = [for (final s in strokes) _settled(s)];
  final read = <int, SketchShape>{};
  for (final (i, p) in pts.indexed) {
    if (readStroke(p) case final s?) read[i] = s;
  }
  final out = <SketchFind>[];
  final used = <int>{};

  // Arrows first: a head's strokes are small, and are nothing by themselves.
  final shafts = [
    for (final e in read.entries)
      if (e.value.kind == SketchKind.line) e.key
  ]..sort((a, b) => _length(pts[b]).compareTo(_length(pts[a])));
  for (final i in shafts) {
    if (used.contains(i)) continue;
    final free = {
      for (var j = 0; j < pts.length; j++)
        if (j != i && !used.contains(j)) j: pts[j]
    };
    final head = headFor(read[i]!, free);
    if (head == null) continue;
    used.addAll([i, ...head.strokes]);
    out.add((strokes: [i, ...head.strokes]..sort(), shape: head.shape));
  }

  // Then outlines drawn a side at a time.
  final open = [
    for (final (i, p) in pts.indexed)
      if (!used.contains(i) &&
          p.length > 1 &&
          (read[i]?.kind ?? SketchKind.line) == SketchKind.line)
        i
  ];
  for (final ring in _rings(open, pts)) {
    final size = _diagonal(ring.path);
    if (size < minSize) continue;
    final shape = _closed(ring.path, size);
    if (shape == null) continue;
    used.addAll(ring.strokes);
    out.add((strokes: ring.strokes..sort(), shape: shape));
  }

  for (final e in read.entries) {
    if (used.contains(e.key) || _diagonal(pts[e.key]) < minSize) continue;
    out.add((strokes: [e.key], shape: e.value));
  }
  return out..sort((a, b) => a.strokes.first.compareTo(b.strokes.first));
}

/// Which of [others] are an arrowhead on an end of [line], and the arrow that
/// makes. A head is a V, a small closed triangle, or two short lines.
SketchFind? headFor(SketchShape line, Map<int, List<Offset>> others) {
  if (line.kind != SketchKind.line) return null;
  final a = line.corners.first, b = line.corners.last;
  final len = (b - a).distance;
  if (len < kSketchMinSize) return null;
  final reach = (len * .15).clamp(8.0, 28.0);
  for (final (from, to) in [(a, b), (b, a)]) {
    final along = (to - from) / len;

    // Where the end of a barb is, seen from [tip]: how far back along the
    // shaft, and how far out to which side.
    (double, double) seen(Offset tip, Offset p) {
      final d = p - tip;
      return (
        -(d.dx * along.dx + d.dy * along.dy),
        along.dx * d.dy - along.dy * d.dx
      );
    }

    bool barbs(Offset tip, Offset p, Offset q) {
      final (pb, po) = seen(tip, p);
      final (qb, qo) = seen(tip, q);
      final long = math.max((p - tip).distance, (q - tip).distance);
      return pb > 0 &&
          qb > 0 &&
          po * qo < 0 &&
          po.abs() > pb * .2 &&
          qo.abs() > qb * .2 &&
          long <= math.max(len * .6, 24) &&
          math.min((p - tip).distance, (q - tip).distance) > long * .4;
    }

    // One end of a short line at the tip, with the other end.
    final single = <int, Offset>{};
    for (final e in others.entries) {
      final p = _settled(e.value);
      if (p.length < 2) continue;
      final size = _diagonal(p);
      if (size > math.max(len * .6, 30)) continue;
      final v = _corners(p, math.max(1.5, size * .12));
      if (v.length == 3 && (v[1] - to).distance <= reach) {
        if (barbs(v[1], v[0], v[2])) {
          return (
            strokes: [e.key],
            shape: SketchShape.line(from, v[1], arrow: true)
          );
        }
      }
      final s = size < 8 ? null : _closed(p, size);
      if (s?.kind == SketchKind.triangle) {
        final by = [...s!.corners]
          ..sort((m, n) => seen(to, m).$1.compareTo(seen(to, n).$1));
        // The shaft can stop at the head's back or run to its point.
        if ((by.first - to).distance <= reach + size &&
            seen(to, by.first).$2.abs() <= reach &&
            barbs(by.first, by[1], by[2])) {
          return (
            strokes: [e.key],
            shape: SketchShape.line(from, by.first, arrow: true)
          );
        }
      }
      if (v.length == 2) {
        final first = (v.first - to).distance, last = (v.last - to).distance;
        if (math.min(first, last) <= reach) {
          single[e.key] = first < last ? v.last : v.first;
        }
      }
    }
    for (final p in single.entries) {
      for (final q in single.entries) {
        if (p.key < q.key && barbs(to, p.value, q.value)) {
          return (
            strokes: [p.key, q.key],
            shape: SketchShape.line(from, to, arrow: true)
          );
        }
      }
    }
  }
  return null;
}

// ── One stroke ───────────────────────────────────────────────────────────

SketchShape? _line(List<Offset> p) {
  final a = p.first, b = p.last, len = (b - a).distance;
  if (len < kSketchMinSize || _length(p) > len * 1.1) return null;
  final most = math.max(2.5, len * .065);
  for (final q in p) {
    if (_off(q, a, b).abs() > most) return null;
  }
  return SketchShape.line(a, straightened(a, b));
}

/// [to], pulled level with or straight above [from] when it is within a few
/// degrees: nobody means a line two degrees off level.
Offset straightened(Offset from, Offset to) {
  final d = to - from;
  const near = .07; // the tangent of 4°
  if (d.dy.abs() <= d.dx.abs() * near) return Offset(to.dx, from.dy);
  if (d.dx.abs() <= d.dy.abs() * near) return Offset(from.dx, to.dy);
  return to;
}

/// A shaft, then the head without lifting the pen.
SketchShape? _arrow(List<Offset> p, double size) {
  final v = _corners(p, math.max(2, size * .03));
  for (var t = 1; t <= 2 && t < v.length - 2; t++) {
    final from = v.first, tip = v[t], len = (tip - from).distance;
    if (len < kSketchMinSize) continue;
    // As far as the tip it has to be a line.
    if (t == 2 && _length(v.sublist(0, 3)) > len * 1.04) continue;
    final rest = v.sublist(t + 1);
    if (rest.length < 2 || rest.length > 5) continue;
    final along = (tip - from) / len;
    var left = 0.0, right = 0.0, ok = true;
    for (final q in rest) {
      final d = q - tip, far = d.distance;
      if (far < len * .06) continue; // back at the tip, between the barbs
      final back = -(d.dx * along.dx + d.dy * along.dy);
      final out = along.dx * d.dy - along.dy * d.dx;
      // Behind the tip, and within 75° of the shaft.
      if (far > len * .6 || back < far * .25) {
        ok = false;
        break;
      }
      left = math.max(left, out);
      right = math.max(right, -out);
    }
    if (ok &&
        math.min(left, right) > len * .04 &&
        math.min(left, right) > math.max(left, right) * .3) {
      return SketchShape.line(from, straightened(from, tip), arrow: true);
    }
  }
  return null;
}

/// How many points a closed outline is read from.
const int _n = 96;

SketchShape? _closed(List<Offset> stroke, double size) {
  // Close enough together that a corner drawn with four points has points
  // beside it to cut at.
  final ring = _closeUp(densify(stroke, maxGap: size / 40), size);
  if (ring == null) return null;
  final p = _even(ring, _n);
  // Once round: not a figure of eight, and not round and round.
  if (_turns(p).abs() != 1) return null;
  final area = _area(p), around = _length([...p, p.first]);
  if (4 * math.pi * area.abs() / (around * around) < .12) return null;

  final at = _ringCorners(p, size);
  final round = at.length < 3 ? 1.0 : _roundness(p, at, area.sign);
  final sides =
      round > .5 || at.length > 10 ? null : _polygon(p, at, size, round);
  return sides ?? (round > .33 ? _ellipse(p, area) : null);
}

SketchShape? _ellipse(List<Offset> p, double area) {
  // The area's own spread, which a wobble in the line hardly moves.
  final c = _centre(p, area);
  var xx = 0.0, yy = 0.0, xy = 0.0;
  for (var i = 0; i < p.length; i++) {
    final a = p[i] - c, b = p[(i + 1) % p.length] - c;
    final k = a.dx * b.dy - b.dx * a.dy;
    xx += k * (a.dx * a.dx + a.dx * b.dx + b.dx * b.dx);
    yy += k * (a.dy * a.dy + a.dy * b.dy + b.dy * b.dy);
    xy += k *
        (a.dx * b.dy + 2 * a.dx * a.dy + 2 * b.dx * b.dy + b.dx * a.dy);
  }
  xx /= 12 * area;
  yy /= 12 * area;
  xy /= 24 * area;
  final mid = (xx + yy) / 2;
  final gap = math.sqrt(math.pow((xx - yy) / 2, 2) + xy * xy);
  if (mid - gap <= 0) return null;
  final long = 2 * math.sqrt(mid + gap), short = 2 * math.sqrt(mid - gap);
  final angle = math.atan2(2 * xy, xx - yy) / 2;

  var sum = 0.0, most = 0.0;
  for (final q in p) {
    final r = _turned(q - c, -angle);
    final off =
        (Offset(r.dx / long, r.dy / short).distance - 1).abs();
    sum += off;
    most = math.max(most, off);
  }
  if (sum / p.length > .085 || most > .3) return null;
  // Longer round than the ellipse is: the edge of a cloud, or a ragged line.
  final h = math.pow((long - short) / (long + short), 2);
  final around = math.pi * (long + short) * (1 + h / 4);
  if (_length([...p, p.first]) > around * 1.09) return null;

  final across = 2 * math.sqrt(xx), down = 2 * math.sqrt(yy);
  if (short > long * .86) {
    final r = math.sqrt(long * short);
    return SketchShape._(SketchKind.ellipse, [c],
        rx: r, ry: r, upright: true);
  }
  // A few degrees of lean is the hand's, not the drawing's.
  final lean = (angle / (math.pi / 2) - (angle / (math.pi / 2)).round()).abs();
  if (lean < .17 || short > long * .75) {
    return SketchShape._(SketchKind.ellipse, [c],
        rx: across, ry: down, upright: true);
  }
  return SketchShape._(SketchKind.ellipse, [c],
      rx: long, ry: short, angle: angle);
}

SketchShape? _polygon(
    List<Offset> p, List<int> at, double size, double round) {
  // Each side is the line through the middle of what was drawn for it, so a
  // rounded corner does not cut the shape's corner off.
  final sides = <_Side>[];
  for (var i = 0; i < at.length; i++) {
    final run = _run(p, at[i], at[(i + 1) % at.length]);
    final cut = (run.length * .18).floor();
    final mid = run.sublist(cut, run.length - cut);
    final (on, way) = _fit(mid);
    sides.add((
      on: on,
      way: way,
      length: (run.last - run.first).distance,
      off: mid.map((q) => _off(q, on, on + way).abs()).reduce(math.max)
    ));
  }

  // How far the drawing is from [ring], or null when that is too far.
  double? strays(List<Offset>? ring, [double give = 1]) {
    if (ring == null) return null;
    var sum = 0.0, most = 0.0;
    for (final q in p) {
      final off = _toOutline(q, ring);
      sum += off;
      most = math.max(most, off);
    }
    return sum / p.length > size * .025 * give || most > size * .09 * give
        ? null
        : sum / p.length;
  }

  var ring = _meet(sides);
  // A short side is most often where the start and the end did not quite
  // meet, or a corner drawn round. If the drawing is as well described
  // without it, there was one corner there and not two.
  while (sides.length > 3) {
    final mean =
        sides.fold(0.0, (a, s) => a + s.length) / sides.length;
    final short = [for (var i = 0; i < sides.length; i++) i]
      ..sort((a, b) => sides[a].length.compareTo(sides[b].length));
    var gone = false;
    for (final i in short) {
      if (sides[i].length > mean * .6) break;
      final less = [...sides]..removeAt(i);
      final without = _meet(less);
      if (strays(without, 1.25) == null) continue;
      sides.removeAt(i);
      ring = without;
      gone = true;
      break;
    }
    if (!gone) break;
  }
  final n = sides.length;
  if (ring == null || n > 8 || strays(ring, n > 4 ? 1 : 1.4) == null) return null;
  // Every side straight, and the more of them the straighter: enough bent
  // ones will go round anything.
  for (final s in sides) {
    if (s.off > math.max(1.5, s.length * (n > 4 ? .06 : .11))) return null;
  }

  if (n == 4) {
    final four = _diamond(ring) ?? _rectangle(ring);
    if (four != null) return four;
  }
  if (n > 4 && round > .33) return null;
  final neat = _meet([
        for (final s in sides)
          (on: s.on, way: _squared(s.way), length: s.length, off: s.off)
      ]) ??
      ring;
  if (n == 3) return SketchShape._(SketchKind.triangle, _evenLegs(neat));
  // A dent is believed when every corner is square, as in an L. Otherwise it
  // is a moon, a cloud or a letter.
  if (!_convex(neat) && !_allSquare(neat)) return null;
  return SketchShape._(SketchKind.polygon, _regular(neat) ?? neat);
}

typedef _Side = ({Offset on, Offset way, double length, double off});

/// The corners where neighbouring sides cross, or null where two of them run
/// too nearly the same way to say.
List<Offset>? _meet(List<_Side> sides) {
  final n = sides.length;
  final out = <Offset>[];
  for (var i = 0; i < n; i++) {
    final a = sides[(i + n - 1) % n], b = sides[i];
    final x = _cross((a.on, a.way), (b.on, b.way));
    // A corner a long way past what was drawn is not where anybody put one.
    if (x == null ||
        math.min((x - a.on).distance - a.length * .5,
                (x - b.on).distance - b.length * .5) >
            math.max(a.length, b.length) * .4) {
      return null;
    }
    out.add(x);
  }
  return out;
}

bool _convex(List<Offset> ring) {
  final way = _area(ring).sign;
  for (var i = 0; i < ring.length; i++) {
    final a = ring[i], b = ring[(i + 1) % ring.length];
    final c = ring[(i + 2) % ring.length];
    final u = b - a, v = c - b;
    if ((u.dx * v.dy - u.dy * v.dx) * way < 0) return false;
  }
  return true;
}

bool _allSquare(List<Offset> ring) {
  for (var i = 0; i < ring.length; i++) {
    final u = ring[(i + 1) % ring.length] - ring[i];
    final v = ring[(i + 2) % ring.length] - ring[(i + 1) % ring.length];
    final k = u.distance * v.distance;
    if (k == 0 || (u.dx * v.dx + u.dy * v.dy).abs() / k > .3) return false;
  }
  return true;
}

/// A triangle on a level base with its point nearly over the middle has it
/// put there.
List<Offset> _evenLegs(List<Offset> three) {
  for (var i = 0; i < 3; i++) {
    final a = three[i], b = three[(i + 1) % 3], top = three[(i + 2) % 3];
    if ((a.dy - b.dy).abs() > .01) continue;
    final mid = (a.dx + b.dx) / 2;
    if ((top.dx - mid).abs() > (a.dx - b.dx).abs() * .1) return three;
    return [
      for (final p in three) p == top ? Offset(mid, top.dy) : p
    ];
  }
  return three;
}

/// Five sides or more that are nearly all alike, made alike. A side nearly
/// level is made level.
List<Offset>? _regular(List<Offset> ring) {
  final n = ring.length;
  if (n < 5) return null;
  final mid = ring.reduce((a, b) => a + b) / n.toDouble();
  final way = _area(ring).sign, step = 2 * math.pi / n * way;
  final r = ring.fold(0.0, (a, p) => a + (p - mid).distance) / n;
  // Where the first corner would be, by each of them.
  var s = 0.0, c = 0.0;
  for (final (i, p) in ring.indexed) {
    final a = (p - mid).direction - i * step;
    s += math.sin(a);
    c += math.cos(a);
  }
  var first = math.atan2(s, c);
  // Level sides are where a corner is half a step from straight down.
  final off = (first - math.pi / 2 - step / 2) / step;
  if ((off - off.round()).abs() < .2) {
    first = math.pi / 2 + step / 2 + off.round() * step;
  }
  final out = [
    for (var i = 0; i < n; i++)
      mid + Offset(math.cos(first + i * step), math.sin(first + i * step)) * r
  ];
  for (var i = 0; i < n; i++) {
    if ((out[i] - ring[i]).distance > r * .24) return null;
  }
  return out;
}

/// Four corners at the middles of the sides of the box round them.
SketchShape? _diamond(List<Offset> four) {
  final r = _boundsOf(four);
  final want = [r.topCenter, r.centerRight, r.bottomCenter, r.centerLeft];
  final near = Offset(r.width * .17, r.height * .17);
  for (final w in want) {
    if (!four.any((c) =>
        (c.dx - w.dx).abs() <= near.dx && (c.dy - w.dy).abs() <= near.dy)) {
      return null;
    }
  }
  return SketchShape._(SketchKind.diamond, want, upright: true);
}

SketchShape? _rectangle(List<Offset> four) {
  // Every corner within 25° of square. People who mean a rectangle are often
  // 20° off at one corner, and one that is meant to lean leans more than that.
  for (var i = 0; i < 4; i++) {
    final a = four[(i + 3) % 4] - four[i], b = four[(i + 1) % 4] - four[i];
    final k = a.distance * b.distance;
    if (k == 0 || (a.dx * b.dx + a.dy * b.dy).abs() / k > .42) return null;
  }
  // The lean of all four sides together, from -45° to 45°. Averaged as four
  // times the angle, which is the same for all four.
  var s = 0.0, c = 0.0;
  for (var i = 0; i < 4; i++) {
    final d = four[(i + 1) % 4] - four[i];
    final a = 4 * math.atan2(d.dy, d.dx);
    s += math.sin(a) * d.distance;
    c += math.cos(a) * d.distance;
  }
  var lean = math.atan2(s, c) / 4;
  final upright = lean.abs() < .2; // 11°
  if (upright) lean = 0;
  final mid = four.reduce((a, b) => a + b) / 4;
  final flat = [for (final p in four) _turned(p - mid, -lean)];
  var w = flat.map((p) => p.dx.abs()).reduce((a, b) => a + b) / 4;
  var h = flat.map((p) => p.dy.abs()).reduce((a, b) => a + b) / 4;
  if (math.min(w, h) > math.max(w, h) * .92) w = h = (w + h) / 2;
  return SketchShape._(
      SketchKind.rectangle,
      [
        for (final p in [Offset(-w, -h), Offset(w, -h), Offset(w, h), Offset(-w, h)])
          mid + _turned(p, lean)
      ],
      upright: upright);
}

// ── Outlines drawn a side at a time ──────────────────────────────────────

/// Strokes that meet end to end all the way round, with the path they make.
List<({List<int> strokes, List<Offset> path})> _rings(
    List<int> open, List<List<Offset>> pts) {
  // An end is a stroke and which end of it.
  Offset end((int, bool) e) => e.$2 ? pts[e.$1].last : pts[e.$1].first;
  final ends = [
    for (final i in open) ...[(i, false), (i, true)]
  ];
  final len = {for (final i in open) i: _length(pts[i])};
  final pairs = <((int, bool), (int, bool), double)>[];
  for (var i = 0; i < ends.length; i++) {
    for (var j = i + 1; j < ends.length; j++) {
      if (ends[i].$1 == ends[j].$1) continue;
      final d = (end(ends[i]) - end(ends[j])).distance;
      final near = (math.min(len[ends[i].$1]!, len[ends[j].$1]!) * .25)
          .clamp(8.0, 32.0);
      if (d <= near) pairs.add((ends[i], ends[j], d));
    }
  }
  pairs.sort((a, b) => a.$3.compareTo(b.$3));
  final to = <(int, bool), (int, bool)>{};
  for (final (a, b, _) in pairs) {
    if (to.containsKey(a) || to.containsKey(b)) continue;
    to[a] = b;
    to[b] = a;
  }
  final out = <({List<int> strokes, List<Offset> path})>[];
  final seen = <int>{};
  for (final first in open) {
    if (seen.contains(first)) continue;
    final strokes = <int>[], path = <Offset>[];
    var at = (first, false); // the end it is walked from
    while (true) {
      if (!seen.add(at.$1)) break;
      strokes.add(at.$1);
      path.addAll(at.$2 ? pts[at.$1].reversed : pts[at.$1]);
      final next = to[(at.$1, !at.$2)];
      if (next == null) {
        strokes.clear();
        break;
      }
      at = next;
    }
    if (strokes.length > 1 && at == (first, false)) {
      out.add((strokes: strokes, path: path));
    }
  }
  return out;
}

// ── Geometry ─────────────────────────────────────────────────────────────

/// Without the crowd of points a resting pen leaves.
List<Offset> _settled(List<Offset> p) {
  if (p.isEmpty) return const [];
  final out = <Offset>[p.first];
  for (final q in p.skip(1)) {
    if (q.isFinite && (q - out.last).distance >= 1.5) out.add(q);
  }
  return out;
}

Rect _boundsOf(Iterable<Offset> p) {
  var r = Rect.fromPoints(p.first, p.first);
  for (final q in p.skip(1)) {
    r = Rect.fromLTRB(math.min(r.left, q.dx), math.min(r.top, q.dy),
        math.max(r.right, q.dx), math.max(r.bottom, q.dy));
  }
  return r;
}

double _diagonal(List<Offset> p) {
  if (p.isEmpty) return 0;
  final r = _boundsOf(p);
  return (r.bottomRight - r.topLeft).distance;
}

double _length(List<Offset> p) {
  var sum = 0.0;
  for (var i = 1; i < p.length; i++) {
    sum += (p[i] - p[i - 1]).distance;
  }
  return sum;
}

Offset _turned(Offset p, double by) {
  if (by == 0) return p;
  final s = math.sin(by), c = math.cos(by);
  return Offset(p.dx * c - p.dy * s, p.dx * s + p.dy * c);
}

/// How far [q] is off the line from [a] to [b], and to which side.
double _off(Offset q, Offset a, Offset b) {
  final d = b - a, len = d.distance;
  if (len == 0) return (q - a).distance;
  return (d.dx * (q.dy - a.dy) - d.dy * (q.dx - a.dx)) / len;
}

/// The points a line has to bend at to stay within [within] of [p]
/// (Ramer, Douglas and Peucker), with both ends.
List<Offset> _corners(List<Offset> p, double within) =>
    [for (final i in _bends(p, within)) p[i]];

List<int> _bends(List<Offset> p, double within) {
  final keep = <int>{0, p.length - 1};
  final todo = [(0, p.length - 1)];
  while (todo.isNotEmpty) {
    final (a, b) = todo.removeLast();
    var most = within, at = -1;
    for (var i = a + 1; i < b; i++) {
      final d = _toSegment(p[i], p[a], p[b]);
      if (d > most) {
        most = d;
        at = i;
      }
    }
    if (at < 0) continue;
    keep.add(at);
    todo
      ..add((a, at))
      ..add((at, b));
  }
  return keep.toList()..sort();
}

double _toSegment(Offset q, Offset a, Offset b) {
  final d = b - a, l2 = d.distanceSquared;
  if (l2 == 0) return (q - a).distance;
  final t = (((q.dx - a.dx) * d.dx + (q.dy - a.dy) * d.dy) / l2).clamp(0.0, 1.0);
  return (q - (a + d * t)).distance;
}

double _toOutline(Offset q, List<Offset> ring) {
  var best = double.infinity;
  for (var i = 0; i < ring.length; i++) {
    best = math.min(best, _toSegment(q, ring[i], ring[(i + 1) % ring.length]));
  }
  return best;
}

/// The stroke cut where its two ends meet, or null when they do not. An
/// outline drawn past its start crosses it, and the tail is not the shape's.
List<Offset>? _closeUp(List<Offset> p, double size) {
  if (p.length < 6) return null;
  final total = _length(p);
  final near = total * .16;
  final head = <(int, double)>[], tail = <(int, double)>[];
  for (var i = 0, d = 0.0; i < p.length && d <= near; i++) {
    head.add((i, d));
    if (i + 1 < p.length) d += (p[i + 1] - p[i]).distance;
  }
  for (var i = p.length - 1, d = 0.0; i >= 0 && d <= near; i--) {
    tail.add((i, d));
    if (i > 0) d += (p[i] - p[i - 1]).distance;
  }
  var best = double.infinity, gap = double.infinity;
  var a = 0, b = p.length - 1;
  for (final (i, cutA) in head) {
    for (final (j, cutB) in tail) {
      if (j - i < 5) continue;
      final d = (p[i] - p[j]).distance;
      // Cutting costs a little, so ends that nearly meet are left as they are.
      final cost = d + (cutA + cutB) * .25;
      if (cost < best) {
        best = cost;
        gap = d;
        a = i;
        b = j;
      }
    }
  }
  if (gap > size * .24) return null;
  return p.sublist(a, b + 1);
}

/// [count] points the same distance apart round the closed outline [ring].
List<Offset> _even(List<Offset> ring, int count) {
  final path = [...ring, ring.first];
  final step = _length(path) / count;
  final out = <Offset>[];
  var i = 0, gone = 0.0;
  for (var k = 0; k < count; k++) {
    final want = k * step;
    while (i < path.length - 2 &&
        gone + (path[i + 1] - path[i]).distance < want) {
      gone += (path[i + 1] - path[i]).distance;
      i++;
    }
    final len = (path[i + 1] - path[i]).distance;
    out.add(len == 0
        ? path[i]
        : Offset.lerp(path[i], path[i + 1],
            ((want - gone) / len).clamp(0.0, 1.0))!);
  }
  return out;
}

/// How many times round it goes, and which way.
int _turns(List<Offset> ring) {
  // Every third point, so a wobble is not a loop.
  final p = [for (var i = 0; i < ring.length; i += 3) ring[i]];
  var sum = 0.0;
  for (var i = 0; i < p.length; i++) {
    final a = p[(i + 1) % p.length] - p[i];
    final b = p[(i + 2) % p.length] - p[(i + 1) % p.length];
    sum += math.atan2(a.dx * b.dy - a.dy * b.dx, a.dx * b.dx + a.dy * b.dy);
  }
  return (sum / (2 * math.pi)).round();
}

double _area(List<Offset> p) {
  var sum = 0.0;
  for (var i = 0; i < p.length; i++) {
    final a = p[i], b = p[(i + 1) % p.length];
    sum += a.dx * b.dy - b.dx * a.dy;
  }
  return sum / 2;
}

Offset _centre(List<Offset> p, double area) {
  var x = 0.0, y = 0.0;
  // From the first point, so a drawing far down a page keeps its accuracy.
  final o = p.first;
  for (var i = 0; i < p.length; i++) {
    final a = p[i] - o, b = p[(i + 1) % p.length] - o;
    final k = a.dx * b.dy - b.dx * a.dy;
    x += (a.dx + b.dx) * k;
    y += (a.dy + b.dy) * k;
  }
  return o + Offset(x, y) / (6 * area);
}

/// Where a closed outline turns a corner, in order.
List<int> _ringCorners(List<Offset> p, double size) {
  final n = p.length;
  final mid = p.reduce((a, b) => a + b) / n.toDouble();
  var first = 0;
  for (var i = 0; i < n; i++) {
    if ((p[i] - mid).distance > (p[first] - mid).distance) first = i;
  }
  final round = [for (var i = 0; i <= n; i++) p[(first + i) % n]];
  final at = [
    for (final i in _bends(round, size * .05))
      if (i < n) (first + i) % n
  ];
  // Two that are close are one corner, drawn round; one that hardly turns is
  // a wobble in a side.
  while (at.length > 2) {
    var worst = -1;
    var least = 1.0;
    for (var i = 0; i < at.length; i++) {
      final a = p[at[(i + at.length - 1) % at.length]],
          b = p[at[i]],
          c = p[at[(i + 1) % at.length]];
      final u = b - a, v = c - b;
      final turn =
          math.atan2(u.dx * v.dy - u.dy * v.dx, u.dx * v.dx + u.dy * v.dy).abs();
      final side = math.min(u.distance, v.distance);
      // Below 1 is not a corner of its own.
      final worth = math.min(turn / .4, side / (size * .1));
      if (worth < least) {
        least = worth;
        worst = i;
      }
    }
    if (worst < 0) break;
    at.removeAt(worst);
  }
  return at;
}

List<Offset> _run(List<Offset> p, int from, int to) => [
      for (var i = from; i != to; i = (i + 1) % p.length) p[i],
      p[to],
    ];

/// How much the sides between corners bow out: 0 for a shape with straight
/// sides, 1 for a circle cut at the same places.
double _roundness(List<Offset> p, List<int> at, double way) {
  final n = at.length;
  var bow = 0.0, length = 0.0;
  for (var i = 0; i < n; i++) {
    final a = p[at[i]], b = p[at[(i + 1) % n]];
    final run = _run(p, at[i], at[(i + 1) % n]);
    var sum = 0.0;
    for (final q in run) {
      sum -= _off(q, a, b) * way;
    }
    bow += sum / run.length;
    length += (b - a).distance;
  }
  final half = math.pi / n;
  final circle = 2 / 3 * (1 - math.cos(half)) / (2 * math.sin(half));
  return bow / length / circle;
}

/// The line closest to [p]: a point on it and its direction.
(Offset, Offset) _fit(List<Offset> p) {
  final c = p.reduce((a, b) => a + b) / p.length.toDouble();
  var xx = 0.0, yy = 0.0, xy = 0.0;
  for (final q in p) {
    final d = q - c;
    xx += d.dx * d.dx;
    yy += d.dy * d.dy;
    xy += d.dx * d.dy;
  }
  final a = math.atan2(2 * xy, xx - yy) / 2;
  return (c, Offset(math.cos(a), math.sin(a)));
}

/// [d] made level or upright when it is within 6° of it.
Offset _squared(Offset d) {
  if (d.dy.abs() < .105) return const Offset(1, 0);
  if (d.dx.abs() < .105) return const Offset(0, 1);
  return d;
}

Offset? _cross((Offset, Offset) a, (Offset, Offset) b) {
  final k = a.$2.dx * b.$2.dy - a.$2.dy * b.$2.dx;
  if (k.abs() < .15) return null;
  final d = b.$1 - a.$1;
  return a.$1 + a.$2 * ((d.dx * b.$2.dy - d.dy * b.$2.dx) / k);
}
