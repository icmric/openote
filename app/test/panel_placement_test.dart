// **Every right-hand panel is placed and resized the same way.**
//
// The owner: *"The study panel isnt resizable, all the side panels should
// follow the same format in terms of control and visibility as the spell check
// reviewer. Make this a shared component."* Review writing was the first panel
// with a dragging edge and a sheet for narrow windows; the shell now gives that
// to whichever panel is open (`PanelPlacement`, read by `SidePanel`). These
// tests open each panel and check it has the edge, that dragging it changes
// and remembers that panel's own width, and that a narrow page gets the sheet.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/state/viewer_session.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/ui/app_shell.dart';

import 'support/app.dart';
import 'support/sqlite.dart';

Future<void> settle(WidgetTester t, {int frames = 6}) async {
  for (var i = 0; i < frames; i++) {
    await t.pump(const Duration(milliseconds: 60));
  }
}

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late AppState app;
  late Repository repo;

  Future<void> shell(WidgetTester t, Size window) async {
    late Directory tmp;
    AppState.syncLogEnabled = false;
    addTearDown(() => AppState.syncLogEnabled = true);
    await t.runAsync(() async {
      tmp = Directory.systemTemp.createTempSync('onote_panels_');
      repo = await Repository.openAt(tmp);
      final nb = await repo.createNotebook('P');
      app = AppState(repo)
        ..notebookId = nb.id
        ..spellCheckEnabled = false
        ..onboardingSeen = true;
      app.reloadNodes();
      final page = app.nodes.firstWhere((n) => n.kind == NodeKind.page);
      app.importPage(
          nb.id,
          page.id,
          [
            Block(
                type: BlockType.text,
                x: 40,
                y: 80,
                w: 300,
                content: {'text': 'Some writing'}),
          ],
          PageProps());
      app.reloadNodes();
      await app.selectPage(page.id);
    });
    addTearDown(() {
      app.cancelPendingSave();
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    t.view.physicalSize = window;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(testApp(AppShell(app: app)));
    await settle(t, frames: 20);
  }

  final edge = find.byKey(const ValueKey('panel-resize'));
  final bar = find.byKey(const ValueKey('panel-sheet-resize'));

  // Review writing has its own tests (`review_writing_test.dart`) and is only
  // there for people writing English.
  // Marking only opens while a page is being marked: `ui_screenshots_test`
  // screenshots cover it, and it shares this same panel frame.
  final kinds = SidePanelKind.values
      .where((k) => k != SidePanelKind.review && k != SidePanelKind.marking);

  /// Opens [kind]. The viewer needs a file to show first (its pages do not
  /// draw here, only the frame around them).
  void open(SidePanelKind kind) {
    if (kind == SidePanelKind.viewer) {
      final h = repo.putBlob(app.notebookId!,
          Uint8List.fromList([37, 80, 68, 70]), 'application/pdf');
      app.openViewer(ViewerSession(hash: h, title: 'Lecture'));
    }
    app.showPanel(kind);
  }

  for (final kind in kinds) {
    testWidgets('${kind.name}: dragged wider by its left edge, and remembered',
        (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await shell(t, const Size(1600, 900));
      open(kind);
      await settle(t);
      expect(edge, findsOneWidget, reason: 'beside the page, with an edge');
      expect(bar, findsNothing);
      final before = app.panelWidth(kind);

      await t.drag(edge, const Offset(-80, 0));
      await settle(t);
      expect(app.panelWidth(kind), before + 80,
          reason: 'dragging left widens it: it is on the right');
      expect(repo.getSetting('panelWs.${kind.name}'),
          closeTo((before + 80) / 1600, 1e-9),
          reason: 'kept as a share of the window, so it follows the screen');

      await t.drag(edge, const Offset(-2000, 0));
      await settle(t);
      expect(app.panelWidth(kind), app.panelMaxW,
          reason: 'and stops somewhere');
      app.cancelPendingSave();
    });

    testWidgets('${kind.name}: a sheet when the page would be too narrow',
        (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await shell(t, const Size(1000, 1000));
      open(kind);
      await settle(t);
      // Dragged wide, the page would keep less than it needs: a sheet.
      app.setPanelWidth(kind, 560);
      await settle(t);
      expect(bar, findsOneWidget);
      expect(edge, findsNothing);
      app.cancelPendingSave();
    });
  }

  testWidgets('a panel scales with the screen', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(t, const Size(1600, 900));
    app.showPanel(SidePanelKind.study);
    await settle(t);
    final small = app.panelWidth(SidePanelKind.study);
    await shell(t, const Size(2400, 1200));
    app.showPanel(SidePanelKind.study);
    await settle(t);
    expect(app.panelWidth(SidePanelKind.study), closeTo(small * 1.5, 1),
        reason: 'the same share of a wider window');
  });

  testWidgets('each panel keeps a width of its own', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(t, const Size(1600, 900));
    app.showPanel(SidePanelKind.study);
    await settle(t);
    await t.drag(edge, const Offset(-100, 0));
    await settle(t);
    app.showPanel(SidePanelKind.planner);
    await settle(t);
    expect(app.panelWidth(SidePanelKind.planner),
        closeTo(kPanelDefaultShare(SidePanelKind.planner) * 1600, 1e-6));
    expect(app.panelWidth(SidePanelKind.study),
        closeTo(kPanelDefaultShare(SidePanelKind.study) * 1600 + 100, 1e-6));
  });
}
