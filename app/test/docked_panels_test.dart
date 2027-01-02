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
import 'package:openote/ui/dock_group.dart';
import 'package:openote/ui/side_panel.dart';
import 'package:openote/ui/dock_layout.dart';

import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late Directory tmp;
  late Repository repo;
  late AppState app;

  Future<void> start(WidgetTester t,
      {Size window = const Size(1800, 900)}) async {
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
    expect(app.dock.items(DockEdge.left), [SidePanelKind.planner]);
    expect(app.dock.items(DockEdge.right), [SidePanelKind.study]);
    final l = t.getTopLeft(find.byKey(const ValueKey('panel-resize')).first);
    final r = t.getTopLeft(find.byKey(const ValueKey('panel-resize')).last);
    expect(l.dx < r.dx, isTrue, reason: 'left panel is left of the right one');
    await done(t);
  });

  testWidgets('a second panel on the same side stacks under the first',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await start(t);
    app.showPanel(SidePanelKind.planner);
    app.showPanel(SidePanelKind.study);
    await t.pumpAndSettle();
    expect(app.isPanelOpen(SidePanelKind.planner), isTrue);
    expect(app.isPanelOpen(SidePanelKind.study), isTrue);
    expect(app.dock.items(DockEdge.right),
        [SidePanelKind.planner, SidePanelKind.study]);
    final moves = find.byKey(const ValueKey('panel-move'));
    expect(moves, findsNWidgets(2));
    expect(t.getTopLeft(moves.first).dy < t.getTopLeft(moves.last).dy, isTrue,
        reason: 'one above the other');
    expect(t.getTopLeft(moves.first).dx, t.getTopLeft(moves.last).dx);
    await done(t);
  });

  testWidgets('two panels sit side by side along the bottom', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await start(t);
    app.movePanel(SidePanelKind.planner, DockEdge.bottom);
    app.movePanel(SidePanelKind.study, DockEdge.bottom);
    await t.pumpAndSettle();
    expect(app.dock.items(DockEdge.bottom),
        [SidePanelKind.planner, SidePanelKind.study]);
    final moves = find.byKey(const ValueKey('panel-move'));
    expect(moves, findsNWidgets(2));
    expect(t.getTopLeft(moves.first).dy, t.getTopLeft(moves.last).dy);
    expect(t.getTopLeft(moves.first).dx < t.getTopLeft(moves.last).dx, isTrue);
    expect(find.byKey(const ValueKey('panel-sheet-resize')), findsOneWidget);
    await done(t);
  });

  testWidgets('a panel slides in and out rather than jumping', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await start(t);
    final right = find
        .byWidgetPredicate((w) => w is DockSlide && w.edge == DockEdge.right);
    expect(t.getSize(right).width, 0);
    app.showPanel(SidePanelKind.study);
    await t.pump();
    await t.pump(const Duration(milliseconds: 90));
    final mid = t.getSize(right).width;
    await t.pumpAndSettle();
    final full = t.getSize(right).width;
    expect(mid > 0 && mid < full, isTrue, reason: 'part way after 90 ms');
    app.closePanel(SidePanelKind.study);
    await t.pump();
    await t.pump(const Duration(milliseconds: 90));
    final out = t.getSize(right).width;
    expect(out > 0 && out < full, isTrue, reason: 'still leaving');
    await t.pumpAndSettle();
    expect(t.getSize(right).width, 0);
    await done(t);
  });

  testWidgets('too many panels for the room fall back to the one sheet',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await start(t, window: const Size(1800, 250));
    app.movePanel(SidePanelKind.planner, DockEdge.right);
    app.movePanel(SidePanelKind.study, DockEdge.right);
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('panel-resize')), findsNothing);
    expect(find.byKey(const ValueKey('panel-sheet-resize')), findsOneWidget);
    expect(find.byKey(const ValueKey('panel-move')), findsNothing);
    expect(app.isPanelOpen(SidePanelKind.planner), isTrue,
        reason: 'nothing was closed');
    expect(t.takeException(), isNull);
    // Closing one gives the side panel back.
    app.closePanel(SidePanelKind.planner);
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('panel-resize')), findsOneWidget);
    await done(t);
  });

  testWidgets(
      'a panel dragged to the bottom shows its slot and the others '
      'make room before it lands', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await start(t);
    app.movePanel(SidePanelKind.study, DockEdge.bottom);
    app.showPanel(SidePanelKind.planner);
    await t.pumpAndSettle();
    final study = find.byKey(const ValueKey('panel-move')).last;
    final before = t.getSize(find.byType(PanelHeader).last).width;
    final g = await t.startGesture(
        t.getCenter(find.byKey(const ValueKey('panel-move')).first));
    await g.moveTo(const Offset(700, 600));
    await g.moveTo(const Offset(300, 880));
    await t.pump();
    await t.pump(const Duration(milliseconds: 60));
    final mid = t.getSize(find.byType(PanelHeader).last).width;
    await t.pumpAndSettle();
    final room = t.getSize(find.byType(PanelHeader).last).width;
    expect(mid < before && room < mid, isTrue,
        reason: 'the one already there narrows as the slot opens');
    expect(study, findsOneWidget);
    // Let go on the left half: it lands before the one already there.
    await g.up();
    await t.pumpAndSettle();
    expect(app.dock.items(DockEdge.bottom),
        [SidePanelKind.planner, SidePanelKind.study]);
    await done(t);
  });

  testWidgets('three panels in a row each have a divider, and shares are kept',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await start(t);
    app.movePanel(SidePanelKind.study, DockEdge.bottom);
    app.movePanel(SidePanelKind.planner, DockEdge.bottom);
    app.movePanel(SidePanelKind.tags, DockEdge.bottom);
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('dock-divider-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('dock-divider-1')), findsOneWidget);
    await t.drag(
        find.byKey(const ValueKey('dock-divider-1')), const Offset(-150, 0));
    await t.pumpAndSettle();
    expect(
        app.panelWeight(SidePanelKind.tags) >
            app.panelWeight(SidePanelKind.planner),
        isTrue);
    expect(repo.getSetting('panelWeight.tags'), isNotNull,
        reason: 'remembered for next time');
    await done(t);
  });

  // The cross on a panel closes that panel, never the one that was opened last.
  for (final edge in DockEdge.values) {
    for (final pair in [
      (SidePanelKind.study, SidePanelKind.planner),
      (SidePanelKind.planner, SidePanelKind.review),
      (SidePanelKind.review, SidePanelKind.study),
      (SidePanelKind.tags, SidePanelKind.study),
      (SidePanelKind.study, SidePanelKind.tags),
    ]) {
      for (final which in [0, 1]) {
        testWidgets(
            'the cross on ${which == 0 ? 'the first' : 'the second'} of '
            '${pair.$1.name} and ${pair.$2.name} on the ${edge.name} closes it',
            (t) async {
          if (!haveSqlite) return markTestSkipped('sqlite unavailable');
          await start(t, window: const Size(1800, 1000));
          app.movePanel(pair.$1, edge);
          app.movePanel(pair.$2, edge);
          await t.pumpAndSettle();
          final close = find.descendant(
              of: find.byType(PanelHeader).at(which),
              matching: find.byIcon(Icons.close));
          await t.tap(close);
          await t.pumpAndSettle();
          final gone = which == 0 ? pair.$1 : pair.$2;
          final kept = which == 0 ? pair.$2 : pair.$1;
          expect(app.isPanelOpen(gone), isFalse);
          expect(app.isPanelOpen(kept), isTrue);
          expect(find.byType(PanelHeader), findsOneWidget);
          await done(t);
        });
      }
    }
  }

  testWidgets('a divider shares the room out, and the group resizes',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await start(t);
    app.movePanel(SidePanelKind.planner, DockEdge.bottom);
    app.movePanel(SidePanelKind.study, DockEdge.bottom);
    await t.pumpAndSettle();
    final moves = find.byKey(const ValueKey('panel-move'));
    final x0 = t.getTopLeft(moves.last).dx;
    await t.drag(
        find.byKey(const ValueKey('dock-divider-0')), const Offset(200, 0));
    await t.pumpAndSettle();
    expect(t.getTopLeft(moves.last).dx > x0 + 100, isTrue,
        reason: 'the first panel took more of the row');
    // The whole group is taller when its top handle is pulled up.
    final box = find.byKey(const ValueKey('panel-sheet-resize'));
    final y0 = t.getTopLeft(box).dy;
    await t.drag(box, const Offset(0, -120));
    await t.pumpAndSettle();
    expect(t.getTopLeft(box).dy < y0 - 60, isTrue);
    await done(t);
  });

  for (final edge in DockEdge.values) {
    testWidgets('all panels share the ${edge.name} without overflowing',
        (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await start(t, window: const Size(1800, 1000));
      for (final k in [
        SidePanelKind.study,
        SidePanelKind.planner,
        SidePanelKind.tags,
        SidePanelKind.review,
      ]) {
        app.movePanel(k, edge);
      }
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('panel-move')), findsNWidgets(4));
      expect(t.takeException(), isNull);
      await done(t);
    });

    testWidgets('every panel opens and resizes on the ${edge.name}', (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await start(t);
      for (final k in [
        SidePanelKind.study,
        SidePanelKind.planner,
        SidePanelKind.tags,
        SidePanelKind.review,
      ]) {
        app.movePanel(k, edge);
        await t.pumpAndSettle();
        expect(app.dock.edgeOf(k), edge, reason: k.name);
        expect(t.takeException(), isNull, reason: '${k.name} on ${edge.name}');
        final handle = find.byKey(ValueKey(
            edge == DockEdge.bottom ? 'panel-sheet-resize' : 'panel-resize'));
        expect(handle, findsOneWidget, reason: k.name);
        final before = edge == DockEdge.bottom
            ? t.getTopLeft(handle).dy
            : t.getTopLeft(handle).dx;
        final away = switch (edge) {
          DockEdge.left => const Offset(60, 0),
          DockEdge.right => const Offset(-60, 0),
          DockEdge.bottom => const Offset(0, -60),
        };
        await t.drag(handle, away);
        await t.pumpAndSettle();
        final after = edge == DockEdge.bottom
            ? t.getTopLeft(handle).dy
            : t.getTopLeft(handle).dx;
        expect((after - before).abs() > 30, isTrue,
            reason: '${k.name} resizes on the ${edge.name}');
        app.closePanel(k);
        await t.pumpAndSettle();
      }
      await done(t);
    });
  }

  testWidgets('dragging the icon to the left edge docks it there', (t) async {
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

  testWidgets(
      'dragging a docked panel shows its name and docks within easy reach',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await start(t);
    app.showPanel(SidePanelKind.study);
    await t.pumpAndSettle();
    expect(app.dock.edgeOf(SidePanelKind.study), DockEdge.right);
    final bar = t.getTopLeft(find.byType(PanelHeader)) + const Offset(60, 14);
    final g = await t.startGesture(bar);
    await g.moveTo(bar + const Offset(-80, 40));
    await g.moveTo(const Offset(900, 400));
    await t.pump();
    expect(find.byType(DockDragGhost), findsOneWidget);
    // 150 px from the bottom of the page area: well short of the old 56.
    await g.moveTo(const Offset(900, 750));
    await t.pump();
    await g.up();
    await t.pumpAndSettle();
    expect(find.byType(DockDragGhost), findsNothing);
    expect(app.dock.edgeOf(SidePanelKind.study), DockEdge.bottom);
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
