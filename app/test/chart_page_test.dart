// A chart on the page: following a table, letting go of it, and being made
// from what was right-clicked.
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/canvas/drawing_view.dart';
import 'package:openote/canvas/page_canvas.dart';
import 'package:openote/editor/chart_block_view.dart';
import 'package:openote/editor/inline_table.dart';
import 'package:openote/export/pdf_vector_export.dart';
import 'package:openote/l10n/l10n.dart';
import 'package:openote/model/chart.dart';
import 'package:openote/model/diagram_kinds.dart';
import 'package:openote/model/inline_atom.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/state/chart_ops.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/ui/diagram_picker.dart';

import 'support/sqlite.dart';

const _marks = [
  ['', 'Score'],
  ['Maths', '82'],
  ['Physics', '74'],
];

/// A paragraph with the table [id] in it.
Block _box(String block, String id, [List<List<String>> cells = _marks]) {
  final atom = InlineAtom(id: id, type: 'table', content: {
    'cells': [for (final r in cells) [...r]]
  });
  return Block(
      id: block, type: BlockType.text, x: 60, y: 80, w: 320, content: {
    'text': 'Results\n\n${atom.reference('table')}\n',
    'autoWidth': false,
    'atoms': {id: atom.toJson()},
  });
}

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());
  late Repository repo;
  late Directory tmp;
  late AppState app;

  setUp(() async {
    if (!haveSqlite) return;
    AppState.syncLogEnabled = false;
    tmp = Directory.systemTemp.createTempSync('onote_chart_');
    repo = await Repository.openAt(tmp);
    final nb = await repo.createNotebook('Charts');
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

  void on(String name, void Function() body) => test(name, () {
        if (!haveSqlite) return markTestSkipped('sqlite unavailable');
        body();
      });

  void write(String block, String id, List<List<String>> cells) {
    final b = app.blockById(block)!;
    final a = InlineAtom.allIn(b.content)[id]!;
    InlineAtom.putIn(b.content, a.copyWith(content: {...a.content, 'cells': cells}));
    app.updateBlock(b);
  }

  Block chart() =>
      app.blocks.singleWhere((b) => b.type == BlockType.chart);
  Block follow() {
    app.blocks = [_box('box', 't1')];
    return app.insertChart(ChartKind.bar, _marks, const Offset(420, 80),
        from: (block: 'box', atom: 't1'));
  }

  on('it follows its table: a number changed, a row added, a column gone', () {
    follow();
    write('box', 't1', const [['', 'Score'], ['Maths', '95'], ['Physics', '74']]);
    expect(chartData(chart()).series.single.values, [95, 74]);
    write('box', 't1',
        const [['', 'Score'], ['Maths', '95'], ['Physics', '74'], ['Art', '88']]);
    expect(chartData(chart()).labels, ['Maths', 'Physics', 'Art']);
    write('box', 't1', const [['Score'], ['95'], ['74'], ['88']]);
    expect(chartData(chart()).series.single.values, [95, 74, 88]);
  });

  on('with the table deleted it is what it was, and undo joins them again', () {
    follow();
    app.select('box');
    app.removeSelected();
    expect(app.blocks.single.type, BlockType.chart);
    expect(app.tableOf(chart()), isNull);
    expect(chartData(chart()).series.single.values, [82, 74]);
    app.undo();
    write('box', 't1', const [['', 'Score'], ['Maths', '1']]);
    expect(chartData(chart()).series.single.values, [1]);
  });

  on('separated, it does not change with the table', () {
    app.separateChart(follow());
    write('box', 't1', const [['', 'Score'], ['Maths', '1']]);
    expect(chartData(chart()).series.single.values, [82, 74]);
  });

  on('it finds its table in the box the table was moved to', () {
    follow();
    app.blocks
      ..removeWhere((b) => b.id == 'box')
      ..add(_box('other', 't1'));
    write('other', 't1', const [['', 'Score'], ['Maths', '3']]);
    expect(chartData(chart()).series.single.values, [3]);
  });

  on('it follows a table box, and the paragraph that becomes', () {
    app.blocks = [
      Block(id: 'old', type: BlockType.table, x: 0, y: 0, w: 300,
          content: {'cells': [for (final r in _marks) [...r]]})
    ];
    app.insertChart(ChartKind.pie, _marks, const Offset(400, 0),
        from: (block: 'old', atom: null));
    app.blockById('old')!.content['cells'] = [['a', '5'], ['b', '6']];
    app.markDirty();
    expect(chartData(chart()).labels, ['a', 'b']);
    app.convertOpenPageTables();
    expect(app.blockById('old')!.type, BlockType.text);
    write('old', InlineAtom.allIn(app.blockById('old')!.content).keys.single,
        const [['a', '7'], ['b', '6']]);
    expect(chartData(chart()).series.single.values, [7, 6]);
  });

  on('copied with its table, the copy follows the copy', () {
    follow();
    app.selectMany({'box', chart().id});
    app.copySelectedBlocks();
    app.pasteBlocks();
    final charts = [for (final b in app.blocks) if (b.type == BlockType.chart) b];
    expect(charts, hasLength(2));
    final copy = charts.last;
    final table = app.tableOf(copy)!.$1;
    expect(table.id, isNot('box'));
    write('box', 't1', const [['', 'Score'], ['Maths', '1']]);
    expect(chartData(charts.first).series.single.values, [1]);
    expect(chartData(copy).series.single.values, [82, 74]);
  });

  on('it survives being saved', () {
    follow();
    final back = Block.fromJson(chart().toJson());
    expect(back.type, BlockType.chart);
    expect(back.content, chart().content);
  });

  testWidgets('a PDF of every kind is made', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    app.blocks = [
      for (final (i, k) in ChartKind.values.indexed)
        Block(type: BlockType.chart, x: 0, y: i * 300, w: 400, h: 280, content: {
          'kind': k.name,
          'title': 'Chart $i',
          'cells': chartStarter(
              k, (n) => String.fromCharCode(64 + n), (n) => 'Series $n'),
        })
    ];
    final bytes = await t.runAsync(() => buildPagePdf(app, app.pageId!, title: 'Charts'));
    expect(bytes!.length, greaterThan(5000));
  });

  // ── By hand ────────────────────────────────────────────────────────────

  Future<void> pump(WidgetTester t) async {
    t.view
      ..physicalSize = const Size(1200, 900)
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: kOnoteLocalizations,
      supportedLocales: kOnoteLocales,
      home: Scaffold(
          body: ListenableBuilder(
              listenable: app, builder: (_, __) => PageCanvas(state: app))),
    ));
    await t.pumpAndSettle();
  }

  Future<void> rightClick(WidgetTester t, Finder f) async {
    await t.tap(f, buttons: kSecondaryButton);
    await t.pumpAndSettle();
  }

  Future<void> leave(WidgetTester t) async {
    app.select(null);
    await t.pumpWidget(const SizedBox());
    app.cancelPendingSave();
    await t.pump(const Duration(seconds: 2));
  }

  testWidgets('a bar pulled changes the table it follows, in one step', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    follow();
    // Another just like it, which it does not follow.
    app.blocks.add(_box('twin', 't9')..y = 400);
    await pump(t);
    final c = chart();
    final at = app.canvas.pageToScreen(Offset(c.x, c.y)) +
        t.getTopLeft(find.byType(PageCanvas));
    final d = chartDrawing(c, Size(c.w, c.h!), lookupL(const Locale('en')));
    app.select(c.id);
    await t.pumpAndSettle();
    final shown = t.getTopLeft(find.byType(DrawingView));
    expect((shown - at).distance, lessThan(30));
    final g = await t.startGesture(shown + d.grips.first.at,
        kind: PointerDeviceKind.mouse);
    for (var i = 0; i < 6; i++) {
      await g.moveBy(const Offset(0, 10));
      await t.pump();
    }
    await g.up();
    await t.pumpAndSettle();
    final now = chartData(chart()).series.single.values;
    expect(now[0], inExclusiveRange(20, 70));
    expect(now[1], 74);
    double? said(String box) => ChartData.of(tablesIn(app.blockById(box)!.content).single.cells)
        .series.single.values.first;
    expect(said('box'), now[0]);
    expect(said('twin'), 82);
    expect((chart().x, chart().y), (c.x, c.y), reason: 'it was not moved');
    app.undo();
    expect(chartData(chart()).series.single.values.first, 82);
    expect(said('box'), 82);
    await leave(t);
  });

  testWidgets('a bar has its own colour from a right click', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    app.blocks = [];
    app.insertChart(ChartKind.bar, _marks, const Offset(80, 80));
    await pump(t);
    final at = t.getTopLeft(find.byType(DrawingView));
    final d = chartDrawing(chart(), t.getSize(find.byType(DrawingView)), lookupL(const Locale('en')));
    await t.tapAt(at + d.parts.last.area.getBounds().center, buttons: kSecondaryButton);
    await t.pumpAndSettle();
    expect(find.text('Physics'), findsOneWidget);
    await t.tap(find.byTooltip('Rose'));
    await t.pumpAndSettle();
    expect(partColours(chart().content), {'Physics': 'rose'});
    expect(chart().content['color'], isNull);
    await leave(t);
  });

  testWidgets('right-click a table, Diagram, Pie', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    app.blocks = [
      _box('box', 't1'),
    ];
    await pump(t);
    await rightClick(t, find.text('Physics'));
    await t.tap(find.text('Diagram'));
    await t.pumpAndSettle();
    // Only what fits.
    expect(find.text('Pie'), findsOneWidget);
    expect(find.text('Flowchart'), findsNothing);
    expect(find.text('Stacked'), findsNothing);
    await t.tap(find.text('Pie'));
    await t.pumpAndSettle();
    expect(chart().content['kind'], 'pie');
    expect(chart().content['table'], 'box');
    expect(chart().content['atom'], 't1');
    expect(chart().x, greaterThan(380));
    expect(find.byType(DrawingView), findsOneWidget);
    await leave(t);
  });

  testWidgets('from inside a cell too, and never for words alone', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    app.blocks = [_box('box', 't1')];
    app.select('box', edit: true);
    await pump(t);
    await t.tap(find.text('Physics'));
    await t.pumpAndSettle();
    await rightClick(t, find.text('Physics'));
    expect(find.text('Diagram'), findsOneWidget);
    await t.tapAt(const Offset(1100, 800));
    await t.pumpAndSettle();
    app.blocks = [
      _box('box', 't2', const [['Term', 'Meaning'], ['ATP', 'energy']])
    ];
    app.select(null);
    await t.pumpAndSettle();
    await rightClick(t, find.text('ATP'));
    expect(find.byTooltip('Duplicate  Ctrl+D'), findsOneWidget);
    expect(find.text('Diagram'), findsNothing);
    await t.tapAt(const Offset(1100, 800));
    await t.pumpAndSettle();
    await leave(t);
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets('a list becomes a mind map', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    app.blocks = [
      Block(id: 'l', type: BlockType.text, x: 60, y: 60, w: 240, content: {
        'text': '- Plants\n  - Roots\n  - Leaves',
        'autoWidth': false,
      })
    ];
    await pump(t);
    await rightClick(t, find.textContaining('Roots', findRichText: true).last);
    await t.tap(find.text('Diagram'));
    await t.pumpAndSettle();
    expect(find.text('Pie'), findsNothing);
    await t.tap(find.text('Mind map'));
    await t.pumpAndSettle();
    expect([
      for (final b in app.blocks)
        if (b.type == BlockType.shape) b.content['text']
    ], ['Plants', 'Roots', 'Leaves']);
    app.undo();
    expect(app.blocks, hasLength(1));
    await leave(t);
  });

  testWidgets('its own numbers are typed under it', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    app.blocks = [];
    app.insertChart(ChartKind.bar, _marks, const Offset(100, 100));
    await pump(t);
    expect(find.byType(InlineTable), findsNothing);
    await t.tap(find.byType(DrawingView));
    await t.pumpAndSettle();
    expect(find.byType(InlineTable), findsOneWidget);
    await t.enterText(find.widgetWithText(TextField, '82'), '20');
    await t.enterText(find.byType(TextField).first, 'Term 2');
    await t.pumpAndSettle();
    expect(chartData(chart()).series.single.values, [20, 74]);
    expect(chart().content['title'], 'Term 2');
    // A click away puts them away.
    await t.tapAt(const Offset(1000, 850));
    await t.pumpAndSettle();
    expect(find.byType(InlineTable), findsNothing);
    await leave(t);
  });

  testWidgets('the window finds every chart by every word for it', (t) async {
    for (final locale in kOnoteLocales) {
      final l = await L.delegate.load(locale);
      for (final k in ChartKind.values) {
        final (name, words) = diagramNames(l, k);
        expect(searchDiagrams(name, l), contains(k), reason: '$locale $name');
        for (final w in words.split(RegExp('[,、，]'))) {
          expect(searchDiagrams(w, l), contains(k), reason: '$locale $w');
        }
      }
    }
    expect(allDiagrams, hasLength(DiagramKind.values.length + ChartKind.values.length));
  });
}
