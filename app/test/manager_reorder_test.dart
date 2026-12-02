// Notebooks stay where you put them: dragging one in the notebook manager
// changes the one order the sidebar shares (owner, 25 Nov).
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/ui/notebook_manager.dart';

import 'support/app.dart';
import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  testWidgets('dragging a notebook by its handle moves it', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    late Repository repo;
    late AppState app;
    final tmp = Directory.systemTemp.createTempSync('onote_reorder_');
    addTearDown(() {
      app.cancelPendingSave();
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    await tester.runAsync(() async {
      repo = await Repository.openAt(tmp);
      final a = await repo.createNotebook('Alpha');
      await repo.createNotebook('Beta');
      await repo.createNotebook('Gamma');
      app = AppState(repo)..notebookId = a.id;
      app.reloadNodes();
    });
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(testApp(Scaffold(
      body: Builder(
        builder: (context) => TextButton(
          onPressed: () => showNotebookManager(context, app),
          child: const Text('open'),
        ),
      ),
    )));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    List<String> order() =>
        [for (final n in app.orderedNotebooks) n.title];
    expect(order(), ['Alpha', 'Beta', 'Gamma']);

    // The grab hand over the handle and the strip left of it, the full
    // height of the row.
    final handles = find.byIcon(Icons.drag_indicator);
    expect(handles, findsNWidgets(3));
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    final g = tester.getRect(handles.at(2));
    for (final at in [g.center, Offset(g.left - 4, g.center.dy),
        Offset(g.center.dx, g.top - 8)]) {
      await mouse.moveTo(at);
      await tester.pump();
      expect(
          RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1),
          SystemMouseCursors.grab,
          reason: 'grab hand at $at');
    }

    // Gamma's handle, dragged up past Alpha, held left of the glyph.
    final gesture =
        await tester.startGesture(Offset(g.left - 3, g.center.dy));
    await tester.pump(const Duration(milliseconds: 50));
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(const Offset(0, -20));
      await tester.pump(const Duration(milliseconds: 30));
    }
    await tester.pump(const Duration(milliseconds: 300));
    await gesture.up();
    await tester.pumpAndSettle();

    expect(order().first, 'Gamma');
    await tester.pump(const Duration(milliseconds: 500));
  });
}
