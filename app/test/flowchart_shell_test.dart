// A flowchart drawn from the keyboard, in the whole app: Alt+arrow adds the
// next shape from inside the one being typed in, typing over a chosen shape
// writes in it, and Delete takes its arrows too.
//
// Settling is a fixed number of frames: the shell never goes idle.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/model/diagram_kinds.dart';
import 'package:openote/model/flowchart.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/state/flowchart_ops.dart';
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

  Future<void> shell(WidgetTester t) async {
    late Directory tmp;
    late Repository repo;
    AppState.syncLogEnabled = false;
    addTearDown(() => AppState.syncLogEnabled = true);
    await t.runAsync(() async {
      tmp = Directory.systemTemp.createTempSync('onote_flowshell_');
      repo = await Repository.openAt(tmp);
      final nb = await repo.createNotebook('F');
      app = AppState(repo)
        ..notebookId = nb.id
        ..spellCheckEnabled = false
        ..onboardingSeen = true;
      app.reloadNodes();
      await app
          .selectPage(app.nodes.firstWhere((n) => n.kind == NodeKind.page).id);
    });
    addTearDown(() {
      app.cancelPendingSave();
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    t.view.physicalSize = const Size(1400, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(testApp(AppShell(app: app)));
    await settle(t, frames: 20);
  }

  List<Block> of(BlockType type) =>
      [for (final b in app.blocks) if (b.type == type) b];

  Future<void> alt(WidgetTester t, LogicalKeyboardKey key) async {
    await t.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
    await t.sendKeyEvent(key);
    await t.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
    await settle(t);
  }

  testWidgets('Alt+arrow adds the next shape from inside the one being typed in',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(t);
    final first = app.insertDiagram(DiagramKind.flowchart, const Offset(300, 160));
    await settle(t);
    await alt(t, LogicalKeyboardKey.arrowDown);
    expect(of(BlockType.shape), hasLength(2));
    final second = of(BlockType.shape).last;
    expect(app.editingBlockId, second.id);
    await alt(t, LogicalKeyboardKey.arrowRight);
    expect(of(BlockType.shape), hasLength(3));
    expect(of(BlockType.connector).map((c) => flowFrom(c).id),
        [first.id, second.id]);
    app.cancelPendingSave();
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets('Esc, Delete and undo', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(t);
    final first = app.insertDiagram(DiagramKind.flowchart, const Offset(300, 160));
    await settle(t);
    await alt(t, LogicalKeyboardKey.arrowDown);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle(t);
    expect(app.editingBlockId, isNull);
    expect(app.selectedIds, {of(BlockType.shape).last.id});
    await t.sendKeyEvent(LogicalKeyboardKey.delete);
    await settle(t);
    expect(of(BlockType.shape).map((b) => b.id), [first.id]);
    expect(of(BlockType.connector), isEmpty);
    app.undo();
    await settle(t);
    expect(of(BlockType.connector), hasLength(1));
    app.cancelPendingSave();
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets('typing over a chosen shape writes in it', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(t);
    app.insertDiagram(DiagramKind.flowchart, const Offset(300, 160));
    await settle(t);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle(t);
    await t.sendKeyEvent(LogicalKeyboardKey.keyA, character: 'a');
    await settle(t);
    expect(of(BlockType.shape), hasLength(1), reason: 'not a new text box');
    expect(app.blocks, hasLength(1));
    expect('${app.blocks.single.content['text']}'.toLowerCase(), 'a');
    expect(app.editingBlockId, app.blocks.single.id);
    app.cancelPendingSave();
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));
}
