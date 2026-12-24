/// Going through a diagram one shape at a time, along its arrows.
///
/// Nothing is decided for anybody: where there is more than one way on, the
/// person picks. It holds ids only and looks the shapes up as they are now, so
/// a diagram changed half way through is walked as it is.
library;

import 'flowchart.dart';
import 'models.dart';

class DiagramWalk {
  const DiagramWalk._(this.page, this.steps);

  /// A walk that begins at the shape [id] of [page].
  DiagramWalk.from(String page, String id) : this._(page, [(null, id)]);

  final String page;

  /// Each shape so far, and the arrow that led to it: null for the first.
  final List<(String?, String)> steps;

  String get at => steps.last.$2;

  DiagramWalk along(WayOn way) =>
      DiagramWalk._(page, [...steps, (way.arrow.id, way.to.id)]);

  /// One step back. Null at the first.
  DiagramWalk? get back => steps.length < 2
      ? null
      : DiagramWalk._(page, steps.sublist(0, steps.length - 1));

  DiagramWalk get again => DiagramWalk._(page, [steps.first]);

  /// This walk as far as the shapes and arrows it went by are still among
  /// [blocks]. Null when even its first is gone.
  DiagramWalk? on(List<Block> blocks) {
    final ids = {for (final b in blocks) b.id};
    var n = 0;
    while (n < steps.length &&
        ids.contains(steps[n].$2) &&
        (steps[n].$1 == null || ids.contains(steps[n].$1))) {
      n++;
    }
    return n == 0
        ? null
        : n == steps.length
            ? this
            : DiagramWalk._(page, steps.sublist(0, n));
  }
}

/// One way on from a shape.
typedef WayOn = ({Block arrow, Block to});

/// The ways on from the shape [id], in the order they were drawn. A line with
/// no arrowhead, or a one-to-many, joins two things without leading anywhere;
/// one with a head at each end leads both ways.
List<WayOn> waysOn(List<Block> blocks, String id) {
  final shapes = {
    for (final b in blocks)
      if (b.type == BlockType.shape) b.id: b
  };
  return [
    for (final c in blocks)
      if (c.type == BlockType.connector)
        if (FlowHeads.of(c.content['heads']) case final heads
            when heads == FlowHeads.end || heads == FlowHeads.both)
          if ((flowFrom(c).id == id
                  ? shapes[flowTo(c).id]
                  : heads == FlowHeads.both && flowTo(c).id == id
                      ? shapes[flowFrom(c).id]
                      : null)
              case final to?)
            (arrow: c, to: to)
  ];
}

/// Where the diagram made of [diagram] begins: its Start, or else the first
/// shape nothing leads to, or else the highest. Null when it has no arrow to
/// follow.
Block? walkStart(List<Block> diagram) {
  final shapes = [
    for (final b in diagram)
      if (b.type == BlockType.shape) b
  ]..sort((a, b) => a.y != b.y ? a.y.compareTo(b.y) : a.x.compareTo(b.x));
  final ways = {for (final s in shapes) s.id: waysOn(diagram, s.id)};
  if (ways.values.every((w) => w.isEmpty)) return null;
  final led = {
    for (final w in ways.values)
      for (final way in w) way.to.id
  };
  final open = [
    for (final s in shapes)
      if (ways[s.id]!.isNotEmpty) s
  ];
  final first = [
    for (final s in open)
      if (!led.contains(s.id)) s
  ];
  bool isStart(Block b) => FlowShape.ofBlock(b) == FlowShape.start;
  return first.where(isStart).firstOrNull ??
      first.firstOrNull ??
      open.where(isStart).firstOrNull ??
      open.first;
}
