// Insert space (#119): drag a line across the page and what is past it moves.
//
// OneNote's tool of the same name. What moves is whatever BEGINS past the line;
// what the line cuts through stays. Dragged back, it takes the room away and
// stops at the box that is in the way. All on a copy in a temp folder.
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/canvas/page_canvas.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/state/insert_space.dart';
import 'package:openote/store/repository.dart';

import 'support/app.dart';
import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late Directory tmp;
  late Repository repo;
  late AppState app;

  setUp(() {
    AppState.syncLogEnabled = false;
    tmp = Directory.systemTemp.createTempSync('onote_space_');
  });

  tearDown(() {
    AppState.syncLogEnabled = true;
    app.cancelPendingSave();
    repo.dispose();
    try {
      tmp.deleteSync(recursive: true);
    } catch (_) {}
  });

  Future<void> openPage(WidgetTester t) async {
    await t.runAsync(() async {
      repo = await Repository.openAt(tmp);
      final nb = await repo.createNotebook('Space');
      app = AppState(repo)..notebookId = nb.id;
      app.reloadNodes();
      await app.selectPage(
          app.nodes.where((n) => n.kind == NodeKind.page).first.id);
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
    await t.pump();
  }

  Block box(double x, double y, [double w = 160]) => app.addBlock(Block(
      type: BlockType.text,
      x: x,
      y: y,
      w: w,
      h: 60,
      content: {'text': 'hi'}));

  Future<void> drag(WidgetTester t, Offset from, Offset to) async {
    await t.pump(); // the tool in hand reaches the page
    final a = app.canvas.pageToScreen(from), b = app.canvas.pageToScreen(to);
    final g = await t.startGesture(a, kind: PointerDeviceKind.mouse);
    await g.moveTo(Offset.lerp(a, b, .5)!);
    await t.pump();
    await g.moveTo(b);
    await t.pump();
    await g.up();
    await t.pump();
    app.cancelPendingSave();
  }

  testWidgets('A DRAG DOWN MOVES WHAT IS BELOW THE LINE AND NOTHING ELSE',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await openPage(t);
    final above = box(96, 144), below = box(96, 408), far = box(312, 600);
    app.setTool(Tool.space);
    await drag(t, const Offset(400, 300), const Offset(400, 396));

    expect(above.y, 144, reason: 'it was above the line');
    expect(below.y, 504);
    expect(far.y, 696);
    expect(below.x, 96, reason: 'down moves nothing sideways');
  });

  testWidgets('A BOX THE LINE CUTS THROUGH STAYS WHOLE', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await openPage(t);
    final cut = box(96, 288, 400); // spans y 288..348
    final below = box(96, 408);
    app.setTool(Tool.space);
    await drag(t, const Offset(400, 300), const Offset(400, 360));

    expect(cut.y, 288);
    expect(below.y, 468);
  });

  testWidgets('DRAGGING BACK TAKES THE ROOM AWAY, AND STOPS AT THE BOX',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await openPage(t);
    final above = box(96, 144); // ends at 204
    final below = box(96, 408);
    app.setTool(Tool.space);
    await drag(t, const Offset(400, 300), const Offset(400, 100));

    expect(above.y, 144);
    expect(below.y, 204 + SpaceInsert.keepApart,
        reason: 'it comes up to the box above it and not into it');
  });

  testWidgets('A DRAG ACROSS MAKES ROOM SIDEWAYS', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await openPage(t);
    final left = box(48, 192, 100), right = box(408, 192);
    app.setTool(Tool.space);
    await drag(t, const Offset(300, 100), const Offset(380, 100));

    expect(left.x, 48);
    expect(right.x, 488);
    expect(right.y, 192);
  });

  testWidgets('ONE UNDO PUTS IT ALL BACK', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await openPage(t);
    final below = box(96, 408);
    app.setTool(Tool.space);
    await drag(t, const Offset(400, 300), const Offset(400, 380));
    expect(below.y, 488);

    app.undo();
    app.cancelPendingSave();
    await t.pump();
    final again = app.blocks.firstWhere((b) => b.id == below.id);
    expect(again.y, 408);
  });
}
