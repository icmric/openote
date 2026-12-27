// Panels dock to the left, the right or the bottom, like a code editor's.
//
// Driven through the real shell: two side panels open together, the bottom
// holds tabs, dragging a panel's icon to an edge docks it there, and a narrow
// window falls back to the one sheet it always had.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/features.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/theme/onote_theme.dart';
import 'package:openote/l10n/l10n.dart';
import 'package:openote/ui/app_shell.dart';
import 'package:openote/ui/dock_layout.dart';

import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late Directory tmp;
  late Repository repo;
  late AppState app;

  Future<void> start(WidgetTester t, {Size window = const Size(1800, 900)}) async {
    AppState.syncLogEnabled = false;
    await t.runAsync(() async {
      tmp = Directory.systemTemp.createTempSync('onote_dock_');
      repo = await Repository.openAt(tmp);
      final nb = await repo.createNotebook('Dock');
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
    t.view.physicalSize = window;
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

  testWidgets('two side panels are open at once, one each side', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await start(t);
    app.showPanel(SidePanelKind.planner);
    app.movePanel(SidePanelKind.planner, DockEdge.left);
    app.showPanel(SidePanelKind.study);
    await t.pumpAndSettle();
    expect(app.isPanelOpen(SidePanelKind.planner), isTrue);
    expect(app.isPanelOpen(SidePanelKind.study), isTrue);
    expect(app.dock.shown(DockEdge.left), SidePanelKind.planner);
    expect(app.dock.shown(DockEdge.right), SidePanelKind.study);
    final l = t.getTopLeft(find.byKey(const ValueKey('panel-resize')).first);
    final r = t.getTopLeft(find.byKey(const ValueKey('panel-resize')).last);
    expect(l.dx < r.dx, isTrue, reason: 'left panel is left of the right one');
    await done(t);
  });

  testWidgets('a second panel on the same side replaces the first',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await start(t);
    app.showPanel(SidePanelKind.planner);
    app.showPanel(SidePanelKind.study);
    await t.pumpAndSettle();
    expect(app.isPanelOpen(SidePanelKind.planner), isFalse);
    expect(app.openPanel, SidePanelKind.study);
    await done(t);
  });

  testWidgets('the bottom holds tabs', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await start(t);
    app.movePanel(SidePanelKind.planner, DockEdge.bottom);
    app.movePanel(SidePanelKind.study, DockEdge.bottom);
    await t.pumpAndSettle();
    expect(app.dock.tabs(DockEdge.bottom),
        [SidePanelKind.planner, SidePanelKind.study]);
    expect(find.byKey(const ValueKey('panel-sheet-resize')), findsOneWidget);
    app.showPanel(SidePanelKind.planner);
    await t.pumpAndSettle();
    expect(app.dock.shown(DockEdge.bottom), SidePanelKind.planner);
    await done(t);
  });

  testWidgets('dragging the icon to the left edge docks it there',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await start(t);
    app.showPanel(SidePanelKind.study);
    await t.pumpAndSettle();
    final handle = find.byKey(const ValueKey('panel-move'));
    expect(handle, findsOneWidget);
    final from = t.getCenter(handle);
    final g = await t.startGesture(from);
    await g.moveTo(const Offset(400, 400));
    await g.moveTo(const Offset(340, 400));
    await g.moveTo(const Offset(330, 400));
    await t.pump();
    await g.up();
    await t.pumpAndSettle();
    expect(app.dock.edgeOf(SidePanelKind.study), DockEdge.left);
    await done(t);
  });

  testWidgets('the icon menu moves it too, and the choice is remembered',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await start(t);
    app.showPanel(SidePanelKind.study);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('panel-move')));
    await t.pumpAndSettle();
    await t.tap(find.text('Bottom'));
    await t.pumpAndSettle();
    expect(app.dock.edgeOf(SidePanelKind.study), DockEdge.bottom);
    app.closePanel(SidePanelKind.study);
    app.showPanel(SidePanelKind.study);
    expect(app.dock.edgeOf(SidePanelKind.study), DockEdge.bottom,
        reason: 'it opens where it was last put');
    await done(t);
  });

  testWidgets('a narrow window shows only the one in use, as a sheet',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await start(t, window: const Size(900, 900));
    app.showPanel(SidePanelKind.planner);
    app.movePanel(SidePanelKind.planner, DockEdge.left);
    app.showPanel(SidePanelKind.study);
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('panel-sheet-resize')), findsOneWidget);
    expect(find.byKey(const ValueKey('panel-resize')), findsNothing);
    await done(t);
  });

  testWidgets('a parked panel stays hidden wherever it is docked', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await start(t);
    final was = Features.classes;
    Features.classes = false;
    addTearDown(() => Features.classes = was);
    app.movePanel(SidePanelKind.feedback, DockEdge.left);
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('panel-resize')), findsNothing);
    expect(find.byKey(const ValueKey('panel-move')), findsNothing);
    await done(t);
  });
}
