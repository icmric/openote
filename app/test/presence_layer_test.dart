// Other people on the page, as drawn (style guide §7m, Eric 20 Dec): a
// pointer glides rather than jumps, a writer's box is outlined and only the
// caret shows, and a name tag stays shut unless hovered over or its person
// starts writing after a quiet spell. Temp notebook only.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/canvas/canvas_controller.dart';
import 'package:openote/canvas/presence_layer.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/sync/server_presence.dart';

import 'support/app.dart';
import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late Directory tmp;
  late Repository repo;
  late AppState app;
  late CanvasController view;

  setUp(() async {
    if (!haveSqlite) return;
    AppState.syncLogEnabled = false;
    tmp = Directory.systemTemp.createTempSync('onote_presence_');
    repo = await Repository.openAt(tmp);
    final nb = await repo.createNotebook('Shared');
    app = AppState(repo)
      ..notebookId = nb.id
      ..spellCheckEnabled = false;
    app.reloadNodes();
    await app
        .selectPage(app.nodes.firstWhere((n) => n.kind == NodeKind.page).id);
    view = CanvasController()..pageSize = const Size(1000, 1000);
  });

  tearDown(() {
    AppState.syncLogEnabled = true;
    if (!haveSqlite) return;
    view.dispose();
    app.cancelPendingSave();
    repo.dispose();
    try {
      tmp.deleteSync(recursive: true);
    } catch (_) {}
  });

  PresencePainter painter(WidgetTester t) => t
      .widget<CustomPaint>(find.descendant(
          of: find.byType(PresenceLayer), matching: find.byType(CustomPaint)))
      .painter! as PresencePainter;

  Presence pointer(double x, double y, {DateTime? at}) => Presence(
      device: 'ben',
      name: 'Ben',
      page: app.pageId!,
      x: 0,
      y: 0,
      px: x,
      py: y,
      at: at ?? DateTime.now());

  /// Frames for [ms] milliseconds: one pump is one frame.
  Future<void> frames(WidgetTester t, int ms) async {
    for (var i = 0; i < ms ~/ 16; i++) {
      await t.pump(const Duration(milliseconds: 16));
    }
  }

  Future<void> mount(WidgetTester t) => t.pumpWidget(testApp(SizedBox(
      width: 1000,
      height: 800,
      child: Stack(children: [
        Positioned.fill(child: PresenceLayer(app: app, controller: view)),
      ]))));

  testWidgets('a pointer glides to its new place, and its tag stays shut',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    app.debugOthersOnPage = [pointer(100, 100)];
    await mount(t);
    expect(painter(t).marks.single.at, const Offset(100, 100));
    expect(painter(t).marks.single.tag, 0);

    app.debugOthersOnPage = [pointer(300, 100)];
    app.presenceTick.value++;
    await t.pump();
    await t.pump(const Duration(milliseconds: 30));
    final mid = painter(t).marks.single.at.dx;
    expect(mid, greaterThan(100));
    expect(mid, lessThan(300), reason: 'on its way, not jumped');
    await t.pumpAndSettle();
    expect(painter(t).marks.single.at, const Offset(300, 100));
    expect(painter(t).marks.single.tag, 0);
  });

  testWidgets('hovering over a pointer opens its tag, and leaving shuts it',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    app.debugOthersOnPage = [pointer(100, 100)];
    await mount(t);
    view.pointer = const Offset(104, 106);
    await t.pumpAndSettle();
    expect(painter(t).marks.single.tag, 1);
    view.pointer = const Offset(600, 600);
    await t.pumpAndSettle();
    expect(painter(t).marks.single.tag, 0);
  });

  testWidgets(
      'a writer: the box outlined, the caret only, and the tag open '
      'for a moment when they start after a quiet spell', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final box = app.addBlock(Block(
        type: BlockType.text, x: 200, y: 300, w: 400, content: {'text': 'x'}));
    final start = DateTime.now();
    Presence caret(DateTime at, double bx) => Presence(
        device: 'ann',
        name: 'Ann',
        page: app.pageId!,
        box: box.id,
        x: 0,
        y: 0,
        bx: bx,
        by: 4,
        h: 18,
        at: at);
    app.debugOthersOnPage = [caret(start, 10)];
    await mount(t);
    await frames(t, 300);
    var m = painter(t).marks.single;
    expect(m.caretHeight, 18);
    expect(m.box!.topLeft, Offset(box.x, box.y));
    expect(m.at, Offset(box.x + 10, box.y + 4));
    expect(m.tag, 1, reason: 'starting to write opens the tag');

    // Still writing a second later: the tag closes after 2.5 seconds.
    app.debugOthersOnPage = [caret(start.add(const Duration(seconds: 1)), 20)];
    app.presenceTick.value++;
    await frames(t, 2600);
    await t.pumpAndSettle();
    m = painter(t).marks.single;
    expect(m.tag, 0);
    expect(m.at, Offset(box.x + 20, box.y + 4), reason: 'a caret never trails');

    // Writing again after 20 quiet seconds opens it again.
    app.debugOthersOnPage = [caret(start.add(const Duration(seconds: 30)), 30)];
    app.presenceTick.value++;
    await frames(t, 300);
    expect(painter(t).marks.single.tag, 1);
    await frames(t, 3000);
    await t.pumpAndSettle();
    expect(painter(t).marks.single.tag, 0);
  });
}
