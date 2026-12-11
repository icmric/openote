// Handles on drawings (#52): the maths, and the handles on a real canvas.
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/canvas/ink_painter.dart';
import 'package:openote/canvas/ink_transform.dart';
import 'package:openote/canvas/page_canvas.dart';
import 'package:openote/canvas/resize_handle.dart';
import 'package:openote/l10n/l10n.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';

import 'support/sqlite.dart';

void main() {
  const start = Rect.fromLTWH(100, 100, 200, 100);

  group('a corner', () {
    test('keeps the proportions', () {
      final s = cornerScale(
          start: start, hx: 1, hy: 1, delta: const Offset(100, 10),
          free: false, fromCentre: false);
      expect(s.sx, s.sy);
      expect(s.sx, closeTo(1.5, 1e-9));
      expect(s.anchor, const Offset(100, 100), reason: 'the far corner stays');
    });
    test('with Shift stretches freely', () {
      final s = cornerScale(
          start: start, hx: 1, hy: 1, delta: const Offset(100, 10),
          free: true, fromCentre: false);
      expect(s.sx, closeTo(1.5, 1e-9));
      expect(s.sy, closeTo(1.1, 1e-9));
    });
    test('the top-left corner grows the other way', () {
      final s = cornerScale(
          start: start, hx: -1, hy: -1, delta: const Offset(-40, 0),
          free: false, fromCentre: false);
      expect(s.sx, closeTo(1.2, 1e-9));
      expect(s.anchor, const Offset(300, 200));
    });
    test('with Alt works from the centre, twice as fast', () {
      final s = cornerScale(
          start: start, hx: 1, hy: 1, delta: const Offset(50, 0),
          free: false, fromCentre: true);
      expect(s.sx, closeTo(1.5, 1e-9));
      expect(s.anchor, start.center);
    });
    test('can never flip or vanish', () {
      final s = cornerScale(
          start: start, hx: 1, hy: 1, delta: const Offset(-900, -900),
          free: true, fromCentre: false);
      expect(s.sx, greaterThan(0));
      expect(s.sy, greaterThan(0));
    });
  });

  group('a side', () {
    test('changes one direction only', () {
      final s = sideScale(
          start: start, hx: 1, hy: 0, delta: const Offset(100, 80),
          fromCentre: false);
      expect(s.sx, closeTo(1.5, 1e-9));
      expect(s.sy, 1);
      expect(s.anchor.dx, 100);
    });
    test('with Alt grows both ways from the centre', () {
      final s = sideScale(
          start: start, hy: 1, hx: 0, delta: const Offset(0, 25),
          fromCentre: true);
      expect(s.sy, closeTo(1.5, 1e-9));
      expect(s.anchor.dy, start.center.dy);
    });
  });

  group('Alt, Ctrl and AltGr', () {
    test('Alt alone and Ctrl with Alt both mean from the centre', () {
      expect(fromCentreHeld(alt: true, ctrl: false), isTrue);
      expect(fromCentreHeld(alt: true, ctrl: true), isTrue,
          reason: 'also what Windows reports for AltGr');
    });
    test('Ctrl alone does nothing', () {
      expect(fromCentreHeld(alt: false, ctrl: true), isFalse);
    });
  });

  group('a turn', () {
    test('a quarter turn', () {
      final t = turnBetween(Offset.zero, const Offset(10, 0), const Offset(0, 10));
      expect(t, closeTo(math.pi / 2, 1e-9));
    });
    test('snaps to 15 degrees', () {
      final t = turnBetween(Offset.zero, const Offset(10, 0),
          Offset(10 * math.cos(0.3), 10 * math.sin(0.3)), snap: true);
      expect(t, closeTo(math.pi / 12, 1e-9));
    });
    test('turning about a point moves points round it', () {
      final f = turnAbout(const Offset(0, 0), math.pi / 2);
      final p = f(const Offset(10, 0));
      expect(p.dx, closeTo(0, 1e-9));
      expect(p.dy, closeTo(10, 1e-9));
    });
  });

  group('a turned frame', () {
    test('a resize is made along its own axes', () {
      const f = OrientedFrame(Offset(100, 100), 200, 100, math.pi / 2);
      // Its width now runs down the page. Doubling the width about its centre
      // doubles the height on the page, and the frame's width.
      final s = InkScale(f.centre, 2, 1);
      final p = f.scaleMap(s)(const Offset(100, 150));
      expect(p.dx, closeTo(100, 1e-9));
      expect(p.dy, closeTo(200, 1e-9));
      final n = f.scaled(s);
      expect(n.w, 400);
      expect(n.h, 100);
      expect(n.angle, math.pi / 2);
    });
  });

  group('on a page', () {
    var haveSqlite = false;
    setUpAll(() => haveSqlite = initSqliteForTests());
    late Repository repo;
    late Directory tmp;
    late AppState app;
    late Block ink;

    Block inkOf(double x, double y, double w, double h) => app.addBlock(Block(
          type: BlockType.ink,
          x: x,
          y: y,
          w: w,
          h: h,
          content: {
            'strokes': [
              Stroke(
                tool: 'pen',
                colorHex: '#211F1B',
                size: 2,
                x: [x, x + w],
                y: [y, y + h],
              ).toJson()
            ]
          },
        ));

    Future<void> open(WidgetTester t, double w, double h) async {
      await t.runAsync(() async {
        AppState.syncLogEnabled = false;
        tmp = Directory.systemTemp.createTempSync('onote_inkh_');
        repo = await Repository.openAt(tmp);
        final nb = await repo.createNotebook('H');
        app = AppState(repo)
          ..notebookId = nb.id
          ..spellCheckEnabled = false;
        app.reloadNodes();
        await app.selectPage(
            app.nodes.firstWhere((n) => n.kind == NodeKind.page).id);
        ink = inkOf(200, 200, w, h);
        app.setTool(Tool.lasso);
        app.select(ink.id);
      });
      t.view.physicalSize = const Size(1400, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: kOnoteLocalizations,
        supportedLocales: kOnoteLocales,
        home: Scaffold(
            body: SizedBox(width: 1400, height: 900, child: PageCanvas(state: app))),
      ));
      await t.pump();
      await t.pump();
    }

    tearDown(() {
      AppState.syncLogEnabled = true;
      if (!haveSqlite) return;
      app.cancelPendingSave();
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });

    testWidgets('a roomy selection shows corners, sides and the turn handle',
        (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await open(t, 300, 200);
      expect(find.byType(ResizeHandle), findsNWidgets(8));
      app.cancelPendingSave();
    });

    testWidgets('a small selection shows corners only', (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await open(t, 40, 30);
      expect(find.byType(ResizeHandle), findsNWidgets(4));
      app.cancelPendingSave();
    });

    testWidgets('the pen in hand shows none', (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await open(t, 300, 200);
      app.setTool(Tool.pen);
      await t.pump();
      await t.pump();
      expect(find.byType(ResizeHandle), findsNothing);
      app.cancelPendingSave();
    });

    testWidgets('the round handle turns the drawing and shows its angle',
        (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await open(t, 300, 200);
      final grab = find.byWidgetPredicate(
          (w) => w is MouseRegion && w.cursor == SystemMouseCursors.grab);
      expect(grab, findsOneWidget);
      final at = t.getCenter(grab);
      final wasW = ink.w;
      final g = await t.startGesture(at, kind: PointerDeviceKind.mouse);
      await g.moveBy(const Offset(120, 60));
      await t.pump();
      expect(find.textContaining('°'), findsOneWidget,
          reason: 'the angle is on show while it turns');
      await g.up();
      await t.pump();
      expect(find.textContaining('°'), findsOneWidget,
          reason: 'the angle stays on show: that is how far it is turned');
      expect(ink.w, isNot(closeTo(wasW, 0.5)),
          reason: 'the drawing is now turned, so its bounds changed');
      app.cancelPendingSave();
    });

    testWidgets('a tall narrow selection turns on the first drag', (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await open(t, 40, 200); // wide enough for corners only until it turns
      final grab = find.byWidgetPredicate(
          (w) => w is MouseRegion && w.cursor == SystemMouseCursors.grab);
      final at = t.getCenter(grab);
      final g = await t.startGesture(at, kind: PointerDeviceKind.mouse);
      for (var i = 1; i <= 10; i++) {
        await g.moveTo(at + Offset(i * 12.0, i * 6.0));
        await t.pump(const Duration(milliseconds: 16));
      }
      expect(find.textContaining('°'), findsOneWidget);
      final shown = t.widget<Text>(find.textContaining('°')).data!;
      await g.up();
      await t.pump();
      expect(shown, isNot('0°'), reason: 'it turned, not just said 0');
      expect(ink.w, isNot(closeTo(40, 0.5)));
      app.cancelPendingSave();
    });

    testWidgets('what is painted follows the turn, drag by drag (Eric: it only '
        'showed after leaving the page)', (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await open(t, 300, 200);
      final grab = find.byWidgetPredicate(
          (w) => w is MouseRegion && w.cursor == SystemMouseCursors.grab);
      final at = t.getCenter(grab);
      List<Stroke> painted() {
        final cp = t.widgetList<CustomPaint>(find.byType(CustomPaint)).where(
            (c) => c.painter is InkPainter);
        return (cp.first.painter as InkPainter).strokes;
      }

      final before = painted().first.x.last;
      final g = await t.startGesture(at, kind: PointerDeviceKind.mouse);
      for (var i = 1; i <= 12; i++) {
        await g.moveTo(at + Offset(i * 10.0, i * 4.0));
        await t.pump(const Duration(milliseconds: 16));
      }
      await g.up();
      await t.pump();
      expect(painted().first.x.last, isNot(closeTo(before, 0.5)),
          reason: 'the painter was handed the turned strokes');
      app.cancelPendingSave();
    });

    testWidgets('ink that was saved and loaded again turns on screen too',
        (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await open(t, 300, 200);
      await t.runAsync(() async {
        await app.flushSave();
        final id = app.pageId!;
        await app.selectPage(id);
        ink = app.blocks.firstWhere((b) => b.type == BlockType.ink);
        app.setTool(Tool.lasso);
        app.select(ink.id);
      });
      await t.pump();
      await t.pump();
      final grab = find.byWidgetPredicate(
          (w) => w is MouseRegion && w.cursor == SystemMouseCursors.grab);
      final at = t.getCenter(grab);
      List<Stroke> painted() => (t
              .widgetList<CustomPaint>(find.byType(CustomPaint))
              .firstWhere((c) => c.painter is InkPainter)
              .painter as InkPainter)
          .strokes;
      final before = painted().first.x.last;
      final g = await t.startGesture(at, kind: PointerDeviceKind.mouse);
      for (var i = 1; i <= 12; i++) {
        await g.moveTo(at + Offset(i * 10.0, i * 4.0));
        await t.pump(const Duration(milliseconds: 16));
      }
      await g.up();
      await t.pump();
      expect(painted().first.x.last, isNot(closeTo(before, 0.5)));
      app.cancelPendingSave();
    });

    testWidgets('turned past 90 degrees the handle stays, and turning back '
        'lands on upright', (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await open(t, 300, 200);
      Finder grab() => find.byWidgetPredicate(
          (w) => w is MouseRegion && w.cursor == SystemMouseCursors.grab);
      Future<void> drag(Offset by) async {
        final g = await t.startGesture(t.getCenter(grab()),
            kind: PointerDeviceKind.mouse);
        for (var i = 1; i <= 8; i++) {
          await g.moveBy(by / 8);
          await t.pump();
        }
        await g.up();
        await t.pump();
      }

      Offset centre() =>
          (t.getCenter(find.byKey(const ValueKey('ink-handle-tl'))) +
              t.getCenter(find.byKey(const ValueKey('ink-handle-br')))) /
          2;
      final c0 = centre();

      // Straight below the drawing: half a turn.
      await drag(c0 + const Offset(0, 220) - t.getCenter(grab()));
      final turned = OrientedFrame.of(app, [ink]);
      expect(turned.angle.abs(), greaterThan(math.pi / 2),
          reason: 'turned past 90 degrees');
      expect(grab(), findsOneWidget, reason: 'the handle is still there');
      expect(find.textContaining('°'), findsOneWidget);
      expect(ink.content['turn'], isNotNull);

      // Back to straight above, near enough: it lands on upright.
      await drag(c0 + const Offset(3, -220) - t.getCenter(grab()));
      expect(OrientedFrame.of(app, [ink]).angle, 0);
      expect(ink.content['turn'], isNull);
      app.cancelPendingSave();
    });

    testWidgets('turned drawings are grouped, so the frame holds', (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await open(t, 300, 200);
      final other = await t.runAsync(() async => inkOf(520, 220, 120, 160));
      app.select(ink.id);
      app.select(other!.id, additive: true);
      await t.pump();
      final grab = find.byWidgetPredicate(
          (w) => w is MouseRegion && w.cursor == SystemMouseCursors.grab);
      final g = await t.startGesture(t.getCenter(grab),
          kind: PointerDeviceKind.mouse);
      for (var i = 1; i <= 6; i++) {
        await g.moveBy(const Offset(14, 10));
        await t.pump();
      }
      await g.up();
      await t.pump();
      expect(ink.groupId, isNotNull);
      expect(ink.groupId, other.groupId);
      app.cancelPendingSave();
    });

    testWidgets('Alt on a side grows it both ways from the centre', (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await open(t, 300, 200);
      final right = find.byType(ResizeHandle).evaluate().map((e) => e.widget as ResizeHandle).toList();
      const cx = 350.0; // the strokes run from x 200 to 500
      final w0 = ink.w;
      final tall = find.byWidgetPredicate((w) =>
          w is ResizeHandle && w.shape == HandleShape.pillTall);
      expect(right, isNotEmpty);
      // the right-hand pill is the second one found
      final at = t.getCenter(tall.last);
      await t.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      final g = await t.startGesture(at, kind: PointerDeviceKind.mouse);
      await g.moveBy(const Offset(40, 0));
      await t.pump();
      await g.up();
      await t.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      await t.pump();
      expect(ink.w, greaterThan(w0 + 60), reason: 'twice the pointer travel');
      expect(ink.x + ink.w / 2, closeTo(cx, 3), reason: 'centre stays put');
      app.cancelPendingSave();
    });

    testWidgets('dragging the corner keeps the proportions; Shift frees them',
        (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await open(t, 300, 200);
      final corner = t.getCenter(find.byType(ResizeHandle).last);
      final w0 = ink.w, h0 = ink.h!;
      final g = await t.startGesture(corner, kind: PointerDeviceKind.mouse);
      await g.moveBy(const Offset(60, 0));
      await t.pump();
      await g.up();
      await t.pump();
      expect(ink.w / ink.h!, closeTo(w0 / h0, 0.01));
      expect(ink.w, greaterThan(w0));

      final corner2 = t.getCenter(find.byType(ResizeHandle).last);
      final w1 = ink.w, h1 = ink.h!;
      await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      final g2 = await t.startGesture(corner2, kind: PointerDeviceKind.mouse);
      await g2.moveBy(const Offset(60, 0));
      await t.pump();
      await g2.up();
      await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await t.pump();
      expect(ink.w, greaterThan(w1));
      expect(ink.h, closeTo(h1, 0.5), reason: 'only the width changed');
      app.cancelPendingSave();
    });
  });
}
