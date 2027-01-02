// Putting a diagram on a page and lining one up, and the window that offers
// them.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/l10n/l10n.dart';
import 'package:openote/model/diagram_layout.dart';
import 'package:openote/model/diagram_kinds.dart';
import 'package:openote/model/flowchart.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/state/flowchart_ops.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/ui/diagram_picker.dart';

import 'support/sqlite.dart';

void main() {
  group('on a page', () {
    var haveSqlite = false;
    setUpAll(() => haveSqlite = initSqliteForTests());

    late Repository repo;
    late Directory tmp;
    late AppState app;

    setUp(() async {
      if (!haveSqlite) return;
      AppState.syncLogEnabled = false;
      tmp = Directory.systemTemp.createTempSync('onote_diagram_');
      repo = await Repository.openAt(tmp);
      final nb = await repo.createNotebook('Diagrams');
      app = AppState(repo)..notebookId = nb.id;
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

    void on(String name, void Function() body) => test(name, () {
          if (!haveSqlite) return markTestSkipped('sqlite unavailable');
          body();
        });

    List<Block> shapes() =>
        [for (final b in app.blocks) if (b.type == BlockType.shape) b];
    List<Block> arrows() =>
        [for (final b in app.blocks) if (b.type == BlockType.connector) b];
    void expectApart() {
      final r = [for (final b in shapes()) app.blockRect(b)];
      for (var i = 0; i < r.length; i++) {
        expect(r[i].left, greaterThanOrEqualTo(0));
        expect(r[i].top, greaterThanOrEqualTo(0));
        for (var j = 0; j < i; j++) {
          expect(r[i].overlaps(r[j]), isFalse, reason: '$i on $j');
        }
      }
    }

    for (final kind in DiagramKind.values) {
      on('${kind.name} arrives whole, in one step of undo', () {
        final before = app.blocks.length;
        // Half off the page, where a click near its corner would put it.
        final first = app.insertDiagram(kind, const Offset(-60, -40));
        if (kind.isPlaced) {
          expect(app.canTidy([first]), kind == DiagramKind.logicGates,
              reason: 'where its parts are means something, but for gates');
          expect(shapes(), isNotEmpty);
          for (final b in shapes()) {
            final r = app.blockRect(b);
            expect(r.left, greaterThanOrEqualTo(0));
            expect(r.top, greaterThanOrEqualTo(0));
          }
          app.undo();
          expect(app.blocks, hasLength(before));
          return;
        }
        expect(shapes(), hasLength(kind.shapes.length));
        expect(arrows(), hasLength(kind.joins.length));
        expect(app.editingBlockId, first.id);
        expect(shapes().every((b) => b.content['text'] == ''), isTrue,
            reason: 'nothing to delete before typing');
        expectApart();
        if (kind.shapes.length > 1) {
          // Where each is from the first, as there is no saying where that is.
          Map<String, Offset> places() => {
                for (final b in shapes())
                  b.id: app.blockRect(b).center - app.blockRect(shapes().first).center
              };
          bool same(Map<String, Offset> a, Map<String, Offset> z) =>
              a.keys.every((k) => (a[k]! - z[k]!).distance < 1);
          final was = places();
          app.tidyDiagram([first]);
          final ring = kind.layout == DiagramLayout.ring;
          expect(same(was, places()), ring,
              reason: 'it arrived tidy, so it is turned the other way');
          expectApart();
          if (!ring) {
            app.tidyDiagram([shapes().first]);
            expect(same(was, places()), isTrue, reason: 'and back again');
            app.undo();
          }
          app.undo();
        }
        app.undo();
        expect(app.blocks, hasLength(before));
      });
    }

    Block shape(double x, double y, [String text = '']) => app.addBlock(Block(
        type: BlockType.shape,
        x: x,
        y: y,
        w: 160,
        h: 56,
        content: {'shape': 'step', 'text': text}));

    on('Tidy lines up the whole of the diagram, and nothing else', () {
      final a = shape(400, 300), b = shape(420, 310), c = shape(900, 700);
      final other = shape(430, 330, 'not joined');
      app
        ..connectFlow(a, FlowSide.bottom, b)
        ..connectFlow(a, FlowSide.left, c);
      final note = app.addBlock(
          Block(type: BlockType.text, x: 10, y: 10, w: 200, content: {}));
      final old = {for (final o in [other, note]) o.id: Offset(o.x, o.y)};
      final top = app.blockRect(app.blockById(b.id)!).top;
      app.tidyDiagram([c]);
      Rect r(Block x) => app.blockRect(app.blockById(x.id)!);
      expect(r(b).top, greaterThan(r(a).bottom));
      expect(r(b).center.dy, closeTo(r(c).center.dy, 1));
      expect(r(a).center.dx, closeTo((r(b).center.dx + r(c).center.dx) / 2, 1));
      for (final o in [other, note]) {
        final now = app.blockById(o.id)!;
        expect(Offset(now.x, now.y), old[o.id]);
      }
      for (final arrow in arrows()) {
        expect((flowFrom(arrow).side, flowTo(arrow).side),
            (FlowSide.bottom, FlowSide.top));
      }
      app.undo();
      expect(r(b).top, top);
    });

    // What is on the page beside a diagram, and how it comes out.
    group('Tidy and what is there already', () {
      late List<Block> three;
      Rect r(Block x) => app.blockRect(app.blockById(x.id)!);
      Rect all() => three.map(r).reduce((a, b) => a.expandToInclude(b));
      void chain() {
        three = [shape(400, 300), shape(420, 310), shape(440, 320)];
        app
          ..connectFlow(three[0], FlowSide.bottom, three[1])
          ..connectFlow(three[1], FlowSide.bottom, three[2]);
      }

      Block note(double x, double y, double w, double h, String text) =>
          app.addBlock(
              Block(type: BlockType.text, x: x, y: y, w: w, h: h, content: {
                'text': text, 'autoWidth': false, //
              }),
              exact: true);

      on('words are kept clear of, with room round them', () {
        chain();
        app.tidyDiagram([three[0]]);
        final free = all();
        app.undo();
        final n = note(free.left, free.center.dy, 300, 60,
            'These words go all of the way along the box they are in');
        app.tidyDiagram([app.blockById(three[0].id)!]);
        for (final b in three) {
          expect(r(b).inflate(14).overlaps(r(n)), isFalse);
        }
        expect((all().center - free.center).distance, lessThan(400));
        // Stays put when nothing is in the way any more: it turns instead.
        expect(all().height, greaterThan(all().width));
        app.tidyDiagram([app.blockById(three[0].id)!]);
        expect(all().width, greaterThan(all().height));
        for (final b in three) {
          expect(r(b).overlaps(r(n)), isFalse);
        }
      });

      on('the empty part of a box can be lain over', () {
        chain();
        app.tidyDiagram([three[0]]);
        final free = all();
        app.undo();
        note(free.left - 200, free.top + 20, 700, 200, 'Short');
        app
          ..addBlock(Block(type: BlockType.text, x: free.left, y: free.top, w: 200, h: 90, content: {}), exact: true)
          ..tidyDiagram([app.blockById(three[0].id)!]);
        expect(all(), free);
      });

      on('a drawing is its strokes, and an arrow over it counts', () {
        chain();
        app.tidyDiagram([three[0]]);
        final free = all();
        app.undo();
        final gap = Offset(free.center.dx, r(three[0]).bottom);
        expect(gap, isNotNull);
        // Round the diagram, so its box is over all of it.
        final loop = Rect.fromCenter(center: free.center, width: free.width + 200, height: free.height + 200);
        app.addBlock(
            Block(type: BlockType.ink, x: loop.left, y: loop.top, w: loop.width, h: loop.height, content: {
              'strokes': [
                Stroke(tool: 'pen', colorHex: 'auto', size: 2,
                    x: [loop.left, loop.right, loop.right, loop.left, loop.left],
                    y: [loop.top, loop.top, loop.bottom, loop.bottom, loop.top],
                    p: List.filled(5, .5), t: List.filled(5, 0)).toJson(),
              ]
            }),
            exact: true);
        app.tidyDiagram([app.blockById(three[0].id)!]);
        expect(all(), free);
      });

      on('with no room near by it stays about where it was', () {
        chain();
        app.tidyDiagram([three[0]]);
        final free = all();
        app.undo();
        for (var x = 0.0; x < 2400; x += 260) {
          for (var y = 160.0; y < 2400; y += 120) {
            app.addBlock(Block(type: BlockType.image, x: x, y: y, w: 230, h: 100, content: {}), exact: true);
          }
        }
        final watch = Stopwatch()..start();
        app.tidyDiagram([app.blockById(three[0].id)!]);
        expect(watch.elapsedMilliseconds, lessThan(1500));
        expect((all().center - free.center).distance, lessThan(400));
      });
    });

    on('a pinned shape stays, and nothing lands on it', () {
      final a = shape(400, 300), b = shape(100, 900), c = shape(700, 100);
      app
        ..connectFlow(a, FlowSide.bottom, b)
        ..connectFlow(b, FlowSide.bottom, c);
      final pinned = app.blockById(b.id)!..content['locked'] = true;
      final at = app.blockRect(pinned);
      app.tidyDiagram([a]);
      expect(app.blockRect(app.blockById(b.id)!), at);
      expectApart();
      final ra = app.blockRect(app.blockById(a.id)!);
      expect(ra.bottom, lessThan(at.top), reason: 'round the pinned one');
    });

    on('what is added to a mind map is lined up as part of it', () {
      final middle = app.insertDiagram(DiagramKind.mindMap, const Offset(200, 200));
      final more = app.addFlowShape(app.blockById(middle.id)!, FlowSide.right);
      expect(more!.content['layout'], 'mind');
      expect(FlowShape.ofBlock(more), FlowShape.start);
      expect(more.content['color'], 'brass', reason: 'like the last branch');
      expect(arrows().last.content['heads'], 'none');
      expect(arrows().last.content['route'], 'curve');
      app.tidyDiagram([more]);
      expectApart();
    });
  });

  group('the window', () {
    Future<AnyDiagram? Function()> open(WidgetTester t,
        {List<String> recent = const [], Size size = const Size(900, 900)}) async {
      t.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      AnyDiagram? got;
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: kOnoteLocalizations,
        supportedLocales: kOnoteLocales,
        home: Builder(
            builder: (context) => TextButton(
                onPressed: () async =>
                    got = await showDiagramPicker(context, recent: recent),
                child: const Text('open'))),
      ));
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      return () => got;
    }

    testWidgets('typing finds one, and Enter takes the first', (t) async {
      final got = await open(t);
      expect(find.text('Recent'), findsNothing);
      await t.enterText(find.byType(TextField), 'tree');
      await t.pump();
      expect(find.text('Decision tree'), findsOneWidget);
      expect(find.text('Family tree'), findsOneWidget);
      expect(find.text('Flowchart'), findsNothing);
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pumpAndSettle();
      expect(got(), DiagramKind.decisionTree);
    });

    testWidgets('the arrow keys walk the tiles and Enter picks', (t) async {
      final got = await open(t, recent: ['cycle', 'gone', 'database']);
      expect(find.text('Recent'), findsOneWidget);
      expect(find.text('Cycle'), findsNWidgets(2));
      for (final k in [
        LogicalKeyboardKey.arrowDown, // Cycle, in Recent
        LogicalKeyboardKey.arrowRight, // Database
        LogicalKeyboardKey.arrowDown, // under it: Mind map
        LogicalKeyboardKey.arrowLeft, // Flowchart
        LogicalKeyboardKey.arrowDown, // Concept map
        LogicalKeyboardKey.enter,
      ]) {
        await t.sendKeyEvent(k);
        await t.pumpAndSettle();
      }
      expect(got(), DiagramKind.conceptMap);
    });

    testWidgets('it fits a phone', (t) async {
      await open(t, size: const Size(320, 560));
      expect(t.takeException(), isNull);
    });

    test('a diagram is found by its name, in every language', () async {
      for (final locale in kOnoteLocales) {
        final l = await L.delegate.load(locale);
        final names = <String>{};
        for (final k in DiagramKind.values) {
          final (name, words) = diagramNames(l, k);
          expect(names.add(name), isTrue, reason: '$locale $name twice');
          expect(searchDiagrams(name, l).first, k, reason: '$locale $name');
          for (final w in words.split(', ')) {
            expect(searchDiagrams(w, l), contains(k), reason: '$locale $w');
          }
        }
      }
      expect(searchDiagrams('ERD', await L.delegate.load(const Locale('en'))),
          [DiagramKind.database]);
    });
  });
}
