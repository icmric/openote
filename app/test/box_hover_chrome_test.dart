// A box's bar, its buttons and its resize handle are there on hover, not only
// once the box is chosen.
//
// The owner, 1 Dec 2026: "Id like all the other buttons and things to be there
// on hover too, being copy, delete, and resize." Delete on a box only hovered
// removes that box and nothing else; chosen, it removes the selection, as the
// Delete key does.

import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/canvas/page_canvas.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';

import 'support/app.dart';
import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  Future<AppState> canvas(WidgetTester tester) async {
    late AppState app;
    late Repository repo;
    final tmp = Directory.systemTemp.createTempSync('onote_hover_chrome_');
    addTearDown(() {
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    await tester.runAsync(() async {
      repo = await Repository.openAt(tmp);
      final nb = await repo.createNotebook('Hover');
      app = AppState(repo)..notebookId = nb.id;
      app.reloadNodes();
      await app.selectPage(
          app.nodes.where((n) => n.kind == NodeKind.page).first.id);
    });
    return app;
  }

  Block picture(double x) => Block(
      type: BlockType.table,
      x: x,
      y: 160,
      w: 200,
      h: 120,
      content: {
        'cells': [
          ['a', 'b']
        ]
      });

  testWidgets('hovering a box shows its buttons and handles, and its Delete '
      'removes only it', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final app = await canvas(tester);
    final one = picture(120), two = picture(420);
    app.blocks = [one, two];
    await tester.pumpWidget(testApp(Scaffold(
      body: ListenableBuilder(
        listenable: app,
        builder: (_, __) => PageCanvas(state: app),
      ),
    )));
    await tester.pump();
    expect(find.byIcon(Icons.copy_all_outlined), findsNothing);

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    final at = tester.getCenter(find.text('a').first);
    await mouse.moveTo(at);
    await tester.pump();

    expect(app.selectedIds, isEmpty, reason: 'only pointed at');
    expect(find.byIcon(Icons.copy_all_outlined), findsOneWidget);
    expect(find.byIcon(Icons.close), findsOneWidget);
    expect(
        find.byWidgetPredicate((w) =>
            w is MouseRegion &&
            w.cursor == SystemMouseCursors.resizeLeftRight),
        findsOneWidget);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    expect(app.blocks.map((b) => b.id), [two.id]);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 900));
  });
}
