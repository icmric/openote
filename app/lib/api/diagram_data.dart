/// Diagrams from a few plain facts: what an assistant says to have any kind of
/// diagram the Diagram window offers, with nothing about where things go.
///
/// Three ways to say one, whichever is the shortest for the kind ([DiagramWay]):
/// shapes and what joins them, Mermaid, or [diagramOfData]'s facts of its own.
/// [diagramForms] has an example of every kind, and a test draws them all.
library;

import 'dart:math' as math;
import 'dart:ui';

import '../model/arrow_sorts.dart';
import '../model/diagram_kinds.dart';
import '../model/diagram_layout.dart';
import '../model/diagram_plan.dart';
import '../model/diagram_starters.dart';
import '../model/flow_parts.dart';
import '../model/flowchart.dart';
import '../model/number_line.dart';
import '../model/ray_measures.dart' show kRayCm;
import '../state/diagram_blocks.dart' show flowSizeFor, flowWordsSize;

/// How a kind of diagram is said.
enum DiagramWay { shapes, mermaid, data }

/// What is wrong with what was said, for whoever said it to put right.
class DiagramDataError implements Exception {
  const DiagramDataError(this.message);
  final String message;
  @override
  String toString() => message;
}

typedef DiagramForm = ({DiagramWay way, String says, Object example});

/// How to say each kind, with an example that can be sent as it is. For
/// [DiagramWay.shapes] the example is `{shapes, arrows}`.
const Map<DiagramKind, DiagramForm> diagramForms = {
  DiagramKind.flowchart: (
    way: DiagramWay.shapes,
    says: 'Label every way out of a decision. A step that is a sum (total = '
        'total + i), an "Input n", an "Output total" and a question such as '
        'i <= n? can be worked out by the person with Run.',
    example: {
      'shapes': [
        {'id': 'start', 'text': 'Start', 'shape': 'start'},
        {'id': 'n', 'text': 'Input n', 'shape': 'io'},
        {'id': 'big', 'text': 'n > 10?', 'shape': 'decision'},
        {'id': 'yes', 'text': 'Output "big"', 'shape': 'io'},
        {'id': 'end', 'text': 'End', 'shape': 'start'},
      ],
      'arrows': [
        {'from': 'start', 'to': 'n'},
        {'from': 'n', 'to': 'big'},
        {'from': 'big', 'to': 'yes', 'text': 'yes'},
        {'from': 'big', 'to': 'end', 'text': 'no'},
        {'from': 'yes', 'to': 'end'},
      ],
    },
  ),
  DiagramKind.mindMap: (
    way: DiagramWay.shapes,
    says: 'Arrows go out from the middle. Branches get their own colours.',
    example: {
      'shapes': [
        {'id': 'm', 'text': 'Rivers'},
        {'id': 'a', 'text': 'Source'},
        {'id': 'b', 'text': 'Mouth'},
        {'id': 'c', 'text': 'Delta'},
      ],
      'arrows': [
        {'from': 'm', 'to': 'a'},
        {'from': 'm', 'to': 'b'},
        {'from': 'b', 'to': 'c'},
      ],
    },
  ),
  DiagramKind.orgChart: (
    way: DiagramWay.shapes,
    says: 'Arrows go from who leads to who is led.',
    example: {
      'shapes': [
        {'id': 'p', 'text': 'Principal'},
        {'id': 'a', 'text': 'Deputy'},
        {'id': 'b', 'text': 'Registrar'},
      ],
      'arrows': [
        {'from': 'p', 'to': 'a'},
        {'from': 'p', 'to': 'b'},
      ],
    },
  ),
  DiagramKind.process: (
    way: DiagramWay.shapes,
    says: 'Who does what. A lane is a shape the others are in, in order from '
        'the top. Steps go across in the order of their arrows.',
    example: {
      'shapes': [
        {'id': 'shop', 'text': 'Shop'},
        {'id': 'depot', 'text': 'Depot'},
        {'id': 'a', 'text': 'Order', 'shape': 'start', 'in': 'shop'},
        {'id': 'b', 'text': 'Pack', 'in': 'depot'},
        {'id': 'c', 'text': 'Send', 'in': 'depot'},
        {'id': 'd', 'text': 'Received', 'shape': 'start', 'in': 'shop'},
      ],
      'arrows': [
        {'from': 'a', 'to': 'b'},
        {'from': 'b', 'to': 'c'},
        {'from': 'c', 'to': 'd'},
      ],
    },
  ),
  DiagramKind.decisionTree: (
    way: DiagramWay.shapes,
    says: 'Questions are decisions. Label the ways out of each.',
    example: {
      'shapes': [
        {'id': 'q', 'text': 'Has a backbone?', 'shape': 'decision'},
        {'id': 'a', 'text': 'Vertebrate'},
        {'id': 'b', 'text': 'Invertebrate'},
      ],
      'arrows': [
        {'from': 'q', 'to': 'a', 'text': 'Yes'},
        {'from': 'q', 'to': 'b', 'text': 'No'},
      ],
    },
  ),
  DiagramKind.conceptMap: (
    way: DiagramWay.shapes,
    says: 'The words on an arrow say how the two are joined.',
    example: {
      'shapes': [
        {'id': 'a', 'text': 'Plants'},
        {'id': 'b', 'text': 'Oxygen'},
        {'id': 'c', 'text': 'Light'},
      ],
      'arrows': [
        {'from': 'a', 'to': 'b', 'text': 'make'},
        {'from': 'a', 'to': 'c', 'text': 'need'},
      ],
    },
  ),
  DiagramKind.familyTree: (
    way: DiagramWay.shapes,
    says: 'Join each child to both parents.',
    example: {
      'shapes': [
        {'id': 'a', 'text': 'Ann'},
        {'id': 'b', 'text': 'Bob'},
        {'id': 'c', 'text': 'Cal'},
      ],
      'arrows': [
        {'from': 'a', 'to': 'c'},
        {'from': 'b', 'to': 'c'},
      ],
    },
  ),
  DiagramKind.cycle: (
    way: DiagramWay.shapes,
    says: 'Arrows go round and back to the first.',
    example: {
      'shapes': [
        {'id': 'a', 'text': 'Evaporation'},
        {'id': 'b', 'text': 'Condensation'},
        {'id': 'c', 'text': 'Rain'},
      ],
      'arrows': [
        {'from': 'a', 'to': 'b'},
        {'from': 'b', 'to': 'c'},
        {'from': 'c', 'to': 'a'},
      ],
    },
  ),
  DiagramKind.timeline: (
    way: DiagramWay.mermaid,
    says: 'One line for each time, and "section" for a part of it.',
    example: 'timeline\n title Space\n 1957 : Sputnik\n 1961 : Gagarin\n 1969 : Moon landing',
  ),
  DiagramKind.criticalPath: (
    way: DiagramWay.shapes,
    says: 'Shapes are moments, arrows are work. The text of an arrow is how '
        'long it takes, and the longest way through colours itself.',
    example: {
      'shapes': [
        {'id': '1', 'text': '1'},
        {'id': '2', 'text': '2'},
        {'id': '3', 'text': '3'},
        {'id': '4', 'text': '4'},
      ],
      'arrows': [
        {'from': '1', 'to': '2', 'text': 'A 3'},
        {'from': '1', 'to': '3', 'text': 'B 5'},
        {'from': '2', 'to': '4', 'text': 'C 4'},
        {'from': '3', 'to': '4', 'text': 'D 1'},
      ],
    },
  ),
  DiagramKind.journey: (
    way: DiagramWay.mermaid,
    says: 'Each step has a score from 1 (bad) to 5 (good), then who.',
    example: 'journey\n title A trip\n section Going\n  Book: 4: Me\n  Queue: 1: Me\n  Fly: 5: Me',
  ),
  DiagramKind.venn: (
    way: DiagramWay.data,
    says: 'Two or three sets. An item is in the sets it names.',
    example: {
      'sets': ['Bats', 'Birds'],
      'items': [
        {'text': 'Fur', 'in': ['Bats']},
        {'text': 'Wings', 'in': ['Bats', 'Birds']},
        {'text': 'Feathers', 'in': ['Birds']},
      ],
    },
  ),
  DiagramKind.quadrant: (
    way: DiagramWay.mermaid,
    says: 'Points go from [0, 0] at the bottom left to [1, 1].',
    example: 'quadrantChart\n x-axis Easy --> Hard\n y-axis Small --> Big\n'
        ' quadrant-1 Plan\n quadrant-2 Do first\n quadrant-3 Fill in\n quadrant-4 Leave\n Paint: [0.2, 0.8]',
  ),
  DiagramKind.swot: (
    way: DiagramWay.data,
    says: 'Up to four lists.',
    example: {
      'strengths': ['Loyal customers'],
      'weaknesses': ['One shop'],
      'opportunities': ['Sell online'],
      'threats': ['Rent going up'],
    },
  ),
  DiagramKind.fishbone: (
    way: DiagramWay.data,
    says: 'A problem and what leads to it. Each cause can have a list.',
    example: {
      'problem': 'Late trains',
      'causes': [
        {'text': 'People', 'items': ['Not enough drivers']},
        {'text': 'Track', 'items': ['Old signals', 'Heat']},
        {'text': 'Weather'},
      ],
    },
  ),
  DiagramKind.database: (
    way: DiagramWay.shapes,
    says: 'The first line of a shape is the table, the others its columns. '
        '"sort" on an arrow: oneToMany (usual), oneToOne or manyToMany.',
    example: {
      'shapes': [
        {'id': 'c', 'text': 'Customer\nid\nname'},
        {'id': 'o', 'text': 'Order\nid\ncustomer_id'},
      ],
      'arrows': [
        {'from': 'c', 'to': 'o', 'sort': 'oneToMany'},
      ],
    },
  ),
  DiagramKind.classes: (
    way: DiagramWay.shapes,
    says: 'The first line of a shape is the class. "sort" on an arrow, from '
        'the class to what is made from it: inheritance (usual), realisation, '
        'association, directed, dependency, aggregation or composition.',
    example: {
      'shapes': [
        {'id': 'a', 'text': 'Animal\nname\neat()'},
        {'id': 'd', 'text': 'Dog\nbark()'},
      ],
      'arrows': [
        {'from': 'a', 'to': 'd', 'sort': 'inheritance'},
      ],
    },
  ),
  DiagramKind.state: (
    way: DiagramWay.shapes,
    says: 'Parts stateStart and stateEnd are the dots it begins and ends at.',
    example: {
      'shapes': [
        {'id': 's', 'part': 'stateStart'},
        {'id': 'off', 'text': 'Off'},
        {'id': 'on', 'text': 'On'},
      ],
      'arrows': [
        {'from': 's', 'to': 'off'},
        {'from': 'off', 'to': 'on', 'text': 'press'},
        {'from': 'on', 'to': 'off', 'text': 'press'},
      ],
    },
  ),
  DiagramKind.sequence: (
    way: DiagramWay.mermaid,
    says: 'Who says what to whom, in order.',
    example: 'sequenceDiagram\n App->>Server: Sign in\n Server-->>App: Welcome',
  ),
  DiagramKind.network: (
    way: DiagramWay.shapes,
    says: 'Parts: person, computer, laptop, phone, printer, server, router, '
        'networkSwitch, firewall, cloud.',
    example: {
      'shapes': [
        {'id': 'net', 'text': 'Internet', 'part': 'cloud'},
        {'id': 'r', 'text': 'Router', 'part': 'router'},
        {'id': 'a', 'text': 'Office', 'part': 'computer'},
        {'id': 'b', 'text': 'Files', 'part': 'server'},
      ],
      'arrows': [
        {'from': 'net', 'to': 'r'},
        {'from': 'r', 'to': 'a'},
        {'from': 'r', 'to': 'b'},
      ],
    },
  ),
  DiagramKind.system: (
    way: DiagramWay.shapes,
    says: 'A system is a shape its parts are in. People and servers are parts '
        'as in a network. Mermaid C4 and architecture work too.',
    example: {
      'shapes': [
        {'id': 'me', 'text': 'Student', 'part': 'person'},
        {'id': 'sys', 'text': 'Library'},
        {'id': 'web', 'text': 'Website', 'in': 'sys'},
        {'id': 'db', 'text': 'Books', 'shape': 'data', 'in': 'sys'},
      ],
      'arrows': [
        {'from': 'me', 'to': 'web', 'text': 'searches'},
        {'from': 'web', 'to': 'db'},
      ],
    },
  ),
  DiagramKind.logicGates: (
    way: DiagramWay.shapes,
    says: 'Every shape has a part: gateIn (an input, "text" its letter), '
        'gateOut (an output), and, or, not, nand, nor, xor or xnor. Arrows go '
        'the way the signal does. A gate takes two arrows in, not takes one. '
        'The person can turn the inputs on and off.',
    example: {
      'shapes': [
        {'id': 'a', 'text': 'A', 'part': 'gateIn'},
        {'id': 'b', 'text': 'B', 'part': 'gateIn'},
        {'id': 'sum', 'part': 'xor'},
        {'id': 'carry', 'part': 'and'},
        {'id': 's', 'text': 'S', 'part': 'gateOut'},
        {'id': 'c', 'text': 'C', 'part': 'gateOut'},
      ],
      'arrows': [
        {'from': 'a', 'to': 'sum'},
        {'from': 'b', 'to': 'sum'},
        {'from': 'a', 'to': 'carry'},
        {'from': 'b', 'to': 'carry'},
        {'from': 'sum', 'to': 's'},
        {'from': 'carry', 'to': 'c'},
      ],
    },
  ),
  DiagramKind.git: (
    way: DiagramWay.mermaid,
    says: 'Commits, branches and merges in order.',
    example: 'gitGraph\n commit\n branch feature\n commit\n commit\n checkout main\n commit\n merge feature',
  ),
  DiagramKind.circuit: (
    way: DiagramWay.data,
    says: 'What is round the circuit, in order. Parts: cell, battery, '
        'acSource, switchOpen, switchClosed, resistor, resistorZigzag, '
        'variableResistor, thermistor, ldr, lamp, diode, led, capacitor, '
        'inductor, fuse, motor, ammeter, voltmeter. {"parallel": [[...], '
        '[...]]} is branches side by side, each a list like this one. A '
        'voltmeter goes in a branch beside what it measures.',
    example: {
      'series': [
        {'part': 'cell', 'text': '6 V'},
        {'part': 'switchClosed'},
        {'part': 'ammeter'},
        {'parallel': [
          [{'part': 'resistor', 'text': '10 Ω'}],
          [{'part': 'lamp'}],
        ]},
      ],
    },
  ),
  DiagramKind.forces: (
    way: DiagramWay.data,
    says: '"to" is up, down, left, right or degrees anticlockwise from right. '
        '"size" makes the arrows as long as they are strong.',
    example: {
      'on': 'Box',
      'forces': [
        {'text': 'Weight 20 N', 'to': 'down', 'size': 20},
        {'text': 'Normal 20 N', 'to': 'up', 'size': 20},
        {'text': 'Push 12 N', 'to': 'right', 'size': 12},
        {'text': 'Friction 5 N', 'to': 'left', 'size': 5},
      ],
    },
  ),
  DiagramKind.rays: (
    way: DiagramWay.data,
    says: '"through" is convexLens, concaveLens, concaveMirror, convexMirror '
        'or planeMirror. In centimetres: "focus", how far off the object is '
        '("away") and how tall ("height"). The image and the rays are worked '
        'out. "measure" shows the distances.',
    example: {
      'through': 'convexLens', 'focus': 10, 'away': 15, 'height': 5, 'measure': true, //
    },
  ),
  DiagramKind.energyLevels: (
    way: DiagramWay.data,
    says: 'Levels from the lowest. With an "energy" each they stand that far '
        'apart. A jump goes from one level to another by name.',
    example: {
      'levels': [
        {'text': 'n = 1', 'energy': -13.6},
        {'text': 'n = 2', 'energy': -3.4},
        {'text': 'n = 3', 'energy': -1.5},
      ],
      'jumps': [
        {'from': 'n = 3', 'to': 'n = 2', 'text': '656 nm'},
        {'from': 'n = 2', 'to': 'n = 1'},
      ],
    },
  ),
  DiagramKind.foodWeb: (
    way: DiagramWay.shapes,
    says: 'Arrows go from what is eaten to what eats it.',
    example: {
      'shapes': [
        {'id': 'g', 'text': 'Grass'},
        {'id': 'r', 'text': 'Rabbit'},
        {'id': 'f', 'text': 'Fox'},
      ],
      'arrows': [
        {'from': 'g', 'to': 'r'},
        {'from': 'r', 'to': 'f'},
      ],
    },
  ),
  DiagramKind.pedigree: (
    way: DiagramWay.data,
    says: '"sex" is male or female. "has" is true, false or "carrier". Each '
        'couple has two parents and their children, oldest first.',
    example: {
      'people': [
        {'id': 'I1', 'sex': 'male', 'has': false},
        {'id': 'I2', 'sex': 'female', 'has': true},
        {'id': 'II1', 'sex': 'female', 'has': 'carrier', 'text': 'Ann'},
        {'id': 'II2', 'sex': 'male', 'has': false},
      ],
      'couples': [
        {'parents': ['I1', 'I2'], 'children': ['II1', 'II2']},
      ],
    },
  ),
  DiagramKind.punnett: (
    way: DiagramWay.data,
    says: 'Give the two parents (one or two genes, such as Bb or AaBb) and it '
        'is worked out. Or give "across" and "down", what each can pass on, '
        'such as ["X^H", "Y"].',
    example: {
      'parents': ['Bb', 'Bb'],
    },
  ),
  DiagramKind.numberLine: (
    way: DiagramWay.data,
    says: '"points" are single values. "spans" go from one value to another: '
        'leave out "from" or "to" for one that goes on for ever, and '
        '"fromOpen" or "toOpen" is true where that end is not in it.',
    example: {
      'from': -3, 'to': 5, 'step': 1, //
      'spans': [
        {'from': -1, 'to': 2, 'toOpen': true},
      ],
      'points': [
        {'at': 4},
      ],
    },
  ),
};

/// The way arrows of [kind] look when nothing is said of them.
PlanArrow kindArrow(DiagramKind kind, PlanArrow a) {
  final sorts = arrowSortsFor(kind);
  final own = kind == DiagramKind.database || kind == DiagramKind.classes;
  final route = switch (kind) {
    DiagramKind.logicGates || DiagramKind.process || DiagramKind.system => 'elbow',
    _ => kind.route,
  };
  return PlanArrow(a.from, a.to,
      words: a.words,
      color: a.color,
      dashed: a.dashed,
      route: a.route ?? route,
      heads: a.heads ??
          kind.heads ??
          (kind == DiagramKind.logicGates ? FlowHeads.none.name : null),
      extra: a.extra ?? (own && a.heads == null ? sorts.first.fresh : null));
}

/// What the [i]th shape of a [kind] is coloured when nothing is said of it.
/// [from] is what each shape is joined from.
String? kindColour(DiagramKind kind, int i, List<int?> from) {
  final colors = kind.colors;
  if (colors == null) return null;
  var deep = 0, at = i, under = i;
  while (from[at] != null && deep < from.length) {
    under = at;
    at = from[at]!;
    deep++;
  }
  switch (kind) {
    case DiagramKind.mindMap:
      if (deep == 0) return colors.first;
      final beside = [
        for (var k = 0; k < from.length; k++) if (from[k] == at) k
      ];
      return kPlacedColours[1 + beside.indexOf(under) % (kPlacedColours.length - 1)];
    case DiagramKind.foodWeb:
      return const ['fern', 'brass', 'coral', 'orchid'][math.min(deep, 3)];
    case DiagramKind.cycle:
    case DiagramKind.database:
      return kPlacedColours[(i + (kind == DiagramKind.cycle ? 0 : 3)) % kPlacedColours.length];
    case DiagramKind.decisionTree:
    case DiagramKind.familyTree:
      return null;
    default:
      return deep == 0 ? colors.first : colors[1];
  }
}

/// A [plan] of shapes and arrows with a place for each, for a kind that means
/// something by where they are.
DiagramPlan placedAs(DiagramKind kind, DiagramPlan plan) =>
    kind == DiagramKind.process ? _lanes(plan) : _gates(plan);

Map<String, dynamic> _laid(PlanShape s, [Map<String, dynamic>? more]) =>
    {'layout': kPlacedLayout, ...?s.extra, ...?more};

DiagramPlan _gates(DiagramPlan plan) {
  final into = <int, int>{};
  for (final a in plan.arrows) {
    into[a.to!] = (into[a.to!] ?? 0) + 1;
  }
  final parts = [
    for (final s in plan.shapes) FlowPart.values.asNameMap()[s.extra?['symbol']]
  ];
  for (final (i, p) in parts.indexed) {
    if (p == null || !p.isGate && p != FlowPart.gateIn && p != FlowPart.gateOut) {
      throw DiagramDataError('shape ${i + 1} needs a part: gateIn, gateOut or a gate');
    }
    final room = p.ports()!.length - (p == FlowPart.gateIn ? 1 : p == FlowPart.gateOut ? 0 : 1);
    if ((into[i] ?? 0) > room) {
      throw DiagramDataError('shape ${i + 1} is ${p.name} and takes $room '
          'arrows in, not ${into[i]}. Put another gate before it');
    }
  }
  final sizes = {for (final (i, s) in plan.shapes.indexed) '$i': s.size!};
  final at = layOutDiagram(sizes,
      [for (final a in plan.arrows) ('${a.from}', '${a.to}')], DiagramLayout.right);
  final taken = <int, int>{};
  // A line for each way in, the higher the one it is from the higher.
  final order = [for (var i = 0; i < plan.arrows.length; i++) i]
    ..sort((x, y) => at['${plan.arrows[x].from}']!.dy.compareTo(at['${plan.arrows[y].from}']!.dy));
  final ways = <int, Offset>{
    for (final i in order)
      i: parts[plan.arrows[i].to!]!.ports()![
          taken.update(plan.arrows[i].to!, (n) => n + 1, ifAbsent: () => 0)]
  };
  return DiagramPlan([
    for (final (i, s) in plan.shapes.indexed)
      PlanShape(s.kind, s.words,
          color: s.color,
          box: Rect.fromCenter(center: at['$i']!, width: s.size!.width, height: s.size!.height),
          asIs: true,
          extra: _laid(s)),
  ], [
    for (final (i, a) in plan.arrows.indexed)
      PlanArrow(a.from, a.to,
          words: a.words,
          color: a.color,
          route: a.route,
          heads: a.heads,
          dashed: a.dashed,
          leaves: FlowSide.right,
          arrives: FlowSide.left,
          leavesAt: parts[a.from!]!.ports()!.last,
          arrivesAt: ways[i]),
  ], keep: false, kind: DiagramKind.logicGates);
}

/// Who does what: a lane for each, and each step as far along as its arrows
/// make it.
DiagramPlan _lanes(DiagramPlan plan) {
  final lanes = <int>[
    for (var i = 0; i < plan.shapes.length; i++)
      if (plan.shapes.any((s) => s.within == i)) i
  ];
  if (lanes.isEmpty) {
    throw const DiagramDataError('put the steps in lanes: a lane is a shape, and '
        'each step says which it is in with "in"');
  }
  final steps = [
    for (var i = 0; i < plan.shapes.length; i++) if (!lanes.contains(i)) i
  ];
  for (final i in steps) {
    if (!lanes.contains(plan.shapes[i].within)) {
      throw DiagramDataError('step "${plan.shapes[i].words}" is in no lane');
    }
  }
  if (lanes.any((i) => plan.shapes[i].within != null)) {
    throw const DiagramDataError('a lane cannot be in another');
  }
  final sizes = {
    for (final i in steps)
      '$i': plan.shapes[i].size ?? flowSizeFor(plan.shapes[i].kind, plan.shapes[i].words)
  };
  final at = layOutDiagram(sizes, [
    for (final a in plan.arrows)
      if (sizes.containsKey('${a.from}') && sizes.containsKey('${a.to}'))
        ('${a.from}', '${a.to}')
  ], DiagramLayout.right);
  const band = 30.0, pad = 28.0, gap = 20.0;
  final boxes = <int, Rect>{};
  var top = 0.0, wide = 0.0;
  for (final l in lanes) {
    final mine = [for (final i in steps) if (plan.shapes[i].within == l) i]
      ..sort((x, y) => at['$x']!.dy.compareTo(at['$y']!.dy));
    // Those at one place along go one under another.
    final columns = <double, List<int>>{};
    for (final i in mine) {
      (columns[(at['$i']!.dx / 8).roundToDouble()] ??= []).add(i);
    }
    double tall(List<int> c) =>
        c.fold(0.0, (s, i) => s + sizes['$i']!.height) + (c.length - 1) * gap;
    final h = math.max(110.0, columns.values.map(tall).reduce(math.max) + pad * 2);
    for (final c in columns.values) {
      var y = top + (h - tall(c)) / 2;
      for (final i in c) {
        final s = sizes['$i']!;
        boxes[i] = Offset(band + pad + at['$i']!.dx - s.width / 2, y) & s;
        wide = math.max(wide, boxes[i]!.right + pad);
        y += s.height + gap;
      }
    }
    boxes[l] = Rect.fromLTWH(0, top, 0, h);
    top += h;
  }
  return DiagramPlan([
    for (final (i, s) in plan.shapes.indexed)
      lanes.contains(i)
          ? PlanShape(FlowShape.frame, s.words,
              color: s.color ?? '',
              box: Rect.fromLTWH(0, boxes[i]!.top, wide, boxes[i]!.height),
              asIs: true,
              extra: _laid(s, const {'band': band, 'turn': 270, 'align': 'center'}))
          : PlanShape(s.kind, s.words,
              color: s.color, box: boxes[i], asIs: true, extra: _laid(s)),
  ], [
    for (final a in plan.arrows)
      PlanArrow(a.from, a.to,
          words: a.words,
          color: a.color,
          route: a.route,
          heads: a.heads,
          dashed: a.dashed,
          extra: a.extra,
          // A way out of a question to another lane goes straight there.
          leaves: plan.shapes[a.from!].kind != FlowShape.decision
              ? null
              : switch (boxes[a.to!]!.center.dy - boxes[a.from!]!.center.dy) {
                  > 40 => FlowSide.bottom,
                  < -40 => FlowSide.top,
                  _ => null,
                }),
  ], keep: false, kind: DiagramKind.process);
}

// ── Facts of their own ───────────────────────────────────────────────────

/// What was said, asked for by name.
class _Facts {
  _Facts(this.kind, this.of);
  final DiagramKind kind;
  final Map<Object?, Object?> of;

  Never bad(String why) => throw DiagramDataError(why);

  List<T> list<T>(String key, {bool needed = true}) {
    final v = of[key];
    if (v == null && !needed) return const [];
    if (v is! List || v.any((e) => e is! T) || needed && v.isEmpty) {
      bad('"$key" must be a list${needed ? ' with something in it' : ''}');
    }
    return v.cast<T>();
  }

  _Facts at(Object? v, String where) =>
      v is Map ? _Facts(kind, v) : bad('$where must be an object');

  String text(String key, [String or = '']) => '${of[key] ?? or}'.trim();

  double? number(String key, {double least = -1e9, double most = 1e9}) {
    final v = of[key];
    if (v == null) return null;
    if (v is! num || !v.isFinite || v < least || v > most) {
      bad('"$key" must be a number${least > -1e9 ? ' from $least to $most' : ''}');
    }
    return v.toDouble();
  }

  T one<T extends Enum>(String key, Iterable<T> all, [T? or]) {
    final v = of[key];
    if (v == null && or != null) return or;
    return all.where((e) => e.name == v).firstOrNull ??
        bad('"$key": "${v ?? ''}" is not one of ${all.map((e) => e.name).join(', ')}');
  }
}

/// A [kind] of diagram from [data], in the form [diagramForms] shows. [swot]
/// names its four boxes. Throws a [DiagramDataError] that says what is wrong.
DiagramPlan diagramOfData(DiagramKind kind, Map<Object?, Object?> data,
    {required List<String> swot}) {
  final f = _Facts(kind, data);
  return switch (kind) {
    DiagramKind.venn => _venn(f),
    DiagramKind.swot => _swot(f, swot),
    DiagramKind.fishbone => _fishbone(f),
    DiagramKind.circuit => _circuit(f),
    DiagramKind.forces => _forces(f),
    DiagramKind.rays => _rays(f),
    DiagramKind.energyLevels => _levels(f),
    DiagramKind.pedigree => _pedigree(f),
    DiagramKind.punnett => _punnett(f),
    DiagramKind.numberLine => _numberLine(f),
    _ => throw DiagramDataError('${kind.name} is not said with data'),
  };
}

String _bulleted(String name, List<Object?> items) =>
    ['**$name**', for (final i in items) '- $i'].join('\n');

DiagramPlan _venn(_Facts f) {
  final sets = [for (final s in f.list<Object>('sets')) '$s'];
  if (sets.length < 2 || sets.length > 3 || sets.toSet().length != sets.length) {
    f.bad('"sets" must be two or three different names');
  }
  final places = <String, List<String>>{};
  for (final (i, raw) in f.list<Object>('items', needed: false).indexed) {
    final item = f.at(raw, 'items[$i]');
    final on = {for (final s in item.list<Object>('in')) sets.indexOf('$s')};
    if (on.contains(-1)) {
      f.bad('items[$i].in must be from ${sets.join(', ')}');
    }
    (places[(on.toList()..sort()).join()] ??= []).add(item.text('text'));
  }
  final p = DiagramPut(DiagramKind.venn);
  final most = places.values.fold(0, (n, l) => math.max(n, l.length));
  final size = math.max(sets.length == 2 ? 260.0 : 300.0, 150.0 + most * 34);
  final apart = size * .6;
  final at = sets.length == 2
      ? [Offset(size / 2, size / 2), Offset(size / 2 + apart, size / 2)]
      : [
          Offset(size / 2, size / 2),
          Offset(size / 2 + apart, size / 2),
          Offset(size / 2 + apart / 2, size / 2 + apart * .87),
        ];
  for (final (i, c) in at.indexed) {
    final color = const ['ink', 'coral', 'fern'][i];
    p.shape(FlowShape.ellipse, c.dx - size / 2, c.dy - size / 2, size, size,
        color: color, group: 0, look: {'fill': color, 'fillAlpha': .16});
  }
  final middle = at.reduce((a, b) => a + b) / at.length.toDouble();
  void say(String words, Offset c, double room) {
    final s = flowWordsSize(words, room);
    p.shape(FlowShape.words, c.dx - s.width / 2 - 20, c.dy - s.height / 2 - 6,
        s.width + 40, s.height + 12,
        words: words, color: '', group: 0);
  }

  for (var mask = 1; mask < 1 << sets.length; mask++) {
    final on = [for (var i = 0; i < sets.length; i++) if (mask >> i & 1 == 1) i];
    final items = places[on.join()] ?? const <String>[];
    final words = [
      if (on.length == 1) '**${sets[on.single]}**',
      ...items,
    ].join('\n');
    if (words.isEmpty) continue;
    // Away from the middle for what is in one alone, and the other way from
    // whoever is left out for what two share.
    final own = on.map((i) => at[i]).reduce((a, b) => a + b) / on.length.toDouble();
    final out = own - middle, far = out.distance;
    final push = on.length == sets.length || far < 1
        ? Offset.zero
        : out / far * size * (on.length == 1 ? .17 : .12);
    say(words, own + push, on.length == 1 ? size * .42 : size * .3);
  }
  return p.plan;
}

DiagramPlan _swot(_Facts f, List<String> names) {
  final p = DiagramPut(DiagramKind.swot);
  final lists = [
    for (final k in const ['strengths', 'weaknesses', 'opportunities', 'threats'])
      f.list<Object>(k, needed: false)
  ];
  if (lists.every((l) => l.isEmpty)) {
    f.bad('give strengths, weaknesses, opportunities or threats');
  }
  const w = 260.0, gap = 12.0;
  final words = [for (final (i, l) in lists.indexed) _bulleted(names[i], l)];
  final tall = [
    for (final s in words) math.max(140.0, flowWordsSize(s, w - 48).height + 34)
  ];
  for (final (i, c) in const ['fern', 'coral', 'sky', 'brass'].indexed) {
    final top = math.max(tall[0], tall[1]), foot = math.max(tall[2], tall[3]);
    p.shape(FlowShape.step, i.isEven ? 0 : w + gap, i < 2 ? 0 : top + gap, w,
        i < 2 ? top : foot,
        color: c,
        words: words[i],
        group: 0,
        look: const {'align': 'left', 'valign': 'top', 'pad': [12, 10]});
  }
  return p.plan;
}

DiagramPlan _fishbone(_Facts f) {
  final causes = [
    for (final (i, raw) in f.list<Object>('causes').indexed)
      () {
        final c = f.at(raw, 'causes[$i]');
        final items = c.list<Object>('items', needed: false);
        return items.isEmpty ? c.text('text') : _bulleted(c.text('text'), items);
      }()
  ];
  final p = DiagramPut(DiagramKind.fishbone, kLineLayout);
  const w = 160.0, apart = 200.0, reach = 64.0;
  final tall = [
    for (final s in causes) math.max(46.0, flowWordsSize(s, w - 40).height + 24)
  ];
  final over = [for (var i = 0; i < tall.length; i += 2) tall[i]].reduce(math.max);
  final y = over + reach, wide = (causes.length + 1) ~/ 2 * apart + 40;
  final problem = f.text('problem');
  if (problem.isEmpty) f.bad('"problem" is missing');
  final size = flowSizeFor(FlowShape.step, problem);
  final head = p.shape(FlowShape.step, wide + 34, y - size.height / 2, size.width,
      size.height, words: problem, color: 'coral');
  final spine = p.symbol(const [[0, 50, 100, 50]], 0, y - 7, wide, 14);
  p.join(spine, head,
      out: const Offset(1, .5), into: const Offset(0, .5), heads: 'end');
  for (final (i, s) in causes.indexed) {
    final x = (i ~/ 2) * apart, up = i.isEven;
    final color = kPlacedColours[i % kPlacedColours.length];
    final cause = p.shape(FlowShape.step, x, up ? over - tall[i] : y + reach, w, tall[i],
        color: color,
        words: s,
        look: s.contains('\n') ? const {'align': 'left', 'pad': [10, 6]} : null);
    p.join(cause, spine,
        out: Offset(.5, up ? 1 : 0),
        into: Offset((x + w + 20) / wide, .5),
        color: color);
  }
  return p.plan;
}

// ── A circuit ──

/// Something with a wire in at the left and out at the right.
sealed class _Wire {
  const _Wire(this.size, this.rise);
  final Size size;

  /// How far down it its wire is.
  final double rise;
}

class _One extends _Wire {
  const _One(this.part, this.words) : super(const Size(100, 60), 60 * .72);
  final FlowPart part;
  final String words;
}

class _Row extends _Wire {
  _Row(this.of)
      : super(
            Size(of.fold(0.0, (s, w) => s + w.size.width) + (of.length - 1) * _gap,
                of.map((w) => w.rise).reduce(math.max) +
                    of.map((w) => w.size.height - w.rise).reduce(math.max)),
            of.map((w) => w.rise).reduce(math.max));
  final List<_Wire> of;
  static const _gap = 34.0;
}

class _Split extends _Wire {
  _Split(this.of)
      : super(
            Size(of.map((w) => w.size.width).reduce(math.max) + 2 * _in,
                of.fold(0.0, (s, w) => s + w.size.height) + (of.length - 1) * _gap),
            of.first.rise);
  final List<_Wire> of;
  static const _in = 40.0, _gap = 26.0;
}

/// A place a wire can be joined to.
typedef _End = ({int shape, Offset on, FlowSide side});

DiagramPlan _circuit(_Facts f) {
  final p = DiagramPut(DiagramKind.circuit);
  final known = [
    for (final p in FlowPart.values) if (p.wired && p != FlowPart.ground) p
  ];
  var count = 0;
  _Wire row(List<Object?> of, String where) {
    if (of.isEmpty) f.bad('$where is empty');
    return _Row([
      for (final (i, raw) in of.indexed)
        () {
          final e = f.at(raw, '$where[$i]');
          if (++count > 200) f.bad('that is too many parts');
          if (e.of['parallel'] == null) {
            return _One(e.one('part', known), e.text('text'));
          }
          final ways = e.list<Object>('parallel');
          if (ways.length < 2) f.bad('$where[$i].parallel needs two branches');
          return _Split([
            for (final (k, w) in ways.indexed)
              w is List
                  ? row(w, '$where[$i].parallel[$k]')
                  : f.bad('$where[$i].parallel[$k] must be a list')
          ]);
        }()
    ]);
  }

  final all = f.list<Object>('series');
  const sources = {FlowPart.cell, FlowPart.battery, FlowPart.acSource};
  // What drives it goes at the foot, and the rest along the top.
  final from = all.indexWhere((e) =>
      e is Map && sources.any((s) => s.name == e['part']));
  final rest = [...all];
  final source = from < 0 ? null : row([rest.removeAt(from)], 'series');
  if (rest.isEmpty) f.bad('"series" needs more than what drives it');
  // In the order they come, going round from it.
  final top = row([...rest.skip(math.max(0, from)), ...rest.take(math.max(0, from))], 'series');

  void wire(_End a, _End b) => p.join(a.shape, b.shape,
      out: a.on, into: b.on, leaves: a.side, arrives: b.side,
      route: 'elbow', look: const {'radius': 0});
  (_End, _End) put(_Wire w, double x, double y) {
    switch (w) {
      case _One():
        final n = p.part(w.part, x, y, words: w.words);
        return (
          (shape: n, on: const Offset(0, .72), side: FlowSide.left),
          (shape: n, on: const Offset(1, .72), side: FlowSide.right),
        );
      case _Row():
        _End? first, last;
        for (final o in w.of) {
          final (a, b) = put(o, x, y + w.rise - o.rise);
          if (last != null) wire(last, a);
          first ??= a;
          last = b;
          x += o.size.width + _Row._gap;
        }
        return (first!, last!);
      case _Split():
        int dot(double at) => p.part(FlowPart.junction, at - 5, y + w.rise - 5);
        final a = dot(x), b = dot(x + w.size.width);
        const on = Offset(.5, .5);
        var top = y;
        for (final (i, o) in w.of.indexed) {
          final (first, last) = put(o, x + (w.size.width - o.size.width) / 2, top);
          wire((shape: a, on: on, side: i == 0 ? FlowSide.right : FlowSide.bottom), first);
          wire(last, (shape: b, on: on, side: i == 0 ? FlowSide.left : FlowSide.bottom));
          top += o.size.height + _Split._gap;
        }
        return (
          (shape: a, on: on, side: FlowSide.left),
          (shape: b, on: on, side: FlowSide.right),
        );
    }
  }

  final (first, last) = put(top, 0, 0);
  if (source == null) {
    // Nothing drives it, so its two ends are left to be joined.
    return p.plan;
  }
  final (left, right) = put(
      source, (top.size.width - source.size.width) / 2, top.size.height + 44);
  wire(left, first);
  wire(last, right);
  return p.plan;
}

DiagramPlan _forces(_Facts f) {
  final p = DiagramPut(DiagramKind.forces);
  final all = [
    for (final (i, raw) in f.list<Object>('forces').indexed)
      () {
        final e = f.at(raw, 'forces[$i]');
        const named = {'right': 0.0, 'up': 90.0, 'left': 180.0, 'down': 270.0};
        final to = e.of['to'];
        final degrees = to is num ? to.toDouble() : named[to];
        if (degrees == null || !degrees.isFinite) {
          f.bad('forces[$i].to must be up, down, left, right or degrees');
        }
        return (
          words: e.text('text'),
          turn: degrees % 360 * math.pi / 180,
          size: e.number('size', least: 0, most: 1e9),
        );
      }()
  ];
  if (all.length > 24) f.bad('that is too many forces');
  final said = f.text('on');
  final s = said.isEmpty ? const Size(110, 70) : flowSizeFor(FlowShape.step, said);
  final it = p.shape(FlowShape.step, 0, 0, s.width, s.height, words: said);
  final most = all.fold(0.0, (m, e) => math.max(m, e.size ?? 0));
  final beside = <int, int>{}, total = <int, int>{};
  int way(double turn) => (turn * 180 / math.pi).round() % 360;
  for (final e in all) {
    total[way(e.turn)] = (total[way(e.turn)] ?? 0) + 1;
  }
  final middle = Offset(s.width / 2, s.height / 2);
  for (final (i, e) in all.indexed) {
    final d = Offset(math.cos(e.turn), -math.sin(e.turn));
    // Those that go the same way go side by side.
    final n = beside.update(way(e.turn), (k) => k + 1, ifAbsent: () => 0);
    final by = Offset(-d.dy, d.dx) * ((n - (total[way(e.turn)]! - 1) / 2) * 34);
    final tx = d.dx.abs() < 1e-6 ? double.infinity : s.width / 2 / d.dx.abs();
    final ty = d.dy.abs() < 1e-6 ? double.infinity : s.height / 2 / d.dy.abs();
    final from = middle + by + d * math.min(tx, ty);
    final long = most <= 0 || e.size == null ? 100.0 : 34 + 106 * e.size! / most;
    final tip = from + d * long;
    // Its words are past its tip, clear of it.
    final words = flowWordsSize(e.words, 160);
    final off = Offset(d.dx * (words.width / 2 + 14), d.dy * (words.height / 2 + 12));
    final to = Offset(
        (from.dx / s.width).clamp(0.0, 1.0), (from.dy / s.height).clamp(0.0, 1.0));
    p.arrows.add(PlanArrow(it, null,
        words: e.words,
        leavesAt: to,
        end: tip,
        color: kPlacedColours[(i + 1) % kPlacedColours.length],
        heads: 'end',
        route: 'straight',
        extra: {'lineWidth': 3, 'label': [1.0, off.dx, off.dy]}));
  }
  return p.plan;
}

DiagramPlan _rays(_Facts f) {
  const through = [
    FlowPart.convexLens, FlowPart.concaveLens, FlowPart.concaveMirror, //
    FlowPart.convexMirror, FlowPart.planeMirror,
  ];
  final focus = f.number('focus', least: 3, most: 70) ?? 10;
  return raysStarter(
      through: f.one('through', through, FlowPart.convexLens),
      f: focus * kRayCm,
      away: (f.number('away', least: 1.5, most: 200) ?? focus * 2) * kRayCm,
      high: (f.number('height', least: 1, most: 70) ?? 7) * kRayCm,
      measured: f.of['measure'] == true);
}

DiagramPlan _levels(_Facts f) {
  final all = [
    for (final (i, raw) in f.list<Object>('levels').indexed)
      () {
        final e = f.at(raw, 'levels[$i]');
        return (words: e.text('text'), energy: e.number('energy'));
      }()
  ];
  final names = [for (final l in all) l.words];
  if (names.toSet().length != names.length) f.bad('two levels have the same text');
  final told = all.every((l) => l.energy != null);
  final low = told ? all.map((l) => l.energy!).reduce(math.min) : 0.0;
  final high = told ? all.map((l) => l.energy!).reduce(math.max) : 0.0;
  final p = DiagramPut(DiagramKind.energyLevels);
  const tall = 26.0;
  final room = math.max(220.0, all.length * 34.0);
  double up(int i) => told && high > low
      ? (all[i].energy! - low) / (high - low) * room
      : i * math.max(34, room / math.max(1, all.length - 1));
  // Where they crowd together there is still room for the words of each.
  final order = [for (var i = 0; i < all.length; i++) i]
    ..sort((a, b) => up(a).compareTo(up(b)));
  final at = <int, double>{};
  var last = -tall;
  for (final i in order) {
    last = at[i] = math.max(up(i), last + tall);
  }
  final top = at.values.reduce(math.max);
  final said = names.map((s) => flowWordsSize(s, 200).width).reduce(math.max) + 24;
  final wide = math.max(320.0, 240 + said);
  final levels = [
    for (final (i, l) in all.indexed)
      p.symbol([[0, 50, (wide - said) / wide * 100, 50]], 0, top - at[i]!, wide, tall,
          color: 'ink',
          words: l.words,
          look: const {'align': 'right', 'pad': [6, 0], 'lineWidth': 3})
  ];
  final jumps = f.list<Object>('jumps', needed: false);
  for (final (i, raw) in jumps.indexed) {
    final e = f.at(raw, 'jumps[$i]');
    int level(String key) {
      final n = names.indexOf(e.text(key));
      return n >= 0 ? n : f.bad('jumps[$i].$key: no level is called "${e.text(key)}"');
    }

    final x = (i + 1) / (jumps.length + 1) * (wide - said) / wide;
    // Its words go beside it: two levels can be too near for them on it.
    final words = e.text('text');
    p.arrows.add(PlanArrow(levels[level('from')], levels[level('to')],
        words: words,
        extra: words.isEmpty
            ? null
            : {'label': [.5, flowWordsSize(words, 160).width / 2 + 14, 0]},
        leavesAt: Offset(x, .5),
        arrivesAt: Offset(x, .5),
        heads: 'end',
        route: 'straight',
        color: kPlacedColours[(i + 5) % kPlacedColours.length]));
  }
  return p.plan;
}

// ── A pedigree ──

class _Person {
  _Person(this.id, this.words, this.part);
  final String id, words;
  final FlowPart part;

  /// The couple this one is a child of, and the ones this one is half of.
  _Couple? from;
  final couples = <_Couple>[];
}

class _Couple {
  _Couple(this.a, this.b, this.children);
  final _Person a, b;
  final List<_Person> children;
}

DiagramPlan _pedigree(_Facts f) {
  final people = <String, _Person>{};
  for (final (i, raw) in f.list<Object>('people').indexed) {
    final e = f.at(raw, 'people[$i]');
    final id = e.text('id'), sex = e.text('sex'), has = e.of['has'] ?? false;
    if (id.isEmpty || people.containsKey(id)) {
      f.bad('people[$i] needs an id of its own');
    }
    if (sex != 'male' && sex != 'female') f.bad('people[$i].sex must be male or female');
    if (has is! bool && has != 'carrier') {
      f.bad('people[$i].has must be true, false or "carrier"');
    }
    final m = sex == 'male';
    people[id] = _Person(id, e.text('text'), switch (has) {
      true => m ? FlowPart.maleHas : FlowPart.femaleHas,
      false => m ? FlowPart.male : FlowPart.female,
      _ => m ? FlowPart.maleCarrier : FlowPart.femaleCarrier,
    });
  }
  final couples = <_Couple>[];
  for (final (i, raw) in f.list<Object>('couples', needed: false).indexed) {
    final e = f.at(raw, 'couples[$i]');
    _Person who(Object id) =>
        people['$id'] ?? f.bad('couples[$i]: nobody has the id "$id"');
    final two = [for (final id in e.list<Object>('parents')) who(id)];
    if (two.length != 2 || two[0] == two[1]) f.bad('couples[$i] needs two parents');
    final c = _Couple(two[0], two[1],
        [for (final id in e.list<Object>('children', needed: false)) who(id)]);
    for (final k in c.children) {
      if (k.from != null) f.bad('"${k.id}" is a child of two couples');
      k.from = c;
    }
    two[0].couples.add(c);
    two[1].couples.add(c);
    couples.add(c);
  }

  const size = 46.0, apart = 30.0, between = 64.0;
  final named = people.values.any((p) => p.words.isNotEmpty);
  final deep = named ? 150.0 : 124.0;
  final at = <_Person, Offset>{};
  final done = <_Couple>{};
  final p = DiagramPut(DiagramKind.pedigree);
  // How far right each generation is taken.
  final edge = <int, double>{};
  /// Puts [who] and all who come after them, and says where their middle is.
  double put(_Person who, int row) {
    if (at[who] case final o?) return o.dx;
    if (row > 60) f.bad('somebody is their own parent');
    // Kept from being come to again.
    at[who] = Offset.zero;
    final mine = [
      for (final c in who.couples) if (done.add(c)) c
    ];
    final free = [for (final c in mine) if (!at.containsKey(c.a == who ? c.b : c.a)) c];
    double x() => edge[row] ?? 0;
    if (free.isEmpty) {
      final own = x() + size / 2;
      edge[row] = x() + size + apart;
      at[who] = Offset(own, row * deep);
      for (final c in mine) {
        for (final k in c.children) {
          put(k, row + 1);
        }
      }
      return own;
    }
    // With who they had children with to the right, over the middle of those.
    final first = free.first;
    final kids = [for (final k in first.children) put(k, row + 1)];
    const half = (size + between) / 2;
    var middle = kids.isEmpty ? x() + size / 2 + half : (kids.first + kids.last) / 2;
    final short = x() + size / 2 + half - middle;
    if (short > 0) {
      middle += short;
      void shift(_Person k, Set<_Person> seen) {
        if (!seen.add(k)) return;
        at[k] = at[k]! + Offset(short, 0);
        for (final c in k.couples) {
          for (final o in [c.a, c.b]) {
            if (o != k && o.from == null && seen.add(o) && at.containsKey(o)) {
              at[o] = at[o]! + Offset(short, 0);
            }
          }
          for (final o in c.children) {
            if (at.containsKey(o)) shift(o, seen);
          }
        }
      }

      final seen = <_Person>{};
      for (final k in first.children) {
        shift(k, seen);
      }
      for (final r in edge.keys.toList()) {
        if (r > row) edge[r] = edge[r]! + short;
      }
    }
    final other = first.a == who ? first.b : first.a;
    at[who] = Offset(middle - half, row * deep);
    at[other] = Offset(middle + half, row * deep);
    edge[row] = middle + half + size / 2 + apart;
    for (final c in free.skip(1)) {
      final o = c.a == who ? c.b : c.a;
      at[o] = Offset(x() + size / 2 + between - apart, row * deep);
      edge[row] = at[o]!.dx + size / 2 + apart;
      for (final k in c.children) {
        put(k, row + 1);
      }
    }
    return at[who]!.dx;
  }

  // From those whose parents are not in it. Somebody who marries in is put
  // where their couple is.
  int above(_Person who, [int n = 0]) => n > 60
      ? f.bad('somebody is their own parent')
      : who.from == null
          ? 0
          : 1 + math.max(above(who.from!.a, n + 1), above(who.from!.b, n + 1));
  final rows = {for (final who in people.values) who: above(who)};
  final starts = [
    for (final who in people.values)
      if (who.from == null &&
          who.couples.every((c) => (c.a == who ? c.b : c.a).from == null))
        who
  ];
  for (final who in [...starts, ...people.values]) {
    put(who, rows[who]!);
  }
  final shapes = {
    for (final who in people.values)
      who: p.part(who.part, at[who]!.dx - size / 2, at[who]!.dy)
  };
  for (final who in people.values) {
    if (who.words.isEmpty) continue;
    p.words(who.words, at[who]!.dx, at[who]!.dy + size + 14,
        w: math.max(48, flowWordsSize(who.words, 300).width + 20));
  }
  for (final c in couples) {
    final left = at[c.a]!.dx <= at[c.b]!.dx ? c.a : c.b;
    final right = left == c.a ? c.b : c.a;
    final y = math.max(at[left]!.dy, at[right]!.dy) + size / 2;
    // Beside the first of them, where somebody has had children with two.
    final x = at[right]!.dx - (size + between) / 2;
    final mid = p.shape(FlowShape.ellipse, x - 2, y - 2, 4, 4,
        color: '', look: const {'lineWidth': 0, 'fill': 'soft'});
    p
      ..join(shapes[left]!, mid, leaves: FlowSide.right, arrives: FlowSide.left)
      ..join(shapes[right]!, mid, leaves: FlowSide.left, arrives: FlowSide.right);
    for (final k in c.children) {
      p.join(mid, shapes[k]!,
          leaves: FlowSide.bottom, arrives: FlowSide.top, route: 'elbow',
          look: const {'radius': 0});
    }
  }
  return p.plan;
}

// ── A Punnett square ──

DiagramPlan _punnett(_Facts f) {
  final parents = f.list<Object>('parents', needed: false);
  List<String> across, down;
  final String Function(String a, String b) cell;
  final gene = RegExp(r'^(?:([A-Za-z])([A-Za-z]))+$');
  if (parents.isNotEmpty) {
    if (parents.length != 2) f.bad('"parents" must be two');
    List<String> gives(String s) {
      if (!gene.hasMatch(s) || s.length > 6) {
        f.bad('"$s" is not one to three genes of two letters each, such as Bb '
            'or AaBb. Give "across" and "down" instead');
      }
      var out = [''];
      for (var i = 0; i < s.length; i += 2) {
        if (s[i].toLowerCase() != s[i + 1].toLowerCase()) {
          f.bad('"${s[i]}${s[i + 1]}" in "$s" is not two of one letter');
        }
        out = [for (final g in out) for (final a in [s[i], s[i + 1]]) g + a];
      }
      return out;
    }

    across = gives('${parents[0]}'.trim());
    down = gives('${parents[1]}'.trim());
    if (across.first.length != down.first.length ||
        across.first.toLowerCase() != down.first.toLowerCase()) {
      f.bad('both parents need the same genes in the same order');
    }
    cell = (a, b) {
      final out = StringBuffer();
      for (var i = 0; i < a.length; i++) {
        // The strong one first.
        out.write(b[i] == b[i].toUpperCase() && a[i] != a[i].toUpperCase()
            ? b[i] + a[i]
            : a[i] + b[i]);
      }
      return '$out';
    };
  } else {
    across = [for (final s in f.list<Object>('across')) '$s'];
    down = [for (final s in f.list<Object>('down')) '$s'];
    if (across.length > 16 || down.length > 16) f.bad('that is too many');
    cell = (a, b) => a == b || a.length != 1 || b.length != 1
        // A Y is written after the X whoever it is from.
        ? a.startsWith('Y') && !b.startsWith('Y') ? '$b$a' : '$a$b'
        : b == b.toUpperCase() && a != a.toUpperCase()
            ? '$b$a'
            : '$a$b';
  }
  final p = DiagramPut(DiagramKind.punnett);
  final cells = [for (final d in down) for (final a in across) cell(a, d)];
  final wide = [...cells, ...across, ...down]
      .map((s) => flowWordsSize(s, 300).width)
      .reduce(math.max);
  final size = math.max(76.0, wide + 26), from = math.max(44.0, wide + 16);
  const line = 1.6, top = 34.0;
  // A colour for each way they can turn out, as far as that can be told.
  String looks(String s) => parents.isEmpty
      ? s
      : [
          for (var i = 0; i < s.length; i += 2)
            s[i] == s[i].toUpperCase() ? s[i] : s[i].toLowerCase()
        ].join();
  final kinds = <String>[];
  for (final (i, s) in cells.indexed) {
    if (!kinds.contains(looks(s))) kinds.add(looks(s));
    p.shape(FlowShape.step, from + (i % across.length) * size,
        top + (i ~/ across.length) * size, size + line, size + line,
        color: const ['fern', 'brass', 'sky', 'coral', 'orchid', 'lime', 'rose', 'ink'][
            kinds.indexOf(looks(s)) % 8],
        words: s,
        group: 0,
        look: const {'radius': 0});
  }
  for (final (i, s) in across.indexed) {
    p.words(s, from + size * (i + .5), 16, group: 0, w: size);
  }
  for (final (i, s) in down.indexed) {
    p.words(s, from / 2, top + size * (i + .5), group: 0, w: from - 4);
  }
  return p.plan;
}

// ── A number line ──

DiagramPlan _numberLine(_Facts f) {
  final from = f.number('from') ?? f.bad('"from" is missing');
  final to = f.number('to') ?? f.bad('"to" is missing');
  final step = f.number('step', least: .0001) ?? 1;
  final n = ((to - from) / step + 1e-6).floor() + 1;
  if (n < kLeastNumbers || n > kMostNumbers) {
    f.bad('that is $n numbers. Choose "from", "to" and "step" for '
        '$kLeastNumbers to $kMostNumbers');
  }
  final p = DiagramPut(DiagramKind.numberLine);
  final scale = LineScale(from, step, n);
  final said = [for (var i = 0; i < n; i++) scale.say(scale.at(i.toDouble()))];
  final widest = said.map((s) => flowWordsSize(s, 300).width).reduce(math.max);
  final gap = math.max(n > 14 ? 40.0 : kLineGap, widest + 10), wide = gap * (n + 1);
  double x(double v) => ((v - from) / step + 1) * gap;
  p.symbol(numberLinePath(wide, kLineTall, n), 0, 0, wide, kLineTall,
      look: {'line': 'axis', 'scale': scale.toJson()});
  int point(FlowPart part, double x) => p.part(
      part, x - part.sizeAt().width / 2, kLineDown - part.sizeAt().height / 2,
      color: 'ink', look: const {'line': 'point'});
  for (final (i, s) in said.indexed) {
    p.shape(FlowShape.words, gap * (i + 1) - 24, kLineDown + 24 - 16.5, 48, 33,
        words: s, color: '', look: {'line': 'number', 'tick': i, 'said': s});
  }
  double on(_Facts e, String key, String where) {
    final v = e.number(key)!;
    if (v < from - step * .9 || v > from + step * (n - .1)) {
      f.bad('$where.$key: $v is not on the line');
    }
    return x(v);
  }

  for (final (i, raw) in f.list<Object>('spans', needed: false).indexed) {
    final e = f.at(raw, 'spans[$i]');
    if (e.of['from'] == null && e.of['to'] == null) {
      f.bad('spans[$i] needs "from" or "to"');
    }
    int end(String key, double away) => e.of[key] == null
        ? point(FlowPart.pointOn, away)
        : point(e.of['${key}Open'] == true ? FlowPart.pointOut : FlowPart.pointIn,
            on(e, key, 'spans[$i]'));
    final a = end('from', 12), b = end('to', wide - 12);
    if (p.shapes[b].box!.center.dx <= p.shapes[a].box!.center.dx) {
      f.bad('spans[$i]: "to" must be more than "from"');
    }
    p.join(a, b,
        leaves: FlowSide.right, arrives: FlowSide.left, color: 'ink', look: kSpanLook);
  }
  for (final (i, raw) in f.list<Object>('points', needed: false).indexed) {
    final e = f.at(raw, 'points[$i]');
    if (e.of['at'] == null) f.bad('points[$i].at is missing');
    point(e.of['open'] == true ? FlowPart.pointOut : FlowPart.pointIn,
        on(e, 'at', 'points[$i]'));
  }
  return p.plan;
}
