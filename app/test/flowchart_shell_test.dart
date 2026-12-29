// A diagram drawn from the keyboard alone, in the whole app: arrow keys add
// the next shape while one is being typed in, Alt goes round, Shift changes
// how it looks, and Enter goes into the words.
//
// Settling is a fixed number of frames: the shell never goes idle.
import 'dart:io';

import 'package:flutter/foundation.dart' show ValueKey;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart' show Icons, Scrollable, ScrollableState, TextField;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/canvas/diagram_walk_view.dart';
import 'package:openote/canvas/page_canvas.dart';
import 'package:openote/model/arrow_sorts.dart';
import 'package:openote/model/chart.dart';
import 'package:openote/model/diagram_kinds.dart';
import 'package:openote/model/flow_code.dart' show flowText;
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

  Future<void> ctrl(WidgetTester t, LogicalKeyboardKey key) =>
      press(t, key, hold: LogicalKeyboardKey.controlLeft);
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

  testWidgets('Ctrl with an arrow key adds the next shape from inside the one being typed in',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(t);
    final first = app.insertDiagram(DiagramKind.flowchart, const Offset(300, 160));
    await settle(t);
    await ctrl(t, LogicalKeyboardKey.arrowDown);
    expect(of(BlockType.shape), hasLength(2));
    final second = of(BlockType.shape).last;
    expect(app.editingBlockId, second.id);
    await ctrl(t, LogicalKeyboardKey.arrowRight);
    expect(of(BlockType.shape), hasLength(3));
    expect(of(BlockType.connector).map((c) => flowFrom(c).id),
        [first.id, second.id]);
    app.cancelPendingSave();
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets('a double click to write, then the arrow keys go on', (t) async {
    final first = await start(t);
    await type(t, 'One two');
    await ctrl(t, LogicalKeyboardKey.arrowDown);
    await type(t, 'Three');
    await press(t, LogicalKeyboardKey.escape);
    app.select(null);
    await settle(t);
    final second = of(BlockType.shape).last;
    final o = t.getTopLeft(find.byType(PageCanvas));
    Offset mid(Block b) =>
        app.canvas.pageToScreen(app.blockRect(b).center) + o;
    Future<void> open() async {
      for (var i = 0; i < 2; i++) {
        await t.tapAt(mid(first), kind: PointerDeviceKind.mouse);
        await t.pump(const Duration(milliseconds: 80));
      }
      await settle(t, frames: 10);
      expect(app.editingBlockId, first.id);
    }

    // Down from its only line: to the arrow under it and on to the shape, with
    // nothing pressed first, and nothing new drawn.
    await open();
    await press(t, LogicalKeyboardKey.arrowDown);
    expect(app.editingBlockId, isNull);
    expect(one().type, BlockType.connector);
    await press(t, LogicalKeyboardKey.arrowDown);
    expect(app.selectedIds, {second.id});

    // Across, it goes letter by letter until there are no more.
    await open();
    app.activeEditor!.controller.selection =
        const TextSelection.collapsed(offset: 6);
    await press(t, LogicalKeyboardKey.arrowRight);
    expect(app.editingBlockId, first.id);
    expect(app.activeEditor!.controller.selection.start, 7);
    await press(t, LogicalKeyboardKey.arrowRight);
    expect(app.editingBlockId, isNull);
    expect(app.selectedIds, {first.id}, reason: 'nothing that way');
    expect(of(BlockType.shape), hasLength(2));

    // A press on another shape, or on the page, ends the writing and no more.
    await open();
    await t.tapAt(mid(second), kind: PointerDeviceKind.mouse);
    await settle(t);
    expect(app.editingBlockId, isNull);
    expect(app.selectedIds, {second.id});
    await open();
    await t.tapAt(o + const Offset(900, 600), kind: PointerDeviceKind.mouse);
    await settle(t);
    expect(app.editingBlockId, isNull);
    expect(app.selectedIds, isEmpty);
    expect(of(BlockType.text), isEmpty);
    app.cancelPendingSave();
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets('Esc, Delete and undo', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(t);
    final first = app.insertDiagram(DiagramKind.flowchart, const Offset(300, 160));
    await settle(t);
    await ctrl(t, LogicalKeyboardKey.arrowDown);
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
    await ctrl(t, down);
    await type(t, 'Raining?');
    await shift(t, right);
    final asks = one();
    expect(FlowShape.ofBlock(asks), FlowShape.decision);
    expect(app.editingBlockId, asks.id, reason: 'still being written in');
    await ctrl(t, right);
    await type(t, 'Umbrella');
    final umbrella = one();
    // Back over the arrow, which stops there to be written on.
    await press(t, left);
    final yes = one();
    expect(yes.type, BlockType.connector);
    expect(said(yes), 'Yes');
    await press(t, left);
    expect(one().id, asks.id);
    await ctrl(t, down);
    await type(t, 'Go');
    expect([for (final b in of(BlockType.shape)) said(b)],
        ['Wake up', 'Raining?', 'Umbrella', 'Go']);
    expect([for (final c in of(BlockType.connector)) said(c)],
        ['', 'Yes', 'No']);
    expect(umbrella.x, greaterThan(asks.x + asks.w));
    await press(t, up);
    await press(t, up);
    await press(t, up);
    await press(t, up);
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

  testWidgets('in the words Ctrl goes word by word, then makes a shape',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final first = await start(t);
    await type(t, 'One two');
    await press(t, LogicalKeyboardKey.escape);
    await press(t, LogicalKeyboardKey.enter);
    app.activeEditor!.controller.selection =
        const TextSelection.collapsed(offset: 0);
    await ctrl(t, right);
    expect(app.editingBlockId, first.id);
    expect(app.activeEditor!.controller.selection.start, 3);
    await ctrl(t, right);
    expect(app.activeEditor!.controller.selection.start, 7);
    expect(of(BlockType.shape), hasLength(1));
    await ctrl(t, down);
    expect(of(BlockType.shape), hasLength(2));
    expect(said(first), 'One two');
    expect(app.editingBlockId, one().id);
    // Out of an arrow there is nothing to make, and it stays where it is.
    await press(t, up);
    final arrow = one();
    expect(arrow.type, BlockType.connector);
    await ctrl(t, right);
    expect(one().id, arrow.id);
    expect(app.blocks, hasLength(3));
    app.cancelPendingSave();
  }, variant: windows);

  testWidgets('on a Mac it is Cmd that adds', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final first = await start(t);
    await press(t, down, hold: LogicalKeyboardKey.metaLeft);
    expect(of(BlockType.shape), hasLength(2));
    await press(t, up);
    await press(t, up);
    expect(one().id, first.id);
    expect(of(BlockType.shape), hasLength(2));
    app.cancelPendingSave();
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('Ctrl with an arrow key held down adds only one', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await start(t);
    await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await t.sendKeyDownEvent(down);
    await settle(t);
    for (var i = 0; i < 4; i++) {
      await t.sendKeyRepeatEvent(down);
      await settle(t, frames: 2);
    }
    await t.sendKeyUpEvent(down);
    await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    expect(of(BlockType.shape), hasLength(2));
    app.cancelPendingSave();
  }, variant: windows);

  testWidgets('Backspace takes away an empty new shape, and only that',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final first = await start(t);
    await type(t, 'Wake');
    await ctrl(t, down);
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
    await ctrl(t, down);
    await press(t, up);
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

  testWidgets('a table\'s arrow says how many, and only that', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await start(t, DiagramKind.database);
    await press(t, right);
    ArrowSort? now() => ArrowSort.values
        .where((s) => s.isOf(ArrowLook.of(one())))
        .firstOrNull;
    expect(now(), ArrowSort.oneToMany);
    final seen = <ArrowSort?>[];
    for (var i = 0; i < 3; i++) {
      await shift(t, right);
      seen.add(now());
    }
    expect(seen, [
      ArrowSort.oneToOne, ArrowSort.manyToMany, ArrowSort.oneToMany, //
    ]);
    app.cancelPendingSave();
  }, variant: windows);

  testWidgets('Ctrl+J joins two shapes already there', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final first = await start(t);
    await ctrl(t, down);
    await ctrl(t, down);
    final third = one();
    await press(t, LogicalKeyboardKey.keyJ, hold: LogicalKeyboardKey.controlLeft);
    expect(app.flowJoin.value, (from: third.id, to: first.id),
        reason: 'the one it is not joined to yet');
    await press(t, down);
    expect(app.flowJoin.value?.to, of(BlockType.shape)[1].id);
    await press(t, up);
    await press(t, LogicalKeyboardKey.enter);
    expect(of(BlockType.connector), hasLength(3));
    expect((flowFrom(one()).id, flowTo(one()).id), (third.id, first.id));
    await press(t, down);
    await press(t, LogicalKeyboardKey.keyJ, hold: LogicalKeyboardKey.controlLeft);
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
    await ctrl(t, right);
    final branch = one();
    expect(from(branch)?.id, middle.id);
    await ctrl(t, down);
    expect(from(one())?.id, middle.id);
    expect(one().y, greaterThan(branch.y));
    await ctrl(t, right);
    expect(from(from(one())!)?.id, middle.id);
    final n = of(BlockType.shape).length;
    await ctrl(t, left);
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

  testWidgets('the grip moves all of a diagram, the first time too', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final first = await start(t);
    await type(t, 'Wake up');
    await ctrl(t, down);
    await type(t, 'Get dressed');
    final o = t.getTopLeft(find.byType(PageCanvas));
    Future<void> drag(String how) async {
      final was = {for (final b in of(BlockType.shape)) b.id: app.blockRect(b).topLeft};
      final from = t.getCenter(find.byKey(const ValueKey('flow-grip')));
      final g = await t.startGesture(from, kind: PointerDeviceKind.mouse);
      for (var i = 0; i < 20; i++) {
        await g.moveBy(const Offset(6, 4));
        await t.pump(const Duration(milliseconds: 16));
      }
      await g.up();
      await settle(t);
      expect(app.draggingBlock, isFalse, reason: how);
      for (final b in of(BlockType.shape)) {
        final by = (app.blockRect(b).topLeft - was[b.id]!) * app.canvas.scale;
        expect(by.dx, closeTo(110, 25), reason: how);
        expect(by.dy, closeTo(74, 25), reason: how);
      }
    }

    await drag('while the words are being typed');
    await drag('again');
    await t.tapAt(app.canvas.pageToScreen(app.blockRect(first).center) + o,
        kind: PointerDeviceKind.mouse);
    await settle(t);
    await drag('from one shape');
    app.select(of(BlockType.connector).single.id);
    await settle(t);
    await drag('from an arrow');
    app.cancelPendingSave();
  }, variant: windows);

  testWidgets('two arrow keys at once make a branch at 45 degrees', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final first = await start(t);
    await type(t, 'Wake up');
    Future<void> both(LogicalKeyboardKey a, LogicalKeyboardKey b,
        {bool add = true, int apart = 40}) async {
      if (add) await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await simulateKeyDownEvent(a);
      await t.pump(Duration(milliseconds: apart));
      await simulateKeyDownEvent(b);
      await t.pump();
      await t.sendKeyUpEvent(a);
      await t.sendKeyUpEvent(b);
      if (add) await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await settle(t);
    }

    await both(right, down);
    expect(of(BlockType.shape), hasLength(2));
    final made = one();
    expect(app.editingBlockId, made.id);
    final by = app.blockRect(made).center - app.blockRect(first).center;
    expect(by.dx, closeTo(by.dy, .5));
    expect(by.dx, greaterThan(60));
    final path = app.flow.pathOf(of(BlockType.connector).single);
    final line = path.end - path.start;
    expect(line.dx, closeTo(line.dy, 1));
    expect(app.blockRect(made).overlaps(app.blockRect(first)), isFalse);
    await type(t, 'Slant');
    // Round it by the same two keys.
    await both(left, up, add: false);
    expect(one().type, BlockType.connector);
    await both(left, up, add: false);
    expect(one().id, first.id);
    // One undo takes back all of it.
    app.undo();
    app.undo();
    await settle(t);
    expect(of(BlockType.shape), hasLength(1));

    // The first key never waits for a second one, and with nothing typed the
    // making and the slanting are one step to undo.
    app.select(first.id);
    await settle(t);
    await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await simulateKeyDownEvent(right);
    expect(of(BlockType.shape), hasLength(2));
    final straight = app.blockRect(of(BlockType.shape).last);
    await simulateKeyDownEvent(down);
    expect(of(BlockType.shape), hasLength(2));
    expect(app.blockRect(of(BlockType.shape).last).top,
        greaterThan(straight.top + 60));
    for (final k in [right, down, LogicalKeyboardKey.controlLeft]) {
      await t.sendKeyUpEvent(k);
    }
    await settle(t);
    app.undo();
    await settle(t);
    expect(of(BlockType.shape), hasLength(1));
    app.cancelPendingSave();
  }, variant: windows);

  // Eric, 29 December: what was just put in had to be clicked before it could
  // be typed in, wherever the keys had been before.
  for (final from in ['the sidebar', 'the title', 'a box being written in']) {
    testWidgets('a new diagram can be typed in straight away, from $from',
        (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await shell(t);
      Future<void> click(Finder f) async {
        await t.tap(f, kind: PointerDeviceKind.mouse);
        await settle(t, frames: 12);
      }

      switch (from) {
        case 'the sidebar':
          await click(find
              .text(app.nodes.firstWhere((n) => n.kind == NodeKind.page).title)
              .first);
        case 'the title':
          app.titleEditing = true;
          app.select(null);
          await settle(t);
        default:
          await t.tapAt(t.getCenter(find.byType(PageCanvas)),
              kind: PointerDeviceKind.mouse);
          await settle(t);
          await type(t, 'words');
      }
      await click(find.text('Insert').first);
      await click(find.text('Diagram').first);
      await click(find.text('Flowchart').last);
      final first = of(BlockType.shape).single;
      expect(app.editingBlockId, first.id);
      await type(t, 'Wake up');
      expect(said(first), 'Wake up');
      app.cancelPendingSave();
      await t.pump(const Duration(seconds: 2));
      app.cancelPendingSave();
    });
  }

  testWidgets('a run keeps the keys and the trackpad while its code is read',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    var last = await start(t);
    for (final w in [
      'Start', 'Input n', for (var i = 0; i < 20; i++) 'x$i = n + $i', 'Print x9', //
    ]) {
      last.content['text'] = w;
      if (w == 'Input n') last.content['shape'] = 'io';
      if (w != 'Print x9') last = app.addFlowShape(last, FlowSide.right)!;
    }
    app.select(of(BlockType.shape).first.id);
    await settle(t);
    final card = find.byType(DiagramWalkView);
    Future<void> click(Finder f) async {
      await t.tap(f, kind: PointerDeviceKind.mouse);
      await settle(t);
    }

    await click(find.byTooltip('Run'));
    await click(find.descendant(of: card, matching: find.byIcon(Icons.arrow_forward)));
    final field = find.descendant(of: card, matching: find.byType(TextField));
    bool ready() => t.widget<TextField>(field).focusNode!.hasPrimaryFocus;
    expect(ready(), isTrue, reason: 'it asks, so it can be answered');
    await click(find.descendant(of: card, matching: find.byTooltip('Code')));
    expect(ready(), isTrue, reason: 'the code was only opened');

    final code = find.descendant(of: card, matching: find.textContaining('x3 ='));
    final at = t.state<ScrollableState>(
        find.ancestor(of: code, matching: find.byType(Scrollable)).last);
    final page = app.canvas.offset, was = at.position.pixels;
    final middle = t.getCenter(find.byWidget(at.widget));
    final two = await t.createGesture(kind: PointerDeviceKind.trackpad);
    await two.panZoomStart(middle);
    for (var i = 1; i <= 6; i++) {
      await two.panZoomUpdate(middle, pan: Offset(0, -15.0 * i));
      await t.pump(const Duration(milliseconds: 16));
    }
    await two.panZoomEnd();
    await settle(t);
    expect(at.position.pixels, greaterThan(was + 40));
    expect(app.canvas.offset, page, reason: 'the page stays');
    final there = at.position.pixels;
    app.refresh();
    await settle(t);
    expect(at.position.pixels, there, reason: 'not pulled back');

    // A press in the card leaves the answer ready.
    await t.tapAt(middle, kind: PointerDeviceKind.mouse);
    await settle(t);
    expect(ready(), isTrue);
    await type(t, '7');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await settle(t);
    expect(flowText(app.diagramWalk.value!.state!.vars.values.first), '7',
        reason: 'Enter answers it');
    expect([for (final b in of(BlockType.shape)) said(b)], isNot(contains('7')));
    app.cancelPendingSave();
    await t.pump(const Duration(seconds: 2));
    app.cancelPendingSave();
  });
}
