// A diagram drawn from the keyboard alone, in the whole app: arrow keys add
// the next shape while one is being typed in, Alt goes round, Shift changes
// how it looks, and Enter goes into the words.
//
// Settling is a fixed number of frames: the shell never goes idle.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/model/chart.dart';
import 'package:openote/model/diagram_kinds.dart';
import 'package:openote/model/flow_look.dart';
import 'package:openote/model/flowchart.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/state/chart_ops.dart';
import 'package:openote/state/flowchart_ops.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/ui/app_shell.dart';
import 'package:openote/ui/look_strips.dart';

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

  Future<void> press(WidgetTester t, LogicalKeyboardKey key,
      {LogicalKeyboardKey? hold}) async {
    if (hold != null) await t.sendKeyDownEvent(hold);
    await t.sendKeyEvent(key);
    if (hold != null) await t.sendKeyUpEvent(hold);
    await settle(t);
  }

  Future<void> alt(WidgetTester t, LogicalKeyboardKey key) =>
      press(t, key, hold: LogicalKeyboardKey.altLeft);
  Future<void> shift(WidgetTester t, LogicalKeyboardKey key) =>
      press(t, key, hold: LogicalKeyboardKey.shiftLeft);

  Future<void> type(WidgetTester t, String words) async {
    t.testTextInput.enterText(words);
    await settle(t);
  }

  Block one() => app.blockById(app.selectedIds.single)!;
  String said(Block b) => '${b.content['text'] ?? ''}';

  Future<Block> start(WidgetTester t,
      [DiagramKind kind = DiagramKind.flowchart]) async {
    await shell(t);
    final b = app.insertDiagram(kind, const Offset(500, 200));
    await settle(t);
    return b;
  }

  testWidgets('an arrow key adds the next shape from inside the one being typed in',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(t);
    final first = app.insertDiagram(DiagramKind.flowchart, const Offset(300, 160));
    await settle(t);
    await press(t, LogicalKeyboardKey.arrowDown);
    expect(of(BlockType.shape), hasLength(2));
    final second = of(BlockType.shape).last;
    expect(app.editingBlockId, second.id);
    await press(t, LogicalKeyboardKey.arrowRight);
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
    await press(t, LogicalKeyboardKey.arrowDown);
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

  final windows = TargetPlatformVariant.only(TargetPlatform.windows);
  const up = LogicalKeyboardKey.arrowUp, down = LogicalKeyboardKey.arrowDown;
  const left = LogicalKeyboardKey.arrowLeft;
  const right = LogicalKeyboardKey.arrowRight;

  testWidgets('a whole flowchart without the mouse', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final first = await start(t);
    await type(t, 'Wake up');
    await press(t, down);
    await type(t, 'Raining?');
    await shift(t, right);
    final asks = one();
    expect(FlowShape.ofBlock(asks), FlowShape.decision);
    expect(app.editingBlockId, asks.id, reason: 'still being written in');
    await press(t, right);
    await type(t, 'Umbrella');
    final umbrella = one();
    // Back over the arrow, which stops there to be written on.
    await alt(t, left);
    final yes = one();
    expect(yes.type, BlockType.connector);
    expect(said(yes), 'Yes');
    await alt(t, left);
    expect(one().id, asks.id);
    await press(t, down);
    await type(t, 'Go');
    expect([for (final b in of(BlockType.shape)) said(b)],
        ['Wake up', 'Raining?', 'Umbrella', 'Go']);
    expect([for (final c in of(BlockType.connector)) said(c)],
        ['', 'Yes', 'No']);
    expect(umbrella.x, greaterThan(asks.x + asks.w));
    await alt(t, up);
    await alt(t, up);
    await alt(t, up);
    await alt(t, up);
    expect(one().id, first.id);
    app.cancelPendingSave();
  }, variant: windows);

  testWidgets('Enter goes into the words, where arrows move the cursor',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await start(t);
    await type(t, 'Wake');
    await press(t, LogicalKeyboardKey.escape);
    await press(t, LogicalKeyboardKey.enter);
    expect(app.editingBlockId, one().id);
    await press(t, left);
    await shift(t, left);
    expect(of(BlockType.shape), hasLength(1));
    expect(FlowShape.ofBlock(one()), FlowShape.start);
    final at = app.activeEditor!.controller.selection;
    expect((at.baseOffset, at.extentOffset), (3, 2));
    app.cancelPendingSave();
  }, variant: windows);

  testWidgets('an arrow key held down adds only one', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await start(t);
    await t.sendKeyDownEvent(down);
    await settle(t);
    for (var i = 0; i < 4; i++) {
      await t.sendKeyRepeatEvent(down);
      await settle(t, frames: 2);
    }
    await t.sendKeyUpEvent(down);
    expect(of(BlockType.shape), hasLength(2));
    app.cancelPendingSave();
  }, variant: windows);

  testWidgets('Backspace takes away an empty new shape, and only that',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final first = await start(t);
    await type(t, 'Wake');
    await press(t, down);
    await press(t, LogicalKeyboardKey.backspace);
    expect(app.blocks.map((b) => b.id), [first.id]);
    expect(app.selectedIds, {first.id});
    await t.sendKeyEvent(LogicalKeyboardKey.keyU, character: 'u');
    await settle(t);
    expect(said(first), 'Wakeu', reason: 'and typing carries on there');
    expect(of(BlockType.shape), hasLength(1));
    app.cancelPendingSave();
  }, variant: windows);

  testWidgets('Shift changes the shape and the colour, as one step of undo',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await start(t);
    await press(t, LogicalKeyboardKey.escape);
    expect(find.byType(LookStrips), findsOneWidget);
    await shift(t, right);
    await shift(t, right);
    expect(FlowShape.ofBlock(one()), FlowShape.decision);
    expect(app.lookKeys.value?.across, 2);
    await shift(t, left);
    expect(FlowShape.ofBlock(one()), FlowShape.step);
    final was = one().content['color'];
    await shift(t, down);
    expect(one().content['color'], isNot(was));
    app.undo();
    await settle(t);
    expect(FlowShape.ofBlock(app.blocks.single), FlowShape.start);
    await t.pump(kLookStay);
    expect(app.lookKeys.value, isNull);
    app.cancelPendingSave();
  }, variant: windows);

  testWidgets('on an arrow Shift goes through lines and ends', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await start(t);
    await press(t, down);
    await alt(t, up);
    expect(one().type, BlockType.connector);
    final looks = <ArrowStyle?>[];
    for (var i = 0; i < 6; i++) {
      await shift(t, right);
      looks.add(ArrowStyle.of(ArrowLook.of(one())));
    }
    expect(looks, [
      ArrowStyle.thick, ArrowStyle.dashed, ArrowStyle.dotted, //
      ArrowStyle.plain, ArrowStyle.both, ArrowStyle.solid,
    ]);
    expect(one().content.keys,
        isNot(anyOf(contains('dash'), contains('lineWidth'))));
    await t.sendKeyEvent(LogicalKeyboardKey.keyA, character: 'a');
    await settle(t);
    expect(said(one()).toLowerCase(), 'a');
    app.cancelPendingSave();
  }, variant: windows);

  testWidgets('a table\'s arrow also says one or many', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await start(t, DiagramKind.database);
    await alt(t, right);
    expect(ArrowStyle.of(ArrowLook.of(one())), ArrowStyle.many);
    await shift(t, left);
    expect(ArrowStyle.of(ArrowLook.of(one())), ArrowStyle.one);
    app.cancelPendingSave();
  }, variant: windows);

  testWidgets('Ctrl+J joins two shapes already there', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final first = await start(t);
    await press(t, down);
    await press(t, down);
    final third = one();
    const ctrl = LogicalKeyboardKey.controlLeft;
    await press(t, LogicalKeyboardKey.keyJ, hold: ctrl);
    expect(app.flowJoin.value, (from: third.id, to: first.id),
        reason: 'the one it is not joined to yet');
    await press(t, down);
    expect(app.flowJoin.value?.to, of(BlockType.shape)[1].id);
    await press(t, up);
    await press(t, LogicalKeyboardKey.enter);
    expect(of(BlockType.connector), hasLength(3));
    expect((flowFrom(one()).id, flowTo(one()).id), (third.id, first.id));
    await alt(t, down);
    await press(t, LogicalKeyboardKey.keyJ, hold: ctrl);
    await press(t, LogicalKeyboardKey.escape);
    expect(app.flowJoin.value, isNull);
    expect(of(BlockType.connector), hasLength(3));
    app.cancelPendingSave();
  }, variant: windows);

  testWidgets('a mind map: out adds a branch, across adds one beside it',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final middle = await start(t, DiagramKind.mindMap);
    Block? from(Block b) => of(BlockType.connector)
        .where((c) => flowTo(c).id == b.id)
        .map((c) => app.blockById(flowFrom(c).id!))
        .firstOrNull;
    await press(t, right);
    final branch = one();
    expect(from(branch)?.id, middle.id);
    await press(t, down);
    expect(from(one())?.id, middle.id);
    expect(one().y, greaterThan(branch.y));
    await press(t, right);
    expect(from(from(one())!)?.id, middle.id);
    final n = of(BlockType.shape).length;
    await press(t, left);
    expect(of(BlockType.shape), hasLength(n), reason: 'back, adding nothing');
    app.cancelPendingSave();
  }, variant: windows);

  testWidgets('a chart: Shift changes the kind and the colour', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(t);
    app.insertChart(
        ChartKind.bar,
        const [['', 'Score'], ['Maths', '8'], ['Art', '7']],
        const Offset(300, 200));
    await settle(t);
    await shift(t, right);
    expect(one().content['kind'], 'line');
    await shift(t, down);
    expect(one().content['color'], 'fern');
    await shift(t, up);
    expect(one().content.containsKey('color'), isFalse);
    app.cancelPendingSave();
  }, variant: windows);
}
