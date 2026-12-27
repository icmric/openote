/// One outline on its way to being another: how a shape looks for the moment
/// after it has been changed for a different one.
library;

import 'dart:math' as math;
import 'dart:ui';

/// Between two outlines that are each one closed line. Null where one of them
/// is not, such as a resistor on its wire: those fade across instead.
class FlowMorph {
  FlowMorph._(this._a, this._b);
  final List<Offset> _a, _b;

  static const _n = 96;

  static FlowMorph? between(Path a, Path b) {
    final pa = _points(a), pb = _points(b);
    return pa == null || pb == null ? null : FlowMorph._(pa, pb);
  }

  Path at(double t) => Path()
    ..addPolygon(
        [for (var i = 0; i < _n; i++) Offset.lerp(_a[i], _b[i], t)!], true);

  /// Round [p] from its top, clockwise.
  static List<Offset>? _points(Path p) {
    final runs = p.computeMetrics().take(2).toList();
    if (runs.length != 1 || !runs.single.isClosed) return null;
    final m = runs.single;
    var out = [
      for (var i = 0; i < _n; i++)
        m.getTangentForOffset(m.length * i / _n)!.position,
    ];
    var area = 0.0;
    for (var i = 0; i < _n; i++) {
      final q = out[i], r = out[(i + 1) % _n];
      area += q.dx * r.dy - r.dx * q.dy;
    }
    if (area < 0) out = out.reversed.toList();
    final c = p.getBounds().center;
    var first = 0, best = double.infinity;
    for (var i = 0; i < _n; i++) {
      final d = out[i] - c;
      final off = (math.atan2(d.dx, -d.dy)).abs();
      if (off < best) {
        best = off;
        first = i;
      }
    }
    return [...out.skip(first), ...out.take(first)];
  }
}
