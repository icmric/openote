/// A graph of an equation as a [Drawing]: one picture for the page, for paper
/// and for a saved file, as `chart_drawing.dart` is for a chart.
library;

import 'dart:math' as math;
import 'dart:ui';

import '../math/graph_plot.dart';
import 'drawing.dart';
import 'models.dart';

const double _figures = 9;

/// What [b] graphs, worked out for something [size] big. [dots] is how many
/// points along the curve are worth having. Null when its equation cannot be
/// graphed.
Plot? graphPlot(Block b, GraphSource source, Size size, {double dots = 2}) {
  if (!source.isOk) return null;
  final view = b.content['view'] == null
      ? initialViewFor(b.content['latex'] as String? ?? '')
      : GraphView.fromJson(b.content['view']);
  if (source.verticalAt != null) return Plot(pieces: const [], view: view);
  return plotFunction(source.fn!, view,
      samples: (size.width * dots).clamp(2, 4000).round(),
      fitY: b.content['fitY'] != false);
}

/// [b] drawn at [size], or null when there is nothing to draw.
Drawing? graphDrawing(Block b, Size size, {required Measure measure}) {
  final source = graphSourceFromLatex(b.content['latex'] as String? ?? '');
  final plot = graphPlot(b, source, size);
  return plot == null
      ? null
      : drawGraph(plot, size, verticalAt: source.verticalAt, measure: measure);
}

/// The grid, the axes with their numbers, and the curve cut at the edges.
Drawing drawGraph(Plot plot, Size size,
    {double? verticalAt, required Measure measure}) {
  final v = plot.view;
  if (!v.isSane || size.isEmpty) return Drawing(size, const []);
  double sx(double x) => (x - v.x0) / v.width * size.width;
  // y grows up in maths and down on a page. One flip, here.
  double sy(double y) => size.height - (y - v.y0) / v.height * size.height;

  final stepX = gridStep(v.width, target: math.max(3, size.width ~/ 90));
  final stepY = gridStep(v.height, target: math.max(3, size.height ~/ 60));
  final acrossAt = ticks(v.x0, v.x1, stepX).toList();
  final upAt = ticks(v.y0, v.y1, stepY).toList();
  void line(Path p, Offset a, Offset b) => p
    ..moveTo(a.dx, a.dy)
    ..lineTo(b.dx, b.dy);

  final grid = Path();
  for (final x in acrossAt) {
    line(grid, Offset(sx(x), 0), Offset(sx(x), size.height));
  }
  for (final y in upAt) {
    line(grid, Offset(0, sy(y)), Offset(size.width, sy(y)));
  }

  // Where they are, or along the edge when that is off to one side, so a
  // graph is never without them.
  final xAxis = sy(0).clamp(.5, size.height - .5).toDouble();
  final yAxis = sx(0).clamp(.5, size.width - .5).toDouble();
  final axes = Path();
  line(axes, Offset(0, xAxis), Offset(size.width, xAxis));
  line(axes, Offset(yAxis, 0), Offset(yAxis, size.height));

  final words = <Mark>[];
  void number(String t, double left, double top) {
    final wide = measure(t, _figures, false);
    words.add(WordMark(
        t,
        Offset(left.clamp(1, math.max(1, size.width - wide - 1)).toDouble(),
            top.clamp(0, math.max(0, size.height - 12)) + _figures / 2 + 1),
        size: _figures,
        align: -1,
        color: Tint.soft));
  }

  // The origin is left to the axes.
  for (final x in acrossAt) {
    if (x.abs() >= stepX / 1000) number(gridLabel(x, stepX), sx(x) + 2, xAxis + 2);
  }
  for (final y in upAt) {
    if (y.abs() < stepY / 1000) continue;
    final t = gridLabel(y, stepY);
    number(t, yAxis - 3 - measure(t, _figures, false), sy(y) + 1);
  }

  final curve = Path();
  if (verticalAt != null) {
    final x = sx(verticalAt);
    if (x >= 0 && x <= size.width) {
      line(curve, Offset(x, 0), Offset(x, size.height));
    }
  }
  final box = Offset.zero & size;
  for (final piece in plot.pieces) {
    Offset? pen;
    for (var k = 1; k < piece.length; k++) {
      final cut = _within(
          box,
          Offset(sx(piece[k - 1].dx), sy(piece[k - 1].dy)),
          Offset(sx(piece[k].dx), sy(piece[k].dy)));
      if (cut == null) continue;
      if (cut.$1 != pen) curve.moveTo(cut.$1.dx, cut.$1.dy);
      curve.lineTo(cut.$2.dx, cut.$2.dy);
      pen = cut.$2;
    }
  }

  return Drawing(size, [
    PathMark(grid, stroke: Tint.faint, width: 1),
    PathMark(axes, stroke: Tint.soft, width: 1.4),
    ...words,
    PathMark(curve, stroke: Tint.accent, width: 1.8),
  ]);
}

/// The part of the line from [a] to [b] that is inside [box], if any. A
/// drawing has no window of its own to cut it, on paper or in a file.
(Offset, Offset)? _within(Rect box, Offset a, Offset b) {
  final d = b - a;
  var from = 0.0, to = 1.0;
  for (final (along, room) in [
    (-d.dx, a.dx - box.left),
    (d.dx, box.right - a.dx),
    (-d.dy, a.dy - box.top),
    (d.dy, box.bottom - a.dy),
  ]) {
    if (along == 0) {
      if (room < 0) return null;
    } else if (along < 0) {
      from = math.max(from, room / along);
    } else {
      to = math.min(to, room / along);
    }
  }
  if (from > to) return null;
  return (from == 0 ? a : a + d * from, to == 1 ? b : a + d * to);
}
