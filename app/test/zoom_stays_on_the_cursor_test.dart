// What is under the cursor stays under it while the page is zoomed: with the
// wheel and with a touchpad, in the middle of a page and near its ends, on a
// page larger than the window and on one smaller.
//
// The owner, 26 Dec, with a touchpad: "it should zoom in where my cursor is,
// but it seems to be almost inverted position but not quite". On Windows a
// pinch comes with the shift of its own zoom as if the fingers had moved, and
// the page did both.
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/canvas/page_canvas.dart';
import 'package:openote/l10n/l10n.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/ui/page_zoom_scroll.dart';

import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late Directory tmp;
  late Repository repo;
  late AppState app;

  setUp(() async {
    if (!haveSqlite) return;
    AppState.syncLogEnabled = false;
    tmp = Directory.systemTemp.createTempSync('onote_cursorzoom_');
    repo = await Repository.openAt(tmp);
    final nb = await repo.createNotebook('Z');
    app = AppState(repo)
      ..notebookId = nb.id
      ..spellCheckEnabled = false;
    app.reloadNodes();
    await app
        .selectPage(app.nodes.firstWhere((n) => n.kind == NodeKind.page).id);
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

  // A panel down the side and a bar across the top, as in the app: where the
  // page is in the window is not where it starts.
  const corner = Offset(180, 60);

  Future<void> pump(WidgetTester t, Size window) async {
    t.view
      ..physicalSize = window + corner
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: kOnoteLocalizations,
      supportedLocales: kOnoteLocales,
      home: Scaffold(
        body: Padding(
          padding: EdgeInsets.only(left: corner.dx, top: corner.dy),
          child: PageCanvas(state: app),
        ),
      ),
    ));
    await t.pump();
    await t.pump();
  }

  /// A touchpad pinch as Windows sends it: [scales] and the movement both from
  /// the start of it, the movement being the shift of a zoom about the cursor.
  Future<void> pinch(WidgetTester t, Offset at, List<double> scales) async {
    final p = TestPointer(1, PointerDeviceKind.trackpad);
    final on = at + corner;
    await t.sendEventToBinding(p.panZoomStart(on));
    for (final s in scales) {
      await t.sendEventToBinding(
          p.panZoomUpdate(on, scale: s, pan: on * (1 - s)));
      await t.pump();
    }
    await t.sendEventToBinding(p.panZoomEnd());
    await t.pump();
  }

  Future<void> wheel(WidgetTester t, Offset at, double dy) async {
    await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await t.sendEventToBinding(
        PointerScrollEvent(position: at + corner, scrollDelta: Offset(0, dy)));
    await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await t.pump();
  }

  const large = Size(700, 500), wide = Size(1500, 900);

  /// [zoom] is done with the cursor on many places. Going in, the point stays
  /// everywhere. Going out it stays until the top or the left of the page
  /// comes into view, which then holds.
  void everywhere(String how, Size window,
      Future<void> Function(WidgetTester t, Offset at, bool nearer) zoom) {
    testWidgets('$how, window $window', (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await pump(t, window);
      final c = app.canvas;
      for (final (scale, scroll) in [
        (1.0, Offset.zero),
        (1.0, const Offset(-9999, -9999)),
        (.5, Offset.zero),
        (2.0, const Offset(-300, -400)),
        (2.0, const Offset(-9999, -9999)),
      ]) {
        for (final at in [
          window.center(Offset.zero),
          const Offset(30, 30),
          Offset(window.width - 30, 40),
          Offset(40, window.height - 40),
          Offset(window.width - 30, window.height - 30),
        ]) {
          c.reset();
          c.zoomTo(Offset.zero, scale);
          c.panBy(scroll);
          await t.pump();
          final held = c.screenToPage(at);
          final page = c.pageSize!;
          // Past the end of the page there is nothing to hold.
          if (held.dx > page.width && held.dx > window.width ||
              held.dy > page.height && held.dy > window.height) {
            continue;
          }
          final why = 'at $at, from $scale scrolled ${c.offset}';
          await zoom(t, at, true);
          expect(c.scale, greaterThan(scale), reason: why);
          expect((c.pageToScreen(held) - at).distance, lessThan(1),
              reason: 'in, $why');
          await zoom(t, at, false);
          expect((c.pageToScreen(held) - at).distance, lessThan(1),
              reason: 'and out again, $why');
          await zoom(t, at, false);
          final now = c.pageToScreen(held);
          expect((now.dx - at.dx).abs() < 1 || c.offset.dx == 0, isTrue,
              reason: 'further out, $why');
          expect((now.dy - at.dy).abs() < 1 || c.offset.dy == 0, isTrue,
              reason: 'further out, $why');
        }
      }
      app.cancelPendingSave();
    });
  }

  for (final window in [large, wide]) {
    everywhere('touchpad', window, (t, at, nearer) => pinch(t, at, [
          for (var i = 1; i <= 8; i++) nearer ? 1 + i / 8 : 1 / (1 + i / 8)
        ]));
    everywhere('wheel', window, (t, at, nearer) async {
      for (var i = 0; i < 5; i++) {
        await wheel(t, at, nearer ? -100 : 100);
      }
    });
  }

  testWidgets('after zooming in near the end, moving back does not jump',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await pump(t, wide);
    final c = app.canvas;
    c.zoomTo(Offset.zero, .5);
    await pinch(t, const Offset(700, 450), [1.5, 2]);
    final was = c.offset;
    expect(was.dx, lessThan(-600), reason: 'there is room past the page');
    c.panBy(const Offset(-50, 0));
    expect(c.offset, was, reason: 'but no further');
    c.panBy(const Offset(50, 0));
    expect(c.offset, was + const Offset(50, 0));
    c.panBy(const Offset(9999, 0));
    expect(c.offset.dx, 0);
    c.panBy(const Offset(-50, 0));
    expect(c.offset.dx, 0, reason: 'the page fits the window again');
    app.cancelPendingSave();
  });

  testWidgets('a page that is only read keeps to the cursor too', (t) async {
    final point = GlobalKey();
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: kOnoteLocalizations,
      supportedLocales: kOnoteLocales,
      home: Scaffold(
        body: PageZoomScroll(
          content: const Size(700, 3000),
          decoration: const BoxDecoration(),
          child: Stack(children: [
            Positioned(
                left: 300,
                top: 400,
                child: SizedBox(key: point, width: 1, height: 1)),
          ]),
        ),
      ),
    ));
    Offset now() => t.getTopLeft(find.byKey(point));
    final at = now();
    final p = TestPointer(1, PointerDeviceKind.trackpad);
    await t.sendEventToBinding(p.panZoomStart(at));
    for (var i = 1; i <= 8; i++) {
      final s = 1 + i / 8;
      await t.sendEventToBinding(
          p.panZoomUpdate(at, scale: s, pan: at * (1 - s)));
      await t.pump();
    }
    expect((now() - at).distance, lessThan(2));
    await t.sendEventToBinding(p.panZoomEnd());
    await t.pumpAndSettle();
    expect((now() - at).distance, lessThan(2));

    // Notches quicker than the frames that show them.
    await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    for (var i = 0; i < 3; i++) {
      await t.sendEventToBinding(PointerScrollEvent(
          position: at, scrollDelta: const Offset(0, -100)));
    }
    await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await t.pumpAndSettle();
    expect((now() - at).distance, lessThan(2));
  });
}
