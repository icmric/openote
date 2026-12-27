// That a diagram from another app looks as it did there, and that one of
// Openote's comes back from their files as it went.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/services.dart' show rootBundle, FontLoader;
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/api/diagram_report.dart';
import 'package:openote/diagram/diagram_file.dart';
import 'package:openote/diagram/mermaid.dart';
import 'package:openote/l10n/l10n.dart';
import 'package:openote/model/diagram_kinds.dart';
import 'package:openote/model/diagram_layout.dart';
import 'package:openote/model/diagram_plan.dart';
import 'package:openote/model/flow_look.dart';
import 'package:openote/model/flowchart.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/state/flowchart_ops.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/ui/save_diagram.dart';

import 'support/sqlite.dart';

String _cell(String id, String style, String value, List<num> at,
        {String parent = '1'}) =>
    '<mxCell id="$id" value="${const HtmlEscape().convert(value)}" style="$style" '
    'vertex="1" parent="$parent"><mxGeometry x="${at[0]}" y="${at[1]}" '
    'width="${at[2]}" height="${at[3]}" as="geometry"/></mxCell>';

String _drawio(String cells) => '<mxGraphModel><root><mxCell id="0"/>'
    '<mxCell id="1" parent="0"/>$cells</root></mxGraphModel>';

final _looks = _drawio([
  _cell('a', 'rounded=1;html=1;fillColor=#dae8fc;strokeColor=#6c8ebf;strokeWidth=3;'
      'dashed=1;fontColor=#990000;fontSize=18;align=left;verticalAlign=top;',
      '<b>One</b><br>two', [0, 0, 200, 100]),
  _cell('b', 'rhombus;fillColor=#fff2cc;strokeColor=none;', 'Which?', [400, 0, 160, 100]),
  _cell('c', 'swimlane;startSize=30;fillColor=#d5e8d4;strokeColor=#82b366;', 'Lane',
      [0, 300, 300, 200]),
  '<mxCell id="e" value="said" style="edgeStyle=orthogonalEdgeStyle;endArrow=ERoneToMany;'
      'startArrow=ERmandOne;strokeColor=#ff0000;exitX=1;exitY=0.25;entryX=0;entryY=0.75;" '
      'edge="1" source="a" target="b" parent="1"><mxGeometry relative="1" as="geometry">'
      '<Array as="points"><mxPoint x="300" y="60"/></Array></mxGeometry></mxCell>',
].join());

DiagramPlan _plan(DiagramRead? r) => (r as PlanRead).plan;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('draw.io: exact colours, lines, words and ends', () {
    final p = _plan(readDiagramText(_looks));
    final a = p.shapes.firstWhere((s) => s.words.startsWith('**One**'));
    expect(a.color, '6C8EBF');
    expect(a.extra, containsPair('fill', 'DAE8FC'));
    expect(a.extra, containsPair('textColor', '990000'));
    expect(a.extra, containsPair('fontSize', 18));
    expect(a.extra, containsPair('lineWidth', 3));
    expect(a.extra, containsPair('dash', true));
    expect((a.extra!['align'], a.extra!['valign']), ('left', 'top'));
    final lane = p.shapes.firstWhere((s) => s.kind == FlowShape.frame);
    expect(lane.extra!['band'], closeTo(30, 1));
    expect(lane.extra!['bandFill'], 'D5E8D4');
    final e = p.arrows.single;
    expect(e.extra!['tips'], ['onlyOne', 'oneMany']);
    expect(e.color, 'FF0000');
    expect(e.extra!['bends'], isNotNull);
  });

  test('Excalidraw: what is seen through stays seen through', () {
    final p = _plan(readDiagramText(jsonEncode({
      'type': 'excalidraw',
      'elements': [
        {
          'id': 'under', 'type': 'ellipse', 'x': 150, 'y': 40, 'width': 200, 'height': 90,
          'strokeColor': '#1971c2', 'backgroundColor': '#ffc9c9', 'fillStyle': 'solid',
          'strokeWidth': 2, 'opacity': 100,
        },
        {
          'id': 'a', 'type': 'rectangle', 'x': 0, 'y': 0, 'width': 200, 'height': 90,
          'strokeColor': '#1971c2', 'backgroundColor': '#a5d8ff', 'fillStyle': 'solid',
          'strokeWidth': 2, 'opacity': 40, 'roundness': {'type': 3},
        },
      ],
      'files': <String, Object>{},
    })));
    final s = p.shapes.last;
    expect(s.extra, containsPair('fill', 'A5D8FF'));
    expect(s.extra!['fillAlpha'], closeTo(.4, .001));
  });

  group('Mermaid', () {
    DiagramPlan plan(String s) => readMermaid(s)! as DiagramPlan;

    test('a title, its own colours, and every end', () {
      final p = plan('---\ntitle: The plan\n---\nflowchart TD\n a --o b\n b --x c\n'
          ' style a fill:#ff0,stroke:#333,stroke-width:4px\n linkStyle 0 stroke:#f00');
      expect(p.title, 'The plan');
      expect(p.shapes.first.extra, containsPair('fill', 'FFFF00'));
      expect(p.shapes.first.extra, containsPair('lineWidth', 4));
      expect(p.arrows[0].extra!['tips'], ['none', 'dot']);
      expect(p.arrows[0].color, 'FF0000');
      expect(p.arrows[1].extra!['tips'], ['none', 'cross']);
    });

    test('databases say how many at both ends', () {
      final p = plan('erDiagram\n A ||--o{ B : has\n B }|..o| C : may');
      expect(p.arrows[0].extra!['tips'], ['onlyOne', 'zeroMany']);
      expect(p.arrows[1].extra!['tips'], ['oneMany', 'zeroOne']);
      expect(p.arrows[1].dashed, isTrue);
    });
  });

  test('a line that is asked for is not in the way of the words', () {
    // Room between layers grows with what is written there.
    const s = {'a': Size(100, 40), 'b': Size(100, 40)};
    final near = layOutDiagram(s, [('a', 'b')], DiagramLayout.right);
    final far = layOutDiagram(s, [('a', 'b')], DiagramLayout.right,
        labels: const {('a', 'b'): Size(200, 20)});
    expect(near['b']!.dx - 100, lessThan(120));
    expect(far['b']!.dx - 100, greaterThan(200));
  });

  group('on a page', () {
    final have = initSqliteForTests();
    late Repository repo;
    late Directory tmp;
    late AppState app;
    final l = lookupL(const Locale('en'));
    setUpAll(() async {
      await (FontLoader('Inter')
            ..addFont(rootBundle.load('assets/fonts/inter/Inter-Regular.ttf')))
          .load();
    });
    setUp(() async {
      if (!have) return;
      AppState.syncLogEnabled = false;
      tmp = Directory.systemTemp.createTempSync('onote_diagram_looks_');
      repo = await Repository.openAt(tmp);
      final nb = await repo.createNotebook('Diagrams');
      app = AppState(repo)
        ..notebookId = nb.id
        ..spellCheckEnabled = false;
      app.reloadNodes();
      await app
          .selectPage(app.nodes.firstWhere((n) => n.kind == NodeKind.page).id);
    });
    tearDown(() {
      AppState.syncLogEnabled = true;
      if (!have) return;
      app.cancelPendingSave();
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });

    /// Everything about each box but its id, and where it is from the first.
    List<String> all() {
      final first = app.blocks.firstWhere((b) => b.type == BlockType.shape);
      final at = {
        for (final (i, b) in app.blocks.indexed) b.id: i,
      };
      Object? plain(Object? v, [Object? key]) => switch (v) {
            final Map m => {
                for (final k in m.keys.toList()..sort())
                  // Which it was put on the page with is another each time.
                  if (k != 'whole') k: k == 'id'
                      ? at[m[k]]
                      // An end's place on the page moves with the diagram.
                      : m.containsKey('id') && (k == 'x' || k == 'y')
                          ? null
                          : plain(m[k], k)
              },
            final List l => [for (final x in l) plain(x)],
            final num n => n.toStringAsFixed(1),
            _ => v,
          };
      return [
        for (final b in app.blocks)
          jsonEncode([
            b.type.name,
            if (b.type == BlockType.shape) ...[
              for (final v in [b.x - first.x, b.y - first.y, b.w, b.h ?? 0])
                (v / 2).round() * 2
            ],
            plain(b.content),
          ])
      ];
    }

    Future<void> goAndComeBack(DiagramFormat f) async {
      final file = (await diagramAs(app, [...app.blocks], f, l))!;
      app.blocks.clear();
      app.insertRead(readDiagram(file, 'x.${f.ext}')!, const Offset(60, 120));
    }

    for (final f in [DiagramFormat.drawio, DiagramFormat.excalidraw, DiagramFormat.canvas]) {
      test('${f.name}: what comes back is what went', () async {
        for (final words in [
          _looks,
          'classDiagram\n Animal <|-- Duck\n Animal : +int age\n Duck "1" --> "many" Egg : lays',
          'stateDiagram-v2\n [*] --> Off\n Off --> On : press\n On --> [*]',
          'flowchart LR\n subgraph One\n a[(Store)] -.-> b{Ready?}\n end\n b -->|Yes| c([End])\n style c fill:#0a0',
        ]) {
          app.blocks.clear();
          app.insertRead(readDiagramText(words)!, const Offset(60, 120));
          expect(formatsFor(app.blocks), contains(f));
          final was = all();
          await goAndComeBack(f);
          expect(all(), was, reason: words);
        }
      }, skip: !have);

      test('${f.name}: every diagram in the window comes back', () async {
        for (final k in DiagramKind.values) {
          app.blocks.clear();
          app.insertDiagram(k, const Offset(60, 120));
          if (!app.blocks.any((b) => b.type == BlockType.shape)) continue;
          if (!formatsFor(app.blocks).contains(f)) continue;
          final was = all();
          await goAndComeBack(f);
          expect(all(), was, reason: k.name);
        }
      }, skip: !have);
    }

    test('changed in the other app, the change is what is seen', () async {
      app.insertRead(readDiagramText(_looks)!, const Offset(60, 120));
      final of = [...app.blocks];
      Block one() => app.blocks.firstWhere(
          (b) => '${b.content['text']}'.startsWith('**One**'));

      final d = utf8.decode((await diagramAs(app, of, DiagramFormat.drawio, l))!);
      final e = utf8.decode((await diagramAs(app, of, DiagramFormat.excalidraw, l))!);
      expect(d.toLowerCase(), contains('fillcolor=#dae8fc'));
      expect(d, contains('&lt;/b>&lt;br>two'));
      app.blocks.clear();
      app.insertRead(
          readDiagram(
              Uint8List.fromList(utf8.encode(d.replaceAll(
                  RegExp('fillColor=#dae8fc', caseSensitive: false), 'fillColor=#123456'))),
              'x.drawio')!,
          const Offset(60, 120));
      expect(one().content['fill'], '123456');
      expect(FlowShape.ofBlock(one()), FlowShape.step);

      app.blocks.clear();
      app.insertRead(
          readDiagram(
              Uint8List.fromList(utf8.encode(e.replaceAll('#990000', '#123456'))),
              'x.excalidraw')!,
          const Offset(60, 120));
      expect(app.blocks.any((b) => b.content['textColor'] == '123456'), isTrue);
    }, skip: !have);

    test('a dot drawn by hand is still there', () async {
      app.insertPlan(
          const DiagramPlan([PlanShape(FlowShape.step, 'A')], [], lines: [
            (points: [Offset(5, 5), Offset(5, 5)], color: 'FF0000', width: 6),
          ]),
          const Offset(60, 120));
      expect(app.blocks.where((b) => b.type == BlockType.ink), hasLength(1));
      for (final f in [DiagramFormat.drawio, DiagramFormat.excalidraw]) {
        await goAndComeBack(f);
        expect(app.blocks.where((b) => b.type == BlockType.ink), hasLength(1),
            reason: f.name);
      }
    }, skip: !have);

    test('two arrows between the same shapes are told apart', () {
      app.insertRead(
          readDiagramText('flowchart LR\n a -->|there| b\n b -->|back| a')!,
          const Offset(60, 120));
      final scene = flowSceneOf(app.blocks);
      final at = [
        for (final b in app.blocks)
          if (b.type == BlockType.connector)
            ArrowLook.of(b).labelAt(scene.pathOf(b))
      ];
      expect((at[0] - at[1]).distance, greaterThan(16));
    }, skip: !have);

    test('words that are a shape of their own are said by the shape they are in', () {
      // More than one size of words is a shape with words over it.
      app.insertRead(
          readDiagramText(_drawio(_cell('a', 'html=1;',
                  '<font style="font-size:20px">Big</font><br>small', [0, 0, 200, 100]) +
              _cell('b', '', 'Next', [400, 0, 100, 60]) +
              '<mxCell id="e" edge="1" source="a" target="b" parent="1">'
                  '<mxGeometry relative="1" as="geometry"/></mxCell>'))!,
          const Offset(60, 120));
      expect(app.blocks.where((b) => b.type == BlockType.shape).length, greaterThan(2));
      final m = flowToMermaid(app.blocks)!;
      expect(m, contains('"Big<br/>small"'));
      expect('"'.allMatches(m).length, 4); // Two shapes, and nothing blank.
      final told = describeDiagrams(app.blocks)['diagrams']! as List;
      expect(told, hasLength(1));
      expect((told.single as Map)['problems'], isNull);
    }, skip: !have);
  });
}
