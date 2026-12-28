/// Going through a diagram one shape at a time, along its arrows.
///
/// Nothing is decided for anybody: where there is more than one way on, the
/// person picks, unless the diagram is a sum that says which. It holds ids only and looks the shapes up as they are now, so
/// a diagram changed half way through is walked as it is.
library;

import 'dart:math' as math;
import 'dart:ui' show Offset, Rect;

import 'flow_code.dart';
import 'flowchart.dart';
import 'models.dart';

class DiagramWalk {
  const DiagramWalk._(this.page, this.steps, this.states);

  /// A walk that begins at the shape [id] of [page], and works out [run] as it
  /// goes if there is one.
  factory DiagramWalk.from(String page, String id, [FlowProgram? run]) =>
      DiagramWalk._(page, [(null, id)],
          run == null ? null : [run.into(id, FlowState.none)]);

  final String page;

  /// Each shape so far, and the arrow that led to it: null for the first.
  final List<(String?, String)> steps;

  /// What was worked out at each of [steps]. Null when only going through.
  final List<FlowState>? states;

  String get at => steps.last.$2;
  FlowState? get state => states?.last;

  /// On along [way]. [from] is the state it is left in, when an answer was
  /// given that going back should ask for again.
  DiagramWalk along(WayOn way, [FlowProgram? run, FlowState? from]) =>
      DiagramWalk._(page, [...steps, (way.arrow.id, way.to.id)],
          states == null
              ? null
              : [
                  ...states!,
                  run?.into(way.to.id, from ?? state!) ?? from ?? state!,
                ]);

  /// The same place, once what it waits for has been [typed]: on to the next
  /// shape if that was all.
  DiagramWalk told(FlowProgram run, String typed) {
    final now = run.told(at, state!, typed);
    if (now.trouble == null && run.waitsFor(at, now) == null) {
      if (run.onward(at, now).way case final way?) return along(way, run, now);
    }
    return DiagramWalk._(page, steps, [...states!.take(steps.length - 1), now]);
  }

  /// As far as it goes by itself: to the end, or to where the person has to do
  /// something, or for [most] steps.
  ({DiagramWalk walk, bool more}) onward(FlowProgram run, {int most = 10000}) {
    final to = [...steps], all = [...states!];
    for (var i = 0; i < most; i++) {
      final id = to.last.$2, s = all.last;
      final way = s.trouble != null || run.waitsFor(id, s) != null
          ? null
          : run.onward(id, s).way;
      if (way == null) return (walk: DiagramWalk._(page, to, all), more: false);
      to.add((way.arrow.id, way.to.id));
      all.add(run.into(way.to.id, s));
    }
    return (walk: DiagramWalk._(page, to, all), more: true);
  }

  DiagramWalk _first(int n) =>
      DiagramWalk._(page, steps.sublist(0, n), states?.sublist(0, n));

  /// One step back. Null at the first.
  DiagramWalk? get back => steps.length < 2 ? null : _first(steps.length - 1);

  DiagramWalk get again => _first(1);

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
            : _first(n);
  }
}

/// One way on from a shape.
typedef WayOn = ({Block arrow, Block to});

/// The ways on from the shape [id], in the order they were drawn. A line with
/// no arrowhead, or a one-to-many, joins two things without leading anywhere;
/// one with a head at each end leads both ways.
List<WayOn> waysOn(List<Block> blocks, String id) =>
    allWaysOn(blocks, id)[id] ?? const [];

/// The [ways] on from what is at [at] that the arrow key [key] could mean, the
/// likeliest first: those whose arrow leaves that way, or else those whose
/// arrow or shape is more or less that way. With several it is the straightest
/// first. Empty when none goes that way.
List<WayOn> waysToward(FlowSide key, List<WayOn> ways, Rect at,
    FlowScene scene, Rect Function(Block) rectOf, String from) {
  double off(Offset v) =>
      v == Offset.zero ? 0 : (v.dx * key.out.dx + v.dy * key.out.dy) / v.distance;
  final all = [
    for (final (i, w) in ways.indexed)
      () {
        final path = scene.pathOf(w.arrow);
        // An arrow with a head at both ends can be gone along backwards.
        final leaves = -(flowFrom(w.arrow).id == from
            ? path.startDirection
            : path.endDirection);
        return (
          way: w,
          i: i,
          leaves: off(leaves),
          goes: off(rectOf(w.to).center - at.center),
        );
      }()
  ];
  var some = [for (final w in all) if (w.leaves > .9) w];
  if (some.isEmpty) {
    some = [for (final w in all) if (math.max(w.leaves, w.goes) > .35) w];
  }
  some.sort((a, b) {
    final d = b.goes.compareTo(a.goes);
    return d != 0 ? d : a.i - b.i;
  });
  return [for (final w in some) w.way];
}

/// The ways on from every shape there is one from, or from [only].
Map<String, List<WayOn>> allWaysOn(List<Block> blocks, [String? only]) {
  final shapes = {
    for (final b in blocks)
      if (b.type == BlockType.shape) b.id: b
  };
  final out = <String, List<WayOn>>{};
  void way(String? from, Block arrow, String? to) {
    if (from == null || !shapes.containsKey(from)) return;
    if (only != null && from != only) return;
    if (shapes[to] case final b?) (out[from] ??= []).add((arrow: arrow, to: b));
  }

  for (final c in blocks) {
    if (c.type != BlockType.connector) continue;
    final heads = FlowHeads.of(c.content['heads']);
    if (heads != FlowHeads.end && heads != FlowHeads.both) continue;
    final a = flowFrom(c).id, b = flowTo(c).id;
    way(a, c, b);
    if (heads == FlowHeads.both && a != b) way(b, c, a);
  }
  return out;
}

/// Where the diagram made of [diagram] begins: its Start, or else the first
/// shape nothing leads to, or else the highest. Null when it has no arrow to
/// follow.
Block? walkStart(List<Block> diagram) {
  final shapes = [
    for (final b in diagram)
      if (b.type == BlockType.shape) b
  ]..sort((a, b) => a.y != b.y ? a.y.compareTo(b.y) : a.x.compareTo(b.x));
  final ways = allWaysOn(diagram);
  if (ways.isEmpty) return null;
  final led = {
    for (final w in ways.values)
      for (final way in w) way.to.id
  };
  final open = [
    for (final s in shapes)
      if (ways.containsKey(s.id)) s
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
