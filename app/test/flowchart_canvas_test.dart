// Drawing a flowchart on the real canvas, by pointer: the + that adds the next
// shape, the pull that joins two, the second click that edits, and what moving,
// deleting and copying a shape does to the arrows on it.
import 'dart:io';

import 'package:flutter/gestures.dart' show PointerDeviceKind, kSecondaryButton;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/canvas/flow_view.dart';
import 'package:openote/canvas/page_canvas.dart';
import 'package:openote/l10n/l10n.dart';
import 'package:openote/model/diagram_kinds.dart';
import 'package:openote/model/flow_parts.dart';
import 'package:openote/model/flowchart.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/state/flowchart_ops.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/ui/flow_choices.dart';

import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late Repository repo;
  late Directory tmp;
  late AppState app;

  setUp(() async {
    if (!haveSqlite) return;
    AppState.syncLogEnabled = false;
    tmp = Directory.systemTemp.createTempSync('onote_flow_');
    repo = await Repository.openAt(tmp);
    final nb = await repo.createNotebook('Flow');
    app = AppState(repo)
      ..notebookId = nb.id
      ..spellCheckEnabled = false;
    app.reloadNodes();
    await app
        .selectPage(app.nodes.firstWhere((n) => n.kind == NodeKind.page).id);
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

  /// A test on the canvas. What it leaves saving is called off at its end,
  /// inside it, where the binding looks for timers still running.
  void drawing(String name, Future<void> Function(WidgetTester) body) =>
      testWidgets(name, (t) async {
        if (!haveSqlite) return markTestSkipped('sqlite unavailable');
        await body(t);
        app.cancelPendingSave();
        await t.pump(const Duration(seconds: 1));
        app.cancelPendingSave();
      });

  Future<void> pump(WidgetTester t) async {
    t.view
      ..physicalSize = const Size(1200, 900)
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: kOnoteLocalizations,
      supportedLocales: kOnoteLocales,
      // The shell rebuilds the canvas on every change, so this does.
      home: Scaffold(
          body: ListenableBuilder(
              listenable: app, builder: (_, __) => PageCanvas(state: app))),
    ));
    await t.pump();
    await t.pump();
  }

  Offset at(Offset page) => app.canvas.pageToScreen(page);
  Offset mid(Block b) => at(app.blockRect(b).center);
  List<Block> shapes() =>
      [for (final b in app.blocks) if (b.type == BlockType.shape) b];
  List<Block> arrows() =>
      [for (final b in app.blocks) if (b.type == BlockType.connector) b];

  Block shape(double x, double y, [String text = '', String kind = 'step']) {
    final size = FlowShape.of(kind).size;
    return app.addBlock(
        Block(
            type: BlockType.shape,
            x: x,
            y: y,
            w: size.width,
            h: size.height,
            content: {'shape': kind, 'text': text}),
        exact: true);
  }

  /// What typing does, by the save every registered editor has.
  Future<void> write(WidgetTester t, String text) async {
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 60));
    }
    app.activeEditor!.controller.text = text;
    app.commitActiveEditor();
  }

  Future<void> click(WidgetTester t, Offset p) async {
    await t.tapAt(p, kind: PointerDeviceKind.mouse);
    await t.pump(const Duration(milliseconds: 400));
    await t.pump();
  }

  Future<void> pull(WidgetTester t, Offset from, Offset to) async {
    final g = await t.startGesture(from, kind: PointerDeviceKind.mouse);
    for (var i = 1; i <= 6; i++) {
      await g.moveTo(Offset.lerp(from, to, i / 6)!);
      await t.pump();
    }
    await g.up();
    await t.pump(const Duration(milliseconds: 400));
    await t.pump();
  }

  drawing('pointing at logic gates offers every open end, and a letter key plays '
      'it', (t) async {
    await pump(t);
    app.insertDiagram(DiagramKind.logicGates, const Offset(300, 250));
    Block called(String s) => shapes().firstWhere((b) => b.content['text'] == s);
    app.selectMany({called('B').id, called('Q').id});
    app.removeSelected();
    app.select(null);
    await t.pump();
    final ends = find.byWidgetPredicate(
        (w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('gate-end-'));
    expect(ends, findsNothing);
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(1150, 850));
    addTearDown(mouse.removePointer);
    await mouse.moveTo(mid(called('A')));
    await t.pump();
    await t.pump();
    expect(ends, findsNWidgets(2));
    await click(t, t.getCenter(ends.first));
    expect(called('B').content['symbol'], 'gateIn');
    expect(ends, findsOneWidget, reason: 'it is chosen, so the other still shows');
    await click(t, t.getCenter(ends.first));
    expect(called('Q').content['symbol'], 'gateOut');

    app.walkDiagram([called('A')]);
    await t.pump();
    await t.pump();
    expect(app.logicPlay.value!.on, isEmpty);
    await t.sendKeyEvent(LogicalKeyboardKey.keyA, character: 'a');
    await t.sendKeyEvent(LogicalKeyboardKey.digit2, character: '2');
    await t.pump();
    expect(app.logicPlay.value!.on, {called('A').id, called('B').id});
    await t.sendKeyEvent(LogicalKeyboardKey.keyA, character: 'a');
    expect(app.logicPlay.value!.on, {called('B').id});
    app.logicPlay.value = null;
    await t.pump();
  });

  drawing('the arrow of a ray diagram is pulled taller by its tip', (t) async {
    await pump(t);
    app.insertDiagram(DiagramKind.rays, const Offset(300, 350));
    Block thing() => shapes().firstWhere((b) => b.content['ray'] == 'object');
    app.select(thing().id);
    await t.pump();
    final was = app.blockRect(thing());
    final tip = t.getCenter(find.byKey(const ValueKey('ray-tip')));
    await pull(t, tip, tip - const Offset(0, 60));
    final now = app.blockRect(thing());
    expect(now.height, greaterThan(was.height + 35));
    expect(now.bottom, closeTo(was.bottom, .1));
    expect(now.width, was.width);
    expect(now.left, closeTo(was.left, .1));
  });

  drawing('insert, type, then + makes the next shape joined and ready to '
      'type in', (t) async {
    await pump(t);
    final first = app.insertDiagram(DiagramKind.flowchart, const Offset(300, 200));
    await t.pump();
    await t.pump();
    expect(app.editingBlockId, first.id);
    await write(t, 'Wake up');
    await t.pump();
    expect(app.blockById(first.id)!.content['text'], 'Wake up');

    await t.tap(find.byKey(const ValueKey('flow-plus-bottom')));
    await t.pump();
    await t.pump();
    expect(shapes(), hasLength(2));
    expect(arrows(), hasLength(1));
    final next = shapes().last;
    expect(app.editingBlockId, next.id);
    expect(flowFrom(arrows().single).id, first.id);
    expect(flowTo(arrows().single).id, next.id);
    expect(app.blockRect(next).center.dx,
        moreOrLessEquals(app.blockRect(first).center.dx, epsilon: .5));
    expect(app.blockRect(next).top, greaterThan(app.blockRect(first).bottom));

    app.undo();
    expect(shapes(), hasLength(1), reason: 'the shape and its arrow, one step');
    expect(arrows(), isEmpty);
    expect(shapes().single.content['text'], 'Wake up');
  });

  drawing('an empty shape stays when it is left', (t) async {
    await pump(t);
    app.insertDiagram(DiagramKind.flowchart, const Offset(300, 200));
    await t.pump();
    await click(t, const Offset(900, 700));
    expect(shapes(), hasLength(1));
  });

  drawing('pulling a + onto a shape joins the two', (t) async {
    final a = shape(200, 200, 'A'), b = shape(600, 400, 'B');
    app.select(a.id);
    await pump(t);
    await pull(t, t.getCenter(find.byKey(const ValueKey('flow-plus-right'))),
        mid(b));
    expect(shapes(), hasLength(2));
    final c = arrows().single;
    expect((flowFrom(c).id, flowTo(c).id), (a.id, b.id));
    expect(flowFrom(c).side, FlowSide.right);
    expect(app.selectedIds, {c.id});
  });

  drawing('pulling a + onto the empty page asks which shape, and puts it '
      'there', (t) async {
    final a = shape(200, 200, 'A');
    app.select(a.id);
    await pump(t);
    await pull(t, t.getCenter(find.byKey(const ValueKey('flow-plus-right'))),
        at(const Offset(560, 420)));
    expect(shapes(), hasLength(1), reason: 'nothing until one is picked');
    expect(find.byType(FlowChoiceButton), findsAtLeast(FlowShape.values.length));
    await t.tap(find.byTooltip('Decision').last);
    await t.pump();
    await t.pump();
    final made = shapes().last;
    expect(FlowShape.ofBlock(made), FlowShape.decision);
    expect(app.blockRect(made).inflate(2).contains(const Offset(560, 420)),
        isTrue);
    expect(arrows(), hasLength(1));
  });

  drawing('a first click chooses a shape and a second edits it', (t) async {
    final a = shape(300, 200, 'A');
    app.select(null);
    await pump(t);
    await click(t, mid(a));
    expect(app.selectedIds, {a.id});
    expect(app.editingBlockId, isNull);
    await click(t, mid(a));
    expect(app.editingBlockId, a.id);
  });

  drawing('an arrow is chosen by its line, not by the box round it',
      (t) async {
    final a = shape(200, 200, 'A'), b = shape(700, 500, 'B');
    final c = app.connectFlow(a, FlowSide.right, b)!;
    app.select(null);
    await pump(t);
    final path = app.flow.pathOf(c);
    await click(t, at(path.bounds.topRight + const Offset(-60, 60)));
    expect(app.selectedIds, isNot(contains(c.id)));
    await click(t, at(path.middle));
    expect(app.selectedIds, {c.id});
    await click(t, at(path.middle));
    expect(app.editingBlockId, c.id);
    await write(t, 'Yes');
    await t.pump();
    expect(app.blockById(c.id)!.content['text'], 'Yes');
  });

  drawing('dragging a shape takes its arrow along and leaves the other end',
      (t) async {
    final a = shape(200, 200, 'A'), b = shape(200, 400, 'B');
    final c = app.connectFlow(a, FlowSide.bottom, b)!;
    app.select(null);
    await pump(t);
    await pull(t, mid(b), mid(b) + const Offset(240, 100));
    expect(app.blockById(b.id)!.x, greaterThan(380));
    final path = app.flow.pathOf(app.blockById(c.id)!);
    expect(path.start, flowAnchor(FlowShape.step, app.blockRect(a), FlowSide.bottom));
    expect(app.blockRect(b).inflate(1).contains(path.end), isTrue);
    app.undo();
    expect(app.blockById(b.id)!.x, 200);
  });

  drawing('an arrow end can be pulled to another shape, or left loose',
      (t) async {
    final a = shape(200, 200, 'A'), b = shape(200, 400, 'B');
    final d = shape(600, 200, 'D');
    final c = app.connectFlow(a, FlowSide.bottom, b)!;
    await pump(t);
    final end = find.byKey(const ValueKey('flow-end-to'));
    await pull(t, t.getCenter(end), mid(d));
    expect(flowTo(app.blockById(c.id)!).id, d.id);
    await pull(t, t.getCenter(end), at(const Offset(700, 600)));
    final loose = flowTo(app.blockById(c.id)!);
    expect(loose.id, isNull);
    expect((loose.at - const Offset(700, 600)).distance, lessThan(12));
  });

  drawing('the bar changes shape, colour and arrow, and only an icon says '
      'so', (t) async {
    final a = shape(400, 300, 'A');
    app.select(a.id);
    await pump(t);
    expect(find.byType(FlowBar), findsOneWidget);
    expect(find.descendant(of: find.byType(FlowBar), matching: find.byType(Text)),
        findsNothing);
    app.setFlowPart([a], FlowPart.decision);
    final now = app.blockById(a.id)!;
    expect(now.w, FlowShape.decision.size.width);
    expect(app.blockRect(now).topLeft, const Offset(400, 300),
        reason: 'it changes where it is');
    app.setFlowStyle([now], 'color', 'fern');
    expect(app.blockById(a.id)!.content['color'], 'fern');
    app.setFlowStyle([app.blockById(a.id)!], 'color', null);
    expect(app.blockById(a.id)!.content.containsKey('color'), isFalse);
    await t.pump();
  });

  drawing('corner handles size a shape, never below what can be used',
      (t) async {
    final a = shape(400, 300, 'A');
    app.select(a.id);
    await pump(t);
    final corner = at(app.blockRect(a).bottomRight) + const Offset(6, 6);
    await pull(t, corner, corner + const Offset(80, 60));
    expect(app.blockById(a.id)!.w, greaterThan(200));
    expect(app.blockById(a.id)!.h, greaterThan(90));
    expect(app.blockById(a.id)!.x, 400);
  });

  test('deleting a shape takes its arrows, and one undo brings all back', () {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final a = shape(200, 200, 'A'), b = shape(200, 400, 'B');
    final d = shape(200, 600, 'D');
    app.connectFlow(a, FlowSide.bottom, b);
    app.connectFlow(b, FlowSide.bottom, d);
    app.select(b.id);
    app.removeSelected();
    expect(shapes().map((s) => s.id), [a.id, d.id]);
    expect(arrows(), isEmpty);
    app.undo();
    expect(shapes(), hasLength(3));
    expect(arrows(), hasLength(2));
  });

  test('copies are joined to copies, and a lone arrow lets go', () {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final a = shape(200, 200, 'A'), b = shape(200, 400, 'B');
    final c = app.connectFlow(a, FlowSide.bottom, b)!;
    app.copyBlocks([a, b, c]);
    app.pasteBlocks();
    expect(arrows(), hasLength(2));
    final copy = arrows().firstWhere((x) => x.id != c.id);
    final ids = shapes().map((s) => s.id).toSet()..removeAll({a.id, b.id});
    expect(ids, contains(flowFrom(copy).id));
    expect(ids, contains(flowTo(copy).id));
    app.copyBlocks([app.blockById(c.id)!]);
    app.pasteBlocks();
    final lone = arrows().last;
    expect((flowFrom(lone).id, flowTo(lone).id), (null, null));
    expect(app.flow.pathOf(lone).bounds.size,
        app.flow.pathOf(app.blockById(c.id)!).bounds.size);
  });

  test('joining the same two shapes again picks up the arrow there', () {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final a = shape(200, 200), b = shape(200, 400);
    final c = app.connectFlow(a, FlowSide.bottom, b)!;
    expect(app.connectFlow(a, FlowSide.right, b)!.id, c.id);
    expect(arrows(), hasLength(1));
    expect(app.connectFlow(a, FlowSide.right, a), isNull);
  });

  test('a new shape is a Step in its own colour, and a new arrow runs like the last one',
      () {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final a = shape(400, 200, 'A', 'start');
    final b = app.addFlowShape(a, FlowSide.bottom)!;
    expect(FlowShape.ofBlock(b), FlowShape.step);
    expect(b.content['color'], 'ink');
    // Of the eight a flowchart is drawn with. An oval and a list are for
    // other diagrams, and there are only eight colours. Nor has a frame, or words.
    final own = [
      for (final s in FlowShape.values)
        if (!const {
          FlowShape.ellipse, FlowShape.entity, FlowShape.words, FlowShape.frame //
        }.contains(s))
          s.color
    ];
    expect(own.toSet(), hasLength(own.length),
        reason: 'each shape has its own');
    app.setFlowPart([b], FlowPart.decision);
    expect(b.content['color'], 'brass', reason: 'the colour of its new kind');
    app.setFlowStyle([b], 'color', 'rose');
    app.setFlowPart([b], FlowPart.step);
    expect(b.content['color'], 'rose', reason: 'one somebody picked stays');
    app.setFlowStyle([b], 'color', null);
    app.setFlowPart([b], FlowPart.data);
    expect(b.content.containsKey('color'), isFalse, reason: 'so does none');
    expect(arrows().single.content.containsKey('route'), isFalse);
    app.setFlowStyle(arrows(), 'route', 'curve');
    app.setFlowStyle(arrows(), 'dash', true);
    app.addFlowShape(b, FlowSide.bottom);
    expect(arrows().last.content['route'], 'curve');
    expect(arrows().last.content.containsKey('dash'), isFalse,
        reason: 'dashes mark one arrow out');
  });

  test('the arrows out of a decision say Yes, then No, then nothing', () {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final a = shape(400, 200, 'Done?', 'decision');
    for (final side in [FlowSide.bottom, FlowSide.right, FlowSide.left]) {
      app.addFlowShape(a, side);
    }
    expect(arrows().map((c) => c.content['text']), ['Yes', 'No', '']);
    // One with answers of its own is left to whoever is writing them.
    final b = shape(900, 200, 'Colour?', 'decision');
    app.addFlowShape(b, FlowSide.bottom);
    arrows().last.content['text'] = 'Red';
    app.addFlowShape(b, FlowSide.right);
    expect(arrows().last.content['text'], '');
  });

  test('+ finds free page rather than covering what is there', () {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final a = shape(400, 200);
    final one = app.addFlowShape(a, FlowSide.bottom)!;
    final two = app.addFlowShape(a, FlowSide.bottom)!;
    final three = app.addFlowShape(a, FlowSide.bottom)!;
    final rects = [a, one, two, three].map(app.blockRect).toList();
    for (var i = 0; i < 4; i++) {
      for (var j = i + 1; j < 4; j++) {
        expect(rects[i].overlaps(rects[j]), isFalse);
      }
    }
  });

  drawing('a big chart keeps up with a drag', (t) async {
    // 20 × 10 shapes, each joined to the next: every arrow worked out afresh
    // has to fit easily in a frame, on a slow machine too.
    final all = [
      for (var i = 0; i < 200; i++)
        Block(
            id: 's$i',
            type: BlockType.shape,
            x: 200.0 * (i % 20),
            y: 120.0 * (i ~/ 20),
            w: 150,
            h: 54,
            content: {'shape': 'step', 'text': '$i'}),
      for (var i = 0; i < 199; i++)
        Block(id: 'c$i', type: BlockType.connector, x: 0, y: 0, content: {
          'from': {'id': 's$i'},
          'to': {'id': 's${i + 1}'},
        }),
    ];
    final watch = Stopwatch()..start();
    for (var n = 0; n < 5; n++) {
      final scene = flowSceneOf(all);
      for (final b in all.skip(200)) {
        scene.pathOf(b);
      }
    }
    // Generous: this guards against the wrong order of growth, not a budget.
    expect(watch.elapsedMilliseconds / 5, lessThan(400));
    printOnFailure('${watch.elapsedMilliseconds / 5} ms');
    debugPrint('flow: all 199 arrows in ${watch.elapsedMilliseconds / 5} ms');
  });

  drawing('shapes and arrows are read out by what they are', (t) async {
    final handle = t.ensureSemantics();
    final a = shape(200, 200, 'Start here'), b = shape(200, 400, 'Then this');
    final c = app.connectFlow(a, FlowSide.bottom, b)!;
    app.select(null);
    await pump(t);
    final l = L.of(t.element(find.byType(PageCanvas)));
    expect(find.bySemanticsLabel(RegExp('Start here')), findsWidgets);
    expect(flowArrowLabel(l, c, app.blocks), contains('Then this'));
    handle.dispose();
  });

  drawing('every kind has its menu, chosen or being typed in, and a grip', (t) async {
    final l = lookupL(const Locale('en'));
    await pump(t);
    var written = 0;
    for (final kind in DiagramKind.values) {
      app.blocks = [];
      app.insertDiagram(kind, const Offset(160, 160));
      final b = app.blocks.firstWhere(
          (b) => b.type == BlockType.shape && FlowShape.ofBlock(b) != FlowShape.frame && FlowPart.of(b)?.isSymbol != true,
          orElse: () => app.blocks.firstWhere((b) => b.type == BlockType.shape));
      final at = app.canvas.pageToScreen(app.blockRect(b).center) +
          t.getTopLeft(find.byType(PageCanvas));
      for (final typing in [false, true]) {
        app.select(b.id, edit: typing);
        await t.pumpAndSettle();
        if (!typing && app.wholeDiagram([b]).length > 1) {
          expect(find.byKey(const ValueKey('flow-grip')), findsOneWidget, reason: '$kind');
        }
        if (typing && find.byType(EditableText).evaluate().isEmpty) continue;
        await t.tapAt(at, buttons: kSecondaryButton, kind: PointerDeviceKind.mouse);
        await t.pumpAndSettle();
        // On the words themselves, not beside them.
        if (find.byTooltip('Paste  Ctrl+V').evaluate().isNotEmpty) {
          expect(typing, isTrue, reason: '$kind');
          written++;
        }
        await t.tap(find.text(l.expSave));
        await t.pumpAndSettle();
        expect(find.text('PDF'), findsOneWidget, reason: '$kind: the menu stays');
        expect(find.byTooltip('Cut  Ctrl+X'), findsOneWidget);
        await t.tapAt(const Offset(1190, 890));
        await t.pumpAndSettle();
        expect(find.text('PDF'), findsNothing);
      }
    }
    expect(written, greaterThan(20));
  });
}
