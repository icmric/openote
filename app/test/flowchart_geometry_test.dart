import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:openote/model/flowchart.dart';
import 'package:openote/model/models.dart';

FlowSpot on(double x, double y, [FlowSide? side]) =>
    FlowSpot.on(FlowShape.step, Rect.fromLTWH(x, y, 150, 54), side);

void main() {
  group('an elbow arrow', () {
    test('is one straight line between shapes in a column', () {
      final p = flowRoute(on(0, 0), on(0, 150), FlowRoute.elbow);
      expect(p.points, [const Offset(75, 54), const Offset(75, 150)]);
      expect(p.fromSide, FlowSide.bottom);
      expect(p.toSide, FlowSide.top);
      expect(p.endDirection, const Offset(0, 1));
    });

    test('leaves the facing side when the shapes are side by side', () {
      final p = flowRoute(on(0, 0), on(300, 0), FlowRoute.elbow);
      expect(p.points, [const Offset(150, 27), const Offset(300, 27)]);
    });

    test('never runs through either of its own shapes, wherever they are', () {
      for (var x = -400.0; x <= 400; x += 50) {
        for (var y = -300.0; y <= 300; y += 30) {
          final a = const Rect.fromLTWH(0, 0, 150, 54);
          final b = Rect.fromLTWH(x, y, 150, 54);
          if (a.inflate(24).overlaps(b)) continue;
          for (final side in [null, ...FlowSide.values]) {
            final p = flowRoute(FlowSpot.on(FlowShape.step, a, side),
                FlowSpot.on(FlowShape.step, b), FlowRoute.elbow);
            for (var i = 1; i < p.points.length; i++) {
              final u = p.points[i - 1], v = p.points[i];
              expect(u.dx == v.dx || u.dy == v.dy, isTrue,
                  reason: 'slanted at $x,$y from $side: ${p.points}');
              for (final r in [a.deflate(1), b.deflate(1)]) {
                final seg = Rect.fromPoints(u, v);
                final hit = seg.left < r.right &&
                    seg.right > r.left &&
                    seg.top < r.bottom &&
                    seg.bottom > r.top;
                expect(hit, isFalse,
                    reason: 'through a shape at $x,$y from $side: ${p.points}');
              }
            }
          }
        }
      }
    });

    test('goes round a shape in the way', () {
      const wall = Rect.fromLTWH(0, 100, 150, 54);
      final p = flowRoute(on(0, 0), on(0, 200), FlowRoute.elbow, avoid: [wall]);
      for (var i = 1; i < p.points.length; i++) {
        final s = Rect.fromPoints(p.points[i - 1], p.points[i]).inflate(.01);
        expect(s.overlaps(wall.deflate(1)), isFalse, reason: '${p.points}');
      }
    });

    test('keeps the side it was drawn from', () {
      final p =
          flowRoute(on(0, 0, FlowSide.right), on(0, 150), FlowRoute.elbow);
      expect(p.fromSide, FlowSide.right);
      expect(p.points.first, const Offset(150, 27));
      expect(p.points[1].dx, greaterThan(150));
    });
  });

  test('a curve and a straight line start and end on the shapes', () {
    for (final r in FlowRoute.values) {
      final p = flowRoute(on(0, 0), on(300, 200), r);
      expect(p.start == p.end, isFalse);
      expect(p.bounds.contains(p.middle), isTrue);
      expect(p.distanceTo(p.middle), lessThan(.01));
    }
  });

  test('an arrow on a parallelogram touches its slanted line', () {
    final r = const Rect.fromLTWH(0, 0, 100, 50);
    final left = flowAnchor(FlowShape.io, r, FlowSide.left);
    expect(left.dx, greaterThan(0));
    expect(flowOutline(FlowShape.io, r).contains(left.translate(1, 0)), isTrue);
    expect(flowOutline(FlowShape.io, r).contains(left.translate(-1, 0)), isFalse);
  });

  test('every side of every shape has its anchor on the outline', () {
    final r = const Rect.fromLTWH(10, 20, 160, 90);
    for (final s in FlowShape.values) {
      final o = flowOutline(s, r);
      for (final side in FlowSide.values) {
        final at = flowAnchor(s, r, side);
        expect(o.contains(at - side.out * 1.5), isTrue, reason: '$s $side in');
        expect(o.contains(at + side.out * 1.5), isFalse, reason: '$s $side out');
      }
    }
  });

  Block shape(String id, double x, double y) => Block(
      id: id, type: BlockType.shape, x: x, y: y, w: 150, h: 54,
      content: {'shape': 'step', 'text': id});
  Block arrow(String id, String from, String to) => Block(
      id: id, type: BlockType.connector, x: 0, y: 0, content: {
        'from': {'id': from, 'x': 75, 'y': 54},
        'to': {'id': to, 'x': 75, 'y': 150},
      });
  Rect rect(Block b) => Rect.fromLTWH(b.x, b.y, b.w, b.h!);

  test('an arrow whose shape is gone keeps a loose end where it was', () {
    final scene = FlowScene.of([shape('a', 0, 0)], rect);
    final p = scene.pathOf(arrow('c', 'a', 'gone'));
    expect(p.end, const Offset(75, 150));
    expect(p.toSide, isNull);
  });

  test('a scene is kept while nothing moved, and not after', () {
    final a = shape('a', 0, 0), b = shape('b', 0, 150);
    final one = FlowScene.of([a, b], rect);
    expect(identical(FlowScene.of([a, b], rect, was: one), one), isTrue);
    b.x = 40;
    expect(identical(FlowScene.of([a, b], rect, was: one), one), isFalse);
  });

  test('copied arrows follow the copies, and let go of what was not copied', () {
    final c = arrow('c2', 'a', 'b');
    relinkFlow([c], {'a': 'a2', 'c': 'c2'});
    expect(flowFrom(c).id, 'a2');
    expect(flowTo(c).id, isNull);
    expect(flowTo(c).at, const Offset(75, 150));
  });

  test('what a newer version wrote on an end survives', () {
    final c = arrow('c', 'a', 'b');
    (c.content['from'] as Map)['bend'] = 3;
    shiftFlowEnds(c, 10, 0);
    expect((c.content['from'] as Map)['bend'], 3);
    expect(flowFrom(c).at, const Offset(85, 54));
  });

  test('damaged ends are read as loose, never thrown at', () {
    final c = Block(type: BlockType.connector, x: 0, y: 0, content: {
      'from': 'nonsense',
      'to': {'id': 7, 'x': double.nan, 'side': 'inside'},
    });
    final p = FlowScene.of(const [], rect).pathOf(c);
    expect(p.points.length, greaterThanOrEqualTo(2));
    expect(p.endDirection.distance, 1);
  });
}
