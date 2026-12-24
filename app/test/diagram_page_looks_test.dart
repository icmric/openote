// That a diagram looks on the page as it does in its file: the page
// once spaced its letters out, so words wrapped, and stretched small icons.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/canvas/flow_view.dart';
import 'package:openote/canvas/page_canvas.dart';
import 'package:openote/diagram/diagram_file.dart';
import 'package:openote/model/diagram_plan.dart';
import 'package:openote/model/flowchart.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';

import 'support/app.dart';
import 'support/sqlite.dart';

Map<String, Object?> _el(String id, String type, List<num> at,
        [Map<String, Object?> more = const {}]) =>
    {
      'id': id, 'type': type, //
      'x': at[0], 'y': at[1], 'width': at[2], 'height': at[3],
      'strokeColor': 'transparent', 'backgroundColor': 'transparent',
      'fillStyle': 'solid', 'strokeWidth': 1, 'opacity': 100, 'roughness': 0,
      ...more,
    };

Map<String, Object?> _said(String id, String words, List<num> at,
        [Map<String, Object?> more = const {}]) =>
    _el(id, 'text', at, {
      'strokeColor': '#734512', 'text': words, 'originalText': words, //
      'fontSize': 14, 'fontFamily': 2, 'lineHeight': 1.25, 'textAlign': 'left',
      ...more,
    });

String _file(List<Object?> elements) =>
    jsonEncode({'type': 'excalidraw', 'version': 2, 'elements': elements});

List<PlanShape> _shapes(String file) =>
    (readDiagramText(file) as PlanRead).plan.shapes;

/// A card as such files have them: a frame nobody sees, a coloured outline
/// over it, a badge with an icon in it, and two sizes of words.
final _card = _file([
  _el('frame', 'rectangle', [0, 0, 280, 132]),
  _el('card', 'line', [0, 0, 280, 132], {
    'backgroundColor': '#FFF0D2', 'strokeColor': '#A56A20', //
    'points': [[0, 0], [256, 0], [280, 66], [256, 132], [0, 132], [0, 0]],
  }),
  _el('badge', 'rectangle', [16, 16, 34, 34], {'backgroundColor': '#F6D593'}),
  _el('icon', 'line', [25, 24, 15, 11], {
    'strokeColor': '#734512', 'points': [[0, 0], [5, 5], [15, -6]], //
  }),
  _said('type', 'Decision', [60, 24, 156, 17.5], {'fontFamily': 3}),
  _said('name', 'Verify quote', [16, 56, 200, 30], {'fontSize': 24}),
]);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await (FontLoader('Inter')
          ..addFont(rootBundle.load('assets/fonts/inter/Inter-Regular.ttf'))
          ..addFont(rootBundle.load('assets/fonts/inter/Inter-Bold.ttf')))
        .load();
    await (FontLoader('JetBrains Mono')
          ..addFont(rootBundle
              .load('assets/fonts/jetbrains-mono/JetBrainsMono-Regular.ttf')))
        .load();
  });

  test('words are not given to a shape that something hides', () {
    final shapes = _shapes(_card);
    final type = shapes.firstWhere((s) => s.words == 'Decision');
    expect(type.kind, FlowShape.words);
    expect(type.box!.left, closeTo(60, 1));
  });

  test('a badge over a coloured card is not put behind it', () {
    // Frames go behind everything, whatever they were over.
    final icon = _el('page', 'rectangle', [22, 20, 20, 24],
        {'backgroundColor': '#FFFFFF', 'strokeColor': '#793F30'});
    final els = (jsonDecode(_card) as Map)['elements'] as List;
    final shapes = _shapes(_file([...els, icon]));
    final badge = shapes.firstWhere((s) => s.extra?['fill'] == 'F6D593');
    expect(badge.kind, FlowShape.step);
  });

  test('draw.io: room under a line, and small letters as far apart as big', () {
    String box(String html) => '<mxGraphModel><root><mxCell id="0"/>'
        '<mxCell id="1" parent="0"/><mxCell id="a" parent="1" vertex="1" '
        'style="rounded=1;html=1;align=left;verticalAlign=top;fontSize=20;" '
        'value="${const HtmlEscape().convert(html)}"><mxGeometry x="0" y="0" '
        'width="300" height="200" as="geometry"/></mxCell></root></mxGraphModel>';
    double top(List<PlanShape> all, String w) =>
        all.firstWhere((s) => s.words.startsWith(w)).box!.top;

    var all = _shapes(box('<div style="font-size:12px">INPUT</div>'
        '<div style="font-size:20px">Idea</div>'));
    final near = top(all, 'Idea') - top(all, 'INPUT');
    all = _shapes(box('<div style="font-size:12px;margin-bottom:8px">INPUT</div>'
        '<div style="font-size:20px">Idea</div>'));
    expect(top(all, 'Idea') - top(all, 'INPUT') - near, closeTo(8, .01));

    all = _shapes(box('Big<br><font style="font-size:10px">one<br>two</font>'));
    final small = all.firstWhere((s) => s.words.startsWith('one'));
    expect(small.box!.height, closeTo(2 * 20 * 1.2, .01));
    expect(small.extra!['lineHeight'], closeTo(2.4, .01));
  });

  testWidgets('on the page every part is the size it came as', (t) async {
    if (!initSqliteForTests()) return markTestSkipped('sqlite unavailable');
    late AppState app;
    late Repository repo;
    final tmp = Directory.systemTemp.createTempSync('onote_looks_');
    addTearDown(() {
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    await t.runAsync(() async {
      repo = await Repository.openAt(tmp);
      final nb = await repo.createNotebook('Diagrams');
      app = AppState(repo)..notebookId = nb.id;
      app.reloadNodes();
      await app.selectPage(
          app.nodes.firstWhere((n) => n.kind == NodeKind.page).id);
    });
    app
      ..blocks = []
      ..insertRead(readDiagramText(_card)!, const Offset(60, 160))
      ..select(null);
    final was = {
      for (final b in app.blocks)
        if (b.type == BlockType.shape) b.id: b.h
    };
    t.view
      ..physicalSize = const Size(1000, 700)
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(testApp(Material(child: PageCanvas(state: app))));
    for (var i = 0; i < 4; i++) {
      await t.pump(const Duration(milliseconds: 300));
    }
    for (final e in find.byType(FlowShapeView).evaluate()) {
      final b = (e.widget as FlowShapeView).block;
      expect((e.renderObject! as RenderBox).size.height, closeTo(was[b.id]!, 1.01),
          reason: '${b.content}');
    }
    expect(app.blocks.any((b) => b.type == BlockType.shape && b.h! < 20), isTrue,
        reason: 'the icon is smaller than any box of words may be');
    // Drawn as it was measured, so on one line where it was on one.
    final name = t.allRenderObjects.whereType<RenderParagraph>().firstWhere(
        (p) => p.text.toPlainText().contains('Verify quote'));
    expect(name.size.height, lessThan(24 * 1.25 * 1.5));
    await t.pumpWidget(const SizedBox());
    app.cancelPendingSave();
    await t.pump(const Duration(seconds: 3));
  });
}
