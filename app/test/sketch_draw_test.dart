// **Turning a drawing into a neat shape, on the real page** with the real pen.
//
// `sketch_test.dart` pins what is read from a drawing. This pins what happens
// to the page: holding still, pulling to size, the Draw tab's switch, Make
// shapes, what becomes part of a diagram, that the pen's colour goes with it,
// and that one undo gives the drawing back.

import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/canvas/page_canvas.dart';
import 'package:openote/ink/ink_storage.dart';
import 'package:openote/ink/sketch.dart';
import 'package:openote/model/diagram_kinds.dart';
import 'package:openote/model/flowchart.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/state/flowchart_ops.dart';
import 'package:openote/state/sketch_ops.dart';
import 'package:openote/store/repository.dart';

import 'support/app.dart';
import 'support/sqlite.dart';

List<Offset> ring(Offset c, double rx, double ry) => [
      for (var i = 0; i <= 40; i++)
        c +
            Offset((rx + 1.5 * math.sin(i / 3)) * math.cos(i * math.pi / 20),
                (ry + 1.5 * math.sin(i / 3)) * math.sin(i * math.pi / 20))
    ];

/// A box somebody drew: its corners a few pixels out, its end short of its
/// start.
List<Offset> box(Rect r) => along([
      r.topLeft, r.topRight.translate(2, 3), r.bottomRight.translate(-2, 1), //
      r.bottomLeft.translate(1, -3), r.topLeft.translate(1, 4),
    ]);

List<Offset> along(List<Offset> p) => [
      p.first,
      for (var i = 1; i < p.length; i++)
        for (var k = 1; k <= 12; k++) Offset.lerp(p[i - 1], p[i], k / 12)!
    ];

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late Directory tmp;
  late Repository repo;
  late AppState app;

  setUp(() {
    AppState.syncLogEnabled = false;
    tmp = Directory.systemTemp.createTempSync('onote_sketch_');
  });

  tearDown(() {
    AppState.syncLogEnabled = true;
    if (!haveSqlite) return;
    app.cancelPendingSave();
    repo.dispose();
    try {
      tmp.deleteSync(recursive: true);
    } catch (_) {}
  });

  Future<void> openPage(WidgetTester t) async {
    await t.runAsync(() async {
      repo = await Repository.openAt(tmp);
      final nb = await repo.createNotebook('Sketch');
      app = AppState(repo)..notebookId = nb.id;
      app.reloadNodes();
      await app
          .selectPage(app.nodes.where((n) => n.kind == NodeKind.page).first.id);
    });
    await t.pumpWidget(testApp(Scaffold(
      body: SizedBox(
        width: 800,
        height: 600,
        child: ListenableBuilder(
          listenable: app,
          builder: (_, __) => PageCanvas(state: app),
        ),
      ),
    )));
    await t.pump();
    app.setTool(Tool.pen);
    app.setInkColor('#C0392B');
    await t.pump();
  }

  /// Draw [path] on the screen. [hold] is how long the pen rests at the end,
  /// and [pull] where it goes after that.
  Future<void> draw(WidgetTester t, List<Offset> path,
      {Duration hold = Duration.zero,
      Offset? pull,
      PointerDeviceKind kind = PointerDeviceKind.stylus}) async {
    await t.pump();
    final g = await t.startGesture(path.first, kind: kind);
    for (final p in path.skip(1)) {
      await g.moveTo(p);
      await t.pump(const Duration(milliseconds: 8));
    }
    if (hold > Duration.zero) await t.pump(hold);
    if (pull != null) {
      for (var i = 1; i <= 6; i++) {
        await g.moveTo(Offset.lerp(path.last, pull, i / 6)!);
        await t.pump(const Duration(milliseconds: 8));
      }
    }
    await g.up();
    await t.pump();
    app.cancelPendingSave();
  }

  const held = Duration(milliseconds: 600);

  List<Block> of(BlockType type) =>
      [for (final b in app.blocks) if (b.type == type) b];
  List<Stroke> strokes() => [
        for (final b in of(BlockType.ink))
          for (final s in InkStorage.strokesOf(b.content))
            Stroke.fromJson((s as Map).cast<String, dynamic>())
      ];
  SketchShape? read(Stroke s) => readStroke(
      [for (var i = 0; i < s.x.length; i++) Offset(s.x[i], s.y[i])]);
  bool neat(Stroke s) => s.t.every((v) => v == 0) && s.p.toSet().length == 1;

  Rect screen(Block b, WidgetTester t) {
    final c = app.canvas;
    return Rect.fromPoints(c.pageToScreen(app.blockRect(b).topLeft),
        c.pageToScreen(app.blockRect(b).bottomRight));
  }

  void testPage(String what, Future<void> Function(WidgetTester t) body) =>
      testWidgets(what, (t) async {
        if (!haveSqlite) return markTestSkipped('sqlite unavailable');
        await openPage(t);
        await body(t);
        app.cancelPendingSave();
      });

  group('holding still', () {
    testPage('makes a neat circle in the same pen, and undo gives it back',
        (t) async {
      app.penSize = 6;
      await draw(t, ring(const Offset(400, 300), 80, 77), hold: held);
      final s = strokes().single;
      expect(neat(s), isTrue);
      expect(read(s)!.kind, SketchKind.ellipse);
      expect(s.colorHex, '#C0392B');
      expect(s.size, 6);
      expect(s.tool, 'pen');

      app.undo();
      final before = strokes().single;
      expect(neat(before), isFalse, reason: 'the stroke as it was drawn');
      expect(before.x.length, 41);
      app.undo();
      expect(strokes(), isEmpty);
      app.redo();
      app.redo();
      expect(neat(strokes().single), isTrue);
    });

    testPage('not holding leaves the drawing alone', (t) async {
      await draw(t, ring(const Offset(400, 300), 80, 77),
          hold: const Duration(milliseconds: 250));
      expect(neat(strokes().single), isFalse);
    });

    testPage('a pause on the way round does nothing', (t) async {
      final path = ring(const Offset(400, 300), 80, 77);
      await t.pump();
      final g =
          await t.startGesture(path.first, kind: PointerDeviceKind.stylus);
      for (final (i, p) in path.indexed.skip(1)) {
        await g.moveTo(p);
        await t.pump(Duration(milliseconds: i == 20 ? 900 : 8));
      }
      await g.up();
      await t.pump();
      app.cancelPendingSave();
      expect(strokes().single.x.length, 41);
    });

    testPage('a held pen that trembles is still held', (t) async {
      final path = ring(const Offset(400, 300), 80, 77);
      await draw(t, [
        ...path,
        for (var i = 0; i < 90; i++) path.last + Offset(i % 3 - 1, i % 2 - .5),
      ]);
      expect(neat(strokes().single), isTrue);
    });

    testPage('writing that is no shape is left alone, however long it is held',
        (t) async {
      await draw(
          t,
          along(const [
            Offset(300, 300), Offset(310, 200), Offset(340, 280), //
            Offset(370, 200), Offset(380, 300),
          ]),
          hold: const Duration(seconds: 2));
      expect(strokes().single.x.length, 49);
    });

    testPage('works with a mouse, and a highlighter stays a highlighter',
        (t) async {
      app.setTool(Tool.highlighter);
      app.setInkColor('#F6D743');
      await draw(t,
          along(const [Offset(200, 300), Offset(330, 306), Offset(460, 303)]),
          hold: held, kind: PointerDeviceKind.mouse);
      final s = strokes().single;
      expect(neat(s), isTrue);
      expect(s.y.last, closeTo(s.y.first, .001), reason: 'made level');
      expect((s.tool, s.colorHex, s.opacity), ('highlighter', '#F6D743', .4));
    });

    testPage('pulling after it snaps changes the size', (t) async {
      await draw(t, ring(const Offset(400, 300), 80, 80),
          hold: held, pull: const Offset(520, 300));
      final s = read(strokes().single)!;
      expect(s.rx * app.canvas.scale, closeTo(120, 4));
      final c = app.canvas.pageToScreen(s.bounds.center);
      expect((c - const Offset(400, 300)).distance, lessThan(4));
    });

    testPage('pulling a line moves its end', (t) async {
      await draw(t, along(const [Offset(200, 300), Offset(400, 340)]),
          hold: held, pull: const Offset(350, 450));
      final s = strokes().single;
      final end =
          app.canvas.pageToScreen(Offset(s.x.last, s.y.last));
      expect((end - const Offset(350, 450)).distance, lessThan(1));
    });

    testPage('a hand letting go does not change the size', (t) async {
      final path = ring(const Offset(400, 300), 80, 80);
      await draw(t, path, hold: held, pull: path.last + const Offset(6, 0));
      expect(read(strokes().single)!.rx * app.canvas.scale,
          closeTo(80, 2.5));
    });

    testPage('Settings can turn it off, and it is kept', (t) async {
      expect(app.holdForShape, isTrue);
      app.setHoldForShape(false);
      app.setAutoShapes(true);
      expect(repo.getSetting('holdForShape'), isFalse);
      expect(repo.getSetting('autoShapes'), isTrue);
      app.setAutoShapes(false);
      await draw(t, ring(const Offset(400, 300), 80, 77), hold: held);
      expect(neat(strokes().single), isFalse);
    });

    testPage('a pen held still from the start is still the eraser',
        (t) async {
      await draw(t, along(const [Offset(200, 300), Offset(500, 420)]));
      await t.pump();
      final g = await t.startGesture(const Offset(350, 360),
          kind: PointerDeviceKind.stylus);
      await t.pump(const Duration(seconds: 1));
      await g.up();
      await t.pump();
      app.cancelPendingSave();
      expect(app.penErasing, isFalse);
      expect(strokes().length, isNot(1));
    });
  });

  group('Auto shapes', () {
    testPage('neatens without holding, and leaves small letters', (t) async {
      app.setAutoShapes(true);
      await draw(t, box(const Rect.fromLTWH(200, 200, 160, 90)));
      await draw(t, ring(const Offset(600, 300), 11, 13));
      final s = strokes();
      expect(read(s.first)!.kind, SketchKind.rectangle);
      expect(neat(s.first), isTrue);
      expect(neat(s.last), isFalse);
    });

    testPage('a V on the end of a line makes it an arrow', (t) async {
      app.setAutoShapes(true);
      await draw(t, along(const [Offset(200, 300), Offset(400, 303)]));
      await draw(
          t,
          along(const [
            Offset(376, 284), Offset(402, 300), Offset(377, 318), //
          ]));
      expect(read(strokes().single)!.kind, SketchKind.arrow);
      app.undo();
      expect(strokes().length, 2, reason: 'the head as it was drawn');
    });

    testPage('choosing it takes the pen up', (t) async {
      app.setTool(Tool.select);
      app.setAutoShapes(true);
      expect(app.tool, Tool.pen);
    });
  });

  group('beside a diagram', () {
    Future<Block> diagram(WidgetTester t) async {
      final first = app.insertDiagram(DiagramKind.flowchart, const Offset(120, 160));
      app.select(null);
      app.setTool(Tool.pen);
      await t.pump();
      app.cancelPendingSave();
      return first;
    }

    testPage('a box is a real shape, in the colour it was drawn', (t) async {
      final first = await diagram(t);
      final r = screen(first, t);
      final want = Rect.fromLTWH(r.left, r.bottom + 60, 150, 80);
      await draw(t, box(want), hold: held);
      expect(strokes(), isEmpty);
      final made = of(BlockType.shape).last;
      expect(FlowShape.ofBlock(made), FlowShape.step);
      expect(made.content['color'], 'C0392B');
      expect((screen(made, t).center - want.center).distance, lessThan(5));
      expect(app.tool, Tool.pen, reason: 'still drawing');

      // …and an arrow between the two is joined at both ends.
      await draw(
          t,
          along([
            r.bottomCenter + const Offset(0, 3),
            Offset(r.center.dx, want.top - 2),
            Offset(r.center.dx - 12, want.top - 18),
            Offset(r.center.dx, want.top - 2),
            Offset(r.center.dx + 12, want.top - 18),
          ]),
          hold: held);
      expect(strokes(), isEmpty);
      final c = of(BlockType.connector).single;
      expect(flowFrom(c).id, first.id);
      expect(flowTo(c).id, made.id);
      expect(c.content['heads'], 'end');
      expect(c.content['color'], 'C0392B');

      app.undo();
      expect(of(BlockType.connector), isEmpty);
      expect(strokes().length, 1, reason: 'the arrow as it was drawn');
    });

    testPage('an arrow to nowhere takes the next box drawn at its end',
        (t) async {
      final first = await diagram(t);
      final r = screen(first, t);
      final tip = r.centerRight + const Offset(150, 0);
      await draw(
          t,
          along([
            r.centerRight + const Offset(4, 0), tip, //
            tip + const Offset(-22, -14), tip, tip + const Offset(-22, 14),
          ]),
          hold: held);
      expect(flowTo(of(BlockType.connector).single).id, isNull);
      await draw(t,
          box(Rect.fromLTWH(tip.dx + 6, tip.dy - 40, 140, 80)), hold: held);
      final c = of(BlockType.connector).single;
      expect(flowFrom(c).id, first.id);
      expect(flowTo(c).id, of(BlockType.shape).last.id);
    });

    testPage('a diamond and an oval are too, but a triangle stays a drawing',
        (t) async {
      app.setInkColor('auto');
      final r = screen(await diagram(t), t);
      final c = r.bottomCenter + const Offset(0, 90);
      await draw(
          t,
          along([
            c + const Offset(0, -45), c + const Offset(80, 0), //
            c + const Offset(0, 45), c + const Offset(-80, 0),
            c + const Offset(0, -44),
          ]),
          hold: held);
      final made = of(BlockType.shape).last;
      expect(FlowShape.ofBlock(made), FlowShape.decision);
      expect(made.content.containsKey('color'), isFalse,
          reason: 'the pen that follows the theme has no colour to give');
      await draw(t, ring(c + const Offset(220, 0), 70, 35), hold: held);
      expect(
          FlowShape.ofBlock(of(BlockType.shape).last), FlowShape.ellipse);
      await draw(
          t,
          along([
            c + const Offset(220, 60), c + const Offset(270, 140), //
            c + const Offset(170, 140), c + const Offset(220, 61),
          ]),
          hold: held);
      expect(of(BlockType.shape).length, 3);
      expect(read(strokes().single)!.kind, SketchKind.triangle);
    });

    testPage('a ring round a shape, or one far off, stays a drawing',
        (t) async {
      final r = screen(await diagram(t), t);
      await draw(t, box(r.inflate(18)), hold: held);
      await draw(t, box(const Rect.fromLTWH(560, 440, 120, 80)), hold: held);
      expect(of(BlockType.shape).length, 1);
      expect(strokes().length, 2);
      expect(strokes().every(neat), isTrue);
    });

    testPage('with no diagram on the page a box is a drawing', (t) async {
      await draw(t, box(const Rect.fromLTWH(200, 200, 160, 90)), hold: held);
      expect(of(BlockType.shape), isEmpty);
      expect(strokes().length, 1);
    });
  });

  group('Make shapes', () {
    testPage('two boxes and an arrow are a diagram, labels and all',
        (t) async {
      await draw(t, box(const Rect.fromLTWH(150, 200, 140, 90)));
      await draw(t, box(const Rect.fromLTWH(420, 200, 140, 90)));
      await draw(t, along(const [Offset(296, 246), Offset(414, 244)]));
      await draw(
          t,
          along(const [
            Offset(396, 230), Offset(415, 244), Offset(397, 260), //
          ]));
      await draw(t, ring(const Offset(220, 245), 9, 11)); // an o, for a label
      final o = app.blocks.last.id;
      app.setTool(Tool.select);
      app.selectMany({for (final b in app.blocks) b.id});
      expect(app.canMakeShapes, isTrue);
      app.makeShapes();
      app.cancelPendingSave();

      final shapes = of(BlockType.shape), c = of(BlockType.connector).single;
      expect(shapes.length, 2);
      expect(flowFrom(c).id, shapes.first.id);
      expect(flowTo(c).id, shapes.last.id);
      expect(c.content['color'], 'C0392B');
      final label = app.blockById(o)!;
      expect(strokes().single.x.length, 41, reason: 'the letter is untouched');
      expect(label.groupId, isNotNull);
      expect(label.groupId, shapes.first.groupId, reason: 'it goes with its box');
      expect(shapes.last.groupId, isNull);

      app.undo();
      expect(of(BlockType.shape), isEmpty);
      expect(strokes().length, 5);
    });

    testPage('is not offered for writing, or for what is neat already',
        (t) async {
      await draw(
          t,
          along(const [
            Offset(300, 300), Offset(310, 200), Offset(340, 280), //
            Offset(370, 200), Offset(380, 300),
          ]));
      app.selectMany({for (final b in app.blocks) b.id});
      expect(app.canMakeShapes, isFalse);
      app.select(null);
      await draw(t, box(const Rect.fromLTWH(450, 200, 160, 90)));
      app.selectMany({app.blocks.last.id});
      expect(app.canMakeShapes, isTrue);
      app.makeShapes();
      app.cancelPendingSave();
      expect(of(BlockType.shape), isEmpty, reason: 'one box is not a diagram');
      expect(app.selectedIds.length, 1, reason: 'still chosen');
      expect(app.canMakeShapes, isFalse);
    });

    testPage('a drawing pinned to the page is left alone', (t) async {
      await draw(t, box(const Rect.fromLTWH(200, 200, 160, 90)));
      final b = app.blocks.last;
      b.content['locked'] = true;
      app.selectMany({b.id});
      expect(app.canMakeShapes, isFalse);
    });

    testPage('a box in a group of strokes is neatened where it is',
        (t) async {
      await draw(t, box(const Rect.fromLTWH(200, 200, 160, 90)));
      await draw(t, ring(const Offset(280, 245), 9, 11));
      final (a, b) = (app.blocks.first, app.blocks.last);
      a.content = {
        ...a.content,
        kStrokesKey: [
          ...InkStorage.strokesOf(a.content),
          ...InkStorage.strokesOf(b.content),
        ],
      };
      app.removeBlock(b.id);
      app.selectMany({a.id});
      app.makeShapes();
      app.cancelPendingSave();
      final s = strokes();
      expect(s.length, 2);
      expect(neat(s.first), isTrue);
      expect(s.last.x.length, 41);
    });
  });
}
