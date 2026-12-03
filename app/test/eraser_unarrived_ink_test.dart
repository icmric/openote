// Erasing must not delete an ink block whose picture has not arrived (#65).
//
// A block joined from another device can hold a reference to strokes whose
// blob is not here yet: it draws nothing and its working stroke list is empty.
// The eraser's clean-up used to remove EVERY empty ink block once any erase
// happened, so rubbing out one line deleted that block, and the save then
// wrote the deletion over somebody's handwriting.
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
    tmp = Directory.systemTemp.createTempSync('onote_eraser_unarrived_');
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

  testWidgets('erasing leaves an ink block whose strokes have not arrived',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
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

    // The block as the loader leaves it when the blob is missing: a reference
    // that claims five strokes, and an empty working list.
    final unarrived = Block(type: BlockType.ink, x: 600, y: 400, w: 100, h: 50, content: {
      kInkKey: {
        'v': 1,
        'base': 'f' * 64,
        'add': const <String>[],
        'gone': '',
        'n': 5,
        'o': const [0.0, 0.0],
      },
      kStrokesKey: const <dynamic>[],
    });
    app.blocks.add(unarrived);

    // One line to rub out, far from the unarrived block.
    final g = await t.startGesture(const Offset(150, 200),
        kind: PointerDeviceKind.stylus);
    for (var i = 1; i <= 8; i++) {
      await g.moveTo(Offset(150 + i * 37.5, 200));
      await t.pump(const Duration(milliseconds: 10));
    }
    await g.up();
    await t.pump();
    final written = app.blocks.where((b) => b.type == BlockType.ink).toList();
    expect(written, hasLength(2), reason: 'precondition: the line and the ref');

    app.setTool(Tool.eraser);
    await t.pump();
    final e = await t.startGesture(const Offset(130, 200),
        kind: PointerDeviceKind.stylus);
    for (var x = 130.0; x <= 470; x += 15) {
      await e.moveTo(Offset(x, 200));
      await t.pump(const Duration(milliseconds: 10));
    }
    await e.up();
    await t.pump();
    app.cancelPendingSave();

    final left = app.blocks.where((b) => b.type == BlockType.ink).toList();
    expect(left, contains(unarrived),
        reason: 'the block with a picture still to arrive must survive');
    expect(left, hasLength(1), reason: 'the line the eraser emptied is gone');
  });
}
