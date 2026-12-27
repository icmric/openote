/// Works out where everything in a chart goes: [ChartData] in, [Drawing] out.
library;

import 'dart:math' as math;
import 'dart:ui';

import 'chart.dart';
import 'drawing.dart';

/// How far apart two touching fills stand.
const double _gap = 2;
const double _words = 11, _corner = 3;

/// Draw [cells] as [kind] in [size]. [format] writes a number the reader's way.
/// [across] and [up] are written along its axes, and [own] are the colours of
/// parts that have one, by name. [keep] is the scale to stay with.
Drawing drawChart(ChartKind kind, List<List<String>> cells, Size size,
        {String title = '',
        String? color,
        String across = '',
        String up = '',
        Map<String, String> own = const {},
        List<List<double>> keep = const [],
        required Measure measure,
        required String Function(double) format,
        String Function(DateTime, {bool hour})? day}) =>
    _kept(
        _Chart(kind, cells, size, measure, format, color, day,
                across: across, up: up == title.trim() ? '' : up, own: own, keep: keep)
            .draw(title.trim()),
        measure);

/// [d] with every word on it: moved in from an edge it would run over, and cut
/// if it is wider than the whole.
Drawing _kept(Drawing d, Measure measure) => Drawing(
    d.size,
    [
      for (final m in d.marks)
        if (m is WordMark && m.turn == 0)
          _keptWord(m, d.size.width, measure)
        else
          m
    ],
    d.spots,
    d.parts,
    d.grips,
    d.scale);

WordMark _keptWord(WordMark m, double room, Measure measure) {
  const edge = 2.0;
  final words =
      cutToFit(m.words, room - 2 * edge, m.size, measure, bold: m.bold);
  final w = measure(words, m.size, m.bold);
  final left = m.at.dx - w * (m.align + 1) / 2;
  final to = left.clamp(edge, math.max(edge, room - edge - w)).toDouble();
  return to == left && words == m.words
      ? m
      : WordMark(words, m.at + Offset(to - left, 0),
          size: m.size, align: m.align, color: m.color, bold: m.bold);
}

/// Round numbers that cover [lo] to [hi], [about] of them.
List<double> chartTicks(double lo, double hi, {int about = 5}) {
  if (!(hi > lo)) hi = lo + 1;
  final raw = (hi - lo) / math.max(1, about);
  final ten = math.pow(10.0, (math.log(raw) / math.ln10).floor()).toDouble();
  final step = [1, 2, 2.5, 5, 10].map((m) => m * ten).firstWhere(
      (s) => s >= raw * .999,
      orElse: () => 10 * ten);
  final from = (lo / step + 1e-9).floor(), to = (hi / step - 1e-9).ceil();
  return [for (var i = from; i <= to; i++) i * step];
}

class _Chart {
  _Chart(this.kind, this.cells, this.size, this.measure, this._format,
      String? color, this._day,
      {required this.across, required this.up, required this.own, required this.keep})
      : d = ChartData.of(cells),
        _colours = chartColours(color);

  final List<String> _colours;
  String _colour(int i, [String name = '']) =>
      own[name] ?? _colours[i % _colours.length];
  final String across, up;
  final Map<String, String> own;
  final List<List<double>> keep;

  final ChartKind kind;
  final List<List<String>> cells;
  final Size size;
  final Measure measure;
  final String Function(double) _format;
  final String Function(DateTime, {bool hour})? _day;
  final ChartData d;
  final marks = <Mark>[];
  final spots = <Spot>[];
  final parts = <({Path area, String name})>[];
  final grips = <Grip>[];
  List<List<double>> scale = const [];

  Drawing get _done => Drawing(size, marks, spots, parts, grips, scale);

  void part(Path area, String name) {
    if (name.isNotEmpty) parts.add((area: area, name: name));
  }

  /// The number in [row] of [s] can be pulled at [at]: [per] is how much it is
  /// for one px of the way it goes, and [along] that way.
  void grip(Offset at, Series s, int row, double per,
      {double wide = 22, Offset along = const Offset(0, -1), GripWay way = GripWay.up}) {
    final v = s.values[row]!;
    final least = _all.any((v) => v < 0) ? -double.infinity : 0.0;
    grips.add(Grip(at, Rect.fromCenter(center: at, width: wide, height: 20), way,
        (by) => _put(s, row, _near(v + (by.dx * along.dx + by.dy * along.dy) * per, per, s.values)
            .clamp(least, double.infinity).toDouble())));
  }

  Map<(int, int), String> _put(Series s, int row, double v) {
    final r = d.rowOf[row];
    final line = cells[r];
    return {
      (r, s.col): withNumber(s.col < line.length ? line[s.col] : '', v, comma: s.comma)
    };
  }

  /// [v] as round as a pointer can put it, where a px is [per]: whole when the
  /// others are.
  static double _near(double v, double per, Iterable<double?> others) {
    if (!(per > 0)) return v;
    final ten = math.pow(10.0, (math.log(per) / math.ln10).floor()).toDouble();
    var step = [1, 2, 5, 10].map((m) => m * ten).firstWhere((s) => s >= per * .999,
        orElse: () => 10 * ten);
    if (step < 1 && others.every((x) => x == null || x == x.roundToDouble())) step = 1;
    // By the whole of it when it is under one, so that .3 is not .30000000004.
    return step < 1
        ? (v * (1 / step).roundToDouble()).roundToDouble() / (1 / step).roundToDouble()
        : (v / step).roundToDouble() * step;
  }

  String number(double v) => v < 0 && d.before.isNotEmpty
      ? '-${d.before}${_format(-v)}${d.after}'
      : '${d.before}${_format(v)}${d.after}';

  double wide(String t, [double s = _words]) => measure(t, s, false);

  void rect(Rect r, String fill, {double alpha = 1, double round = 0}) {
    if (r.width <= 0 || r.height <= 0) return;
    marks.add(PathMark(
        Path()..addRRect(RRect.fromRectAndRadius(r, Radius.circular(round))),
        fill: fill,
        alpha: alpha));
  }

  void line(Offset a, Offset b,
          {String colour = Tint.faint, double width = 1, bool dash = false}) =>
      marks.add(PathMark(
          Path()
            ..moveTo(a.dx, a.dy)
            ..lineTo(b.dx, b.dy),
          stroke: colour,
          width: width,
          dash: dash ? kDash : null));

  void say(Rect r, String words) => spots.add((
        area: Path()..addRect(r),
        says: words,
      ));

  String named(int row, Series s) => [
        if (d.labels[row].isNotEmpty) d.labels[row],
        if (s.name.isNotEmpty && d.series.length > 1) s.name,
      ].join(', ');

  Drawing draw(String title) {
    var room = (Offset.zero & size).deflate(10);
    if (title.isNotEmpty) {
      marks.add(WordMark(
          cutToFit(title, room.width, 14, measure, bold: true),
          Offset(room.center.dx, room.top + 8),
          size: 14,
          bold: true));
      room = Rect.fromLTRB(room.left, room.top + 24, room.right, room.bottom);
    }
    if (kind == ChartKind.sankey) {
      final flows = flowsIn(cells);
      if (flows.isNotEmpty) _sankey(room, flows);
      return _done;
    }
    if (kind == ChartKind.gantt) {
      final plan = tasksIn(cells);
      if (plan.tasks.isNotEmpty && room.width > 60 && room.height > 40) {
        _gantt(room, plan.tasks, plan.dated);
      }
      return _done;
    }
    if (d.isEmpty || room.width < 30 || room.height < 30) {
      return _done;
    }
    // One colour needs no key, and neither does one that names each part.
    final keyed = switch (kind) {
      ChartKind.bar ||
      ChartKind.line ||
      ChartKind.area ||
      ChartKind.stacked ||
      ChartKind.radar =>
        d.series.length > 1,
      ChartKind.scatter => d.numbers.length > 2,
      _ => false,
    };
    if (keyed) {
      room = _key(room, [
        for (final s
            in kind == ChartKind.scatter ? d.numbers.skip(1) : d.series)
          s.name
      ]);
    }
    if (hasAxes(kind)) {
      room = _titled(room);
    }
    switch (kind) {
      case ChartKind.bar:
        _bars(room, stack: false);
      case ChartKind.stacked:
        _bars(room, stack: true);
      case ChartKind.line:
        _lines(room, fill: false);
      case ChartKind.area:
        _lines(room, fill: true);
      case ChartKind.scatter:
        _scatter(room);
      case ChartKind.histogram:
        _histogram(room);
      case ChartKind.box:
        _boxes(room);
      case ChartKind.pie:
        _pie(room);
      case ChartKind.radar:
        _radar(room);
      case ChartKind.heatmap:
        _heatmap(room);
      case ChartKind.treemap:
        _treemap(room);
      case ChartKind.pyramid || ChartKind.funnel:
        _layers(room);
      case ChartKind.sankey || ChartKind.gantt:
        break;
    }
    return _done;
  }

  /// The words along the axes, in the room under and beside the chart.
  Rect _titled(Rect room) {
    final (left, below) = (up.isEmpty ? 0.0 : 18.0, across.isEmpty ? 0.0 : 18.0);
    if (up.isNotEmpty) {
      marks.add(WordMark(cutToFit(up, room.height - below, _words, measure),
          Offset(room.left + 6, room.top + (room.height - below) / 2),
          turn: -math.pi / 2, color: Tint.soft));
    }
    if (across.isNotEmpty) {
      marks.add(WordMark(cutToFit(across, room.width - left, _words, measure),
          Offset(room.left + left + (room.width - left) / 2, room.bottom - 5),
          color: Tint.soft));
    }
    return Rect.fromLTRB(room.left + left, room.top, room.right, room.bottom - below);
  }

  /// What each colour is, across the top. Returns the room left under it.
  Rect _key(Rect room, List<String> names) {
    const swatch = 9.0, apart = 14.0;
    final rows = <List<(int, String, double)>>[[]];
    var x = 0.0;
    for (final (i, n) in names.indexed) {
      final t = cutToFit(n.isEmpty ? '${i + 1}' : n, 140, _words, measure);
      final w = swatch + 5 + wide(t) + apart;
      if (x + w - apart > room.width && rows.last.isNotEmpty) {
        if (rows.length == 3) break;
        rows.add([]);
        x = 0;
      }
      rows.last.add((i, t, w));
      x += w;
    }
    var y = room.top + 7;
    for (final row in rows) {
      var at = room.center.dx -
          (row.fold(0.0, (s, e) => s + e.$3) - apart) / 2;
      for (final (i, t, w) in row) {
        rect(Rect.fromLTWH(at, y - swatch / 2, swatch, swatch), _colour(i, names[i]),
            round: 2);
        marks.add(WordMark(t, Offset(at + swatch + 5, y),
            align: -1, color: Tint.soft));
        at += w;
      }
      y += 17;
    }
    return Rect.fromLTRB(room.left, y, room.right, room.bottom);
  }

  // ── Axes ──────────────────────────────────────────────────────────────

  late Rect plot;
  late double lo, hi;
  double yOf(double v) => plot.bottom - (v - lo) / (hi - lo) * plot.height;

  /// The scale up the side and its lines. Leaves [plot], [lo] and [hi] set.
  void _scale(Rect room, double least, double most, double below) {
    final kept = keep.firstOrNull;
    final ticks = kept != null && least >= kept.first && most <= kept.last
        ? kept
        : chartTicks(least, most,
            about: (room.height / 44).floor().clamp(2, 6));
    scale = [ticks];
    lo = ticks.first;
    hi = ticks.last;
    final side = ticks.fold(0.0, (w, t) => math.max(w, wide(number(t))));
    plot = Rect.fromLTRB(
        room.left + side + 8, room.top + 8, room.right, room.bottom - below);
    for (final t in ticks) {
      final y = yOf(t);
      final zero = t.abs() < 1e-12;
      line(Offset(plot.left, y), Offset(plot.right, y),
          colour: zero ? Tint.soft : Tint.faint, width: zero ? 1.2 : .8);
      marks.add(WordMark(number(t), Offset(plot.left - 6, y),
          align: 1, color: Tint.soft));
    }
  }

  /// How much room [labels] need under a plot [width] wide, and how they are
  /// written there: straight, or slanted when they would run together.
  (double, bool) _under(List<String> labels, double width) {
    final slot = width / math.max(1, labels.length);
    final w = labels.fold(0.0, (m, t) => math.max(m, wide(t)));
    if (w + 6 <= slot) return (20, false);
    // As few letters as they are, they are only thinned out.
    if (w <= 30) return (20, false);
    return (math.min(w, 84) * .62 + 14, true);
  }

  void _names(List<String> labels, double Function(int) x, bool slant) {
    final slot = plot.width / math.max(1, labels.length);
    final w = labels.fold(0.0, (m, t) => math.max(m, wide(t)));
    final every = math.max(1, ((slant ? 14 : w + 6) / slot).ceil());
    for (var i = 0; i < labels.length; i += every) {
      if (labels[i].isEmpty) continue;
      marks.add(slant
          ? WordMark(cutToFit(labels[i], 84, _words, measure),
              Offset(x(i) + 3, plot.bottom + 9),
              align: 1, turn: -.67, color: Tint.soft)
          : WordMark(labels[i], Offset(x(i), plot.bottom + 11),
              color: Tint.soft));
    }
  }

  Iterable<double> get _all sync* {
    for (final s in d.series) {
      for (final v in s.values) {
        if (v != null) yield v;
      }
    }
  }

  // ── The kinds ─────────────────────────────────────────────────────────

  void _bars(Rect room, {required bool stack}) {
    final n = d.rows, k = d.series.length;
    double up(int r) => d.series.fold(0, (s, e) => s + math.max(0, e.values[r] ?? 0));
    double down(int r) => d.series.fold(0, (s, e) => s + math.min(0, e.values[r] ?? 0));
    final most = stack
        ? [for (var r = 0; r < n; r++) up(r)].reduce(math.max)
        : _all.reduce(math.max);
    final least = stack
        ? [for (var r = 0; r < n; r++) down(r)].reduce(math.min)
        : _all.reduce(math.min);
    final (below, slant) = _under(d.labels, room.width - 34);
    _scale(room, math.min(0, least), math.max(0, most), below);
    final slot = plot.width / n;
    final group = math.min(slot * .78, stack || k == 1 ? 64.0 : 64.0 * k);
    final zero = yOf(0);
    final one = stack ? group : group / k;
    // Above each when there is one colour's worth and room for it.
    final tell = !stack &&
        k == 1 &&
        d.series.single.values.every(
            (v) => v == null || wide(number(v)) < slot);
    for (var r = 0; r < n; r++) {
      final left = plot.left + slot * (r + .5) - group / 2;
      var above = 0.0, under = 0.0;
      for (final (j, s) in d.series.indexed) {
        final v = s.values[r];
        if (v == null) continue;
        final double y0, y1;
        if (stack) {
          final from = v >= 0 ? above : under;
          y0 = yOf(from);
          y1 = yOf(from + v);
          v >= 0 ? above += v : under += v;
        } else {
          y0 = zero;
          y1 = yOf(v);
        }
        final x = left + (stack ? 0 : one * j);
        final inset = !stack && k > 1 && one > 6 ? _gap / 2 : 0.0;
        var bar = Rect.fromLTRB(
            x + inset, math.min(y0, y1), x + one - inset, math.max(y0, y1));
        if (stack && bar.height > 4) {
          bar = Rect.fromLTRB(bar.left, bar.top + (v >= 0 ? 0 : _gap),
              bar.right, bar.bottom - (v >= 0 ? _gap : 0));
        }
        // One lot of bars: each its own colour, while there are enough.
        final colour =
            _colour(k == 1 ? (n <= kChartColours.length ? r : 0) : j, k == 1 ? d.labels[r] : s.name);
        part(Path()..addRect(bar), k == 1 ? d.labels[r] : s.name);
        grip(Offset(bar.center.dx, v >= 0 ? bar.top : bar.bottom), s, r,
            (hi - lo) / plot.height, wide: math.max(14, bar.width));
        if (stack || bar.height < _corner) {
          rect(bar, colour, round: stack ? 1.5 : 0);
        } else {
          final c = Radius.circular(math.min(_corner, bar.width / 3));
          marks.add(PathMark(
              Path()
                ..addRRect(v >= 0
                    ? RRect.fromRectAndCorners(bar, topLeft: c, topRight: c)
                    : RRect.fromRectAndCorners(bar,
                        bottomLeft: c, bottomRight: c)),
              fill: colour));
        }
        if (tell) {
          marks.add(WordMark(number(v),
              Offset(bar.center.dx, v >= 0 ? bar.top - 11 : bar.bottom + 11)));
        }
        say(
            stack
                ? bar
                : Rect.fromLTRB(x, math.min(bar.top, zero - 12), x + one,
                    math.max(bar.bottom, zero)),
            '${named(r, s)}: ${number(v)}');
      }
    }
    line(Offset(plot.left, zero), Offset(plot.right, zero),
        colour: Tint.soft, width: 1.2);
    _names(d.labels, (i) => plot.left + slot * (i + .5), slant);
  }

  void _lines(Rect room, {required bool fill}) {
    final n = d.rows;
    final values = _all;
    var least = values.reduce(math.min), most = values.reduce(math.max);
    // A filled shape is read by its height, so it stands on nothing. A line
    // is read by its slope, and starts at zero only when that is near.
    if (fill || (least > 0 && least < most * .6)) least = math.min(0, least);
    if (fill || (most < 0 && most > least * .6)) most = math.max(0, most);
    final (below, slant) = _under(d.labels, room.width - 34);
    _scale(room, least, most, below);
    final slot = n < 2 ? 0.0 : (plot.width - 16) / (n - 1);
    double x(int i) => n < 2 ? plot.center.dx : plot.left + 8 + slot * i;
    final base = yOf(0.0.clamp(lo, hi));
    for (final (j, s) in d.series.indexed) {
      final top = Path(), under = Path();
      var start = -1;
      for (var i = 0; i <= n; i++) {
        final v = i < n ? s.values[i] : null;
        if (v == null) {
          // A gap in the numbers is a gap in the line.
          if (start >= 0 && fill) {
            under
              ..lineTo(x(i - 1), base)
              ..lineTo(x(start), base)
              ..close();
          }
          start = -1;
          continue;
        }
        final at = Offset(x(i), yOf(v));
        if (start < 0) {
          start = i;
          top.moveTo(at.dx, at.dy);
          under.moveTo(at.dx, at.dy);
        } else {
          top.lineTo(at.dx, at.dy);
          under.lineTo(at.dx, at.dy);
        }
      }
      final colour = _colour(j, s.name);
      if (fill) marks.add(PathMark(under, fill: colour, alpha: .22));
      marks.add(PathMark(top, stroke: colour, width: 2));
      for (var i = 0; i < n; i++) {
        final v = s.values[i];
        if (v == null) continue;
        final at = Offset(x(i), yOf(v));
        final alone = (i == 0 || s.values[i - 1] == null) &&
            (i == n - 1 || s.values[i + 1] == null);
        if (alone || (!fill && slot > 18)) _dot(at, colour, 3.5);
        grip(at, s, i, (hi - lo) / plot.height);
        final near = Path()
          ..addOval(Rect.fromCircle(
              center: at, radius: math.max(8, math.min(16, slot / 2))));
        part(near, s.name);
        spots.add((
          area: near,
          says: '${named(i, s)}: ${number(v)}',
        ));
      }
    }
    _names(d.labels, x, slant);
  }

  /// A dot with the page showing round it, so two that touch are two.
  void _dot(Offset at, String colour, double r) => marks.add(PathMark(
      Path()..addOval(Rect.fromCircle(center: at, radius: r)),
      fill: colour,
      stroke: Tint.page,
      width: 1.5));

  void _scatter(Rect room) {
    final xs = d.numbers.length > 1 ? d.numbers.first : null;
    final ys = d.numbers.length > 1 ? d.numbers.skip(1).toList() : d.numbers;
    final points = <(int, int, double, double)>[
      for (final (j, s) in ys.indexed)
        for (final (i, y) in s.values.indexed)
          if (y != null)
            if (xs == null ? i + 1.0 : xs.values[i] case final x?) (j, i, x, y)
    ];
    if (points.isEmpty) return;
    final named = xs != null && xs.name.isNotEmpty && across.isEmpty;
    final yMin = points.map((p) => p.$4).reduce(math.min);
    final yMax = points.map((p) => p.$4).reduce(math.max);
    _scale(room, yMin > 0 && yMin < yMax * .6 ? 0 : yMin, yMax,
        named ? 36 : 20);
    final xMin = points.map((p) => p.$3).reduce(math.min);
    final xMax = points.map((p) => p.$3).reduce(math.max);
    final kept = keep.elementAtOrNull(1);
    final ticks = kept != null && xMin >= kept.first && xMax <= kept.last
        ? kept
        : chartTicks(xMin > 0 && xMin < xMax * .6 ? 0 : xMin, xMax,
            about: (plot.width / 60).floor().clamp(2, 8));
    scale = [scale.first, ticks];
    double x(double v) =>
        plot.left +
        (v - ticks.first) / (ticks.last - ticks.first) * (plot.width - 10);
    for (final t in ticks) {
      line(Offset(x(t), plot.top), Offset(x(t), plot.bottom), width: .8);
      marks.add(WordMark(_format(t), Offset(x(t), plot.bottom + 11),
          color: Tint.soft));
    }
    if (named) {
      marks.add(WordMark(cutToFit(xs.name, plot.width, _words, measure),
          Offset(plot.center.dx, plot.bottom + 28),
          color: Tint.soft));
    }
    for (final (j, s) in ys.indexed) {
      final mine = [for (final p in points) if (p.$1 == j) p];
      // The straight line nearest to all of them, once there are enough for
      // it to mean something.
      if (mine.length > 3) {
        final mx = mine.fold(0.0, (a, p) => a + p.$3) / mine.length;
        final my = mine.fold(0.0, (a, p) => a + p.$4) / mine.length;
        var up = 0.0, along = 0.0;
        for (final p in mine) {
          up += (p.$3 - mx) * (p.$4 - my);
          along += (p.$3 - mx) * (p.$3 - mx);
        }
        if (along > 0) {
          final m = up / along;
          Offset at(double v) => Offset(x(v), yOf(my + m * (v - mx)));
          // No further than the plot goes up or down.
          var a = mine.map((p) => p.$3).reduce(math.min);
          var b = mine.map((p) => p.$3).reduce(math.max);
          if (m != 0) {
            final p = mx + (lo - my) / m, q = mx + (hi - my) / m;
            a = math.max(a, math.min(p, q));
            b = math.min(b, math.max(p, q));
          }
          if (b > a) {
            line(at(a), at(b), colour: _colour(j, ys.length > 1 ? s.name : ''), width: 1.4, dash: true);
          }
        }
      }
      for (final p in mine) {
        final at = Offset(x(p.$3), yOf(p.$4));
        _dot(at, _colour(j, ys.length > 1 ? s.name : ''), 4.5);
        if (ys.length > 1) {
          part(Path()..addOval(Rect.fromCircle(center: at, radius: 9)), s.name);
        }
        final perX = (ticks.last - ticks.first) / (plot.width - 10);
        final perY = (hi - lo) / plot.height;
        grips.add(Grip(at, Rect.fromCenter(center: at, width: 22, height: 22),
            xs == null ? GripWay.up : GripWay.any, (by) => {
                  ..._put(s, p.$2, _near(p.$4 - by.dy * perY, perY, s.values)),
                  if (xs != null)
                    ..._put(xs, p.$2, _near(p.$3 + by.dx * perX, perX, xs.values)),
                }));
        spots.add((
          area: Path()..addOval(Rect.fromCircle(center: at, radius: 9)),
          says: [
            if (d.labels[p.$2].isNotEmpty && d.labels[p.$2] != '${p.$2 + 1}')
              '${d.labels[p.$2]}: ',
            if (ys.length > 1 && s.name.isNotEmpty) '${s.name}, ',
            '${_format(p.$3)}, ${number(p.$4)}',
          ].join(),
        ));
      }
    }
  }

  /// What is on each line of a plan: the name of a part of it, or the pieces of
  /// one thing to do. The same name again in the same part is the same thing,
  /// done with a break in it, unless the two run over each other.
  static List<List<Task>> _linesOf(List<Task> tasks) {
    final out = <List<Task>>[];
    var part = 0;
    for (final t in tasks) {
      if (t.start == null) {
        out.add([t]);
        part = out.length;
        continue;
      }
      final same = out.skip(part).where((l) =>
          t.name.isNotEmpty &&
          l.first.name == t.name &&
          l.every((o) => o.end! <= t.start! || t.end! <= o.start!));
      same.isEmpty ? out.add([t]) : same.first.add(t);
    }
    return out;
  }

  /// Each piece of work across the time it takes.
  void _gantt(Rect room, List<Task> tasks, bool dated) {
    final lines = _linesOf(tasks);
    final timed = [for (final t in tasks) if (t.start != null) t];
    final least = timed.map((t) => t.start!).reduce(math.min);
    var most = timed.map((t) => t.end!).reduce(math.max);
    if (most <= least) most = least + 1;
    final names = [
      for (final l in lines)
        cutToFit(l.first.name, room.width * .36, _words, measure,
            bold: l.first.start == null)
    ];
    final side = [
      for (final (i, t) in names.indexed)
        measure(t, _words, lines[i].first.start == null)
    ].reduce(math.max);
    if (across.isNotEmpty) {
      marks.add(WordMark(cutToFit(across, room.width - side - 20, _words, measure),
          Offset((room.left + side + room.right) / 2, room.bottom - 5),
          color: Tint.soft));
      room = Rect.fromLTRB(room.left, room.top, room.right, room.bottom - 18);
    }
    plot = Rect.fromLTRB(room.left + (side > 0 ? side + 10 : 0), room.top,
        room.right - 10, room.bottom - 20);
    final hours = dated && most - least < 2;
    String when(double v) => !dated
        ? _format(v)
        : _day?.call(dayAt(v), hour: hours) ??
            dayAt(v).toIso8601String().substring(hours ? 11 : 5, hours ? 16 : 10);
    final kept = keep.length > 1 && least >= keep[1].first && most <= keep[1].last;
    final ticks = kept
        ? keep.first
        : dated
            ? _dayTicks(least, most, (plot.width / 56).floor().clamp(2, 10))
            : chartTicks(least, most, about: (plot.width / 50).floor().clamp(2, 10));
    lo = kept ? keep[1].first : math.min(least, ticks.first);
    hi = kept ? keep[1].last : math.max(most, ticks.last);
    scale = [ticks, [lo, hi]];
    double x(double v) => plot.left + (v - lo) / (hi - lo) * plot.width;
    for (final t in ticks) {
      line(Offset(x(t), plot.top), Offset(x(t), plot.bottom), width: .8);
      marks.add(WordMark(when(t), Offset(x(t), plot.bottom + 11), color: Tint.soft));
    }
    final slot = plot.height / lines.length;
    final deep = math.min(slot * .66, 22.0);
    // Only when all of it is in one part or another: a name with no days yet is
    // something being added, and must not repaint the rest.
    final parted = tasks.first.start == null;
    final per = (hi - lo) / plot.width;
    // As with the names under a chart: thinned out where they would run
    // together.
    final every = math.max(1, (13 / slot).ceil());
    var part = -1, shown = 0;
    for (final (i, l) in lines.indexed) {
      final y = plot.top + slot * (i + .5);
      final name = l.first.name;
      if (i % every == 0) {
        marks.add(WordMark(names[i], Offset(room.left, y),
            align: -1,
            // Over the ones under it, when there are any.
            bold: l.first.start == null && i + 1 < lines.length));
      }
      if (l.first.start == null) {
        part++;
        continue;
      }
      // A colour for each part of the plan, or for each piece of work.
      final c = _colour(parted ? math.max(0, part) : shown++, name);
      for (final t in l) {
        final a = x(t.start!), b = x(t.end!);
        if (t.end == t.start) {
          // No time at all is a moment to reach.
          final r = math.min(deep / 2, 8.0);
          marks.add(PathMark(
              Path()
                ..addPolygon([
                  Offset(a, y - r), Offset(a + r, y), Offset(a, y + r), Offset(a - r, y), //
                ], true),
              fill: c));
        } else {
          rect(Rect.fromLTRB(a, y - deep / 2, math.max(b, a + 2), y + deep / 2), c,
              round: math.min(_corner, deep / 3));
        }
        final last = dated && !hours && t.end! > t.start! ? t.end! - 1 : t.end!;
        final all = Rect.fromLTRB(a - 6, y - slot / 2, math.max(b, a + 6), y + slot / 2);
        say(all, [
          if (name.isNotEmpty) '$name: ',
          when(t.start!),
          if (last > t.start!) ' – ${when(last)}',
        ].join());
        this.part(Path()..addRect(all), name);
        // By its middle it is moved, and by an end made longer or shorter.
        final ends = t.end! > t.start!;
        if (!ends || b - a > 34) {
          grips.add(Grip(Offset((a + b) / 2, y),
              Rect.fromCenter(center: Offset((a + b) / 2, y), width: ends ? b - a - 20 : 22, height: math.max(14, deep)),
              GripWay.along, (by) => _planned(t, by.dx * per, by.dx * per, per, dated), dot: !ends));
        }
        if (ends) {
          for (final (at, start) in [(a, true), (b, false)]) {
            grips.add(Grip(Offset(at, y),
                Rect.fromCenter(center: Offset(at, y), width: 16, height: math.max(14, deep)),
                GripWay.along,
                (by) => _planned(t, start ? by.dx * per : 0, start ? 0 : by.dx * per, per, dated)));
          }
        }
      }
    }
  }

  /// The row of [t] with its start and its end moved by so many days.
  Map<(int, int), String> _planned(
      Task t, double start, double end, double per, bool dated) {
    final row = cells[t.row];
    String at(int c) => c < row.length ? row[c] : '';
    // Whole days, unless it is all within a few of them.
    double near(double v) {
      if (dated) return per > 1 / 96 ? v.roundToDouble() : (v * 24).roundToDouble() / 24;
      return _near(v, per, [
        for (final r in cells) ...[
          if (r.length > 1) numberIn(r[1]),
          if (r.length > 2) numberIn(r[2]),
        ]
      ]);
    }

    var a = t.start!, b = t.end!;
    if (start != 0) a = a + near(start);
    if (end != 0) b = b + near(end);
    if (start != 0 && end == 0) a = math.min(a, b);
    if (end != 0 && start == 0) b = math.max(a, b);
    return {
      if (a != t.start) (t.row, 1): dated ? dayText(a) : withNumber(at(1), a),
      if (dated && dayIn(at(2)) != null)
        (t.row, 2): dayText(b == b.roundToDouble() ? math.max(a, b - 1) : b)
      else if (b - a != t.end! - t.start!)
        (t.row, 2): withNumber(at(2), b - a),
    };
  }

  /// Days for a scale from [from] to [to], no more than [most] of them: whole
  /// weeks from a Monday, or the first of a month, once there are many.
  List<double> _dayTicks(double from, double to, int most) {
    for (final step in const [1 / 24, 1 / 8, .25, .5, 1.0, 2.0, 7.0, 14.0]) {
      if ((to - from) / step > most) continue;
      // The first of 1970 was a Thursday.
      final off = step >= 7 ? 4.0 : 0.0;
      final a = ((from - off) / step + 1e-6).floor();
      return [
        for (var i = a; (i - 1) * step + off < to - 1e-6; i++) i * step + off
      ];
    }
    final first = dayAt(from), last = dayAt(to);
    final months = (last.year - first.year) * 12 + last.month - first.month + 1;
    final step = const [1, 2, 3, 6].where((s) => months / s <= most).firstOrNull ??
        12 * (months / 12 / most).ceil();
    final m = step >= 12 ? 1 : (first.month - 1) ~/ step * step + 1;
    return [
      for (var i = 0; i == 0 || i - step < months + first.month - m; i += step)
        DateTime.utc(first.year, m + i).millisecondsSinceEpoch /
            Duration.millisecondsPerDay
    ];
  }

  void _histogram(Rect room) {
    final v = [for (final x in d.series.first.values) if (x != null) x]..sort();
    if (v.isEmpty) return;
    // About as many as the square root of how many there are.
    final about = math.sqrt(v.length).ceil().clamp(3, 14);
    final whole = v.every((x) => x == x.roundToDouble());
    var edges = chartTicks(v.first, v.last, about: about);
    if (whole && edges.length > 1 && edges[1] - edges[0] < 1) {
      edges = [for (var x = v.first; x <= v.last + 1; x++) x];
    }
    // The last number would otherwise have a bar with nowhere to stand.
    if (edges.last <= v.last) edges.add(edges.last * 2 - edges[edges.length - 2]);
    final count = List.filled(edges.length - 1, 0);
    for (final x in v) {
      var i = edges.lastIndexWhere((e) => e <= x + 1e-9);
      i = i.clamp(0, count.length - 1);
      count[i]++;
    }
    final keep = d;
    _scaleCount(room, count.reduce(math.max), keep.series.first.name);
    final w = plot.width / count.length;
    for (final (i, c) in count.indexed) {
      final says = '${number(edges[i])} – ${number(edges[i + 1])}: $c';
      final r = Rect.fromLTRB(plot.left + w * i + _gap / 2, yOf(c.toDouble()),
          plot.left + w * (i + 1) - _gap / 2, plot.bottom);
      rect(r, _colour(0), round: 1.5);
      say(Rect.fromLTRB(r.left, plot.top, r.right, r.bottom), says);
    }
    final every = math.max(
        1,
        ((edges.map((e) => wide(number(e))).reduce(math.max) + 8) / w).ceil());
    for (var i = 0; i < edges.length; i += every) {
      marks.add(WordMark(
          number(edges[i]), Offset(plot.left + w * i, plot.bottom + 11),
          color: Tint.soft));
    }
  }

  /// A scale of how many, which has no halves and no currency.
  void _scaleCount(Rect room, int most, String under) {
    final step = chartTicks(0, most.toDouble(),
        about: (room.height / 44).floor().clamp(2, 6));
    final ticks = [
      for (final t in step)
        if (t == t.roundToDouble()) t
    ];
    lo = 0;
    hi = math.max(ticks.last, most.toDouble());
    final below = under.isEmpty ? 20.0 : 36.0;
    plot = Rect.fromLTRB(room.left + wide(_format(hi)) + 8, room.top + 8,
        room.right - 8, room.bottom - below);
    for (final t in ticks) {
      line(Offset(plot.left, yOf(t)), Offset(plot.right, yOf(t)),
          colour: t == 0 ? Tint.soft : Tint.faint, width: t == 0 ? 1.2 : .8);
      marks.add(WordMark(_format(t), Offset(plot.left - 6, yOf(t)),
          align: 1, color: Tint.soft));
    }
    if (under.isNotEmpty) {
      marks.add(WordMark(cutToFit(under, plot.width, _words, measure),
          Offset(plot.center.dx, plot.bottom + 28),
          color: Tint.soft));
    }
  }

  void _boxes(Rect room) {
    final names = [
      for (final (i, s) in d.numbers.indexed)
        s.name.isEmpty ? (d.numbers.length == 1 ? '' : '${i + 1}') : s.name
    ];
    final all = [
      for (final s in d.numbers)
        [for (final v in s.values) if (v != null) v]..sort()
    ];
    final flat = all.expand((e) => e);
    if (flat.isEmpty) return;
    final (below, slant) = _under(names, room.width - 34);
    _scale(room, flat.reduce(math.min), flat.reduce(math.max), below);
    final slot = plot.width / all.length;
    for (final (i, v) in all.indexed) {
      if (v.isEmpty) continue;
      double at(double q) {
        final p = q * (v.length - 1), k = p.floor();
        return k + 1 >= v.length ? v.last : v[k] + (v[k + 1] - v[k]) * (p - k);
      }

      final q1 = at(.25), mid = at(.5), q3 = at(.75), reach = (q3 - q1) * 1.5;
      final low = v.firstWhere((x) => x >= q1 - reach);
      final high = v.lastWhere((x) => x <= q3 + reach);
      final x = plot.left + slot * (i + .5), w = math.min(slot * .5, 54.0);
      final c = _colour(i, names[i]);
      part(Path()..addRect(Rect.fromLTRB(x - w / 2, yOf(high) - 6, x + w / 2, yOf(low) + 6)), names[i]);
      for (final (a, b) in [(low, q1), (q3, high)]) {
        line(Offset(x, yOf(a)), Offset(x, yOf(b)), colour: c, width: 1.5);
      }
      for (final e in [low, high]) {
        line(Offset(x - w / 4, yOf(e)), Offset(x + w / 4, yOf(e)),
            colour: c, width: 1.5);
      }
      marks.add(PathMark(
          Path()
            ..addRRect(RRect.fromRectAndRadius(
                Rect.fromLTRB(x - w / 2, yOf(q3), x + w / 2, yOf(q1)),
                const Radius.circular(2))),
          fill: c,
          alpha: .18,
          stroke: c));
      line(Offset(x - w / 2, yOf(mid)), Offset(x + w / 2, yOf(mid)),
          colour: c, width: 2.5);
      for (final o in v.where((o) => o < low || o > high)) {
        _dot(Offset(x, yOf(o)), c, 3.5);
      }
      say(
          Rect.fromLTRB(x - w / 2, yOf(high) - 6, x + w / 2, yOf(low) + 6),
          [
            if (names[i].isNotEmpty) names[i],
            [low, q1, mid, q3, high].map(number).join('  '),
          ].join('\n'));
    }
    _names(names, (i) => plot.left + slot * (i + .5), slant);
  }

  void _pie(Rect room) {
    final s = d.series.first;
    final parts = [
      for (var i = 0; i < d.rows; i++)
        if ((s.values[i] ?? 0) > 0) (i, s.values[i]!)
    ];
    final total = parts.fold(0.0, (a, p) => a + p.$2);
    if (total <= 0) return;
    String share(double v) => '${_format((v / total * 1000).round() / 10)}%';
    // The names go beside it, each with its colour: they have to be read
    // whatever size their slice is.
    final rows = [
      for (final p in parts) cutToFit(d.labels[p.$1], 150, _words, measure)
    ];
    final across = rows.map((t) => wide(t)).reduce(math.max);
    final tail = parts.map((p) => wide(share(p.$2))).reduce(math.max);
    final keyWide = across + tail + 30;
    final beside = room.width > keyWide + 90;
    final fits = parts.length * 18 <= room.height;
    final circle = beside
        ? Rect.fromLTRB(room.left, room.top, room.right - keyWide - 16, room.bottom)
        : room;
    final r = math.min(circle.width, circle.height) / 2 - 2;
    // Pie and key stand together in the middle.
    final slack = beside ? (circle.width - 2 * r) / 2 : 0.0;
    final c = beside
        ? Offset(room.left + slack + r, room.center.dy)
        : circle.center;
    var from = -math.pi / 2;
    for (final (i, v) in parts) {
      final sweep = v / total * math.pi * 2;
      final slice = Path();
      if (parts.length == 1) {
        slice.addOval(Rect.fromCircle(center: c, radius: r));
      } else {
        slice
          ..moveTo(c.dx, c.dy)
          ..arcTo(Rect.fromCircle(center: c, radius: r), from, sweep, false)
          ..close();
      }
      marks.add(PathMark(slice,
          fill: _colour(i, d.labels[i]), stroke: Tint.page, width: _gap));
      part(slice, d.labels[i]);
      spots.add((
        area: slice,
        says: '${d.labels[i]}: ${number(v)} (${share(v)})',
      ));
      if (!beside || !fits) {
        final t = share(v);
        // Inside its slice when the slice is wide enough there.
        if (sweep * r * .66 > wide(t) + 6) {
          final a = from + sweep / 2;
          marks.add(WordMark(t, c + Offset(math.cos(a), math.sin(a)) * r * .66,
              color: Tint.page, bold: true));
        }
      }
      from += sweep;
      // The edge between two slices: what one gains the other loses.
      final n = parts.indexWhere((p) => p.$1 == i);
      if (n + 1 < parts.length) {
        final (next, w) = parts[n + 1];
        final edge = from;
        final at = c + Offset(math.cos(edge), math.sin(edge)) * r * .92;
        final per = total / (2 * math.pi * r);
        grips.add(Grip(at, Rect.fromCenter(center: at, width: 22, height: 22),
            GripWay.any, (by) {
          final to = at + by - c;
          var turned = math.atan2(to.dy, to.dx) - edge;
          turned -= (turned / (2 * math.pi)).roundToDouble() * 2 * math.pi;
          final got = _near(v + turned / (2 * math.pi) * total, per, s.values)
              .clamp(0.0, v + w)
              .toDouble();
          return {..._put(s, i, got), ..._put(s, next, v + w - got)};
        }));
      }
    }
    if (beside) {
      final show = math.min(parts.length, (room.height / 18).floor());
      var y = room.center.dy - (show - 1) * 9;
      final x = c.dx + r + 16;
      for (var n = 0; n < show; n++) {
        rect(Rect.fromLTWH(x, y - 4.5, 9, 9), _colour(parts[n].$1, d.labels[parts[n].$1]), round: 2);
        marks
          ..add(WordMark(rows[n], Offset(x + 14, y), align: -1))
          ..add(WordMark(share(parts[n].$2), Offset(x + keyWide, y),
              align: 1, color: Tint.soft));
        y += 18;
      }
    }
  }

  void _radar(Rect room) {
    final n = d.rows;
    if (n < 3) return;
    final most = math.max(1e-9, _all.reduce(math.max));
    final kept = keep.firstOrNull;
    final ticks =
        kept != null && most <= kept.last ? kept : chartTicks(0, most, about: 4);
    scale = [ticks];
    final names = [for (final l in d.labels) cutToFit(l, 90, _words, measure)];
    final side = names.map((t) => wide(t)).reduce(math.max) + 10;
    final r = math.max(
        10.0, math.min(room.width / 2 - side, room.height / 2 - 20));
    final c = room.center;
    Offset at(int i, double v) {
      final a = -math.pi / 2 + i / n * math.pi * 2;
      return c + Offset(math.cos(a), math.sin(a)) * (v / ticks.last * r);
    }

    for (final t in ticks.skip(1)) {
      marks.add(PathMark(
          Path()..addPolygon([for (var i = 0; i < n; i++) at(i, t)], true),
          stroke: Tint.faint,
          width: .8));
    }
    for (var i = 0; i < n; i++) {
      line(c, at(i, ticks.last), width: .8);
      final out = at(i, ticks.last) - c;
      final p = c + out + out / out.distance * 8;
      marks.add(WordMark(
          names[i],
          Offset(p.dx, p.dy + (out.dx.abs() < 1 ? out.dy.sign * 3 : 0)),
          align: out.dx.abs() < 1 ? 0 : (out.dx > 0 ? -1 : 1),
          color: Tint.soft));
    }
    for (final (j, s) in d.series.indexed) {
      final points = [
        for (var i = 0; i < n; i++)
          if (s.values[i] case final v?) (i, v, at(i, v))
      ];
      marks.add(PathMark(
          Path()..addPolygon([for (final p in points) p.$3], true),
          fill: _colour(j, s.name),
          alpha: .16,
          stroke: _colour(j, s.name),
          width: 2));
      for (final (i, v, p) in points) {
        _dot(p, _colour(j, s.name), 3.5);
        final near = Path()..addOval(Rect.fromCircle(center: p, radius: 9));
        part(near, s.name);
        final a = -math.pi / 2 + i / n * math.pi * 2;
        grip(p, s, i, ticks.last / r,
            along: Offset(math.cos(a), math.sin(a)), way: GripWay.any);
        spots.add((
          area: near,
          says: '${named(i, s)}: ${number(v)}',
        ));
      }
    }
  }

  void _heatmap(Rect room) {
    final values = _all;
    final least = values.reduce(math.min), most = values.reduce(math.max);
    final names = [for (final l in d.labels) cutToFit(l, 110, _words, measure)];
    final side = names.map((t) => wide(t)).reduce(math.max) + 8;
    final cols = d.series.length;
    final (below, slant) =
        _under([for (final s in d.series) s.name], room.width - side);
    plot = Rect.fromLTRB(
        room.left + side, room.top, room.right, room.bottom - below);
    final w = plot.width / cols, h = plot.height / d.rows;
    // A thousand rows would each be thinner than a line.
    for (final (j, s) in d.series.indexed) {
      for (final (i, v) in s.values.indexed) {
        if (v == null) continue;
        final r = Rect.fromLTWH(plot.left + w * j, plot.top + h * i, w, h)
            .deflate(h > 6 && w > 6 ? _gap / 2 : 0);
        final much = most > least ? (v - least) / (most - least) : 1.0;
        rect(r, _colour(0), alpha: .1 + much * .9, round: 2);
        final t = number(v);
        if (h > 15 && wide(t) + 6 < w) {
          marks.add(WordMark(t, r.center,
              color: much > .5 ? Tint.page : Tint.text));
        }
        say(r, '${named(i, s)}: $t');
      }
    }
    final every = math.max(1, (14 / h).ceil());
    for (var i = 0; i < names.length; i += every) {
      marks.add(WordMark(
          names[i], Offset(plot.left - 6, plot.top + h * (i + .5)),
          align: 1, color: Tint.soft));
    }
    _names([for (final s in d.series) s.name],
        (i) => plot.left + w * (i + .5), slant);
  }

  /// The parts by size, largest first, each keeping the colour of its row.
  List<(int, double)> get _parts => [
        for (var i = 0; i < d.rows; i++)
          if ((d.series.first.values[i] ?? 0) > 0)
            (i, d.series.first.values[i]!)
      ];

  void _treemap(Rect room) {
    final parts = _parts..sort((a, b) => b.$2.compareTo(a.$2));
    final total = parts.fold(0.0, (a, p) => a + p.$2);
    if (total <= 0) return;
    // Rows of tiles kept as near square as they go (Bruls and others, 2000).
    final scale = room.width * room.height / total;
    var free = room, at = 0;
    while (at < parts.length) {
      final short = math.min(free.width, free.height);
      if (short <= 0) break;
      var end = at + 1, sum = parts[at].$2 * scale;
      double worst(int to, double s) {
        final big = parts[at].$2 * scale, small = parts[to - 1].$2 * scale;
        final k = short * short / (s * s);
        return math.max(k * big, 1 / (k * small));
      }

      while (end < parts.length) {
        final next = sum + parts[end].$2 * scale;
        if (worst(end + 1, next) > worst(end, sum)) break;
        sum = next;
        end++;
      }
      final thick = sum / short;
      var along = 0.0;
      final wideFirst = free.width >= free.height;
      for (var i = at; i < end; i++) {
        final len = parts[i].$2 * scale / thick;
        _tile(
            wideFirst
                ? Rect.fromLTWH(free.left, free.top + along, thick, len)
                : Rect.fromLTWH(free.left + along, free.top, len, thick),
            parts[i].$1,
            parts[i].$2);
        along += len;
      }
      free = wideFirst
          ? Rect.fromLTRB(free.left + thick, free.top, free.right, free.bottom)
          : Rect.fromLTRB(free.left, free.top + thick, free.right, free.bottom);
      at = end;
    }
  }

  void _tile(Rect r, int row, double v) {
    final box = r.deflate(_gap / 2);
    rect(box, _colour(row, d.labels[row]), alpha: .3, round: 3);
    part(Path()..addRect(box), d.labels[row]);
    say(box, '${d.labels[row]}: ${number(v)}');
    if (box.width < 30 || box.height < 18) return;
    final both = box.height > 38;
    final x = box.left + 8;
    final name = cutToFit(d.labels[row], box.width - 14, 12, measure);
    if (name.isNotEmpty) {
      marks.add(WordMark(name, Offset(x, box.top + (both ? 14 : box.height / 2)),
          size: 12, align: -1));
    }
    if (both && wide(number(v)) < box.width - 14) {
      marks.add(WordMark(number(v), Offset(x, box.top + 30),
          align: -1, color: Tint.soft));
    }
  }

  void _layers(Rect room) {
    final parts = _parts;
    if (parts.isEmpty) return;
    final funnel = kind == ChartKind.funnel;
    final names = [
      for (final p in parts) cutToFit(d.labels[p.$1], 140, 12, measure)
    ];
    final side = names.map((t) => wide(t, 12)).reduce(math.max) + 16;
    final area = Rect.fromLTRB(room.left, room.top, room.right - side, room.bottom);
    final most = parts.map((p) => p.$2).reduce(math.max);
    final total = parts.fold(0.0, (a, p) => a + p.$2);
    final half = math.min(area.width / 2, area.height * .8);
    final c = area.center.dx;
    var y = area.top;
    for (final (n, (i, v)) in parts.indexed) {
      final double h, top, bottom;
      if (funnel) {
        // As wide as it is much, narrowing to the next.
        h = area.height / parts.length;
        top = half * v / most;
        bottom = n + 1 < parts.length ? half * parts[n + 1].$2 / most : top * .7;
      } else {
        // As deep as it is much, so the whole of it is one triangle.
        h = area.height * v / total;
        top = half * (y - area.top) / area.height;
        bottom = half * (y + h - area.top) / area.height;
      }
      final b = y + h - _gap;
      final layer = Path()
        ..addPolygon([
          Offset(c - top, y),
          Offset(c + top, y),
          Offset(c + bottom, b),
          Offset(c - bottom, b),
        ], true);
      marks.add(PathMark(layer, fill: _colour(i, d.labels[i])));
      part(layer, d.labels[i]);
      final s = d.series.first;
      if (funnel) {
        grip(Offset(c + (top + bottom) / 2, (y + b) / 2), s, i, most / half,
            along: const Offset(1, 0), way: GripWay.along);
      }
      spots.add((area: layer, says: '${d.labels[i]}: ${number(v)}'));
      final mid = (y + b) / 2;
      if (h > 16 && wide(number(v)) + 12 < top + bottom) {
        marks.add(WordMark(number(v), Offset(c, mid),
            color: Tint.page, bold: true));
      }
      if (h > 11) {
        marks.add(WordMark(names[n], Offset(c + half + 12, mid),
            size: 12, align: -1));
        final edge = c + (top + bottom) / 2 + 4;
        if (c + half + 6 > edge + 6) {
          line(Offset(edge, mid), Offset(c + half + 6, mid), width: .8);
        }
      }
      y += h;
    }
  }

  void _sankey(Rect room, List<Flow> flows) {
    // How far along each thing is: one past the furthest thing into it. A loop
    // is let go at the flow that closes it.
    final names = <String>[];
    for (final f in flows) {
      for (final n in [f.from, f.to]) {
        if (!names.contains(n)) names.add(n);
      }
    }
    final depth = {for (final n in names) n: 0};
    for (var pass = 0; pass < names.length; pass++) {
      var moved = false;
      for (final f in flows) {
        final want = depth[f.from]! + 1;
        if (depth[f.to]! < want && want < names.length) {
          depth[f.to] = want;
          moved = true;
        }
      }
      if (!moved) break;
    }
    final levels = (depth.values.toSet().toList()..sort());
    final cols = [
      for (final l in levels) [for (final n in names) if (depth[n] == l) n]
    ];
    double sum(Iterable<Flow> f) => f.fold(0.0, (a, e) => a + e.much);
    final size = {
      for (final n in names)
        n: math.max(sum(flows.where((f) => f.from == n)),
            sum(flows.where((f) => f.to == n)))
    };
    const apart = 10.0, bar = 10.0;
    var scale = double.infinity;
    for (final c in cols) {
      final t = c.fold(0.0, (a, n) => a + size[n]!);
      scale = math.min(
          scale, math.max(10, room.height - apart * (c.length - 1)) / t);
    }
    final last = cols.last.map((n) => wide(n)).reduce(math.max);
    final right = room.right - math.min(last, 120) - 8 - bar;
    final box = <String, Rect>{};
    for (final (i, c) in cols.indexed) {
      final tall = c.fold(0.0, (a, n) => a + size[n]! * scale) +
          apart * (c.length - 1);
      var y = room.center.dy - tall / 2;
      final x = cols.length < 2
          ? room.left
          : room.left + (right - room.left) * i / (cols.length - 1);
      for (final n in c) {
        box[n] = Rect.fromLTWH(x, y, bar, size[n]! * scale);
        y += size[n]! * scale + apart;
      }
    }
    final out = <String, double>{}, into = <String, double>{};
    final ordered = [...flows]..sort((a, b) {
        final t = box[a.to]!.top.compareTo(box[b.to]!.top);
        return t != 0 ? t : box[a.from]!.top.compareTo(box[b.from]!.top);
      });
    final start = {for (final f in ordered) f: 0.0};
    for (final f in ordered) {
      start[f] = out[f.from] ?? 0;
      out[f.from] = start[f]! + f.much * scale;
    }
    ordered.sort((a, b) => box[a.from]!.top.compareTo(box[b.from]!.top));
    for (final f in ordered) {
      final a = box[f.from]!, b = box[f.to]!, h = f.much * scale;
      final y0 = a.top + start[f]!, y1 = b.top + (into[f.to] ?? 0);
      into[f.to] = (into[f.to] ?? 0) + h;
      final x0 = a.right, x1 = b.left, m = (x0 + x1) / 2;
      final band = Path()
        ..moveTo(x0, y0)
        ..cubicTo(m, y0, m, y1, x1, y1)
        ..lineTo(x1, y1 + h)
        ..cubicTo(m, y1 + h, m, y0 + h, x0, y0 + h)
        ..close();
      marks.add(PathMark(band, fill: _colour(names.indexOf(f.from), f.from), alpha: .32));
      spots.add((area: band, says: '${f.from}, ${f.to}: ${_format(f.much)}'));
    }
    for (final n in names) {
      final r = box[n]!;
      rect(r, _colour(names.indexOf(n), n), round: 2);
      part(Path()..addRect(r), n);
      spots.add((area: Path()..addRect(r), says: '$n: ${_format(size[n]!)}'));
      if (r.height > 9) {
        marks.add(WordMark(cutToFit(n, 120, _words, measure),
            Offset(r.right + 5, r.center.dy),
            align: -1));
      }
    }
  }
}
