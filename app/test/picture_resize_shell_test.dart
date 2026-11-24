// **Resizing a picture selects nothing.**
//
// The owner, in a text box and in a card alike: "when scaling the image gets
// repeatedly selected and unselected … i think its because the cursor is
// still trying to select stuff while i click and drag to resize". The box
// drag-selects its text from a raw pointer listener, which no gesture arena
// stops, so the grip's drag was also a text selection under it. The grip now
// claims its pointer (`PointerClaims`) and the box leaves a claimed pointer
// alone. Through the whole app, because the listener is the box's, not the
// field's: a test of the field alone passed with the bug in place.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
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

  testWidgets('dragging the grip moves neither the caret nor a selection',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    late Directory tmp;
    late Repository repo;
    late AppState app;
    AppState.syncLogEnabled = false;
    addTearDown(() => AppState.syncLogEnabled = true);
    await t.runAsync(() async {
      tmp = Directory.systemTemp.createTempSync('onote_picgrip_');
      repo = await Repository.openAt(tmp);
      final nb = await repo.createNotebook('P');
      app = AppState(repo)
        ..notebookId = nb.id
        ..spellCheckEnabled = false
        ..onboardingSeen = true;
      app.reloadNodes();
      final hash = app.addBlob(
          base64Decode(
              'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGP4z8DwHwAF'
              'AAH/iZk9HQAAAABJRU5ErkJggg=='),
          'image/png');
      final page = app.nodes.firstWhere((n) => n.kind == NodeKind.page);
      app.importPage(
          nb.id,
          page.id,
          [
            Block(
                id: 'box',
                type: BlockType.text,
                x: 40,
                y: 80,
                w: 420,
                content: {
                  'text': 'Words before\n![](sha256:$hash =200x120)\nafter',
                  'autoWidth': false,
                }),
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
    t.view.physicalSize = const Size(1400, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(testApp(AppShell(app: app)));
    await settle(t, frames: 20);
    app.select('box', edit: true);
    await settle(t, frames: 10);
    final c = app.activeEditor!.controller;
    c.selection = const TextSelection.collapsed(offset: 3);
    await settle(t);

    final seen = <TextSelection>[];
    void watch() => seen.add(c.selection);
    c.addListener(watch);
    final g = await t.startGesture(t.getCenter(find.byIcon(Icons.south_east)),
        kind: PointerDeviceKind.mouse);
    await t.pump(const Duration(milliseconds: 40));
    for (var i = 0; i < 6; i++) {
      await g.moveBy(const Offset(-8, -4));
      await t.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await settle(t);
    c.removeListener(watch);

    expect(
        seen.where((s) => !s.isCollapsed || s.baseOffset != 3).toList(),
        isEmpty,
        reason: 'no text selected while the picture was resized');
    expect(app.blockById('box')!.content['text'], contains('=152x91'));
    app.cancelPendingSave();
  });
}
