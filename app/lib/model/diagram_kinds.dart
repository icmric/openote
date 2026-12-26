/// The diagrams the Diagram window offers, and what each starts as.
///
/// One list, so the window, the right-click menu and the API cannot come to
/// offer different things. Names and search words are the window's business
/// (`ui/diagram_picker.dart`).
library;

import 'diagram_layout.dart';
import 'flowchart.dart';

/// Anything the Diagram window can put on a page. Its name is remembered in
/// Recent: never change one once released.
abstract interface class AnyDiagram implements Enum {}

/// The window's headings for diagrams of shapes and arrows, in order.
enum DiagramGroup { shapes, plans, comparing, computing, science }

/// One diagram made of shapes and arrows.
enum DiagramKind implements AnyDiagram {
  flowchart(DiagramGroup.shapes, DiagramLayout.down, [FlowShape.start], []),
  mindMap(
      DiagramGroup.shapes,
      DiagramLayout.mind,
      [FlowShape.start, FlowShape.start, FlowShape.start, FlowShape.start, FlowShape.start],
      [(0, 1), (0, 2), (0, 3), (0, 4)],
      colors: ['ink', 'fern', 'coral', 'sky', 'brass'],
      route: 'curve',
      heads: 'none'),
  orgChart(
      DiagramGroup.shapes,
      DiagramLayout.down,
      [FlowShape.step, FlowShape.step, FlowShape.step, FlowShape.step],
      [(0, 1), (0, 2), (0, 3)],
      colors: ['ink', 'sky', 'sky', 'sky'],
      heads: 'none'),
  process.placed(DiagramGroup.shapes),
  decisionTree(
      DiagramGroup.shapes,
      DiagramLayout.right,
      [FlowShape.decision, FlowShape.decision, FlowShape.step, FlowShape.step, FlowShape.step],
      [(0, 1), (0, 2), (1, 3), (1, 4)],
      colors: ['brass', 'brass', 'fern', 'fern', 'coral'],
      answers: true),
  conceptMap(
      DiagramGroup.shapes,
      DiagramLayout.down,
      [FlowShape.start, FlowShape.start, FlowShape.start],
      [(0, 1), (0, 2)],
      colors: ['ink', 'fern', 'brass'],
      route: 'straight'),
  familyTree(
      DiagramGroup.shapes,
      DiagramLayout.down,
      [FlowShape.step, FlowShape.step, FlowShape.step, FlowShape.step],
      [(0, 2), (1, 2), (0, 3), (1, 3)],
      colors: ['sky', 'rose', 'sky', 'rose'],
      heads: 'none'),
  cycle(
      DiagramGroup.shapes,
      DiagramLayout.ring,
      [FlowShape.step, FlowShape.step, FlowShape.step, FlowShape.step],
      [(0, 1), (1, 2), (2, 3), (3, 0)],
      colors: ['ink', 'sky', 'fern', 'brass'],
      route: 'curve'),
  timeline.placed(DiagramGroup.plans),
  criticalPath(
      DiagramGroup.plans,
      DiagramLayout.right,
      [FlowShape.jump, FlowShape.jump, FlowShape.jump, FlowShape.jump, FlowShape.jump, FlowShape.jump],
      [(0, 1), (0, 2), (1, 3), (2, 4), (3, 5), (4, 5)],
      colors: ['ink', 'ink', 'ink', 'ink', 'ink', 'ink'],
      route: 'straight',
      // How long each takes, to be written over: the longest way through is
      // worked out from these.
      said: ['3', '2', '4', '3', '2', '1']),
  journey.placed(DiagramGroup.plans),
  venn.placed(DiagramGroup.comparing),
  quadrant.placed(DiagramGroup.comparing),
  swot.placed(DiagramGroup.comparing),
  fishbone.placed(DiagramGroup.comparing),
  database(
      DiagramGroup.computing,
      DiagramLayout.right,
      [FlowShape.entity, FlowShape.entity],
      [(0, 1)],
      colors: ['sky', 'orchid'],
      heads: 'many'),
  classes(
      DiagramGroup.computing,
      DiagramLayout.down,
      [FlowShape.entity, FlowShape.entity, FlowShape.entity],
      [(0, 1), (0, 2)],
      colors: ['orchid', 'orchid', 'orchid'],
      heads: 'none'),
  state(
      DiagramGroup.computing,
      DiagramLayout.right,
      [FlowShape.start, FlowShape.start, FlowShape.start],
      [(0, 1), (1, 2), (2, 1)],
      colors: ['fern', 'ink', 'sky'],
      route: 'curve'),
  sequence.placed(DiagramGroup.computing),
  network(
      DiagramGroup.computing,
      DiagramLayout.down,
      [FlowShape.data, FlowShape.step, FlowShape.step, FlowShape.step],
      [(0, 1), (0, 2), (0, 3)],
      colors: ['orchid', 'sky', 'sky', 'sky'],
      heads: 'none'),
  system.placed(DiagramGroup.computing),
  logicGates.placed(DiagramGroup.computing),
  git.placed(DiagramGroup.computing),
  circuit.placed(DiagramGroup.science),
  forces.placed(DiagramGroup.science),
  rays.placed(DiagramGroup.science),
  energyLevels.placed(DiagramGroup.science),
  foodWeb(
      DiagramGroup.science,
      DiagramLayout.down,
      [FlowShape.ellipse, FlowShape.ellipse, FlowShape.ellipse, FlowShape.ellipse, FlowShape.ellipse],
      [(0, 2), (1, 2), (1, 3), (2, 4), (3, 4)],
      colors: ['fern', 'fern', 'brass', 'brass', 'coral'],
      route: 'straight'),
  pedigree.placed(DiagramGroup.science),
  punnett.placed(DiagramGroup.science),
  numberLine.placed(DiagramGroup.science);

  const DiagramKind(this.group, this.layout, this.shapes, this.joins,
      {this.colors, this.route, this.heads, this.answers = false, this.said = const []});

  /// One whose parts each have a place of their own (`diagram_starters.dart`).
  const DiagramKind.placed(this.group)
      : layout = DiagramLayout.down,
        shapes = const [],
        joins = const [],
        colors = null,
        route = null,
        heads = null,
        answers = false,
        said = const [];
  final DiagramGroup group;

  bool get isPlaced => shapes.isEmpty;
  final DiagramLayout layout;

  /// What it starts as. Empty of words: what they are for is said by the
  /// picture that was pressed, and words to delete first would be in the way.
  final List<FlowShape> shapes;
  final List<(int, int)> joins;

  /// Null for each shape's own colour.
  final List<String>? colors;
  final String? route, heads;

  /// What its arrows say.
  final List<String> said;

  /// Its arrows say Yes and No.
  final bool answers;

  static DiagramKind? of(Object? wire) => values.asNameMap()[wire];
}
