/// The small pictures the Diagram window shows for charts, 76 by 46.
library;

import 'dart:math' as math;
import 'dart:ui';

import 'chart.dart';
import 'drawing.dart';

/// A picture of [kind]. Drawn by hand and not from numbers: a real chart this
/// small has no room for what makes it readable.
Drawing chartPicture(ChartKind kind) =>
    _made[kind] ??= Drawing(const Size(76, 46), _marks(kind));

final _made = <ChartKind, Drawing>{};

const _axes = _Joined([(8, 2), (8, 44), (70, 44)]);

/// Points to be joined up.
class _Joined {
  const _Joined(this.at, {this.closed = false});
  final List<(double, double)> at;
  final bool closed;

  Path get path =>
      Path()..addPolygon([for (final (x, y) in at) Offset(x, y)], closed);
}

PathMark _rect(double x, double y, double w, double h, String fill,
        {double alpha = 1, String? stroke}) =>
    PathMark(Path()..addRect(Rect.fromLTWH(x, y, w, h)),
        fill: fill, alpha: alpha, stroke: stroke, width: 1.2);

PathMark _line(_Joined p,
        {String colour = Tint.soft, double width = 1.2, bool dash = false}) =>
    PathMark(p.path, stroke: colour, width: width, dash: dash ? kDash : null);

PathMark _dot(double x, double y, [String fill = 'ink']) => PathMark(
    Path()..addOval(Rect.fromCircle(center: Offset(x, y), radius: 2)),
    fill: fill);

List<Mark> _marks(ChartKind kind) => switch (kind) {
      ChartKind.bar => [
          _rect(16, 22, 9, 22, 'ink'),
          _rect(29, 10, 9, 34, 'fern'),
          _rect(42, 28, 9, 16, 'brass'),
          _rect(55, 17, 9, 27, 'sky'),
          _line(_axes),
        ],
      ChartKind.line => [
          _line(_axes),
          _line(const _Joined([(12, 38), (26, 32), (40, 26), (54, 27), (68, 18)]),
              colour: 'fern', width: 2),
          _line(const _Joined([(12, 32), (26, 20), (40, 26), (54, 9), (68, 14)]),
              colour: 'ink', width: 2),
        ],
      ChartKind.pie => [
          for (final (from, sweep, c) in const [
            (-.25, .38, 'ink'),
            (.13, .32, 'fern'),
            (.45, .30, 'brass')
          ])
            PathMark(
                Path()
                  ..moveTo(38, 23)
                  ..arcTo(
                      Rect.fromCircle(center: const Offset(38, 23), radius: 21),
                      from * 2 * math.pi,
                      sweep * 2 * math.pi,
                      false)
                  ..close(),
                fill: c,
                stroke: Tint.page,
                width: 1.5),
        ],
      ChartKind.scatter => [
          _line(_axes),
          _line(const _Joined([(12, 41), (68, 8)]), dash: true),
          for (final (x, y) in const [
            (17.0, 35.0), (23.0, 38.0), (29.0, 27.0), (36.0, 30.0), //
            (42.0, 19.0), (49.0, 23.0), (56.0, 12.0), (63.0, 14.0),
          ])
            _dot(x, y),
        ],
      ChartKind.stacked => [
          for (final (x, a, b, c) in const [
            (16.0, 12.0, 9.0, 6.0),
            (30.0, 16.0, 11.0, 9.0),
            (44.0, 10.0, 9.0, 8.0),
            (58.0, 14.0, 8.0, 14.0),
          ]) ...[
            _rect(x, 44 - a, 9, a, 'ink'),
            _rect(x, 43 - a - b, 9, b, 'fern'),
            _rect(x, 42 - a - b - c, 9, c, 'brass'),
          ],
          _line(_axes),
        ],
      ChartKind.area => [
          PathMark(
              const _Joined(
                  [(8, 44), (8, 30), (24, 21), (38, 26), (54, 9), (69, 16), (69, 44)],
                  closed: true).path,
              fill: 'ink',
              alpha: .35),
          _line(const _Joined([(8, 30), (24, 21), (38, 26), (54, 9), (69, 16)]),
              colour: 'ink', width: 2),
          _line(_axes),
        ],
      ChartKind.histogram => [
          for (final (i, h) in const [6.0, 14.0, 27.0, 36.0, 25.0, 12.0].indexed)
            _rect(12 + i * 9, 44 - h, 8.5, h, 'ink'),
          _line(_axes),
        ],
      ChartKind.box => [
          _line(_axes),
          for (final (x, hi, top, mid, low, lo, c) in const [
            (19.0, 6.0, 14.0, 21.0, 28.0, 38.0, 'ink'),
            (38.0, 12.0, 19.0, 25.0, 31.0, 36.0, 'fern'),
            (57.0, 4.0, 10.0, 15.0, 23.0, 32.0, 'brass'),
          ]) ...[
            _line(_Joined([(x, hi), (x, top)]), colour: c),
            _line(_Joined([(x, low), (x, lo)]), colour: c),
            _line(_Joined([(x - 3, hi), (x + 3, hi)]), colour: c),
            _line(_Joined([(x - 3, lo), (x + 3, lo)]), colour: c),
            _rect(x - 6, top, 12, low - top, c, alpha: .2, stroke: c),
            _line(_Joined([(x - 6, mid), (x + 6, mid)]),
                colour: c, width: 2),
          ],
        ],
      ChartKind.radar => [
          for (final r in const [22.0, 12.0])
            _line(_web(const [1, 1, 1, 1, 1], r)),
          PathMark(_web(const [.75, .85, .55, .8, .6], 22).path,
              fill: 'ink', alpha: .3, stroke: 'ink'),
        ],
      ChartKind.heatmap => [
          for (final (r, row) in const [
            [.2, .4, .7, 1.0, .6],
            [.35, .6, 1.0, .7, .3],
            [.5, .85, .6, .35, .2],
            [.8, .5, .3, .2, .45],
          ].indexed)
            for (final (c, a) in row.indexed)
              _rect(8 + c * 12.2, 1 + r * 11.2, 11.2, 10.2, 'ink', alpha: a),
        ],
      ChartKind.treemap => [
          _rect(3, 1, 35, 44, 'ink', alpha: .5),
          _rect(40, 1, 33, 25, 'fern', alpha: .5),
          _rect(40, 28, 18, 17, 'brass', alpha: .5),
          _rect(60, 28, 13, 17, 'coral', alpha: .5),
        ],
      ChartKind.sankey => [
          _rect(5, 3, 4, 40, Tint.soft),
          for (final (a, b, c, d, h) in const [
            (3.0, 1.0, 'ink', .55, 17.0),
            (20.0, 23.0, 'fern', .55, 11.0),
            (31.0, 38.0, 'brass', .55, 7.0),
          ])
            PathMark(
                Path()
                  ..moveTo(9, a)
                  ..cubicTo(40, a, 40, b, 70, b)
                  ..lineTo(70, b + h)
                  ..cubicTo(40, b + h, 40, a + h, 9, a + h)
                  ..close(),
                fill: c,
                alpha: d),
        ],
      ChartKind.pyramid => [
          _layer(38, 2, 14, 0, 9, 'ink'),
          _layer(38, 17, 29, 11, 20, 'fern'),
          _layer(38, 32, 44, 22, 31, 'brass'),
        ],
      ChartKind.gantt => [
          for (final (i, (x, w, c)) in const [
            (8.0, 22.0, 'ink'), (22.0, 26.0, 'fern'), (40.0, 20.0, 'brass'), (54.0, 15.0, 'sky'), //
          ].indexed)
            _rect(x, 4 + i * 10.5, w, 7, c),
          _line(_axes),
        ],
      ChartKind.funnel => [
          _layer(38, 2, 14, 32, 22, 'ink'),
          _layer(38, 17, 29, 20, 11, 'fern'),
          _layer(38, 32, 44, 9, 5, 'brass'),
        ],
    };

/// A band [top] to [bottom] high, [a] each side of [mid] at the top and [b]
/// at the bottom.
PathMark _layer(double mid, double top, double bottom, double a,
        double b, String fill) =>
    PathMark(
        _Joined([
          (mid - a, top), (mid + a, top), //
          (mid + b, bottom), (mid - b, bottom),
        ], closed: true).path,
        fill: fill);

_Joined _web(List<double> of, double r) => _Joined([
      for (final (i, v) in of.indexed)
        (
          38 + r * v * math.sin(i * 2 * math.pi / of.length),
          24 - r * v * math.cos(i * 2 * math.pi / of.length)
        )
    ], closed: true);
