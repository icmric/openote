// The block menu holds a `Block` while it is open, and a pull can replace
// every block on the page in that time. An edit made to the old object then
// landed on something no longer on the page and was lost silently.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/ui/context_menus.dart';

import 'support/app.dart';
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
    tmp = Directory.systemTemp.createTempSync('onote_blockmenu_');
    repo = await Repository.openAt(tmp);
    final nb = await repo.createNotebook('T');
    app = AppState(repo)
      ..notebookId = nb.id
      ..spellCheckEnabled = false;
    app.reloadNodes();
    await app.selectPage(
        app.nodes.where((n) => n.kind == NodeKind.page).first.id);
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

  testWidgets('Pin lands on the block that is on the page now, not the one '
      'the menu was opened on', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    t.view.physicalSize = const Size(1000, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final old = app.addBlock(
        Block(type: BlockType.text, x: 10, y: 10, content: {'text': 'hi'}));
    await t.pumpWidget(testApp(Builder(
      builder: (context) => Scaffold(
        body: TextButton(
            onPressed: () =>
                showBlockMenu(context, app, old, const Offset(100, 100)),
            child: const Text('menu')),
      ),
    )));
    await t.tap(find.text('menu'));
    await t.pumpAndSettle();

    // A pull replaces the page's blocks with new objects carrying the same ids.
    app.blocks = [
      Block.fromJson(jsonDecode(jsonEncode(old.toJson())) as Map<String, dynamic>)
    ];
    final now = app.blocks.single;
    expect(identical(now, old), isFalse);

    await t.tap(find.byTooltip('Pin'));
    await t.pumpAndSettle();

    expect(app.blocks.single.locked, isTrue,
        reason: 'the edit was made to a block that is no longer on the page');
    app.cancelPendingSave();
  });

  testWidgets('a block gone from the page by the time Pin is chosen is left '
      'alone', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    t.view.physicalSize = const Size(1000, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final old = app.addBlock(
        Block(type: BlockType.text, x: 10, y: 10, content: {'text': 'hi'}));
    await t.pumpWidget(testApp(Builder(
      builder: (context) => Scaffold(
        body: TextButton(
            onPressed: () =>
                showBlockMenu(context, app, old, const Offset(100, 100)),
            child: const Text('menu')),
      ),
    )));
    await t.tap(find.text('menu'));
    await t.pumpAndSettle();
    app.blocks = [];
    await t.tap(find.byTooltip('Pin'));
    await t.pumpAndSettle();
    expect(app.blocks, isEmpty);
    expect(t.takeException(), isNull);
    app.cancelPendingSave();
  });
}
