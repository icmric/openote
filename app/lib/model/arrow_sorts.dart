/// The arrows each kind of diagram has: what its ends say, and nothing that
/// means nothing there. A database's say how many, a class diagram's say how
/// one is made from another, a flowchart's only which way to go.
///
/// Nothing new is stored: an [ArrowSort] is a `heads` and `tips` an arrow could
/// always have ([FlowTips]), so one that came from another app, or was made
/// before, looks as it did and is only changed when somebody picks another.
library;

import 'diagram_kinds.dart';
import 'flow_look.dart';
import 'flow_parts.dart';
import 'flowchart.dart';
import 'models.dart';

/// One thing an arrow can be. [dash] says whether its line is broken, for one
/// whose line is part of what it says. Null where the line is free.
enum ArrowSort {
  end(FlowTip.none, FlowTip.arrow),
  both(FlowTip.arrow, FlowTip.arrow),
  none(FlowTip.none, FlowTip.none),

  oneToOne(FlowTip.onlyOne, FlowTip.onlyOne),
  oneToMany(FlowTip.onlyOne, FlowTip.oneMany),
  manyToMany(FlowTip.oneMany, FlowTip.oneMany),

  // From the class to what is made from it, which is how a diagram grows.
  inheritance(FlowTip.hollow, FlowTip.none, dash: false),
  realisation(FlowTip.hollow, FlowTip.none, dash: true),
  association(FlowTip.none, FlowTip.none, dash: false),
  directed(FlowTip.none, FlowTip.open, dash: false),
  dependency(FlowTip.none, FlowTip.open, dash: true),
  aggregation(FlowTip.hollowDiamond, FlowTip.none, dash: false),
  composition(FlowTip.diamond, FlowTip.none, dash: false),

  call(FlowTip.none, FlowTip.arrow, dash: false),
  signal(FlowTip.none, FlowTip.open, dash: false),
  reply(FlowTip.none, FlowTip.open, dash: true),
  lost(FlowTip.none, FlowTip.cross, dash: false),

  message(FlowTip.hollowDot, FlowTip.hollow, dash: true),
  sequenceFlow(FlowTip.none, FlowTip.arrow, dash: false),

  dot(FlowTip.none, FlowTip.dot);

  const ArrowSort(this.tail, this.head, {this.dash});

  /// What is where it starts, and where it goes to.
  final FlowTip tail, head;
  final bool? dash;

  FlowTips get tips => FlowTips(tail, head);

  /// What says so in a block's content. Null takes away what said otherwise.
  Map<String, Object?> get content => {
        ...tipsSaid(tail, head),
        if (dash != null) ...(dash! ? FlowLine.dashed : FlowLine.solid).content,
      };

  /// The same with nothing in it to take away: for a new arrow.
  Map<String, dynamic> get fresh => {
        for (final e in content.entries)
          if (e.value != null) e.key: e.value
      };

  /// Whether [a] is this, whichever way round it was drawn.
  bool isOf(ArrowLook a) {
    final t = a.tips;
    return (t.start == tail && t.end == head ||
            t.start == head && t.end == tail) &&
        (dash == null || dash == (a.dash != null));
  }
}

/// The ends of an arrow as its content says them.
Map<String, Object?> tipsSaid(FlowTip start, FlowTip end) {
  final tips = FlowTips(start, end);
  for (final h in const [FlowHeads.end, FlowHeads.both, FlowHeads.none]) {
    if (FlowTips.heads(h) == tips) {
      return {
        'heads': h == FlowHeads.end ? null : h.name,
        'tips': null,
        'tipSize': null
      };
    }
  }
  final marked = start == FlowTip.none ? end : start;
  return {
    // What one that knows only the four sees. A hollow triangle or a diamond
    // is not a way to go.
    'heads': (start == FlowTip.none || end == FlowTip.none) &&
            const {FlowTip.hollow, FlowTip.diamond, FlowTip.hollowDiamond}
                .contains(marked)
        ? FlowHeads.none.name
        : tips.heads.name,
    'tips': [start.name, end.name],
    'tipSize': null,
  };
}

/// How many there can be at one end of a database's arrow.
const kHowMany = [
  FlowTip.onlyOne, FlowTip.zeroOne, FlowTip.oneMany, FlowTip.zeroMany, //
];

/// What an arrow in a diagram of [kind] can be, the usual one first. Null is a
/// flowchart, or a diagram that is no kind in particular.
List<ArrowSort> arrowSortsFor(DiagramKind? kind) => switch (kind) {
      DiagramKind.database => const [
          ArrowSort.oneToMany, ArrowSort.oneToOne, ArrowSort.manyToMany, //
        ],
      DiagramKind.classes => const [
          ArrowSort.inheritance, ArrowSort.realisation, ArrowSort.association,
          ArrowSort.directed, ArrowSort.dependency, ArrowSort.aggregation, //
          ArrowSort.composition,
        ],
      DiagramKind.sequence => const [
          ArrowSort.call, ArrowSort.signal, ArrowSort.reply, ArrowSort.lost, //
        ],
      DiagramKind.process => const [
          ArrowSort.sequenceFlow, ArrowSort.message, ArrowSort.association, //
        ],
      // One way, or both.
      DiagramKind.state ||
      DiagramKind.cycle ||
      DiagramKind.energyLevels =>
        const [ArrowSort.end, ArrowSort.both],
      // Which way it goes is the whole of what it says.
      DiagramKind.decisionTree ||
      DiagramKind.criticalPath ||
      DiagramKind.foodWeb ||
      DiagramKind.forces =>
        const [ArrowSort.end],
      // Wires, and who comes from whom.
      DiagramKind.circuit ||
      DiagramKind.logicGates ||
      DiagramKind.familyTree ||
      DiagramKind.pedigree =>
        const [ArrowSort.none],
      DiagramKind.orgChart ||
      DiagramKind.git ||
      DiagramKind.rays =>
        const [ArrowSort.none, ArrowSort.end],
      DiagramKind.mindMap ||
      DiagramKind.network =>
        const [ArrowSort.none, ArrowSort.end, ArrowSort.both],
      DiagramKind.timeline =>
        const [ArrowSort.dot, ArrowSort.none, ArrowSort.end],
      _ => const [ArrowSort.end, ArrowSort.both, ArrowSort.none],
    };

/// The kind of diagram [arrow] is in: that of what it joins. Null for a
/// flowchart, or where its ends do not agree. One between the tables of a file
/// from somewhere else is a database's, or a class diagram's where it is drawn
/// as one.
DiagramKind? arrowKind(Block arrow, Block? Function(String id) byId) {
  final on = [
    for (final e in [flowFrom(arrow), flowTo(arrow)])
      if (e.id case final id?)
        if (byId(id) case final b?) b
  ];
  if (on.isEmpty) return null;
  final kinds = {for (final b in on) diagramKindOf(b)};
  if (kinds.length != 1) return null;
  if (kinds.single != null) return kinds.single;
  if (!on.any((b) => FlowShape.ofBlock(b) == FlowShape.entity)) return null;
  final t = ArrowLook.of(arrow).tips;
  const classy = {
    FlowTip.hollow, FlowTip.diamond, FlowTip.hollowDiamond, FlowTip.open, //
  };
  return classy.contains(t.start) || classy.contains(t.end)
      ? DiagramKind.classes
      : DiagramKind.database;
}
