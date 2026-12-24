/// What the diagrams that are not simply shapes lined up by their arrows start
/// as: where every part of them goes.
///
/// They are made of the same shapes and arrows as any other, so all that can
/// be done with one can be done with these, and there is nothing new in the
/// file. A part that belongs to another is joined to it, so that it goes where
/// that goes. Letters and numbers in them are ones that are the same in every
/// language.
library;

import 'dart:math' as math;
import 'dart:ui';

import 'diagram_kinds.dart';
import 'diagram_plan.dart';
import 'flow_look.dart' show flowPathIn;
import 'flowchart.dart';

/// What `layout` says on the shapes of a diagram whose places mean something:
/// Tidy leaves it alone, and what is added to it is one more of the same.
const kPlacedLayout = 'placed';

/// The same, for things along a line: one more goes on at the end of it.
const kLineLayout = 'line';

/// The same, for who is in a sequence diagram: what is said goes under what was
/// said before.
const kLifelineLayout = 'lifelines';

const kPlacedLayouts = {kPlacedLayout, kLineLayout, kLifelineLayout};

/// The colours of things side by side, in order.
const kPlacedColours = [
  'ink', 'fern', 'brass', 'sky', 'orchid', 'coral', 'rose', 'lime', //
];

/// Puts a diagram together, a part at a time.
class _Put {
  _Put([this.layout = kPlacedLayout]);
  final String layout;
  final shapes = <PlanShape>[];
  final arrows = <PlanArrow>[];

  int shape(FlowShape kind, double x, double y, double w, double h,
      {String words = '', String color = 'ink', int? group, Map<String, dynamic>? look}) {
    shapes.add(PlanShape(kind, words,
        color: color,
        box: Rect.fromLTWH(x, y, w, h),
        asIs: true,
        group: group,
        extra: {'layout': layout, ...?look}));
    return shapes.length - 1;
  }

  /// Letters by themselves.
  int words(String s, double x, double y, {double w = 48, int? group}) =>
      shape(FlowShape.words, x - w / 2, y - 16.5, w, 33, words: s, color: '', group: group);

  /// A symbol made of [lines], in hundredths of its box, filled only if [fill].
  int symbol(List<List<double>> lines, double x, double y, double w, double h,
          {String color = '',
          String words = '',
          String fill = 'none',
          int? group,
          Map<String, dynamic>? look}) =>
      shape(FlowShape.step, x, y, w, h,
          color: color, words: words, group: group, look: {'path': lines, 'fill': fill, ...?look});

  /// Joins [a] to [b], or to a place on the page. [out] and [into] are how far
  /// across and down each of them it is.
  void join(int a, int? b,
      {Offset? out,
      Offset? into,
      Offset? to,
      FlowSide? leaves,
      FlowSide? arrives,
      String? color,
      String heads = 'none',
      String route = 'straight',
      bool dashed = false,
      Map<String, dynamic>? look}) {
    arrows.add(PlanArrow(a, b,
        leavesAt: out,
        arrivesAt: into,
        end: to,
        leaves: leaves,
        arrives: arrives,
        color: color,
        heads: heads,
        route: route,
        dashed: dashed,
        extra: look));
  }

  DiagramPlan get plan => DiagramPlan(shapes, arrows, keep: false);
}

/// A line across the middle of its box with an arrowhead [wide] by it, and one
/// at its start too for [both].
List<List<double>> lineWithTip(double wide, {bool both = false}) {
  final tip = 800 / wide;
  return [
    [0, 50, 100, 50],
    [100 - tip, 0, 100, 50, 100 - tip, 100],
    if (both) [tip, 0, 0, 50, tip, 100],
  ];
}

const _solid = {'lineWidth': 0};

/// Who does what, in lanes.
DiagramPlan processStarter() {
  final p = _Put();
  final a = p.shape(FlowShape.start, 62, 42, 110, 46, color: 'fern');
  final b = p.shape(FlowShape.step, 222, 42, 120, 46);
  final c = p.shape(FlowShape.step, 222, 172, 120, 46, color: 'sky');
  final d = p.shape(FlowShape.start, 402, 172, 110, 46, color: 'fern');
  p
    ..join(a, b, heads: 'end', route: 'elbow')
    ..join(b, c, heads: 'end', route: 'elbow')
    ..join(c, d, heads: 'end', route: 'elbow')
    ..shape(FlowShape.frame, 0, 0, 560, 130, color: '', look: const {'band': 30, 'turn': 270, 'align': 'center'})
    ..shape(FlowShape.frame, 0, 130, 560, 130, color: '', look: const {'band': 30, 'turn': 270, 'align': 'center'});
  return p.plan;
}

/// What happened when: each is joined to the line at its own time.
DiagramPlan timelineStarter() {
  final p = _Put(kLineLayout);
  const wide = 660.0, y = 124.0;
  final boxes = [
    for (final (i, c) in const ['ink', 'fern', 'brass', 'sky'].indexed)
      p.shape(FlowShape.step, 20.0 + i * 152, i.isEven ? 20 : 182, 140, 48, color: c)
  ];
  final line = p.symbol(lineWithTip(wide), 0, y - 7, wide, 14);
  for (final (i, b) in boxes.indexed) {
    p.join(b, line,
        out: Offset(.5, i.isEven ? 1 : 0),
        into: Offset((90 + i * 152) / wide, .5),
        color: p.shapes[b].color,
        look: const {'tips': ['none', 'dot'], 'tipSize': 10});
  }
  return p.plan;
}

/// Every way through some work, and the longest in red.
DiagramPlan criticalPathStarter() {
  final p = _Put();
  int at(double x, double y, String c) => p.shape(FlowShape.ellipse, x, y, 64, 64, color: c);
  final a = at(0, 80, 'coral'), b = at(150, 0, 'coral'), c = at(150, 160, 'ink');
  final d = at(300, 0, 'coral'), e = at(300, 160, 'ink'), f = at(450, 80, 'coral');
  const long = {'lineWidth': 3};
  p
    ..join(a, b, heads: 'end', color: 'coral', look: long)
    ..join(b, d, heads: 'end', color: 'coral', look: long)
    ..join(d, f, heads: 'end', color: 'coral', look: long)
    ..join(a, c, heads: 'end')
    ..join(c, e, heads: 'end')
    ..join(e, f, heads: 'end');
  return p.plan;
}

/// Steps, and how good or bad each of them is.
DiagramPlan journeyStarter() {
  final p = _Put();
  const moods = [('brass', 120.0), ('fern', 80.0), ('coral', 176.0), ('fern', 92.0)];
  final steps = [
    for (var i = 0; i < moods.length; i++)
      p.shape(FlowShape.step, i * 150.0, 0, 130, 44)
  ];
  final dots = [
    for (final (i, (c, y)) in moods.indexed)
      p.shape(FlowShape.ellipse, i * 150.0 + 56, y, 18, 18,
          color: c, look: {..._solid, 'fill': c})
  ];
  for (var i = 0; i < moods.length; i++) {
    p.join(steps[i], dots[i], dashed: true,
        out: const Offset(.5, 1), into: const Offset(.5, 0), look: const {'lineWidth': 1});
  }
  for (var i = 1; i < moods.length; i++) {
    p.join(dots[i - 1], dots[i], route: 'curve',
        leaves: FlowSide.right, arrives: FlowSide.left, look: const {'lineWidth': 2});
  }
  return p.plan;
}

/// Two things, and what they share.
DiagramPlan vennStarter() {
  final p = _Put();
  const size = 230.0, apart = 135.0;
  p
    ..shape(FlowShape.ellipse, 0, 0, size, size,
        color: 'ink', group: 0,
        look: const {'fill': 'ink', 'fillAlpha': .16, 'align': 'left', 'pad': [22, 0]})
    ..shape(FlowShape.ellipse, apart, 0, size, size,
        color: 'coral', group: 0,
        look: const {'fill': 'coral', 'fillAlpha': .16, 'align': 'right', 'pad': [22, 0]});
  // What is in both: from where they meet to where they meet.
  const left = Rect.fromLTWH(0, 0, size, size), right = Rect.fromLTWH(apart, 0, size, size);
  final both = Path.combine(PathOperation.intersect, Path()..addOval(left), Path()..addOval(right));
  final r = both.getBounds();
  p.symbol(flowPathIn(both, r), r.left, r.top, r.width, r.height,
      color: 'orchid', fill: 'orchid', group: 0, look: const {'lineWidth': 0, 'fillAlpha': .14});
  return p.plan;
}

/// Things put by how much of each of two things they are.
DiagramPlan quadrantStarter() {
  final p = _Put();
  const w = 190.0, h = 130.0;
  for (final (i, c) in const ['sky', 'fern', 'coral', 'brass'].indexed) {
    p.shape(FlowShape.step, 24 + (i.isEven ? 0 : w + 6), i < 2 ? 0 : h + 6, w, h,
        color: c, group: 0, look: const {'lineWidth': 0, 'valign': 'top', 'radius': 4});
  }
  p
    ..symbol(const [[50, 100, 50, 0], [0, 3, 50, 0, 100, 3]], 2, 0, 14, 2 * h + 6, group: 0)
    ..symbol(lineWithTip(2 * w + 6), 24, 2 * h + 14, 2 * w + 6, 14, group: 0);
  for (final (x, y, c) in const [(110.0, 74.0, 'sky'), (320.0, 60.0, 'fern'), (290.0, 214.0, 'brass')]) {
    p.shape(FlowShape.ellipse, x, y, 16, 16, color: c, look: {..._solid, 'fill': c});
  }
  return p.plan;
}

/// Four boxes with a name each: [names] are strengths, weaknesses,
/// opportunities and threats.
DiagramPlan swotStarter(List<String> names) {
  final p = _Put();
  for (final (i, c) in const ['fern', 'coral', 'sky', 'brass'].indexed) {
    p.shape(FlowShape.step, i.isEven ? 0 : 252, i < 2 ? 0 : 152, 240, 140,
        color: c,
        words: '**${names[i]}**\n',
        group: 0,
        look: const {'align': 'left', 'valign': 'top', 'pad': [12, 10]});
  }
  return p.plan;
}

/// A problem, and what leads to it.
DiagramPlan fishboneStarter() {
  final p = _Put(kLineLayout);
  const wide = 470.0, y = 150.0;
  final head = p.shape(FlowShape.step, wide + 34, y - 32, 140, 64, color: 'coral');
  final spine = p.symbol(const [[0, 50, 100, 50]], 0, y - 7, wide, 14);
  p.join(spine, head, out: const Offset(1, .5), into: const Offset(0, .5), heads: 'end');
  for (final (i, c) in const ['ink', 'fern', 'sky', 'brass'].indexed) {
    final x = (i ~/ 2) * 220.0, up = i.isEven;
    final cause = p.shape(FlowShape.step, x, up ? 0 : 254, 130, 46, color: c);
    p.join(cause, spine,
        out: Offset(.5, up ? 1 : 0), into: Offset((x + 150) / wide, .5), color: c);
  }
  return p.plan;
}

/// Who says what to whom, one under another. Each has a line down from it, and
/// what is said goes from line to line.
DiagramPlan sequenceStarter() {
  final p = _Put(kLifelineLayout);
  const tall = 276.0;
  final who = [
    for (final (i, c) in const ['ink', 'fern', 'brass'].indexed)
      p.shape(FlowShape.step, i * 200.0, 0, 130, tall, color: c, look: const {'stem': 46})
  ];
  void say(int a, int b, double y, {bool back = false}) =>
      p.join(who[a], who[b],
          out: Offset(.5, y / tall), into: Offset(.5, y / tall), heads: 'end', dashed: back);
  say(0, 1, 96);
  say(1, 2, 141);
  say(2, 1, 186, back: true);
  say(1, 0, 231, back: true);
  return p.plan;
}

/// A head and shoulders in the top of its box, with room for a name under it.
List<List<double>> get _person => flowPathIn(
    Path()
      ..addOval(const Rect.fromLTWH(33, 0, 24, 24))
      ..addPolygon([
        const Offset(18, 60),
        for (var i = 0; i <= 12; i++)
          const Offset(45, 54) + Offset.fromDirection(math.pi + i * math.pi / 12, 27),
        const Offset(72, 60),
      ], true),
    const Rect.fromLTWH(0, 0, 90, 90));

/// Somebody, and the parts of a thing they use.
DiagramPlan systemStarter() {
  final p = _Put();
  final who = p.symbol(_person, 0, 85, 90, 90,
      color: 'sky', fill: 'sky', look: const {'fillAlpha': .14, 'valign': 'bottom', 'pad': [2, 2]});
  final a = p.shape(FlowShape.step, 170, 96, 120, 50);
  final b = p.shape(FlowShape.step, 350, 44, 120, 50, color: 'fern');
  final c = p.shape(FlowShape.data, 360, 140, 100, 70, color: 'orchid');
  p
    ..join(who, a, heads: 'end', route: 'elbow', out: const Offset(.82, .4), into: const Offset(0, .5))
    ..join(a, b, heads: 'end', route: 'elbow')
    ..join(a, c, heads: 'end', route: 'elbow')
    ..shape(FlowShape.frame, 146, 0, 348, 236, color: '', look: const {'dash': true});
  return p.plan;
}

List<List<double>> _gate(void Function(Path) draw) {
  final path = Path();
  draw(path);
  return flowPathIn(path, const Rect.fromLTWH(0, 0, 70, 50));
}

/// (A and B) or not C.
DiagramPlan logicGatesStarter() {
  final p = _Put();
  final and = _gate((g) => g
    ..moveTo(0, 0)
    ..lineTo(45, 0)
    ..arcToPoint(const Offset(45, 50), radius: const Radius.circular(25))
    ..lineTo(0, 50)
    ..close());
  final or = _gate((g) => g
    ..moveTo(0, 0)
    ..quadraticBezierTo(46, 0, 70, 25)
    ..quadraticBezierTo(46, 50, 0, 50)
    ..quadraticBezierTo(17, 25, 0, 0)
    ..close());
  final not = _gate((g) => g
    ..moveTo(10, 4)
    ..lineTo(52, 25)
    ..lineTo(10, 46)
    ..close()
    ..addOval(Rect.fromCircle(center: const Offset(56, 25), radius: 4)));
  const tint = {'fillAlpha': .14};
  final a = p.words('A', 16, 26), b = p.words('B', 16, 48), c = p.words('C', 16, 122);
  final g1 = p.symbol(and, 90, 12, 70, 50, color: 'ink', fill: 'ink', look: tint);
  final g2 = p.symbol(not, 90, 97, 70, 50, color: 'coral', fill: 'coral', look: tint);
  final g3 = p.symbol(or, 230, 54, 70, 50, color: 'fern', fill: 'fern', look: tint);
  final q = p.words('Q', 362, 79);
  void wire(int a, int b, Offset out, Offset into) =>
      p.join(a, b, out: out, into: into, route: 'elbow',
          leaves: FlowSide.right, arrives: FlowSide.left);
  wire(a, g1, const Offset(.8, .5), const Offset(0, .28));
  wire(b, g1, const Offset(.8, .5), const Offset(0, .72));
  wire(c, g2, const Offset(.8, .5), const Offset(.14, .5));
  wire(g1, g3, const Offset(1, .5), const Offset(.08, .26));
  wire(g2, g3, const Offset(.86, .5), const Offset(.08, .74));
  wire(g3, q, const Offset(1, .5), const Offset(.2, .5));
  return p.plan;
}

/// A branch that leaves and comes back.
DiagramPlan gitStarter() {
  final p = _Put();
  int commit(double x, double y, String c) =>
      p.shape(FlowShape.ellipse, x, y, 24, 24, color: c, look: {..._solid, 'fill': c});
  final main = p.shape(FlowShape.start, 0, 95.5, 90, 33, words: 'main');
  final feature = p.shape(FlowShape.start, 130, 0, 100, 33, words: 'feature', color: 'fern');
  final a = commit(130, 100, 'ink'), b = commit(210, 100, 'ink');
  final e = commit(450, 100, 'ink'), f = commit(540, 100, 'ink');
  final c = commit(290, 4.5, 'fern'), d = commit(370, 4.5, 'fern');
  void on(int x, int y, String color) => p.join(x, y,
      color: color, route: 'curve', leaves: FlowSide.right, arrives: FlowSide.left,
      look: const {'lineWidth': 3});
  on(main, a, 'ink');
  on(a, b, 'ink');
  on(b, e, 'ink');
  on(e, f, 'ink');
  on(b, c, 'fern');
  on(c, d, 'fern');
  on(d, e, 'fern');
  p.join(feature, c, dashed: true, color: 'fern',
      leaves: FlowSide.right, arrives: FlowSide.left);
  return p.plan;
}

/// A cell, a switch, a resistor and a lamp, one after another.
DiagramPlan circuitStarter() {
  final p = _Put();
  // Those on their sides have their name over them, the others beside them.
  const over = {'valign': 'top', 'pad': [2, 0]};
  const beside = {'align': 'left', 'pad': [46, 0]};
  final resistor = p.symbol(const [
    [0, 72, 20, 72, 25, 52, 35, 92, 45, 52, 55, 92, 65, 52, 75, 92, 80, 72, 100, 72],
  ], 130, 0, 100, 60, look: over);
  final lamp = p.symbol([
    ...flowPathIn(Path()..addOval(const Rect.fromLTWH(3, 25, 34, 34)),
        const Rect.fromLTWH(0, 0, 100, 84)),
    const [20, 0, 20, 29.8],
    const [20, 70.2, 20, 100],
    const [8, 35.7, 32, 64.3],
    const [32, 35.7, 8, 64.3],
  ], 340, 86, 100, 84, look: beside);
  final cell = p.symbol(const [
    [0, 72, 46, 72],
    [46, 46, 46, 98],
    [54, 58, 54, 86],
    [54, 72, 100, 72],
  ], 130, 190, 100, 60, look: over);
  final open = p.symbol(const [
    [20, 0, 20, 28],
    [20, 100, 20, 72],
    [20, 72, 38, 32],
  ], -20, 86, 100, 84, look: beside);
  void wire(int a, int b, Offset out, FlowSide by, Offset into, FlowSide in_) =>
      p.join(a, b, out: out, into: into, leaves: by, arrives: in_, route: 'elbow', look: const {'radius': 0});
  const l = Offset(0, .72), r = Offset(1, .72), t = Offset(.2, 0), b = Offset(.2, 1);
  wire(open, resistor, t, FlowSide.top, l, FlowSide.left);
  wire(resistor, lamp, r, FlowSide.right, t, FlowSide.top);
  wire(lamp, cell, b, FlowSide.bottom, r, FlowSide.right);
  wire(cell, open, l, FlowSide.left, b, FlowSide.bottom);
  return p.plan;
}

/// Something, and what pushes and pulls on it.
DiagramPlan forcesStarter() {
  final p = _Put();
  final it = p.shape(FlowShape.step, 130, 120, 110, 70);
  for (final (side, to, c) in const [
    (FlowSide.top, Offset(185, 10), 'fern'),
    (FlowSide.bottom, Offset(185, 300), 'coral'),
    (FlowSide.left, Offset(30, 155), 'sky'),
    (FlowSide.right, Offset(380, 155), 'brass'),
  ]) {
    p.join(it, null, leaves: side, to: to, color: c, heads: 'end', look: const {'lineWidth': 3});
  }
  return p.plan;
}

/// Light from a thing at twice the focal length, through a lens.
DiagramPlan raysStarter() {
  final p = _Put();
  const wide = 500.0, y = 110.0, lens = 250.0, f = 85.0, high = 60.0;
  final axis = p.symbol(const [[0, 50, 100, 50], [33, 20, 33, 80], [67, 20, 67, 80]],
      0, y - 7, wide, 14, look: const {'dash': true, 'dashes': [6, 5], 'lineWidth': 1.2});
  final glass = p.shape(FlowShape.ellipse, lens - 16, 0, 32, 2 * y,
      color: 'sky', look: const {'fill': 'sky', 'fillAlpha': .2});
  p
    ..words('F', lens - f, y + 24)
    ..words('F', lens + f, y - 24);
  const from = Offset(lens - 2 * f, y - high), to = Offset(lens + 2 * f, y + high);
  for (final tip in [from, to]) {
    p.join(axis, null, out: Offset(tip.dx / wide, .5), to: tip,
        heads: 'end', color: 'ink', look: const {'lineWidth': 3});
  }
  for (final at in [from.dy, y, to.dy]) {
    final on = Offset(.5, at / (2 * y));
    p
      ..arrows.add(PlanArrow(null, glass,
          start: from, arrivesAt: on, color: 'coral', heads: 'none', route: 'straight'))
      ..join(glass, null, out: on, to: to, color: 'coral');
  }
  return p.plan;
}

/// What an electron falls between. They crowd together towards the top.
DiagramPlan energyLevelsStarter() {
  final p = _Put();
  final levels = [
    for (final (i, y) in const [230.0, 104.0, 48.0, 12.0].indexed)
      p.symbol(const [[0, 50, 76, 50]], 0, y, 320, 26,
          color: 'ink',
          words: 'n = ${i + 1}',
          look: const {'align': 'right', 'pad': [6, 0], 'lineWidth': 3})
  ];
  for (final (a, b, x, c) in const [
    (2, 1, .16, 'coral'), (3, 1, .32, 'sky'), (1, 0, .48, 'orchid'), (2, 0, .62, 'brass'), //
  ]) {
    p.join(levels[a], levels[b], out: Offset(x, .5), into: Offset(x, .5), heads: 'end', color: c);
  }
  return p.plan;
}

/// Squares are male, circles female, and a filled one has it.
DiagramPlan pedigreeStarter() {
  final p = _Put();
  const size = 46.0;
  int one(double x, double y, bool male, bool has) =>
      p.shape(male ? FlowShape.step : FlowShape.ellipse, x, y, size, size,
          color: 'ink', look: {'fill': has ? 'ink' : 'page', if (male) 'radius': 0});
  final a = one(60, 0, true, false), b = one(200, 0, false, true);
  // Where the line to their children starts.
  final between = p.shape(FlowShape.ellipse, 151, size / 2 - 2, 4, 4,
      color: '', look: const {'lineWidth': 0, 'fill': 'soft'});
  p
    ..join(a, between, leaves: FlowSide.right, arrives: FlowSide.left)
    ..join(b, between, leaves: FlowSide.left, arrives: FlowSide.right);
  for (final (x, male, has) in const [(0.0, false, false), (130.0, true, true), (260.0, false, false)]) {
    p.join(between, one(x, 130, male, has),
        leaves: FlowSide.bottom, arrives: FlowSide.top, route: 'elbow', look: const {'radius': 0});
  }
  return p.plan;
}

/// What two parents can pass on.
DiagramPlan punnettStarter() {
  final p = _Put();
  const size = 76.0, from = 44.0, line = 1.6;
  const cells = ['BB', 'Bb', 'Bb', 'bb'];
  for (final (i, s) in cells.indexed) {
    p.shape(FlowShape.step, from + (i % 2) * size, 34 + (i ~/ 2) * size, size + line, size + line,
        color: s == 'bb' ? 'brass' : 'fern', words: s, group: 0, look: const {'radius': 0});
  }
  for (final (i, s) in const ['B', 'b'].indexed) {
    p
      ..words(s, from + size * (i + .5), 16, group: 0)
      ..words(s, 22, 34 + size * (i + .5), group: 0);
  }
  return p.plan;
}

/// Everything from -1 up to 2, but not 2 itself.
DiagramPlan numberLineStarter() {
  final p = _Put();
  const gap = 64.0, wide = gap * 8;
  double x(int n) => (n + 4) * gap;
  p.symbol([
    ...lineWithTip(wide, both: true),
    for (var n = -3; n <= 3; n++) [x(n) / wide * 100, 14, x(n) / wide * 100, 86],
  ], 0, 11, wide, 14, group: 0);
  final a = p.shape(FlowShape.ellipse, x(-1) - 7, 11, 14, 14, look: const {'fill': 'ink'});
  final b = p.shape(FlowShape.ellipse, x(2) - 7, 11, 14, 14, look: const {'fill': 'page', 'lineWidth': 2.4});
  p.join(a, b, leaves: FlowSide.right, arrives: FlowSide.left, color: 'ink', look: const {'lineWidth': 6});
  for (var n = -3; n <= 3; n++) {
    p.words(n < 0 ? '−${-n}' : '$n', x(n), 42, group: 0);
  }
  return p.plan;
}

/// What a [kind] with places of its own starts as. [swot] names its four boxes.
DiagramPlan placedStarter(DiagramKind kind, {required List<String> swot}) =>
    switch (kind) {
      DiagramKind.process => processStarter(),
      DiagramKind.timeline => timelineStarter(),
      DiagramKind.criticalPath => criticalPathStarter(),
      DiagramKind.journey => journeyStarter(),
      DiagramKind.venn => vennStarter(),
      DiagramKind.quadrant => quadrantStarter(),
      DiagramKind.swot => swotStarter(swot),
      DiagramKind.fishbone => fishboneStarter(),
      DiagramKind.sequence => sequenceStarter(),
      DiagramKind.system => systemStarter(),
      DiagramKind.logicGates => logicGatesStarter(),
      DiagramKind.git => gitStarter(),
      DiagramKind.circuit => circuitStarter(),
      DiagramKind.forces => forcesStarter(),
      DiagramKind.rays => raysStarter(),
      DiagramKind.energyLevels => energyLevelsStarter(),
      DiagramKind.pedigree => pedigreeStarter(),
      DiagramKind.punnett => punnettStarter(),
      DiagramKind.numberLine => numberLineStarter(),
      _ => throw ArgumentError('${kind.name} is lined up by its arrows'),
    };
