/// Flowcharts: what a shape and an arrow are, and the geometry of both.
///
/// Pure functions over rectangles, with no widget in sight, because the page,
/// a window onto it, an earlier version and every export must all draw the
/// same arrow. (Data Model Spec §4.3; the design is in
/// `docs/planning/flowcharts.md`.)
///
/// **A shape and an arrow are boxes of their own** ([BlockType.shape],
/// [BlockType.connector]), never one box holding a whole chart: a box is the
/// unit sync keeps the last write of, so one box for a chart would lose
/// somebody's work whenever two people drew on it together.
///
/// **An arrow's path is worked out, never stored.** It names its shapes by id,
/// so moving a shape writes the shape and nothing else, and cannot clash with
/// somebody relabelling the arrow at the same moment.
library;

import 'dart:math' as math;
import 'dart:ui';

import '../core/ids.dart' show newId;
import 'flow_look.dart';
import 'flow_parts.dart';
import 'models.dart';
import 'page_stats.dart' show plainTextOf;

/// The shapes a flowchart is drawn with. [wire] is what a file says; never
/// change one once released.
enum FlowShape {
  start('start', Size(150, 54), 'fern'),
  step('step', Size(150, 54), 'ink'),
  decision('decision', Size(150, 90), 'brass'),
  io('io', Size(150, 54), 'lime'),
  document('document', Size(150, 66), 'sky'),
  data('data', Size(150, 78), 'orchid'),
  sub('sub', Size(150, 54), 'rose'),
  jump('jump', Size(78, 78), 'coral'),
  ellipse('ellipse', Size(150, 66), 'sky'),

  /// A name over a list: a database's table, or a class. The first line of its
  /// words is the name.
  entity('entity', Size(150, 90), 'sky'),

  /// No outline: words, or a picture, that arrows can be joined to.
  words('words', Size(150, 40), ''),

  /// Goes round other shapes, with its name at the top. It stands behind them,
  /// and moving it moves what is in it.
  frame('frame', Size(380, 260), 'ink');

  const FlowShape(this.wire, this.size, this.color);
  final String wire;

  /// The section colour a new one is given, each its own. Written on the
  /// shape: one with no colour in the file has none. Empty for none.
  final String color;

  /// How big a new one arrives: as near as can be to the others, so that going
  /// from one to the next changes what it is and not where everything is.
  final Size size;

  /// A name a newer version wrote is drawn as a step, and left as it is in the
  /// file until somebody picks another shape.
  static FlowShape of(Object? wire) =>
      values.firstWhere((s) => s.wire == wire, orElse: () => step);

  static FlowShape ofBlock(Block b) => of(b.content['shape']);
}

enum FlowSide {
  top(Offset(0, -1)),
  right(Offset(1, 0)),
  bottom(Offset(0, 1)),
  left(Offset(-1, 0));

  const FlowSide(this.out);

  /// Which way is away from the shape.
  final Offset out;

  FlowSide get opposite => values[(index + 2) % 4];

  static FlowSide? of(Object? wire) => values.asNameMap()[wire];

  /// The side a point [on] a shape is nearest, from (0, 0) at its top left to
  /// (1, 1).
  static FlowSide nearest(Offset on) {
    final far = [on.dy, 1 - on.dx, 1 - on.dy, on.dx];
    return values[far.indexOf(far.reduce(math.min))];
  }
}

enum FlowRoute {
  elbow,
  straight,
  curve;

  static FlowRoute of(Object? wire) => values.asNameMap()[wire] ?? elbow;
}

enum FlowHeads {
  end,
  both,
  none,

  /// One to many, as a database's diagram draws it: three prongs.
  many;

  static FlowHeads of(Object? wire) => values.asNameMap()[wire] ?? end;
}

/// One end of an arrow, as stored: the shape it is on, or a loose point.
///
/// [at] is always there. It is where the end last was, and it is what is drawn
/// when the shape is missing: another device can delete a shape at the very
/// moment an arrow is joined to it, and the arrow then stays, with a loose
/// end, rather than vanishing.
class FlowEnd {
  const FlowEnd({this.id, this.side, required this.at, this.on});
  final String? id;

  /// Null for "whichever side is sensible", which is the usual case.
  final FlowSide? side;
  final Offset at;

  /// Exactly where on the shape it is, (0, 0) at its top left and (1, 1) at
  /// its bottom right, for one that was put there in another app. Null for the
  /// middle of [side].
  final Offset? on;

  /// The same end, last seen [at].
  FlowEnd seenAt(Offset at) => FlowEnd(id: id, side: side, at: at, on: on);

  factory FlowEnd.of(Object? raw) {
    final m = raw is Map ? raw : const {};
    double n(String k) {
      final v = m[k];
      return v is num && v.isFinite ? v.toDouble() : 0;
    }

    final id = m['id'];
    return FlowEnd(
        id: id is String && id.isNotEmpty ? id : null,
        side: FlowSide.of(m['side']),
        at: Offset(n('x'), n('y')),
        on: switch (m['on']) {
          [final num x, final num y] when x.isFinite && y.isFinite =>
            Offset(x.toDouble(), y.toDouble()),
          _ => null,
        });
  }

  /// [was] keeps whatever a newer version put on this end.
  Map<String, dynamic> toJson([Object? was]) => {
        if (was is Map)
          for (final e in was.entries)
            if (!const {'id', 'side', 'on', 'x', 'y'}.contains(e.key))
              '${e.key}': e.value,
        if (id != null) 'id': id,
        if (id != null && side != null) 'side': side!.name,
        if (id != null && on != null)
          'on': [
            for (final v in [on!.dx, on!.dy]) (v * 10000).roundToDouble() / 10000
          ],
        'x': _round(at.dx),
        'y': _round(at.dy),
      };

  static double _round(double v) => (v * 10).roundToDouble() / 10;
}

FlowEnd flowFrom(Block c) => FlowEnd.of(c.content['from']);
FlowEnd flowTo(Block c) => FlowEnd.of(c.content['to']);

/// Is [c] an arrow joined to [shapeId]?
bool flowTouches(Block c, String shapeId) =>
    c.type == BlockType.connector &&
    (flowFrom(c).id == shapeId || flowTo(c).id == shapeId);

/// Move an arrow's ends, both of them or, given [looseIn], only the ones that
/// are on no shape there. True when that changed the arrow.
bool shiftFlowEnds(Block c, double dx, double dy, {FlowScene? looseIn}) {
  if (c.type != BlockType.connector || (dx == 0 && dy == 0)) return false;
  var moved = false;
  for (final k in const ['from', 'to']) {
    final e = FlowEnd.of(c.content[k]);
    if (looseIn != null && looseIn.has(e.id)) continue;
    moved = true;
    c.content = {
      ...c.content,
      k: e.seenAt(e.at.translate(dx, dy)).toJson(c.content[k]),
    };
  }
  if (moved) {
    c.x += dx;
    c.y += dy;
  }
  return moved;
}

/// Write down where [c] runs, for whatever reads the box and not the path: an
/// older Openote, a paste without its shapes.
Block framedArrow(Block c, FlowPath path) {
  c.content = {
    ...c.content,
    for (final (k, at) in [('from', path.start), ('to', path.end)])
      k: () {
        return FlowEnd.of(c.content[k]).seenAt(at).toJson(c.content[k]);
      }(),
  };
  double r(double v) => v.roundToDouble();
  c
    ..x = r(path.bounds.left)
    ..y = r(path.bounds.top)
    ..w = r(path.bounds.width)
    ..h = r(path.bounds.height);
  return c;
}

/// Point copied arrows at the copied shapes.
///
/// [oldToNew] maps every box that was copied to its copy. An end whose shape
/// was not copied along becomes loose: joined to the original, dragging the
/// original would drag an arrow out of a copy somewhere else on the page.
void relinkFlow(Iterable<Block> blocks, Map<String, String> oldToNew) {
  if (oldToNew.isEmpty) return;
  final copies = oldToNew.values.toSet();
  // A copy of all of a diagram is another diagram. Of some of it, it is more of
  // the same, but not one of the parts there is one of.
  final some = {
    for (final b in blocks)
      if (b.type == BlockType.shape &&
          !oldToNew.containsKey(b.id) &&
          !copies.contains(b.id))
        b.content['whole']
  };
  final fresh = <Object, String>{};
  for (final b in blocks) {
    final whole = b.content['whole'];
    if (whole == null || !copies.contains(b.id)) continue;
    b.content = some.contains(whole)
        ? ({...b.content}
          ..remove('ray')
          ..remove('optics')
          ..remove('scale')
          ..remove('measure')
          ..remove('key')
          ..removeWhere((k, v) =>
              k == 'line' && v != 'point' && v != 'span' || k == 'tick' || k == 'said'))
        : {...b.content, 'whole': fresh[whole as Object] ??= newId()};
  }
  for (final b in blocks) {
    if (b.type != BlockType.connector || !copies.contains(b.id)) continue;
    for (final k in const ['from', 'to']) {
      final e = FlowEnd.of(b.content[k]);
      if (e.id == null) continue;
      b.content = {
        ...b.content,
        k: FlowEnd(id: oldToNew[e.id], side: e.side, at: e.at, on: e.on)
            .toJson(b.content[k]),
      };
    }
  }
}

// ── Shapes ───────────────────────────────────────────────────────────────

double _skew(Rect r) => math.min(16, r.width * .14);
double _lid(Rect r) => math.min(16, r.height * .16);
double _wave(Rect r) => math.min(14, r.height * .16);

/// The outline, filled and stroked.
Path flowOutline(FlowShape s, Rect r) {
  final p = Path();
  switch (s) {
    case FlowShape.start:
      p.addRRect(RRect.fromRectAndRadius(
          r, Radius.circular(math.min(r.width, r.height) / 2)));
    case FlowShape.step:
      p.addRRect(RRect.fromRectAndRadius(
          r, Radius.circular(math.min(8, r.shortestSide / 4))));
    case FlowShape.sub:
      p.addRRect(RRect.fromRectAndRadius(
          r, Radius.circular(math.min(3, r.shortestSide / 6))));
    case FlowShape.decision:
      p
        ..moveTo(r.center.dx, r.top)
        ..lineTo(r.right, r.center.dy)
        ..lineTo(r.center.dx, r.bottom)
        ..lineTo(r.left, r.center.dy)
        ..close();
    case FlowShape.io:
      final k = _skew(r);
      p
        ..moveTo(r.left + k, r.top)
        ..lineTo(r.right, r.top)
        ..lineTo(r.right - k, r.bottom)
        ..lineTo(r.left, r.bottom)
        ..close();
    case FlowShape.document:
      final v = _wave(r), y = r.bottom - v, w = r.width;
      p
        ..moveTo(r.left, r.top)
        ..lineTo(r.right, r.top)
        ..lineTo(r.right, y)
        ..cubicTo(r.right - w * .2, y - v, r.right - w * .34, y - v,
            r.center.dx, y)
        ..cubicTo(r.left + w * .34, y + v, r.left + w * .2, y + v, r.left, y)
        ..close();
    case FlowShape.data:
      final e = _lid(r);
      p
        ..moveTo(r.left, r.top + e)
        ..arcToPoint(Offset(r.right, r.top + e),
            radius: Radius.elliptical(r.width / 2, e))
        ..lineTo(r.right, r.bottom - e)
        ..arcToPoint(Offset(r.left, r.bottom - e),
            radius: Radius.elliptical(r.width / 2, e))
        ..close();
    case FlowShape.jump || FlowShape.ellipse:
      p.addOval(r);
    case FlowShape.entity || FlowShape.frame:
      p.addRRect(RRect.fromRectAndRadius(
          r, Radius.circular(math.min(6, r.shortestSide / 4))));
    case FlowShape.words:
      p.addRect(r);
  }
  return p;
}

/// Lines inside the outline, stroked only. Null for most.
Path? flowInnerLines(FlowShape s, Rect r) {
  switch (s) {
    case FlowShape.data:
      final e = _lid(r);
      return Path()
        ..moveTo(r.left, r.top + e)
        ..arcToPoint(Offset(r.right, r.top + e),
            radius: Radius.elliptical(r.width / 2, e), clockwise: false);
    case FlowShape.sub:
      final k = _skew(r) * .8;
      return Path()
        ..moveTo(r.left + k, r.top)
        ..lineTo(r.left + k, r.bottom)
        ..moveTo(r.right - k, r.top)
        ..lineTo(r.right - k, r.bottom);
    case FlowShape.entity:
      // Only a name, with nothing under it to keep apart.
      if (r.height < kFlowEntityHead * 1.7) return null;
      final y = r.top + math.min(kFlowEntityHead, r.height * .52);
      return Path()
        ..moveTo(r.left, y)
        ..lineTo(r.right, y);
    default:
      return null;
  }
}

/// Where an arrow meets [side] of the shape: on its line, not on the box
/// round it.
Offset flowAnchor(FlowShape s, Rect r, FlowSide side) {
  final p = switch (side) {
    FlowSide.top => r.topCenter,
    FlowSide.right => r.centerRight,
    FlowSide.bottom => r.bottomCenter,
    FlowSide.left => r.centerLeft,
  };
  return switch ((s, side)) {
    (FlowShape.io, FlowSide.left) => p.translate(_skew(r) / 2, 0),
    (FlowShape.io, FlowSide.right) => p.translate(-_skew(r) / 2, 0),
    (FlowShape.document, FlowSide.bottom) => p.translate(0, -_wave(r)),
    _ => p,
  };
}

/// How far down an entity's name is ruled off from what is under it: a line of
/// a shape's words with room either side.
const double kFlowEntityHead = 25;

/// How wide the words may be in a shape [w] wide.
double flowTextWidth(FlowShape s, double w) => math.max(
    24,
    switch (s) {
      FlowShape.decision => w * .6,
      FlowShape.jump || FlowShape.ellipse => w * .76,
      FlowShape.start => w - 28,
      FlowShape.io || FlowShape.sub => w - 2 * math.min(16, w * .14) - 12,
      _ => w - 20,
    });

/// The room either side of a line of words in the middle of a shape.
const double kFlowLineEnds = 3;

/// How tall the shape has to be to hold words [textH] tall. A shape grows to
/// fit what is written in it, and never cuts it off.
double flowHeightFor(FlowShape s, double textH) => switch (s) {
      FlowShape.decision => textH / .4,
      FlowShape.jump || FlowShape.ellipse => textH / .64,
      FlowShape.document => (textH + 14) / .74,
      FlowShape.data => (textH + 12) / .6,
      _ => textH + 14,
    };

/// Whether the words start at the shape's top and left, as a list does.
bool flowTextFromTop(FlowShape s) =>
    s == FlowShape.entity || s == FlowShape.frame;

/// Whether anything is seen of the shape but what is in it.
bool flowHasOutline(FlowShape s) => s != FlowShape.words;

/// Whether what is behind the shape shows through it.
bool flowIsHollow(FlowShape s) => s == FlowShape.words || s == FlowShape.frame;

/// What [frame] has in it: every box wholly inside, and the arrows among them.
Iterable<Block> inFrame(Block frame, Iterable<Block> page) {
  final r = flowRectOf(frame).inflate(1);
  return page.where((b) =>
      b.id != frame.id &&
      b.type != BlockType.connector &&
      r.contains(Offset(b.x, b.y)) &&
      r.contains(Offset(b.x + b.w, b.y + (b.h ?? 0))));
}

/// How far the words sit from the middle: a document's are above its wave, a
/// drum's below its lid.
double flowTextShift(FlowShape s, double w, double h) {
  final r = Rect.fromLTWH(0, 0, w, h);
  return switch (s) {
    FlowShape.document => -_wave(r) / 2,
    FlowShape.data => _lid(r) / 2,
    _ => 0,
  };
}

// ── Arrows ───────────────────────────────────────────────────────────────

/// How far an arrow runs straight out of a shape before it may turn.
const double _stub = 20;

/// The triangle at an arrow's end.
const double kFlowHead = 9;

/// A drawn arrow.
class FlowPath {
  FlowPath._(this.points, this.route, this.fromSide, this.toSide);

  /// The line as a run of points. A curve is sampled, so everything that
  /// measures (hit-testing, bounds, the label's place) reads this alone.
  final List<Offset> points;
  final FlowRoute route;
  final FlowSide? fromSide, toSide;

  Offset get start => points.first;
  Offset get end => points.last;

  /// The way the line is going as it arrives, and as it would leave backwards.
  Offset get endDirection => _dir(_near(points.reversed), points.last);
  Offset get startDirection => _dir(_near(points), points.first);

  /// The first of [run] far enough from its start to say which way it goes: a
  /// curve's own points are close together.
  static Offset _near(Iterable<Offset> run) => run.skip(1).firstWhere(
      (p) => (p - run.first).distance > 4,
      orElse: () => run.elementAt(1));

  static Offset _dir(Offset a, Offset b) {
    final d = b - a;
    return d.distance == 0 ? const Offset(0, 1) : d / d.distance;
  }

  late final Rect bounds = () {
    var r = Rect.fromPoints(points.first, points.first);
    for (final p in points.skip(1)) {
      r = r.expandToInclude(Rect.fromPoints(p, p));
    }
    // A straight run has no area at all, and nothing without area can be
    // caught by a marquee or kept by the culling.
    return r.inflate(6);
  }();

  /// Half way along: where the words sit.
  late final Offset middle = along(.5);

  /// The point [t] of the way along, from 0 at the start to 1.
  Offset along(double t) {
    var total = 0.0;
    for (var i = 1; i < points.length; i++) {
      total += (points[i] - points[i - 1]).distance;
    }
    var left = total * t;
    for (var i = 1; i < points.length; i++) {
      final d = (points[i] - points[i - 1]).distance;
      if (d >= left && d > 0) {
        return Offset.lerp(points[i - 1], points[i], left / d)!;
      }
      left -= d;
    }
    return points.last;
  }

  double distanceTo(Offset p) {
    var best = double.infinity;
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1], ab = points[i] - a;
      final l2 = ab.distanceSquared;
      final t = l2 == 0
          ? 0.0
          : (((p - a).dx * ab.dx + (p - a).dy * ab.dy) / l2).clamp(0.0, 1.0);
      best = math.min(best, (p - (a + ab * t)).distance);
    }
    return best;
  }

  /// The line to stroke, pulled back under each head so that a thick line
  /// does not poke out past the point.
  Path line(FlowTips tips, {double? radius}) {
    var pts = _cut(points, tips.under(tips.start));
    pts = _cut(pts.reversed.toList(), tips.under(tips.end)).reversed.toList();
    final p = Path()..moveTo(pts.first.dx, pts.first.dy);
    if (route != FlowRoute.elbow || radius == 0) {
      for (final q in pts.skip(1)) {
        p.lineTo(q.dx, q.dy);
      }
      return p;
    }
    for (var i = 1; i < pts.length - 1; i++) {
      final c = pts[i];
      final a = pts[i - 1] - c, b = pts[i + 1] - c;
      final r = math.min(radius ?? 8.0, math.min(a.distance, b.distance) / 2);
      if (r <= 0) continue;
      final p0 = c + a / a.distance * r, p1 = c + b / b.distance * r;
      p
        ..lineTo(p0.dx, p0.dy)
        ..quadraticBezierTo(c.dx, c.dy, p1.dx, p1.dy);
    }
    p.lineTo(pts.last.dx, pts.last.dy);
    return p;
  }

  /// [pts] without the first [by] of them, where they are longer than that.
  static List<Offset> _cut(List<Offset> pts, double by) {
    if (by <= 0) return pts;
    var left = by;
    for (var i = 1; i < pts.length; i++) {
      final d = pts[i] - pts[i - 1];
      if (d.distance > left + 1) {
        return [pts[i - 1] + d / d.distance * left, ...pts.skip(i)];
      }
      left -= d.distance;
    }
    return pts;
  }
}

/// What an end is on, worked out: a shape on the page, or a point.
class FlowSpot {
  const FlowSpot.on(this.shape, Rect this.rect, [this.side, this._on])
      : _at = null;
  const FlowSpot.at(Offset at)
      : shape = FlowShape.step,
        rect = null,
        side = null,
        _on = null,
        _at = at;
  final FlowShape shape;
  final Rect? rect;
  final FlowSide? side;
  final Offset? _at;

  /// Where on the shape, as [FlowEnd.on] says it.
  final Offset? _on;

  Iterable<FlowSide> get _sides => rect == null
      ? const [FlowSide.top]
      : [
          if (side != null)
            side!
          else if (_on case final o?)
            FlowSide.nearest(o)
          else
            ...FlowSide.values
        ];

  Offset point(FlowSide s) => rect == null
      ? _at!
      : _on == null
          ? flowAnchor(shape, rect!, s)
          : rect!.topLeft +
              Offset(_on.dx * rect!.width, _on.dy * rect!.height);

  /// As much of the shape's box as every anchor is outside of: a slanted side
  /// or a wavy foot leaves its anchor inside the box itself.
  Rect? get _body {
    final r = rect;
    if (r == null) return null;
    final [t, e, b, l] = [
      for (final s in FlowSide.values) flowAnchor(shape, r, s)
    ];
    return Rect.fromLTRB(l.dx, t.dy, e.dx, b.dy);
  }

  /// The middle of something round that is met on whichever side.
  Offset? get _middle => rect == null ||
          side != null ||
          _on != null ||
          !const {FlowShape.jump, FlowShape.ellipse, FlowShape.start}.contains(shape)
      ? null
      : rect!.center;

  /// Where the line from its [_middle] to [to] comes out of it.
  Offset? _towards(Offset? to) {
    final c = _middle;
    if (c == null || to == null || to == c) return null;
    final d = to - c, r = rect!;
    if (shape == FlowShape.start && r.width > r.height) {
      // Flat along the top and the bottom, and round at the ends.
      final h = r.height / 2, flat = r.width / 2 - h;
      if (d.dy != 0 && (d.dx / d.dy).abs() * h <= flat) return c + d * (h / d.dy.abs());
      final u = d / d.distance, mid = Offset(d.dx.sign * flat, 0);
      final along = u.dx * mid.dx + u.dy * mid.dy;
      return c + u * (along + math.sqrt(math.max(0, along * along - flat * flat + h * h)));
    }
    final n = Offset(d.dx / r.width * 2, d.dy / r.height * 2).distance;
    return c + d / n;
  }

  /// Whether a line can come out of [s] a little to one side of its middle.
  bool _flat(FlowSide s) =>
      _on == null &&
      switch (shape) {
        FlowShape.step || FlowShape.sub || FlowShape.entity => true,
        FlowShape.frame || FlowShape.words => true,
        FlowShape.start || FlowShape.io => s.out.dx == 0,
        FlowShape.document => s != FlowSide.bottom,
        FlowShape.data => s.out.dy == 0,
        _ => false,
      };

  /// Null for a loose end, which a line may leave any way it likes.
  Offset? _out(FlowSide s) => rect == null ? null : s.out;
}

/// The arrow from [a] to [b] by way of [bends], which another app drew: points
/// from its start when its end was at [bends.to]. Null once a shape at either
/// end has been moved from where that was right for an arrow with corners,
/// which then finds its own way. Any other bends with them.
FlowPath? _bent(FlowSpot a, FlowSpot b, FlowRoute route,
    ({Offset to, List<Offset> at}) bends) {
  final sa = a._sides.first, sb = b._sides.first;
  final p0 = a.point(sa), p1 = b.point(sb);
  final off = (p1 - p0) - bends.to;
  if (route == FlowRoute.elbow && off.distance > 3) return null;
  final n = bends.at.length + 1;
  var pts = [
    p0,
    for (final (i, p) in bends.at.indexed) p0 + p + off * ((i + 1) / n),
    p1,
  ];
  if (route == FlowRoute.curve) pts = flowThrough(pts);
  return FlowPath._(pts, route, a.rect == null ? null : sa,
      b.rect == null ? null : sb);
}

/// A smooth line through [pts].
List<Offset> flowThrough(List<Offset> pts) {
  if (pts.length < 3) return pts;
  final each = math.max(2, math.min(16, 400 ~/ pts.length));
  final out = [pts.first];
  for (var i = 0; i + 1 < pts.length; i++) {
    final a = pts[math.max(0, i - 1)], b = pts[i], c = pts[i + 1];
    final d = pts[math.min(pts.length - 1, i + 2)];
    final c0 = b + (c - a) / 6, c1 = c - (d - b) / 6;
    for (var k = 1; k <= each; k++) {
      out.add(_cubic(b, c0, c1, c, k / each));
    }
  }
  return out;
}

/// `bends` as stored: `{"to": [x, y], "at": [[x, y], ...]}`.
({Offset to, List<Offset> at})? _bendsOf(Object? raw) {
  if (raw is! Map) return null;
  Offset? p(Object? v) => switch (v) {
        [final num x, final num y] when x.isFinite && y.isFinite =>
          Offset(x.toDouble(), y.toDouble()),
        _ => null,
      };
  final to = p(raw['to']), at = raw['at'];
  if (to == null || at is! List || at.length > 4000) return null;
  final pts = [for (final v in at) p(v)];
  return pts.contains(null) ? null : (to: to, at: pts.cast<Offset>());
}

/// [points], the whole of a line, as an arrow's `bends`.
Map<String, Object> flowBends(List<Offset> points) {
  List<double> n(Offset p) => [
        for (final v in [p.dx - points.first.dx, p.dy - points.first.dy])
          (v * 10).roundToDouble() / 10
      ];
  return {
    'to': n(points.last),
    'at': [for (final p in points.sublist(1, points.length - 1)) n(p)],
  };
}

/// The arrow from [a] to [b]. [avoid] is the other shapes on the page: the
/// line goes round them where it can.
FlowPath flowRoute(FlowSpot a, FlowSpot b, FlowRoute route,
    {List<Rect> avoid = const []}) {
  final ends = [
    if (a.rect != null) a.rect!,
    if (b.rect != null) b.rect!,
  ];
  final bodies = [
    if (a._body != null) a._body!,
    if (b._body != null) b._body!,
  ];
  // Which sides, by the elbow line's own reckoning whatever the style: it is
  // what makes a straight arrow leave the side that faces the other shape.
  var best = double.infinity;
  // Two loose ends on one spot have no line worth scoring, so these must hold
  // something before the search as well as after it.
  var sa = a._sides.first, sb = b._sides.first;
  var pts = <Offset>[];
  for (final x in a._sides) {
    for (final y in b._sides) {
      final (p, cost) = _elbow(
          a.point(x), a._out(x), b.point(y), b._out(y), ends, bodies, const []);
      if (cost < best - .01) {
        best = cost;
        sa = x;
        sb = y;
        pts = p;
      }
    }
  }
  final p0 = a.point(sa), p1 = b.point(sb);
  switch (route) {
    case FlowRoute.straight:
      // Something round is met on the line from middle to middle.
      final m0 = a._middle ?? b._middle, m1 = b._middle ?? a._middle;
      pts = [
        a._towards(m1 == a._middle ? p1 : m1) ?? p0,
        b._towards(m0 == b._middle ? p0 : m0) ?? p1,
      ];
    case FlowRoute.curve:
      final reach = math.max(36.0, (p1 - p0).distance * .4);
      final straight =
          (p1 - p0).distance == 0 ? Offset.zero : (p1 - p0) / (p1 - p0).distance;
      final c0 = p0 + (a._out(sa) ?? straight) * reach;
      final c1 = p1 + (b._out(sb) ?? -straight) * reach;
      pts = [
        for (var i = 0; i <= 24; i++) _cubic(p0, c0, c1, p1, i / 24),
      ];
    case FlowRoute.elbow:
      final area = ends.fold(Rect.fromPoints(p0, p1), (r, e) => r.expandToInclude(e)).inflate(60);
      final near = [
        for (final r in avoid)
          if (r.overlaps(area) && !ends.contains(r)) r
      ];
      if (near.any((r) => flowCrosses(pts, r))) {
        pts = _elbow(p0, a._out(sa), p1, b._out(sb), ends, bodies, near).$1;
      } else {
        pts = _level(a, sa, b, sb, p0, p1) ?? pts;
      }
  }
  if (pts.length < 2) pts = [p0, p1];
  return FlowPath._(pts, route, a.rect == null ? null : sa,
      b.rect == null ? null : sb);
}

Offset _cubic(Offset a, Offset b, Offset c, Offset d, double t) {
  final u = 1 - t;
  return a * (u * u * u) + b * (3 * u * u * t) + c * (3 * u * t * t) + d * (t * t * t);
}

/// How far out of line two shapes can be and still have one straight arrow
/// between them: it comes out of one of them a little off the middle.
const double kFlowLevel = 9;

/// The one straight line from [a] to [b], where they are all but level.
List<Offset>? _level(FlowSpot a, FlowSide sa, FlowSpot b, FlowSide sb,
    Offset p0, Offset p1) {
  if (a.rect == null || b.rect == null || sb != sa.opposite) return null;
  final across = sa.out.dx != 0;
  final ahead = across ? (p1.dx - p0.dx) * sa.out.dx : (p1.dy - p0.dy) * sa.out.dy;
  final off = across ? p1.dy - p0.dy : p1.dx - p0.dx;
  if (ahead <= 0 || off == 0 || off.abs() > kFlowLevel) return null;
  final by = across ? Offset(0, off) : Offset(off, 0);
  bool room(FlowSpot s) =>
      (across ? s.rect!.height : s.rect!.width) / 2 - 8 > off.abs();
  if (a._flat(sa) && room(a)) return [p0 + by, p1];
  if (b._flat(sb) && room(b)) return [p0, p1 - by];
  return null;
}

/// Does the run of straight pieces [pts] pass through the inside of [r]?
bool flowCrosses(List<Offset> pts, Rect r) {
  final box = r.deflate(1);
  for (var i = 1; i < pts.length; i++) {
    final s = Rect.fromPoints(pts[i - 1], pts[i]);
    if (s.left < box.right &&
        s.right > box.left &&
        s.top < box.bottom &&
        s.bottom > box.top) {
      return true;
    }
  }
  return false;
}

/// The best line of level and upright pieces, and how good it is.
///
/// A handful of candidate lanes rather than a search over a grid: half way
/// between the two ends, and just outside each shape. Every candidate is
/// scored by its length, its corners and what it runs through, so "as short
/// and as straight as it can be" is one number and the same shapes always
/// give the same line.
(List<Offset>, double) _elbow(Offset p0, Offset? d0, Offset p1, Offset? d1,
    List<Rect> ends, List<Rect> bodies, List<Rect> avoid) {
  final s = p0 + (d0 ?? Offset.zero) * _stub;
  final e = p1 + (d1 ?? Offset.zero) * _stub;
  final xs = {(p0.dx + p1.dx) / 2, s.dx, e.dx};
  final ys = {(p0.dy + p1.dy) / 2, s.dy, e.dy};
  for (final r in [...ends, ...avoid]) {
    xs.addAll([r.left - _stub, r.right + _stub]);
    ys.addAll([r.top - _stub, r.bottom + _stub]);
  }
  // Half way across the gap between two shapes, which is not half way between
  // the two ends when a shape is entered from the side.
  if (ends.length == 2) {
    final a = ends[0], b = ends[1];
    if (a.right < b.left) xs.add((a.right + b.left) / 2);
    if (b.right < a.left) xs.add((b.right + a.left) / 2);
    if (a.bottom < b.top) ys.add((a.bottom + b.top) / 2);
    if (b.bottom < a.top) ys.add((b.bottom + a.top) / 2);
  }

  List<Offset>? best;
  var bestCost = double.infinity;
  void consider(List<Offset> raw) {
    final pts = _tidy(raw);
    if (pts.length < 2) return;
    var cost = 0.0;
    for (var i = 1; i < pts.length; i++) {
      cost += (pts[i] - pts[i - 1]).distance;
    }
    if (cost >= bestCost) return;
    cost += (pts.length - 2) * 30;
    // It must leave outwards and arrive inwards, and never double back.
    double along(Offset a, Offset b) => a.dx * b.dx + a.dy * b.dy;
    if (d0 != null && along(pts[1] - pts[0], d0) <= 0) cost += 4000;
    if (d1 != null && along(pts[pts.length - 2] - pts.last, d1) <= 0) {
      cost += 4000;
    }
    for (var i = 2; i < pts.length; i++) {
      if (along(pts[i] - pts[i - 1], pts[i - 1] - pts[i - 2]) < 0) cost += 4000;
    }
    for (final r in bodies) {
      if (flowCrosses(pts, r)) cost += 2000;
    }
    for (final r in avoid) {
      if (flowCrosses(pts, r)) cost += 400;
    }
    if (cost < bestCost) {
      bestCost = cost;
      best = pts;
    }
  }

  // Straight from end to end, turning wherever suits...
  consider([p0, Offset(p1.dx, p0.dy), p1]);
  consider([p0, Offset(p0.dx, p1.dy), p1]);
  for (final x in xs) {
    consider([p0, Offset(x, p0.dy), Offset(x, p1.dy), p1]);
  }
  for (final y in ys) {
    consider([p0, Offset(p0.dx, y), Offset(p1.dx, y), p1]);
  }
  // ...and out of each shape a little way first, to go round.
  consider([p0, s, Offset(e.dx, s.dy), e, p1]);
  consider([p0, s, Offset(s.dx, e.dy), e, p1]);
  for (final x in xs) {
    consider([p0, s, Offset(x, s.dy), Offset(x, e.dy), e, p1]);
  }
  for (final y in ys) {
    consider([p0, s, Offset(s.dx, y), Offset(e.dx, y), e, p1]);
  }
  return (best ?? [p0, p1], bestCost);
}

/// Without repeated points, or points in the middle of a straight run.
List<Offset> _tidy(List<Offset> raw) {
  final out = <Offset>[];
  for (final p in raw) {
    if (out.isNotEmpty && (out.last - p).distance < .5) continue;
    if (out.length >= 2) {
      final a = out[out.length - 2], b = out.last;
      final u = b - a, v = p - b;
      if ((u.dx * v.dy - u.dy * v.dx).abs() < .01 &&
          u.dx * v.dx + u.dy * v.dy > 0) {
        out.last = p;
        continue;
      }
    }
    out.add(p);
  }
  return out;
}

/// The shapes on a page and the arrows between them, worked out once and kept
/// while nothing has moved.
class FlowScene {
  FlowScene._(this._shapes, this._gates);

  /// The scene for [blocks], where [rectOf] says where a shape is right now
  /// (part way through a drag, say). [was] is handed back while it still
  /// holds, and otherwise passes on every arrow nothing has moved near.
  factory FlowScene.of(Iterable<Block> blocks, Rect Function(Block) rectOf,
      {FlowScene? was}) {
    if (was != null && was._holdsFor(blocks, rectOf)) return was;
    final next = FlowScene._({
      for (final b in blocks)
        if (b.type == BlockType.shape) b.id: (FlowShape.ofBlock(b), rectOf(b)),
    }, {
      for (final b in blocks)
        if (b.type == BlockType.shape && b.content['symbol'] != null)
          if (FlowPart.of(b) case final part? when part.isGate) b.id: (part, b),
    });
    if (was != null) next._keep(was);
    return next;
  }

  final Map<String, (FlowShape, Rect)> _shapes;

  /// The logic gates among them, read when asked: a gate can be given another
  /// colour without anything having moved.
  final Map<String, (FlowPart, Block)> _gates;
  final Map<String, (Object, FlowPath)> _paths = {};
  late final List<Rect> _rects = [
    for (final s in _shapes.values)
      // An arrow goes in and out of a frame.
      if (s.$1 != FlowShape.frame) s.$2
  ];

  bool _holdsFor(Iterable<Block> blocks, Rect Function(Block) rectOf) {
    var n = 0;
    for (final b in blocks) {
      if (b.type != BlockType.shape) continue;
      final s = _shapes[b.id];
      if (s == null || s.$1 != FlowShape.ofBlock(b) || s.$2 != rectOf(b)) {
        return false;
      }
      final gate = _gates[b.id];
      if (gate == null
          ? b.content['symbol'] != null && (FlowPart.of(b)?.isGate ?? false)
          : !identical(gate.$2, b) || FlowPart.of(b) != gate.$1) {
        return false;
      }
      n++;
    }
    return n == _shapes.length;
  }

  void _keep(FlowScene was) {
    final moved = <Rect>[
      for (final e in was._shapes.entries)
        if (_shapes[e.key] != e.value) e.value.$2,
      for (final e in _shapes.entries)
        if (was._shapes[e.key] != e.value) e.value.$2,
    ];
    for (final e in was._paths.entries) {
      final near = e.value.$2.bounds.inflate(120);
      if (!moved.any(near.overlaps)) _paths[e.key] = e.value;
    }
  }

  bool has(String? id) => _shapes.containsKey(id);

  /// How the arrow [c] looks among these shapes. One out of a logic gate has
  /// the gate's colour all the way along, so it can be followed to where it
  /// ends. One that joins two ways out belongs to neither.
  ArrowLook lookOf(Block c) {
    if (_gates.isEmpty) return ArrowLook.of(c);
    Block? out(FlowEnd e, {required bool first}) => switch (_gates[e.id]) {
          (final part, final b) when part.isWayOut(e, first: first)! => b,
          _ => null,
        };
    final a = out(flowFrom(c), first: true), b = out(flowTo(c), first: false);
    final gate = a == null || b == null ? a ?? b : null;
    return ArrowLook.of(c, gate: gate == null ? null : FlowLook.of(gate));
  }

  FlowSpot spotOf(FlowEnd e, [Offset shift = Offset.zero]) {
    final s = _shapes[e.id];
    return s == null
        ? FlowSpot.at(e.at + shift)
        : FlowSpot.on(s.$1, s.$2, e.side, e.on);
  }

  /// [shift] is how far a drag has carried the arrow itself, which moves its
  /// loose ends.
  FlowPath pathOf(Block c, [Offset shift = Offset.zero]) {
    final from = flowFrom(c), to = flowTo(c);
    final route = FlowRoute.of(c.content['route']);
    final key = (
      from.id, from.side, from.at, from.on, //
      to.id, to.side, to.at, to.on, c.content['bends'], //
      _shapes[from.id], _shapes[to.id], route, shift, //
    );
    final hit = _paths[c.id];
    if (hit != null && hit.$1 == key) return hit.$2;
    final a = spotOf(from, shift), b = spotOf(to, shift);
    final bends = _bendsOf(c.content['bends']);
    final path = (bends == null ? null : _bent(a, b, route, bends)) ??
        flowRoute(a, b, route, avoid: _rects);
    _paths[c.id] = (key, path);
    return path;
  }

  /// The arrows on each side of [shapeId] among [blocks].
  Set<FlowSide> usedSides(String shapeId, Iterable<Block> blocks) => {
        for (final c in blocks)
          if (flowTouches(c, shapeId)) ...[
            if (flowFrom(c).id == shapeId && pathOf(c).fromSide != null)
              pathOf(c).fromSide!,
            if (flowTo(c).id == shapeId && pathOf(c).toSide != null)
              pathOf(c).toSide!,
          ]
      };
}

/// Where a line from the middle of [r] going [towards] comes out of [outline],
/// as [FlowEnd.on] says it.
Offset flowOutlineOn(Path outline, Rect r, Offset towards) {
  final way = towards / towards.distance;
  var inside = 0.0, past = r.longestSide;
  for (var i = 0; i < 24; i++) {
    final t = (inside + past) / 2;
    outline.contains(r.center + way * t) ? inside = t : past = t;
  }
  final at = r.center + way * inside - r.topLeft;
  return Offset(at.dx / r.width, at.dy / r.height);
}

/// Copies of a page's arrows framed by where they run, among its other
/// [blocks] as they are: for anything that lays a page out from its boxes.
List<Block> withFramedArrows(List<Block> blocks) {
  if (!blocks.any((b) => b.type == BlockType.connector)) return blocks;
  final scene = flowSceneOf(blocks);
  return [
    for (final b in blocks)
      b.type == BlockType.connector
          ? framedArrow(Block.fromJson(b.toJson()), scene.pathOf(b))
          : b
  ];
}

/// The scene of a page nobody is drawing on: every shape where it is stored.
FlowScene flowSceneOf(Iterable<Block> blocks, {FlowScene? was}) =>
    FlowScene.of(blocks, flowRectOf, was: was);

final _pictureFirst =
    RegExp(r'^\s*!\[[^\]]*\]\(sha256:([0-9a-f]+)(?: =(\d+)x(\d+))?\)');

/// The picture [b] shows over its words, how big, and those words. A size of
/// null is the picture's own.
({String hash, Size? size, String words})? flowPictureIn(Block b) {
  final t = '${b.content['text'] ?? ''}', m = _pictureFirst.firstMatch(t);
  if (m == null) return null;
  final w = m.group(2);
  return (
    hash: m.group(1)!,
    size: w == null
        ? null
        : Size(double.parse(w), double.parse(m.group(3)!)),
    words: t.substring(m.end).trim()
  );
}

Rect flowRectOf(Block b) => Rect.fromLTWH(
    b.x, b.y, b.w, b.h ?? FlowShape.ofBlock(b).size.height);

/// Shapes from another tool can have their words, their icon and their lines
/// as shapes of their own, in one group. What each shape of [shapes] says with
/// those, as plain words, and which shape each of them is part of.
({Map<String, String> said, Map<String, String> partOf}) flowParts(
    Iterable<Block> shapes) {
  String own(Block b) {
    final t = flowPictureIn(b)?.words ?? '${b.content['text'] ?? ''}';
    return [
      for (final l in plainTextOf(t).trim().split('\n'))
        if (!RegExp(r'^\s*-{3,}\s*$').hasMatch(l)) l
    ].join('\n');
  }

  double area(Block b) => b.w * (b.h ?? 0);
  final said = {for (final b in shapes) b.id: own(b)};
  final partOf = <String, String>{};
  final groups = <String, List<Block>>{};
  for (final b in shapes) {
    if (b.groupId != null) (groups[b.groupId!] ??= []).add(b);
  }
  for (final all in groups.values) {
    final blank = [for (final b in all) if (said[b.id]!.isEmpty) b]
      ..sort((a, b) => area(b).compareTo(area(a)));
    if (blank.isEmpty) continue;
    final main = blank.first, r = flowRectOf(main);
    // Its name can be just under it, as an icon's is.
    final parts = [
      for (final b in all)
        if (b.id != main.id &&
            (said[b.id]!.isEmpty
                ? r.contains(flowRectOf(b).center)
                : FlowShape.ofBlock(b) == FlowShape.words &&
                    r.inflate(40).contains(flowRectOf(b).center)))
          b
    ]..sort((a, b) => a.y.compareTo(b.y));
    for (final b in parts) {
      partOf[b.id] = main.id;
    }
    said[main.id] = [
      for (final b in parts)
        if (said[b.id]!.isNotEmpty) said[b.id]!
    ].join('\n');
  }
  return (said: said, partOf: partOf);
}

/// The page's flowchart as [Mermaid](https://mermaid.js.org), which GitHub,
/// Obsidian and others draw. Null for a page without one.
///
/// Only shapes and joins every version of Mermaid knows: a reader that meets
/// one it does not know refuses the whole chart, words and all.
String? flowToMermaid(List<Block> blocks) {
  final every = [for (final b in blocks) if (b.type == BlockType.shape) b];
  final (:said, :partOf) = flowParts(every);
  final shapes = [for (final b in every) if (!partOf.containsKey(b.id)) b]
    ..sort((a, b) {
      final dy = a.y.compareTo(b.y);
      return dy != 0 ? dy : a.x.compareTo(b.x);
    });
  final arrows = [
    for (final b in blocks)
      if (b.type == BlockType.connector) b
  ];
  if (shapes.isEmpty && arrows.isEmpty) return null;

  String words(Block b) {
    final t = (said[b.id] ?? plainTextOf('${b.content['text'] ?? ''}').trim())
        .replaceAll('&', '&amp;')
        .replaceAll('"', '&quot;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('`', '&#96;')
        .replaceAll('\n', '<br/>');
    return t;
  }

  var area = Rect.zero;
  for (final (i, s) in shapes.indexed) {
    final r = flowRectOf(s);
    area = i == 0 ? r : area.expandToInclude(r);
  }
  final out = StringBuffer(
      'flowchart ${area.width > area.height * 1.5 ? 'LR' : 'TD'}\n');
  final names = <String, String>{};
  // What is in a frame is written in it, smallest frame first to claim it.
  final within = <String, String>{};
  final frames = [
    for (final s in shapes) if (FlowShape.ofBlock(s) == FlowShape.frame) s
  ]..sort((a, b) => (a.w * (a.h ?? 0)).compareTo(b.w * (b.h ?? 0)));
  for (final f in frames) {
    for (final b in inFrame(f, shapes)) {
      within.putIfAbsent(b.id, () => f.id);
    }
  }
  void write(String? frame, String gap) {
    for (final s in shapes) {
      if (within[s.id] != frame) continue;
      final n = names[s.id] = 'n${names.length + 1}';
      final w = words(s), t = '"${w.isEmpty ? ' ' : w}"';
      if (within.containsValue(s.id)) {
        out.writeln('${gap}subgraph $n [$t]');
        write(s.id, '$gap  ');
        out.writeln('${gap}end');
        continue;
      }
      out.writeln('$gap$n${switch (FlowShape.ofBlock(s)) {
        FlowShape.start => '([$t])',
        FlowShape.step || FlowShape.document => '[$t]',
        FlowShape.decision => '{$t}',
        FlowShape.io => '[/$t/]',
        FlowShape.data => '[($t)]',
        FlowShape.sub => '[[$t]]',
        FlowShape.jump || FlowShape.ellipse => '(($t))',
        FlowShape.entity || FlowShape.words || FlowShape.frame => '[$t]',
      }}');
    }
  }

  write(null, '  ');
  var loose = 0;
  for (final c in arrows) {
    String end(FlowEnd e) => names[partOf[e.id] ?? e.id] ?? 'x${++loose}[" "]';
    final dash = c.content['dash'] == true;
    final join = switch (FlowHeads.of(c.content['heads'])) {
      FlowHeads.end => dash ? '-.->' : '-->',
      FlowHeads.both => dash ? '<-.->' : '<-->',
      FlowHeads.none || FlowHeads.many => dash ? '-.-' : '---',
    };
    final w = words(c);
    out.writeln('  ${end(flowFrom(c))} $join'
        '${w.isEmpty ? '' : '|"$w"|'} ${end(flowTo(c))}');
  }
  return out.toString();
}
