// Stepping through a diagram: which shapes it goes by, and the card that takes
// somebody along.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/canvas/diagram_walk_view.dart';
import 'package:openote/canvas/page_canvas.dart';
import 'package:openote/l10n/l10n.dart';
import 'package:openote/model/diagram_walk.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/state/flowchart_ops.dart';
import 'package:openote/store/repository.dart';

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
  });
}
