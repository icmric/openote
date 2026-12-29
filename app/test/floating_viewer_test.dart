// The PDF viewer is a window over the page: moved by its title bar, resized
// from its edges, snapped to the right or the bottom, and dragged back out.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdfrx/pdfrx.dart' show PdfViewer;

import 'package:openote/l10n/l10n.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/state/viewer_session.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/theme/onote_theme.dart';
import 'package:openote/ui/app_shell.dart';
import 'package:openote/ui/dock_layout.dart';
import 'package:openote/ui/floating_viewer.dart';
import 'package:openote/ui/pdf_viewer_pane.dart';
import 'package:openote/ui/side_panel.dart';

import 'support/pdfium.dart';
import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  late Uint8List pdf;

  setUpAll(() async {
    haveSqlite = initSqliteForTests();
    await initPdfiumForTests();
    final doc = pw.Document();
    doc.addPage(pw.Page(build: (_) => pw.Text('alpha slide')));
    pdf = Uint8List.fromList(await doc.save());
  });

  late Directory tmp;
  late Repository repo;
  late AppState app;
  late String hash;

  Future<void> start(WidgetTester t) async {
    AppState.syncLogEnabled = false;
    await t.runAsync(() async {
      tmp = Directory.systemTemp.createTempSync('onote_viewer_');
      repo = await Repository.openAt(tmp);
      final nb = await repo.createNotebook('Viewer');
      hash = repo.putBlob(nb.id, pdf, 'application/pdf');
      app = AppState(repo)
        ..notebookId = nb.id
        ..spellCheckEnabled = false;
      app.reloadNodes();
      final page = app.nodes.firstWhere((n) => n.kind == NodeKind.page);
      await app.selectPage(page.id);
    });
    addTearDown(() {
      AppState.syncLogEnabled = true;
      app.cancelPendingSave();
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    app.markOnboardingSeen();
    t.view.physicalSize = const Size(1800, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: kOnoteLocalizations,
      supportedLocales: kOnoteLocales,
      theme: onoteTheme(Brightness.light),
      home: AppShell(app: app),
    ));
    await t.pump(const Duration(milliseconds: 900));
    await t.pumpAndSettle();
  }

  Future<void> done(WidgetTester t) async {
    app.cancelPendingSave();
    await t.pumpWidget(const SizedBox());
  }

  final title = find.byKey(const ValueKey('viewer-title'));

  testWidgets('opens floating, moves, resizes, snaps right and floats out',
      (t) async {
    if (!haveSqlite) return markTestSkipped('no sqlite');
    await start(t);
    app.openViewer(ViewerSession(hash: hash, title: 'Lecture'));
    await t.pumpAndSettle();
    expect(app.viewerFloating, isTrue);
    expect(title, findsOneWidget);

    // Move by the title bar.
    final before = t.getTopLeft(title);
    await t.drag(title, const Offset(-120, 40));
    await t.pumpAndSettle();
    final after = t.getTopLeft(title);
    expect(after.dx, lessThan(before.dx));
    expect(after.dy, greaterThan(before.dy));

    // Resize from the bottom-right corner.
    final r0 = app.viewerRect!;
    final grip = t.getTopRight(title) + Offset(-3, r0.height - 3);
    final g0 = await t.startGesture(grip);
    // Every move counts: two updates between frames used to start from the
    // same stale rectangle, so the first was lost and the window lagged.
    await g0.moveBy(const Offset(-60, -80));
    await g0.moveBy(const Offset(-40, -40));
    await g0.up();
    await t.pumpAndSettle();
    final r1 = app.viewerRect!;
    expect(r1.width, closeTo(r0.width - 100, 1));
    expect(r1.height, closeTo(r0.height - 120, 1));
    expect(r1.topLeft, r0.topLeft);

    // Drag the title to the right edge: it docks there.
    final kept = app.viewer!.controls;
    expect(kept, isA<ViewerControls>());
    (kept as ViewerControls).searching = true;
    final g = await t.startGesture(t.getCenter(title));
    await g.moveTo(const Offset(1600, 300));
    await g.moveTo(const Offset(1790, 300));
    await t.pump();
    await g.up();
    await t.pumpAndSettle();
    expect(app.dock.edgeOf(SidePanelKind.viewer), DockEdge.right);
    expect(app.viewerFloating, isFalse);
    expect(title, findsNothing);
    expect(identical(app.viewer!.controls, kept), isTrue,
        reason: 'the same document, zoom and find come with it');
    expect(kept.searching, isTrue);

    // Drag its icon out into the middle: it floats again.
    final handle = find.byKey(const ValueKey('panel-move'));
    final h = await t.startGesture(t.getCenter(handle));
    await h.moveTo(const Offset(1200, 400));
    await h.moveTo(const Offset(900, 400));
    await t.pump();
    await h.up();
    await t.pumpAndSettle();
    expect(app.viewerFloating, isTrue);
    expect(title, findsOneWidget);

    app.closeViewer();
    await t.pumpAndSettle();
    expect(title, findsNothing);
    expect(app.viewer, isNull);
    await done(t);
  });

  testWidgets('a window docks by its leading edge, not by the pointer',
      (t) async {
    if (!haveSqlite) return markTestSkipped('no sqlite');
    await start(t);
    app.openViewer(ViewerSession(hash: hash, title: 'Lecture'));
    await t.pumpAndSettle();
    final area = t.getRect(find.byType(FloatingViewer));
    final g = await t.startGesture(t.getCenter(title));
    var at = t.getCenter(title);
    // Grabbed in the middle and moved right until the window's right edge is
    // well inside the dock zone while the pointer is still far from it.
    double edge() => t.getTopRight(title).dx - area.left;
    while (edge() < area.width - 20 && at.dx < area.right - 400) {
      at += const Offset(30, 0);
      await g.moveTo(at);
      await t.pump();
    }
    expect(at.dx, lessThan(area.right - 220),
        reason: 'the pointer itself is outside the zone');
    expect(edge(), greaterThan(area.width - 220));
    await g.up();
    await t.pumpAndSettle();
    expect(app.dock.edgeOf(SidePanelKind.viewer), DockEdge.right);
    await done(t);
  });

  testWidgets('the pages are redrawn live while the window is resized',
      (t) async {
    if (!haveSqlite) return markTestSkipped('no sqlite');
    await start(t);
    app.openViewer(ViewerSession(hash: hash, title: 'Lecture'));
    await t.pumpAndSettle();
    final win =
        find.ancestor(of: title, matching: find.byType(ClipRRect)).first;
    final height = t.getSize(win).height;
    final pages = find.byType(PdfViewer);
    final w0 = t.getSize(pages).width;
    final grip = t.getTopRight(title) + Offset(-3, height - 3);
    final g = await t.startGesture(grip);
    await g.moveBy(const Offset(-90, 0));
    await t.pump();
    // Still held: the viewer is already laid out at the new size.
    expect(t.getSize(pages).width, closeTo(w0 - 90, 1));
    await g.up();
    await t.pumpAndSettle();
    expect(t.getSize(pages).width, closeTo(w0 - 90, 1));
    await done(t);
  });

  testWidgets('a docked viewer pulled by its top bar floats under the pointer',
      (t) async {
    if (!haveSqlite) return markTestSkipped('no sqlite');
    await start(t);
    app.openViewer(ViewerSession(hash: hash, title: 'Lecture'));
    await t.pumpAndSettle();
    app.movePanel(SidePanelKind.viewer, DockEdge.bottom);
    await t.pumpAndSettle();
    expect(app.viewerFloating, isFalse);
    expect(find.byType(PdfViewerPane), findsOneWidget,
        reason: 'one live copy, never a held picture beside it');
    // Grab the bar away from its buttons, in a quick drag of two moves.
    final bar =
        t.getTopLeft(find.byType(PanelHeader).first) + const Offset(150, 14);
    final g = await t.startGesture(bar);
    await g.moveTo(bar + const Offset(60, -80));
    await g.moveTo(const Offset(800, 300));
    await t.pump();
    expect(app.viewerFloating, isTrue);
    final top = t.getTopLeft(title);
    final box = t.getRect(find.byType(FloatingViewer));
    expect(box.contains(const Offset(800, 300)), isTrue,
        reason: 'the window is under the pointer at once');
    expect(top.dx, closeTo(800 - 24, 2),
        reason: 'it sits where the pointer grabbed it');
    await g.up();
    await t.pumpAndSettle();
    expect(app.viewerFloating, isTrue);
    expect(find.byType(PdfViewerPane), findsOneWidget);
    await done(t);
  });

  testWidgets(
      'pulled off the bottom and dragged sideways, it docks to the side',
      (t) async {
    if (!haveSqlite) return markTestSkipped('no sqlite');
    await start(t);
    app.openViewer(ViewerSession(hash: hash, title: 'Lecture'));
    await t.pumpAndSettle();
    app.movePanel(SidePanelKind.viewer, DockEdge.bottom);
    await t.pumpAndSettle();
    final bar =
        t.getTopLeft(find.byType(PanelHeader).first) + const Offset(150, 14);
    final area = t.getRect(find.byType(AppShell));
    final g = await t.startGesture(bar);
    // Up a little, then along: the pointer stays low down, still inside the
    // bottom's ordinary reach but past the shorter reach it has just after.
    var at = bar + const Offset(0, -100);
    await g.moveTo(at);
    await t.pump();
    while (at.dx < area.right - 40) {
      at += const Offset(40, 0);
      await g.moveTo(at);
      await t.pump();
    }
    await g.up();
    await t.pumpAndSettle();
    expect(app.dock.edgeOf(SidePanelKind.viewer), DockEdge.right,
        reason: 'the bottom it left does not catch it again');
    await done(t);
  });

  testWidgets('a viewer that moves gets a controller of its own pane',
      (t) async {
    if (!haveSqlite) return markTestSkipped('no sqlite');
    await start(t);
    app.openViewer(ViewerSession(hash: hash, title: 'Lecture'));
    await t.pumpAndSettle();
    final c = app.viewer!.controls as ViewerControls;
    final floating = c.controller;
    // The old pane's disposal must not undo the new pane: two panes sharing
    // one controller left the zoom buttons dead after a move.
    app.movePanel(SidePanelKind.viewer, DockEdge.right);
    await t.pumpAndSettle();
    expect(identical(c.controller, floating), isFalse);
    final docked = c.controller;
    app.floatViewer(const Rect.fromLTWH(100, 100, 500, 400));
    await t.pumpAndSettle();
    expect(identical(c.controller, docked), isFalse);
    await done(t);
  });

  testWidgets('find opens its own bar under the toolbar and takes the keyboard',
      (t) async {
    if (!haveSqlite) return markTestSkipped('no sqlite');
    await start(t);
    app.openViewer(ViewerSession(hash: hash, title: 'Lecture'));
    await t.pumpAndSettle();
    final c = app.viewer!.controls as ViewerControls;
    final field = find.byKey(const ValueKey('viewer-find'));
    expect(field, findsNothing);
    c.startSearch();
    await t.pumpAndSettle();
    expect(field, findsOneWidget);
    expect(FocusManager.instance.primaryFocus, c.findFocus,
        reason: 'typing goes straight into the field');
    expect(t.getTopLeft(field).dy, greaterThan(t.getBottomLeft(title).dy),
        reason: 'the bar sits below the title row');
    c.closeSearch();
    await t.pumpAndSettle();
    expect(field, findsNothing);
    await done(t);
  });

  testWidgets('two fingers and a touchpad pinch over the pages are read',
      (t) async {
    if (!haveSqlite) return markTestSkipped('no sqlite');
    await start(t);
    app.openViewer(ViewerSession(hash: hash, title: 'Lecture'));
    await t.pumpAndSettle();
    final at = t.getCenter(find.byType(PdfViewerPane));
    final a = await t.startGesture(at - const Offset(40, 0),
        kind: PointerDeviceKind.touch);
    final b = await t.startGesture(at + const Offset(40, 0),
        kind: PointerDeviceKind.touch);
    await a.moveBy(const Offset(-60, 0));
    await b.moveBy(const Offset(60, 0));
    await a.up();
    await b.up();
    final pad = TestPointer(9, PointerDeviceKind.trackpad);
    await t.sendEventToBinding(pad.panZoomStart(at));
    await t.sendEventToBinding(
        pad.panZoomUpdate(at, scale: 1.4, pan: const Offset(20, 10)));
    await t.sendEventToBinding(pad.panZoomEnd());
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    await done(t);
  });

  testWidgets('a docked viewer made as narrow as allowed still fits',
      (t) async {
    if (!haveSqlite) return markTestSkipped('no sqlite');
    await start(t);
    app.movePanel(SidePanelKind.viewer, DockEdge.right);
    app.openViewer(ViewerSession(hash: hash, title: 'A long lecture title'));
    app.setPanelWidth(SidePanelKind.viewer, 0);
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('panel-resize')), findsWidgets);
    expect(t.takeException(), isNull);
    await done(t);
  });

  testWidgets('snaps to the bottom beside other bottom panels', (t) async {
    if (!haveSqlite) return markTestSkipped('no sqlite');
    await start(t);
    app.movePanel(SidePanelKind.planner, DockEdge.bottom);
    app.openViewer(ViewerSession(hash: hash, title: 'Lecture'));
    await t.pumpAndSettle();
    final g = await t.startGesture(t.getCenter(title));
    await g.moveTo(const Offset(1500, 700));
    await g.moveTo(const Offset(1500, 880));
    await t.pump();
    await g.up();
    await t.pumpAndSettle();
    expect(app.dock.edgeOf(SidePanelKind.viewer), DockEdge.bottom);
    expect(app.dock.items(DockEdge.bottom),
        [SidePanelKind.planner, SidePanelKind.viewer]);
    await done(t);
  });
}
