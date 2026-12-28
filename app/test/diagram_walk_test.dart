// Stepping through a diagram: which shapes it goes by, and the card that takes
// somebody along.
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/canvas/diagram_walk_view.dart';
import 'package:openote/canvas/flow_view.dart';
import 'package:openote/canvas/page_canvas.dart';
import 'package:openote/l10n/l10n.dart';
import 'package:openote/model/diagram_walk.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/state/flowchart_ops.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/theme/onote_theme.dart';
import 'package:openote/theme/tokens.dart';

import 'support/sqlite.dart';

Block shape(String id, double x, double y, [String kind = 'step']) => Block(
    id: id,
    type: BlockType.shape,
    x: x,
    y: y,
    w: 160,
    h: 56,
    content: {'shape': kind, 'text': id});

Block arrow(String from, String to, {String text = '', String? heads}) => Block(
        id: '$from>$to',
        type: BlockType.connector,
        x: 0,
        y: 0,
        content: {
          'from': {'id': from},
          'to': {'id': to},
          'text': text,
          if (heads != null) 'heads': heads,
        });

/// Alarm, then a question; No goes to Snooze and round again, Yes to Pack.
List<Block> morning() => [
      shape('Pack', 200, 500),
      shape('Exam?', 200, 300, 'decision'),
      shape('Snooze', 500, 300),
      shape('Alarm', 200, 100, 'start'),
      arrow('Alarm', 'Exam?'),
      arrow('Exam?', 'Pack', text: '**Yes**'),
      arrow('Exam?', 'Snooze', text: 'No'),
      arrow('Snooze', 'Alarm'),
    ];

void main() {
  test('it begins at the Start, even in a loop', () {
    expect(walkStart(morning())!.id, 'Alarm');
    // No Start: the one nothing leads to, though another is higher.
    expect(
        walkStart([
          shape('b', 0, 0),
          shape('a', 0, 200),
          arrow('a', 'b'),
        ])!
            .id,
        'a');
  });

  test('a line without an arrowhead leads nowhere, and two heads lead both ways',
      () {
    final two = [shape('a', 0, 0), shape('b', 0, 200)];
    for (final h in ['none', 'many']) {
      expect(walkStart([...two, arrow('a', 'b', heads: h)]), isNull, reason: h);
    }
    final both = [...two, arrow('a', 'b', heads: 'both')];
    expect(waysOn(both, 'a').single.to.id, 'b');
    expect(waysOn(both, 'b').single.to.id, 'a');
    // An arrow let go over empty page.
    expect(waysOn([...two, arrow('a', 'gone')], 'a'), isEmpty);
  });

  test('something deleted half way takes it back to before that', () {
    final blocks = morning();
    var walk = DiagramWalk.from('p', 'Alarm');
    walk = walk.along(waysOn(blocks, 'Alarm').single);
    walk = walk.along(waysOn(blocks, 'Exam?').last);
    expect(walk.at, 'Snooze');
    expect(walk.on(blocks), same(walk));
    blocks.removeWhere((b) => b.id == 'Exam?>Snooze');
    expect(walk.on(blocks)!.at, 'Exam?');
    blocks.removeWhere((b) => b.id == 'Alarm');
    expect(walk.on(blocks), isNull);
  });

  group('on the page', () {
    var haveSqlite = false;
    setUpAll(() => haveSqlite = initSqliteForTests());
    late Repository repo;
    late Directory tmp;
    late AppState app;

    setUp(() async {
      if (!haveSqlite) return;
      AppState.syncLogEnabled = false;
      tmp = Directory.systemTemp.createTempSync('onote_walk_');
      repo = await Repository.openAt(tmp);
      final nb = await repo.createNotebook('Walk');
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

    Future<void> pump(WidgetTester t) async {
      t.view
        ..physicalSize = const Size(1000, 700)
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      app.blocks = morning();
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: kOnoteLocalizations,
        supportedLocales: kOnoteLocales,
        home: Scaffold(
            body: ListenableBuilder(
                listenable: app, builder: (_, __) => PageCanvas(state: app))),
      ));
      await t.pump();
    }

    Future<void> settle(WidgetTester t) async {
      for (var i = 0; i < 8; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
    }

    Finder card(Finder f) =>
        find.descendant(of: find.byType(DiagramWalkView), matching: f);

    testWidgets('one way on is one button, a choice is one each', (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await pump(t);
      app.select('Pack');
      await t.pump();
      await t.tap(find.byTooltip('Step through'));
      await settle(t);
      expect(app.diagramWalk.value!.at, 'Alarm', reason: 'from its Start');
      expect(app.selectedIds, isEmpty);
      expect(card(find.byType(FilledButton)), findsOneWidget);
      await t.tap(card(find.byType(FilledButton)));
      await settle(t);
      expect(app.diagramWalk.value!.at, 'Exam?');
      expect(card(find.byType(FilledButton)), findsNothing,
          reason: 'nothing is picked for anybody');
      expect(card(find.text('Yes')), findsOneWidget);
      expect(card(find.text('No')), findsOneWidget);
      // Neither do the keys pick.
      for (final k in [LogicalKeyboardKey.enter, LogicalKeyboardKey.space]) {
        await t.sendKeyEvent(k);
        await settle(t);
        expect(app.diagramWalk.value!.at, 'Exam?');
      }
      await t.tap(card(find.text('Yes')));
      await settle(t);
      expect(app.diagramWalk.value!.at, 'Pack');
      await t.tap(card(find.byTooltip('Start again')));
      await settle(t);
      expect(app.diagramWalk.value!.at, 'Alarm');
      await t.tap(card(find.byTooltip('Close (Esc)')));
      await t.pump();
      expect(card(find.byType(Material)), findsNothing);
      app.cancelPendingSave();
      await t.pump(const Duration(seconds: 1));
      app.cancelPendingSave();
    });

    testWidgets('each shape lights up in its own colour, and can be seen',
        (t) async {
      for (final dark in [false, true]) {
        late BuildContext context;
        await t.pumpWidget(MaterialApp(
            theme: onoteTheme(dark ? Brightness.dark : Brightness.light),
            home: Builder(builder: (c) {
              context = c;
              return const SizedBox();
            })));
        await t.pumpAndSettle();
        final page = context.surfaces.canvas.computeLuminance();
        Color? glow(Map<String, dynamic> c) =>
            flowGlow(context, shape('a', 0, 0)..content.addAll(c));
        for (final (look, hue) in [
          ({'color': '6C8EBF', 'fill': 'DAE8FC'}, 215),
          // Pale all through, nearly black, and coloured inside a black line.
          ({'color': 'FFF2CC', 'fill': 'FFF2CC'}, 45),
          ({'color': '001A33', 'fill': '001A33'}, 210),
          ({'color': '000000', 'fill': 'D5E8D4'}, 117),
          ({'color': 'FF0000', 'fill': 'none'}, 0),
        ]) {
          final c = glow(look)!;
          expect((HSVColor.fromColor(c).hue - hue).abs(), lessThan(4),
              reason: '$look, dark $dark');
          final v = c.computeLuminance();
          expect((math.max(v, page) + .05) / (math.min(v, page) + .05),
              greaterThan(3),
              reason: '$look, dark $dark');
        }
        for (final c in [
          {'color': '000000', 'fill': 'FFFFFF'},
          {'color': '888888', 'fill': 'none'},
          <String, dynamic>{},
        ]) {
          expect(glow(c), isNull, reason: '$c');
        }
      }
    });

    testWidgets('one with sums in it is run', (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await pump(t);
      String words(String id) => switch (id) {
            'Alarm' => 'Start',
            'ask' => 'Input n',
            'Exam?' => 'n > 5?',
            'Pack' => 'Print "big"',
            _ => 'Print n',
          };
      app.blocks = [
        ...morning().where((b) => b.id != 'Alarm>Exam?' && b.id != 'Snooze>Alarm'),
        shape('ask', 200, 200, 'io'),
        arrow('Alarm', 'ask'),
        arrow('ask', 'Exam?'),
      ];
      for (final b in app.blocks) {
        if (b.type == BlockType.shape) b.content['text'] = words(b.id);
      }
      app.select('Pack');
      await t.pump();
      expect(find.byTooltip('Step through'), findsNothing);
      await t.tap(find.byTooltip('Run'));
      await settle(t);
      await t.tap(card(find.byTooltip('Run to the end')));
      await settle(t);
      expect(app.diagramWalk.value!.at, 'ask', reason: 'it needs an answer');
      await t.enterText(card(find.byType(TextField)), '9');
      await t.testTextInput.receiveAction(TextInputAction.done);
      await settle(t);
      expect(app.diagramWalk.value!.at, 'Exam?');
      // Worked out, so there is one way and it says which.
      expect(card(find.text('Yes')), findsOneWidget);
      expect(card(find.text('No')), findsNothing);
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await settle(t);
      expect(app.diagramWalk.value!.at, 'Pack');
      expect(card(find.text('big')), findsOneWidget);

      // Its code goes on the page, and one undo takes it off again.
      await t.tap(card(find.byTooltip('Code')));
      await settle(t);
      await t.tap(card(find.byTooltip('Add to page')));
      await settle(t);
      expect(app.diagramWalk.value, isNull);
      final code = app.blocks.singleWhere((b) => b.type == BlockType.code);
      expect(code.content['language'], 'python');
      expect(code.content['source'], contains('if n > 5:\n    print("big")\nelse:'));
      expect(code.x, greaterThan(660), reason: 'clear of the diagram');
      app.undo();
      expect(app.blocks.where((b) => b.type == BlockType.code), isEmpty);
      app.cancelPendingSave();
      await t.pump(const Duration(seconds: 1));
      app.cancelPendingSave();
    });

    testWidgets('the keys go on, back, and between the choices', (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await pump(t);
      app.walkDiagram([app.blockById('Alarm')!]);
      await settle(t);
      Future<void> key(LogicalKeyboardKey k, String at) async {
        await t.sendKeyEvent(k);
        await settle(t);
        expect(app.diagramWalk.value!.at, at, reason: k.keyLabel);
      }

      await key(LogicalKeyboardKey.arrowRight, 'Exam?');
      await key(LogicalKeyboardKey.backspace, 'Alarm');
      await key(LogicalKeyboardKey.enter, 'Exam?');
      await key(LogicalKeyboardKey.tab, 'Exam?');
      app.diagramWalk.value = app.diagramWalk.value!
          .along(waysOn(app.blocks, 'Exam?').last);
      await settle(t);
      await key(LogicalKeyboardKey.arrowLeft, 'Exam?');
      app.blocks.removeWhere((b) => b.id == 'Alarm');
      app.updateBlock(app.blockById('Pack')!);
      await settle(t);
      expect(app.diagramWalk.value, isNull, reason: 'where it began is gone');
      app.cancelPendingSave();
      await t.pump(const Duration(seconds: 1));
      app.cancelPendingSave();
    });

    testWidgets('at a split the arrow keys go the way the arrow does', (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await pump(t);
      Block end(Block a, String side) => a
        ..content['from'] = {...a.content['from'] as Map, 'side': side};
      app.blocks = [
        shape('top', 400, 100, 'start'),
        shape('ask', 400, 220, 'decision'),
        shape('right', 700, 220),
        shape('a', 200, 450),
        shape('b', 400, 450),
        shape('c', 600, 450),
        arrow('top', 'ask'),
        end(arrow('ask', 'right'), 'right'),
        // All three out of its foot.
        end(arrow('ask', 'a'), 'bottom'),
        end(arrow('ask', 'b'), 'bottom'),
        end(arrow('ask', 'c'), 'bottom'),
      ];
      app.walkDiagram([app.blockById('top')!]);
      await settle(t);
      const up = LogicalKeyboardKey.arrowUp, down = LogicalKeyboardKey.arrowDown;
      const left = LogicalKeyboardKey.arrowLeft;
      const right = LogicalKeyboardKey.arrowRight;
      Future<void> keys(List<LogicalKeyboardKey> all, String at) async {
        app.diagramWalk.value = DiagramWalk.from(app.pageId!, 'top')
            .along(waysOn(app.blocks, 'top').single);
        await settle(t);
        for (final k in all) {
          await t.sendKeyEvent(k);
          await settle(t);
        }
        expect(app.diagramWalk.value!.at, at,
            reason: '${[for (final k in all) k.keyLabel]}');
      }

      await keys([right], 'right');
      await keys([up], 'top');
      // Only one of them is to the left.
      await keys([left], 'a');
      // Three go down: it asks, the straightest first.
      await keys([down], 'ask');
      await keys([down, down], 'b');
      await keys([down, LogicalKeyboardKey.enter], 'b');
      await keys([down, left], 'ask');
      await keys([down, left, down], 'a');
      await keys([down, right, down], 'c');
      await keys([down, right, left, left, left, down], 'a');
      await keys([down, right, right], 'right');
      await keys([down, up], 'top');
      app.cancelPendingSave();
      await t.pump(const Duration(seconds: 1));
      app.cancelPendingSave();
    });
  });
}
