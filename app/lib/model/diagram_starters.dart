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

import 'arrow_sorts.dart';
import 'diagram_kinds.dart';
import 'diagram_plan.dart';
import 'flow_look.dart' show flowPathIn;
import 'flow_parts.dart';
import 'flowchart.dart';
import 'number_line.dart';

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
class DiagramPut {
  DiagramPut(this.kind, [this.layout = kPlacedLayout]);
  final DiagramKind kind;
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
  int words(String s, double x, double y,
          {double w = 48, int? group, Map<String, dynamic>? look}) =>
      shape(FlowShape.words, x - w / 2, y - 16.5, w, 33,
          words: s, color: '', group: group, look: look);

  /// A symbol made of [lines], in hundredths of its box, filled only if [fill].
  int symbol(List<List<double>> lines, double x, double y, double w, double h,
          {String color = '',
          String words = '',
          String fill = 'none',
          int? group,
          Map<String, dynamic>? look}) =>
      shape(FlowShape.step, x, y, w, h,
          color: color, words: words, group: group, look: {'path': lines, 'fill': fill, ...?look});

  /// One of the symbols of this kind of diagram.
  int part(FlowPart p, double x, double y,
      {String? color, String words = '', int turn = 0, Map<String, dynamic>? look}) {
    final size = p.sizeAt(turn), c = color ?? p.color;
    return shape(p.kind, x, y, size.width, size.height,
        color: c, words: words, look: {...p.look(c, turn), ...?look});
  }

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

  DiagramPlan get plan => DiagramPlan(shapes, arrows, keep: false, kind: kind);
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
  final p = DiagramPut(DiagramKind.process);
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
  final p = DiagramPut(DiagramKind.timeline, kLineLayout);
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

/// Steps, and how good or bad each of them is.
DiagramPlan journeyStarter() {
  final p = DiagramPut(DiagramKind.journey);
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
  final p = DiagramPut(DiagramKind.venn);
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
  final p = DiagramPut(DiagramKind.quadrant);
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
  final p = DiagramPut(DiagramKind.swot);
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
  final p = DiagramPut(DiagramKind.fishbone, kLineLayout);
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
  final p = DiagramPut(DiagramKind.sequence, kLifelineLayout);
  const tall = 276.0;
  final who = [
    for (final (i, c) in const ['ink', 'fern', 'brass'].indexed)
      p.shape(FlowShape.step, i * 200.0, 0, 130, tall, color: c, look: const {'stem': 46})
  ];
  void say(int a, int b, double y, {bool back = false}) =>
      p.join(who[a], who[b],
          out: Offset(.5, y / tall), into: Offset(.5, y / tall),
          heads: 'end', look: back ? ArrowSort.reply.fresh : null);
  say(0, 1, 96);
  say(1, 2, 141);
  say(2, 1, 186, back: true);
  say(1, 0, 231, back: true);
  return p.plan;
}

/// Somebody, and the parts of a thing they use.
DiagramPlan systemStarter() {
  final p = DiagramPut(DiagramKind.system);
  final who = p.part(FlowPart.person, -10, 88);
  final a = p.shape(FlowShape.step, 170, 96, 120, 50);
  final b = p.shape(FlowShape.step, 350, 44, 120, 50, color: 'fern');
  final c = p.shape(FlowShape.data, 360, 140, 100, 70, color: 'orchid');
  p
    ..join(who, a, heads: 'end', route: 'elbow', out: const Offset(.75, .5), into: const Offset(0, .5))
    ..join(a, b, heads: 'end', route: 'elbow')
    ..join(a, c, heads: 'end', route: 'elbow')
    ..shape(FlowShape.frame, 146, 0, 348, 236, color: '', look: const {'dash': true});
  return p.plan;
}

/// (A and B) or not C.
DiagramPlan logicGatesStarter() {
  final p = DiagramPut(DiagramKind.logicGates);
  // Names to type over, as those are that come with a letter put in later.
  int signal(FlowPart part, String s, double x, double y) =>
      p.part(part, x, y - 15, words: s, look: {'auto': s});
  final a = signal(FlowPart.gateIn, 'A', 0, 17), b = signal(FlowPart.gateIn, 'B', 0, 57);
  final c = signal(FlowPart.gateIn, 'C', 0, 122);
  final g1 = p.part(FlowPart.and, 90, 12), g2 = p.part(FlowPart.not, 90, 97);
  final g3 = p.part(FlowPart.or, 230, 54);
  final q = signal(FlowPart.gateOut, 'Q', 348, 79);
  void wire(int a, int b, Offset out, Offset into) =>
      p.join(a, b, out: out, into: into, route: 'elbow',
          leaves: FlowSide.right, arrives: FlowSide.left);
  const top = Offset(0, .28), foot = Offset(0, .72), end = Offset(1, .5);
  wire(a, g1, end, top);
  wire(b, g1, end, foot);
  wire(c, g2, end, const Offset(0, .5));
  wire(g1, g3, end, top);
  wire(g2, g3, end, foot);
  wire(g3, q, end, const Offset(0, .5));
  return p.plan;
}

/// A branch that leaves and comes back.
DiagramPlan gitStarter() {
  final p = DiagramPut(DiagramKind.git);
  int commit(double x, double y, String c) => p.part(FlowPart.commit, x, y, color: c);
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
  final p = DiagramPut(DiagramKind.circuit);
  final resistor = p.part(FlowPart.resistor, 130, 0);
  final lamp = p.part(FlowPart.lamp, 340, 86, turn: 1);
  final cell = p.part(FlowPart.cell, 130, 190);
  final open = p.part(FlowPart.switchOpen, -20, 86, turn: 1);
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
  final p = DiagramPut(DiagramKind.forces);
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

/// The line through the middle of a lens, [wide] long, with a mark at each of
/// [foci] along it.
List<List<double>> axisPath(double wide, List<double> foci) => [
      const [0, 50, 100, 50],
      for (final x in foci) [x / wide * 100, 20, x / wide * 100, 80],
    ];

/// Something standing on that line, or hanging [down] from it.
List<List<double>> standingPath({bool down = false}) => [
      const [50, 0, 50, 100],
      down ? const [0, 82, 50, 100, 100, 82] : const [0, 18, 50, 0, 100, 18],
    ];

/// The colour of light on its way to a lens or a mirror, and on from there.
const kRayTo = 'coral', kRayOn = 'brass';

/// Light from a thing [away] from a lens or a mirror [through] whose focus is
/// [f] from it. All in pixels, and [measured] shows how far everything is.
DiagramPlan raysStarter(
    {FlowPart through = FlowPart.convexLens,
    double f = 85,
    double away = 170,
    double high = 59.5,
    bool measured = false}) {
  final p = DiagramPut(DiagramKind.rays);
  const y = 110.0;
  final lens = math.max(250.0, away + 80), wide = lens * 2;
  // Where everything goes is worked out from these three once they are on the
  // page (`placeRays`): the line, the lens and the thing it is of.
  final axis = p.symbol(axisPath(wide, [lens - f, lens + f]), 0, y - 7, wide, 14,
      look: {
        'dash': true, 'dashes': const [6, 5], 'lineWidth': 1.2, 'ray': 'axis', //
        'optics': {'f': f, 'two': true},
        if (measured) 'measure': true,
      });
  final glass = p.part(through, lens - 16, 0, look: const {'ray': 'optic'});
  final (thing, image) = (
    p.symbol(standingPath(), lens - away - 8, y - high, 16, high,
        color: 'ink', look: const {'ray': 'object', 'lineWidth': 3}),
    p.symbol(standingPath(down: true), lens + 2 * f - 8, y, 16, high,
        color: 'ink', look: const {'ray': 'image', 'lineWidth': 3}),
  );
  for (final (x, role) in [(lens - f, 'near'), (lens + f, 'far')]) {
    p.shape(FlowShape.words, x - 24, y + (role == 'near' ? 8 : -40), 48, 33,
        words: 'F', color: '', look: {'ray': role});
  }
  assert(axis == 0);
  for (final (i, h) in [high, 0.0, -high].indexed) {
    final on = Offset(.5, (y - h) / (2 * y));
    p
      ..join(thing, glass, out: const Offset(.5, 0), into: on, color: kRayTo, look: {'ray': 'in$i'})
      ..join(glass, image, out: on, into: const Offset(.5, 1), color: kRayOn, look: {'ray': 'out$i'});
  }
  return p.plan;
}

/// What an electron falls between. They crowd together towards the top.
DiagramPlan energyLevelsStarter() {
  final p = DiagramPut(DiagramKind.energyLevels);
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
  final p = DiagramPut(DiagramKind.pedigree);
  const size = 46.0;
  final a = p.part(FlowPart.male, 60, 0), b = p.part(FlowPart.femaleHas, 200, 0);
  // Where the line to their children starts.
  final between = p.shape(FlowShape.ellipse, 151, size / 2 - 2, 4, 4,
      color: '', look: const {'lineWidth': 0, 'fill': 'soft'});
  p
    ..join(a, between, leaves: FlowSide.right, arrives: FlowSide.left)
    ..join(b, between, leaves: FlowSide.left, arrives: FlowSide.right);
  for (final (x, who) in const [(0.0, FlowPart.female), (130.0, FlowPart.maleHas), (260.0, FlowPart.female)]) {
    p.join(between, p.part(who, x, 130),
        leaves: FlowSide.bottom, arrives: FlowSide.top, route: 'elbow', look: const {'radius': 0});
  }
  return p.plan;
}

/// What two parents can pass on.
DiagramPlan punnettStarter() {
  final p = DiagramPut(DiagramKind.punnett);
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
  final p = DiagramPut(DiagramKind.numberLine);
  const scale = LineScale(-3, 1, 7), wide = kLineGap * 8;
  double x(int n) => (n + 4) * kLineGap;
  p.symbol(numberLinePath(wide, kLineTall, scale.count), 0, 0, wide, kLineTall,
      look: {'line': 'axis', 'scale': scale.toJson()});
  int point(FlowPart part, int n) => p.part(
      part, x(n) - part.sizeAt().width / 2, kLineDown - part.sizeAt().height / 2,
      color: 'ink', look: const {'line': 'point'});
  for (var i = 0; i < scale.count; i++) {
    final s = scale.say(scale.at(i.toDouble()));
    p.shape(FlowShape.words, x(i - 3) - 24, kLineDown + 24 - 16.5, 48, 33,
        words: s, color: '', look: {'line': 'number', 'tick': i, 'said': s});
  }
  p.join(point(FlowPart.pointIn, -1), point(FlowPart.pointOut, 2),
      leaves: FlowSide.right, arrives: FlowSide.left, color: 'ink', look: kSpanLook);
  return p.plan;
}

/// What a [kind] with places of its own starts as. [swot] names its four boxes.
DiagramPlan placedStarter(DiagramKind kind, {required List<String> swot}) =>
    switch (kind) {
      DiagramKind.process => processStarter(),
      DiagramKind.timeline => timelineStarter(),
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
