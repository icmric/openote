// **Hold the pen still to erase** (issue #34).
//
// The request: *"You simply hold your stylus in place for a few seconds, and
// it switches to the eraser. When you lift the stylus, it automatically
// reverts to the pen you were using."*
//
// What must hold: a pen held still before it moves becomes the eraser and
// rubs out what it then crosses; a pen that moved is writing, however long it
// pauses afterwards; a mouse or a finger never does it; the switch in
// Settings turns it off; and the pen is a pen again on the next touch.
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/canvas/page_canvas.dart';
import 'package:openote/ink/ink_storage.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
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
    tmp = Directory.systemTemp.createTempSync('onote_holderase_');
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
      final nb = await repo.createNotebook('Ink');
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
    await t.pump();
  }

  int strokes() => app.blocks
      .where((b) => b.type == BlockType.ink)
      .fold(0, (n, b) => n + InkStorage.strokeCount(b.content));

  /// A line across the page, written with the pen.
  Future<void> write(WidgetTester t,
      {Offset from = const Offset(150, 200),
      Offset to = const Offset(450, 200),
      PointerDeviceKind kind = PointerDeviceKind.stylus}) async {
    final g = await t.startGesture(from, kind: kind);
    for (var i = 1; i <= 8; i++) {
      await g.moveTo(Offset.lerp(from, to, i / 8)!);
      await t.pump(const Duration(milliseconds: 10));
    }
    await g.up();
    await t.pump();
    app.cancelPendingSave();
  }

  /// Put [kind] down at [at], hold it still for [hold], then drag across
  /// the line and lift.
  Future<void> holdThenSweep(WidgetTester t, Offset at, Duration hold,
      {PointerDeviceKind kind = PointerDeviceKind.stylus,
      void Function()? whileHeld}) async {
    final g = await t.startGesture(at, kind: kind);
    await t.pump();
    // A resting hand wobbles a pixel or two.
    await g.moveBy(const Offset(1, 1));
    await t.pump(hold);
    whileHeld?.call();
    for (var x = at.dx; x <= 470; x += 20) {
      await g.moveTo(Offset(x, 200));
      await t.pump(const Duration(milliseconds: 10));
    }
    await g.up();
    await t.pump();
    app.cancelPendingSave();
  }

  testWidgets('a pen held still becomes the eraser until it is lifted',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await openPage(t);
    await write(t);
    expect(strokes(), 1, reason: 'precondition: a line to rub out');

    var erasingWhileHeld = false;
    await holdThenSweep(t, const Offset(130, 200), const Duration(seconds: 1),
        whileHeld: () => erasingWhileHeld = app.penErasing);
    expect(erasingWhileHeld, isTrue,
        reason: "the toolbar's eraser lights while it is held");
    expect(strokes(), 0, reason: 'the sweep rubbed the line out');
    expect(app.penErasing, isFalse, reason: 'lifting puts the eraser away');
    expect(app.tool, Tool.pen, reason: 'the pen you were using comes back');

    // And the very next touch writes.
    await write(t, from: const Offset(150, 300), to: const Offset(400, 300));
    expect(strokes(), 1, reason: 'the pen writes again');
  });

  testWidgets('a pen that has moved is writing, however long it pauses',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await openPage(t);
    await write(t);
    // Starts writing, pauses (thinking) for two seconds, carries on.
    final g = await t.startGesture(const Offset(150, 260),
        kind: PointerDeviceKind.stylus);
    await g.moveTo(const Offset(200, 260));
    await t.pump(const Duration(seconds: 2));
    await g.moveTo(const Offset(300, 200));
    await t.pump();
    await g.up();
    await t.pump();
    app.cancelPendingSave();
    expect(strokes(), 2, reason: 'nothing was rubbed out, and it was kept');
  });

  testWidgets('a short hold is a dot, not an eraser', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await openPage(t);
    await write(t);
    await holdThenSweep(t, const Offset(130, 200),
        kHoldToEraseDelay - const Duration(milliseconds: 300));
    expect(strokes(), 2, reason: 'it wrote');
  });

  testWidgets('a mouse never does it', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await openPage(t);
    await write(t);
    await holdThenSweep(t, const Offset(130, 200), const Duration(seconds: 1),
        kind: PointerDeviceKind.mouse);
    expect(strokes(), 2, reason: 'the mouse wrote');
  });

  testWidgets('and the switch in Settings turns it off', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await openPage(t);
    app.setHoldToErase(false);
    await write(t);
    await holdThenSweep(t, const Offset(130, 200), const Duration(seconds: 1));
    expect(strokes(), 2, reason: 'held still, it still wrote');
    expect(app.holdToErase, isFalse);
  });
}
