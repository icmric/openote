// How the arrows of a new or tidied diagram run: a loop goes round outside,
// no two ways share a corner of a question, and words cover no other line.
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:openote/model/diagram_plan.dart';
import 'package:openote/model/flowchart.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/diagram_blocks.dart';

const _step = FlowShape.step, _ask = FlowShape.decision, _io = FlowShape.io;

DiagramPlan loopPlan() => const DiagramPlan([
      PlanShape(FlowShape.start, 'Start'),
      PlanShape(_io, 'Input n'),
      PlanShape(_step, 'total = 0'),
      PlanShape(_step, 'i = 1'),
      PlanShape(_ask, 'i <= n?'),
      PlanShape(_step, 'total = total + i'),
      PlanShape(_step, 'i = i + 1'),
      PlanShape(_ask, 'total > 10?'),
      PlanShape(_ask, 'total > 100?'),
      PlanShape(_step, 'total = 100'),
      PlanShape(_io, 'Output total'),
      PlanShape(_io, 'Output "small"'),
      PlanShape(FlowShape.start, 'End'),
    ], [
      PlanArrow(0, 1),
      PlanArrow(1, 2),
      PlanArrow(2, 3),
      PlanArrow(3, 4),
      PlanArrow(4, 5, words: 'yes'),
      PlanArrow(5, 6),
      PlanArrow(6, 4),
      PlanArrow(4, 7, words: 'no'),
      PlanArrow(7, 8, words: 'yes'),
      PlanArrow(7, 11, words: 'no'),
      PlanArrow(8, 9, words: 'yes'),
      PlanArrow(8, 10, words: 'no'),
      PlanArrow(9, 10),
      PlanArrow(10, 12),
      PlanArrow(11, 12),
    ]);

void main() {
  Rect box(Block b) => Rect.fromLTWH(b.x, b.y, b.w, b.h!);
  late List<Block> all;
  late FlowScene scene;
  Block shape(String words) => all.singleWhere(
      (b) => b.type == BlockType.shape && b.content['text'] == words);
  Block arrow(String from, String to) => all.singleWhere((b) =>
      b.type == BlockType.connector &&
      flowFrom(b).id == shape(from).id &&
      flowTo(b).id == shape(to).id);
  List<Offset> path(String a, String b) => scene.pathOf(arrow(a, b)).points;

  void check() {
    scene = flowSceneOf(all);
    // Each way in and out of a question has a corner of its own, but that what
    // comes back joins what goes in.
    for (final q in ['i <= n?', 'total > 10?', 'total > 100?']) {
      final out = [
        for (final c in all)
          if (c.type == BlockType.connector && flowFrom(c).id == shape(q).id)
            scene.pathOf(c).start
      ];
      expect(out.toSet(), hasLength(2), reason: q);
      for (final c in all) {
        if (c.type != BlockType.connector || flowTo(c).id != shape(q).id) continue;
        expect(scene.pathOf(c).end, isNot(anyOf(out)), reason: q);
      }
    }
    // Round the outside of what is in the loop.
    final back = path('i = i + 1', 'i <= n?');
    final inside = box(shape('total = total + i')).expandToInclude(box(shape('i = i + 1')));
    expect(back.map((p) => p.dx).reduce((a, b) => a < b ? a : b), lessThan(inside.left));
    // The two into the end turn at one height.
    final a = path('Output total', 'End'), b = path('Output "small"', 'End');
    expect(a[a.length - 2].dy, closeTo(b[b.length - 2].dy, .01));
    // No arrow through a shape, and no words on another arrow.
    for (final c in all) {
      if (c.type != BlockType.connector) continue;
      final pts = scene.pathOf(c).points;
      for (final s in all) {
        if (s.type != BlockType.shape || flowTouches(c, s.id)) continue;
        expect(flowCrosses(pts, box(s)), isFalse, reason: '${s.content['text']}');
      }
      if ('${c.content['text'] ?? ''}'.isEmpty) continue;
      final at = (c.content['label'] as List?)?.first as double? ?? .5;
      final words = Rect.fromCenter(
          center: scene.pathOf(c).along(at), width: 30, height: 20);
      for (final o in all) {
        if (o.type != BlockType.connector || o == c) continue;
        expect(flowCrosses(scene.pathOf(o).points, words), isFalse);
      }
    }
  }

  setUp(() => all = blocksOfPlan(loopPlan(), (_) => Offset.zero));

  test('a chart with a loop arrives easy to follow', () => check());

  test('and is so again once tidied', () {
    for (final (i, b) in all.where((b) => b.type == BlockType.shape).indexed) {
      b
        ..x = (i * 170) % 700
        ..y = i * 90;
    }
    tidyBlocks(all, all,
        rectOf: box,
        place: (_, at) => Offset.zero,
        move: (b, dx, dy) {
          b
            ..x += dx
            ..y += dy;
        },
        settle: (_) {});
    check();
  });
}
