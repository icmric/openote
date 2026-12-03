// A second finger turns a drawing finger into a pinch (#74).
//
// The finger that was drawing never entered `_touches`, so when a second
// finger landed the canvas saw no touches down, asked "may this one draw?",
// heard yes, and started a second stroke over the first. Two fingers meant
// to zoom drew instead, and the zoom never happened.
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/canvas/page_canvas.dart';
import 'package:openote/l10n/l10n.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';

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
    tmp = Directory.systemTemp.createTempSync('onote_second_finger_');
    repo = await Repository.openAt(tmp);
    final nb = await repo.createNotebook('G');
    app = AppState(repo)
      ..notebookId = nb.id
      ..spellCheckEnabled = false;
    app.reloadNodes();
    await app
        .selectPage(app.nodes.firstWhere((n) => n.kind == NodeKind.page).id);
    app.setTool(Tool.pen);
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

  Future<void> pump(WidgetTester t) async {
    // Desktop behaviour: widget tests default to Android here.
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: kOnoteLocalizations,
      supportedLocales: kOnoteLocales,
      home: Scaffold(
        body: SizedBox(width: 800, height: 600, child: PageCanvas(state: app)),
      ),
    ));
    await t.pump();
    await t.pump();
  }

  int inkBlocks() => app.blocks.where((b) => b.type == BlockType.ink).length;

  testWidgets('a second finger cancels the stroke and the two fingers zoom',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await pump(t);
    final before = app.canvas.scale;

    final g1 = await t.startGesture(const Offset(300, 300),
        kind: PointerDeviceKind.touch);
    await g1.moveBy(const Offset(10, 0));
    await t.pump();
    final g2 = await t.startGesture(const Offset(400, 300),
        kind: PointerDeviceKind.touch);
    for (var i = 0; i < 6; i++) {
      await g1.moveBy(const Offset(-10, 0));
      await g2.moveBy(const Offset(10, 0));
      await t.pump();
    }
    await g1.up();
    await g2.up();
    await t.pump();

    expect(inkBlocks(), 0, reason: 'no stroke was written by either finger');
    expect(app.canvas.scale, isNot(before), reason: 'the fingers zoomed');
    app.cancelPendingSave();
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('one finger still draws', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await pump(t);
    final g = await t.startGesture(const Offset(300, 300),
        kind: PointerDeviceKind.touch);
    for (var i = 0; i < 5; i++) {
      await g.moveBy(const Offset(10, 4));
      await t.pump();
    }
    await g.up();
    await t.pump();
    expect(inkBlocks(), 1);
    app.cancelPendingSave();
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('a second finger landing after the first lifted draws again',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await pump(t);
    final g1 = await t.startGesture(const Offset(300, 300),
        kind: PointerDeviceKind.touch);
    await g1.moveBy(const Offset(30, 0));
    await g1.up();
    final g2 = await t.startGesture(const Offset(300, 400),
        kind: PointerDeviceKind.touch);
    for (var i = 0; i < 4; i++) {
      await g2.moveBy(const Offset(10, 0));
    }
    await g2.up();
    await t.pump();
    expect(inkBlocks(), 2);
    app.cancelPendingSave();
    debugDefaultTargetPlatformOverride = null;
  });
}
