/// Stretching, resizing and turning a selection of drawings.
///
/// The maths is here, pure, so it can be tested without a canvas; the handles
/// that drive it are in `ink_handles.dart`.
///
/// Every update is made from a snapshot taken when the drag began, never from
/// the previous update, so many small moves cannot add up to drift, and a drag
/// that returns to where it started puts the drawing back exactly.
library;

import 'dart:math' as math;
import 'dart:ui' show Offset, Rect;

import '../ink/ink_storage.dart';
import '../model/models.dart';
import '../state/app_state.dart';
import 'ink_ops.dart';

typedef PointMap = Offset Function(Offset p);

/// What a resize drag makes of the selection: scale about [anchor].
class InkScale {
  const InkScale(this.anchor, this.sx, this.sy);
  final Offset anchor;
  final double sx, sy;

  Offset map(Offset p) =>
      Offset(anchor.dx + (p.dx - anchor.dx) * sx, anchor.dy + (p.dy - anchor.dy) * sy);
}

const double kMinInkScale = 0.05;
const double kMaxInkScale = 50;

double _clampScale(double s) =>
    s.isFinite ? s.clamp(kMinInkScale, kMaxInkScale).toDouble() : 1.0;

/// A corner dragged by [delta] (page units, from where it was grabbed).
///
/// [hx] and [hy] say which corner: -1 left or top, +1 right or bottom.
/// The corner keeps the proportions unless [free] (Shift). With [fromCentre]
/// (Alt) the opposite corner moves the other way, so the centre stays put and
/// the same drag changes the size twice as much.
InkScale cornerScale({
  required Rect start,
  required int hx,
  required int hy,
  required Offset delta,
  required bool free,
  required bool fromCentre,
}) {
  final ow = math.max(start.width, 1.0), oh = math.max(start.height, 1.0);
  final k = fromCentre ? 2.0 : 1.0;
  var sx = _clampScale((ow + hx * delta.dx * k) / ow);
  var sy = _clampScale((oh + hy * delta.dy * k) / oh);
  if (!free) {
    // Follow whichever direction the pointer has moved further, in
    // proportion, so a drag along one axis still resizes.
    final s = (sx - 1).abs() >= (sy - 1).abs() ? sx : sy;
    sx = s;
    sy = s;
  }
  final anchor = fromCentre
      ? start.center
      : Offset(hx > 0 ? start.left : start.right,
          hy > 0 ? start.top : start.bottom);
  return InkScale(anchor, sx, sy);
}

/// A side dragged by [delta]: one direction only. [hx] is -1/+1 for the left
/// or right side (and [hy] is 0), or the other way round for top and bottom.
InkScale sideScale({
  required Rect start,
  required int hx,
  required int hy,
  required Offset delta,
  required bool fromCentre,
}) {
  final ow = math.max(start.width, 1.0), oh = math.max(start.height, 1.0);
  final k = fromCentre ? 2.0 : 1.0;
  final sx = hx == 0 ? 1.0 : _clampScale((ow + hx * delta.dx * k) / ow);
  final sy = hy == 0 ? 1.0 : _clampScale((oh + hy * delta.dy * k) / oh);
  final anchor = fromCentre
      ? start.center
      : Offset(hx > 0 ? start.left : (hx < 0 ? start.right : start.center.dx),
          hy > 0 ? start.top : (hy < 0 ? start.bottom : start.center.dy));
  return InkScale(anchor, sx, sy);
}

/// Alt (Option on a Mac) means "from the centre". Ctrl is not used for
/// anything here, so Ctrl and Alt together mean the same as Alt alone. That is
/// also what Windows reports for AltGr (Ctrl plus Alt), so a keyboard with
/// AltGr behaves the same whichever Alt it has: nothing is typed during a drag.
bool fromCentreHeld({required bool alt, required bool ctrl}) => alt;

/// The turn, in radians within (-pi, pi], from the pointer's bearing at the
/// start to its bearing now, both seen from [centre]. [snap] rounds it to a
/// multiple of 15 degrees.
double turnBetween(Offset centre, Offset from, Offset to, {bool snap = false}) {
  var t = math.atan2(to.dy - centre.dy, to.dx - centre.dx) -
      math.atan2(from.dy - centre.dy, from.dx - centre.dx);
  while (t > math.pi) {
    t -= 2 * math.pi;
  }
  while (t <= -math.pi) {
    t += 2 * math.pi;
  }
  if (snap) {
    const step = math.pi / 12;
    t = (t / step).round() * step;
  }
  return t;
}

PointMap turnAbout(Offset centre, double radians) {
  final c = math.cos(radians), s = math.sin(radians);
  return (p) {
    final d = p - centre;
    return Offset(centre.dx + d.dx * c - d.dy * s, centre.dy + d.dx * s + d.dy * c);
  };
}

double _wrap(double a) {
  while (a > math.pi) {
    a -= 2 * math.pi;
  }
  while (a <= -math.pi) {
    a += 2 * math.pi;
  }
  return a;
}

Offset _rot(Offset d, double a) {
  final c = math.cos(a), s = math.sin(a);
  return Offset(d.dx * c - d.dy * s, d.dx * s + d.dy * c);
}

/// The selection's frame once it has been turned: a rectangle of [w] by [h]
/// about [centre] (page units), turned by [angle]. Strokes are always saved
/// already turned; this only remembers how far, so the frame can follow them
/// and the turn can be undone by turning back to 0.
///
/// It lives in each drawing's `content['turn']` as the angle, the frame's size
/// and its centre relative to the drawings' bounds. It is believed only while
/// every drawing carries the same note and the bounds still have the size they
/// had when it was written; anything else (a stroke added or erased, a drawing
/// left out) and the frame is simply the bounds again.
class OrientedFrame {
  const OrientedFrame(this.centre, this.w, this.h, this.angle);
  final Offset centre;
  final double w, h, angle;

  Rect get local => Rect.fromCenter(center: centre, width: w, height: h);

  Offset toLocal(Offset p) => centre + _rot(p - centre, -angle);
  Offset toPage(Offset q) => centre + _rot(q - centre, angle);

  /// The frame after a resize made in its own axes.
  OrientedFrame scaled(InkScale s) =>
      OrientedFrame(toPage(s.map(centre)), w * s.sx, h * s.sy, angle);

  /// Where a point goes under that resize.
  PointMap scaleMap(InkScale s) => (p) => toPage(s.map(toLocal(p)));

  OrientedFrame turnedBy(double t) =>
      OrientedFrame(centre, w, h, _wrap(angle + t));

  @override
  bool operator ==(Object other) =>
      other is OrientedFrame &&
      other.centre == centre &&
      other.w == w &&
      other.h == h &&
      other.angle == angle;

  @override
  int get hashCode => Object.hash(centre, w, h, angle);

  static Rect boundsOf(AppState app, List<Block> blocks) => blocks
      .map(app.blockRect)
      .reduce((a, b) => a.expandToInclude(b));

  static OrientedFrame of(AppState app, List<Block> blocks) {
    final u = boundsOf(app, blocks);
    final plain = OrientedFrame(u.center, u.width, u.height, 0);
    Map? first;
    for (final b in blocks) {
      final t = b.content['turn'];
      if (t is! Map) return plain;
      if (first == null) {
        first = t;
      } else if (!_same(first, t)) {
        return plain;
      }
    }
    final t = first;
    if (t == null) return plain;
    double n(String k) => (t[k] as num?)?.toDouble() ?? double.nan;
    final a = n('a'), w = n('w'), h = n('h');
    final ox = n('ox'), oy = n('oy'), bw = n('bw'), bh = n('bh');
    if ([a, w, h, ox, oy, bw, bh].any((v) => !v.isFinite) ||
        a == 0 ||
        (u.width - bw).abs() > 1 ||
        (u.height - bh).abs() > 1) {
      return plain;
    }
    return OrientedFrame(u.topLeft + Offset(ox, oy), w, h, a);
  }

  static bool _same(Map a, Map b) {
    for (final k in const ['a', 'w', 'h', 'ox', 'oy', 'bw', 'bh']) {
      if (a[k] != b[k]) return false;
    }
    return true;
  }

  /// Note this frame on [blocks] (or clear the note when it is not turned).
  /// [bounds] are the drawings' bounds as they now are.
  void write(List<Block> blocks, Rect bounds) {
    for (final b in blocks) {
      if (angle == 0) {
        b.content.remove('turn');
      } else {
        b.content['turn'] = {
          'a': angle,
          'w': w,
          'h': h,
          'ox': centre.dx - bounds.left,
          'oy': centre.dy - bounds.top,
          'bw': bounds.width,
          'bh': bounds.height,
        };
      }
    }
  }
}

/// The drawings being changed, as they were when the drag began.
class InkTransformSession {
  InkTransformSession(this.app, this.blocks)
      : _original = {
          for (final b in blocks) b.id: _copy(b),
        },
        frame = OrientedFrame.of(app, blocks) {
    start = frame.local;
  }

  final AppState app;
  final List<Block> blocks;

  /// The frame as it was when the drag began.
  final OrientedFrame frame;
  late final Rect start;
  final Map<String, List<Map<String, dynamic>>> _original;

  static List<Map<String, dynamic>> _copy(Block b) => [
        for (final sj in InkStorage.strokesOf(b.content))
          {
            for (final e in (sj as Map).entries)
              e.key as String: e.value is List
                  ? List<dynamic>.of(e.value as List)
                  : e.value,
          },
      ];

  /// Write every point of the snapshot through [map].
  ///
  /// [next] is the frame afterwards; leave it out for a change that leaves
  /// the drawings upright.
  void apply(PointMap map, {OrientedFrame? next}) {
    for (final b in blocks) {
      final out = <Map<String, dynamic>>[];
      for (final s in _original[b.id]!) {
        final xs = s['x'], ys = s['y'];
        if (xs is! List || ys is! List) {
          out.add(s);
          continue;
        }
        final n = math.min(xs.length, ys.length);
        final nx = List<double>.filled(xs.length, 0),
            ny = List<double>.filled(ys.length, 0);
        for (var i = 0; i < n; i++) {
          final q = map(Offset((xs[i] as num).toDouble(), (ys[i] as num).toDouble()));
          nx[i] = q.dx;
          ny[i] = q.dy;
        }
        out.add({...s, 'x': nx, 'y': ny});
      }
      b.content['strokes'] = out;
      refitInkBounds(b);
    }
    final bounds = OrientedFrame.boundsOf(app, blocks);
    (next ?? OrientedFrame(bounds.center, bounds.width, bounds.height, 0))
        .write(blocks, bounds);
    for (final b in blocks) {
      final was = b.updatedAt;
      app.updateBlock(b);
      // Two updates inside one millisecond must still count as two, or the
      // painter keeps the earlier strokes.
      if (b.updatedAt <= was) b.updatedAt = was + 1;
    }
  }
}
