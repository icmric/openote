// Diagrams from other apps' files and from words, and back out again.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/services.dart' show rootBundle, FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:xml/xml.dart';

import 'package:openote/canvas/media_drop.dart';
import 'package:openote/diagram/diagram_file.dart';
import 'package:openote/diagram/drawio.dart';
import 'package:openote/diagram/mermaid.dart';
import 'package:openote/export/diagram_drawing.dart';
import 'package:openote/l10n/l10n.dart';
import 'package:openote/model/chart.dart';
import 'package:openote/model/diagram_kinds.dart';
import 'package:openote/model/diagram_layout.dart';
import 'package:openote/model/diagram_plan.dart';
import 'package:openote/model/drawing.dart';
import 'package:openote/model/flowchart.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/state/chart_ops.dart';
import 'package:openote/state/flowchart_ops.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/ui/diagram_from.dart';
import 'package:openote/ui/save_diagram.dart';

import 'support/sqlite.dart';

const _drawio = '''
<mxfile><diagram><mxGraphModel><root>
<mxCell id="0"/><mxCell id="1" parent="0"/>
<mxCell id="g" value="Server" style="swimlane;html=1;" vertex="1" parent="1"><mxGeometry x="400" y="0" width="300" height="200" as="geometry"/></mxCell>
<mxCell id="a" value="&lt;b&gt;Start&lt;/b&gt;&lt;br&gt;here" style="rounded=1;arcSize=50;html=1;fillColor=#dae8fc;strokeColor=#6c8ebf;" vertex="1" parent="1"><mxGeometry x="0" y="40" width="150" height="50" as="geometry"/></mxCell>
<UserObject id="d" label="Ready?"><mxCell style="rhombus;" vertex="1" parent="1"><mxGeometry x="200" y="20" width="120" height="90" as="geometry"/></mxCell></UserObject>
<mxCell id="s" value="Store" style="shape=cylinder3;" vertex="1" parent="g"><mxGeometry x="50" y="60" width="90" height="80" as="geometry"/></mxCell>
<mxCell id="i" value="" style="shape=mxgraph.aws4.resourceIcon;resIcon=mxgraph.aws4.lambda;" vertex="1" parent="g"><mxGeometry x="200" y="60" width="48" height="48" as="geometry"/></mxCell>
<mxCell id="e1" edge="1" source="a" target="d" style="edgeStyle=orthogonalEdgeStyle;" parent="1"><mxGeometry relative="1" as="geometry"/></mxCell>
<mxCell id="e2" edge="1" source="d" target="s" style="dashed=1;endArrow=none;startArrow=classic;" parent="1"><mxGeometry relative="1" as="geometry"/></mxCell>
<mxCell id="l" value="Yes" style="edgeLabel;" vertex="1" connectable="0" parent="e2"><mxGeometry relative="1" as="geometry"/></mxCell>
</root></mxGraphModel></diagram></mxfile>''';

DiagramPlan _plan(DiagramRead? r) => (r as PlanRead).plan;
Uint8List _bytes(String s) => Uint8List.fromList(utf8.encode(s));

String _squeezed(String xml) => base64Encode(
    ZLibCodec(raw: true).encode(utf8.encode(Uri.encodeComponent(xml))));

void main() {
  group('draw.io', () {
    test('shapes, what is in them and what joins them', () {
      final p = _plan(readDiagram(_bytes(_drawio), 'a.drawio'));
      final by = {for (final s in p.shapes) s.words: s};
      expect(by.keys, {'**Server**', '**Start**\nhere', 'Ready?', 'Store', 'Lambda'});
      expect(by['**Server**']!.kind, FlowShape.frame);
      expect(by['**Start**\nhere']!.kind, FlowShape.start);
      final start = by['**Start**\nhere']!;
      expect((start.color, start.extra!['fill']), ('6C8EBF', 'DAE8FC'));
      expect(by['Ready?']!.kind, FlowShape.decision);
      expect(by['Store']!.kind, FlowShape.data);
      // From its parent's corner, not the page's.
      expect(by['Store']!.box!.topLeft, const Offset(450, 60));

      String of(int? i) => p.shapes[i!].words;
      expect(p.arrows, hasLength(2));
      expect(of(p.arrows[0].to), 'Ready?');
      expect(p.arrows[0].route, isNull);
      // Its head was at its start, so it goes the other way.
      expect((of(p.arrows[1].from), of(p.arrows[1].to)), ('Store', 'Ready?'));
      expect(p.arrows[1].words, 'Yes');
      expect(p.arrows[1].dashed, isTrue);
    });

    test('squeezed, in an SVG and in a PNG, it is the same', () {
      final model = RegExp('<mxGraphModel.*</mxGraphModel>', dotAll: true)
          .stringMatch(_drawio)!;
      final packed = '<mxfile><diagram>${_squeezed(model)}</diagram></mxfile>';
      final svg = '<svg xmlns="x" width="1" '
          'content="${const HtmlEscape().convert(packed)}"><g/></svg>';
      for (final r in [
        readDiagram(_bytes(packed), 'a.drawio'),
        readDiagram(_bytes(svg), 'a.drawio.svg'),
        readDiagramText(model),
      ]) {
        expect(_plan(r).shapes, hasLength(5));
        expect(_plan(r).arrows, hasLength(2));
      }
    });

    test('a file that unpacks into something enormous is not read', () {
      final bomb = base64Encode(ZLibCodec(raw: true, level: 9)
          .encode(Uint8List(kDiagramMost + 1000)));
      expect(readDiagram(_bytes('<mxfile><diagram>$bomb</diagram></mxfile>'),
          'a.drawio'), isNull);
    });

    test('a table is one shape, and an arrow to a row is to it', () {
      const t = '<mxGraphModel><root><mxCell id="0"/><mxCell id="1" parent="0"/>'
          '<mxCell id="t" value="User" style="swimlane;childLayout=stackLayout;" vertex="1" parent="1"><mxGeometry width="160" height="90" as="geometry"/></mxCell>'
          '<mxCell id="r1" value="id" style="text;" vertex="1" parent="t"><mxGeometry y="30" width="160" height="30" as="geometry"/></mxCell>'
          '<mxCell id="r2" value="name" style="text;" vertex="1" parent="t"><mxGeometry y="60" width="160" height="30" as="geometry"/></mxCell>'
          '<mxCell id="b" value="Post" vertex="1" parent="1"><mxGeometry x="300" width="100" height="50" as="geometry"/></mxCell>'
          '<mxCell id="e" style="endArrow=ERoneToMany;" edge="1" source="r1" target="b" parent="1"/>'
          '</root></mxGraphModel>';
      final p = _plan(readDiagramText(t));
      expect(p.shapes.first.kind, FlowShape.entity);
      expect(p.shapes.first.words, '**User**\nid\nname');
      expect((p.arrows.single.from, p.arrows.single.to), (0, 1));
      expect(p.arrows.single.heads, 'many');
    });

    test('what is not draw.io, or is broken, is not read', () {
      for (final s in ['', '<', '<html/>', '<mxfile>', '<mxfile/>',
          '<mxfile><diagram>nonsense</diagram></mxfile>', '{}', 'null']) {
        expect(readDiagram(_bytes(s), 'a.drawio'), isNull, reason: s);
      }
    });
  });

  group('Excalidraw', () {
    String file(List<Map> elements) =>
        jsonEncode({'type': 'excalidraw', 'elements': elements, 'files': {}});
    Map box(String id, double x, double y, double w, double h,
            [String type = 'rectangle', Map more = const {}]) =>
        {'id': id, 'type': type, 'x': x, 'y': y, 'width': w, 'height': h, ...more};

    test('words over a shape are in it, and an arrow beside one is on it', () {
      final p = _plan(readDiagramText(file([
        box('a', 0, 0, 160, 60),
        box('ta', 40, 20, 80, 20, 'text', {'text': 'One', 'fontSize': 16}),
        box('b', 300, 0, 160, 60, 'ellipse'),
        box('tb', 340, 20, 80, 20, 'text', {'text': 'Two', 'containerId': 'b'}),
        box('c', 162, 30, 136, 0, 'arrow', {
          'points': [[0, 0], [136, 0]],
          'endArrowhead': 'arrow',
        }),
        box('gone', 0, 0, 9, 9, 'rectangle', {'isDeleted': true}),
      ])));
      expect([for (final s in p.shapes) (s.kind, s.words)],
          [(FlowShape.step, 'One'), (FlowShape.ellipse, 'Two')]);
      expect((p.arrows.single.from, p.arrows.single.to), (0, 1));
    });

    test('a box round others is a frame, named by what is along its top', () {
      final p = _plan(readDiagramText(file([
        box('f', 0, 0, 500, 300),
        box('n', 10, 8, 90, 20, 'text', {'text': 'Team'}),
        box('a', 50, 100, 160, 60),
        box('x', 260, 250, 90, 20, 'text', {'text': 'A note'}),
      ])));
      expect([for (final s in p.shapes) (s.kind, s.words)], [
        (FlowShape.frame, 'Team'),
        (FlowShape.step, ''),
        (FlowShape.words, 'A note'),
      ]);
    });

    test('a line, a drawing and a loose arrow keep where they are', () {
      final p = _plan(readDiagramText(file([
        box('l', 10, 10, 100, 0, 'line', {'points': [[0, 0], [100, 0]]}),
        box('d', 10, 40, 50, 50, 'freedraw', {'points': [[0, 0], [9, 9], [50, 50]]}),
        box('a', 10, 100, 80, 0, 'arrow',
            {'points': [[0, 0], [80, 0]], 'endArrowhead': 'arrow'}),
      ])));
      // A line is an outline that does not come round.
      expect(p.shapes.single.extra!['path'], isNotNull);
      expect(p.lines, hasLength(1));
      expect(p.arrows.single.start, const Offset(10, 100));
      expect(p.arrows.single.end, const Offset(90, 100));
      expect(p.placed, isTrue);
    });
  });

  group('Mermaid', () {
    DiagramPlan plan(String s) {
      final p = readMermaid(s);
      expect(p, isA<DiagramPlan>(), reason: s);
      return p! as DiagramPlan;
    }

    test('a flowchart: every shape, arrow and way of writing words', () {
      final p = plan('''
%% a note
flowchart LR
  a([Start]) --> b{"Is it <b>ready</b>?"}
  b -->|Yes| c[(Store)] & d[[Sub]]
  b -. no .-> e[/In out/]
  e == thick ==> f((Round))
  f <--> g
  g --- h["Two<br/>lines #quot;said#quot;"]; h --> my-node:::red
  classDef red fill:#c00
  style a fill:#0a0
''');
      expect([for (final s in p.shapes) (s.kind, s.words)], [
        (FlowShape.start, 'Start'),
        (FlowShape.decision, 'Is it ready?'),
        (FlowShape.data, 'Store'),
        (FlowShape.sub, 'Sub'),
        (FlowShape.io, 'In out'),
        (FlowShape.ellipse, 'Round'),
        (FlowShape.step, 'g'),
        (FlowShape.step, 'Two\nlines "said"'),
        (FlowShape.step, 'my-node'),
      ]);
      expect([for (final a in p.arrows) (a.from, a.to, a.words, a.heads, a.dashed)], [
        (0, 1, '', null, false),
        (1, 2, 'Yes', null, false),
        (1, 3, 'Yes', null, false),
        (1, 4, 'no', null, true),
        (4, 5, 'thick', null, false),
        (5, 6, '', 'both', false),
        (6, 7, '', 'none', false),
        (7, 8, '', null, false),
      ]);
      expect(p.layout, DiagramLayout.right);
      expect(p.shapes.first.extra!['fill'], '00AA00');
      expect(p.shapes.last.extra!['fill'], 'CC0000');
    });

    test('subgraphs are frames, one in another', () {
      final p = plan('graph TD\n a --> b\n subgraph One\n a\n '
          'subgraph two [The second]\n b\n end\n end\n One --> c');
      final names = [for (final s in p.shapes) s.words];
      int at(String s) => names.indexOf(s);
      expect(p.shapes[at('One')].kind, FlowShape.frame);
      expect(p.shapes[at('a')].within, at('One'));
      expect(p.shapes[at('The second')].within, at('One'));
      expect(p.shapes[at('b')].within, at('The second'));
      expect(p.shapes[at('c')].within, isNull);
    });

    test('mind maps, states, databases and classes', () {
      final mind = plan('mindmap\n  root((Middle))\n    One\n      Deep\n    Two');
      expect(mind.layout, DiagramLayout.mind);
      expect(mind.arrows, hasLength(3));

      final states = plan('stateDiagram-v2\n [*] --> Off\n Off --> On : press\n'
          ' state On {\n [*] --> Dim\n }\n On --> [*]');
      expect(states.shapes.where((s) => s.kind == FlowShape.jump), hasLength(3));
      expect(states.arrows.any((a) => a.words == 'press'), isTrue);
      expect(states.shapes.where((s) => s.kind == FlowShape.frame).single.words, 'On');

      final db = plan('erDiagram\n USER ||--o{ POST : writes\n'
          ' USER {\n int id PK "the key"\n string name\n }');
      expect(db.shapes.first.words, 'USER\nint id PK (the key)\nstring name');
      expect(db.arrows.single.heads, 'many');

      final classes = plan('classDiagram\n Animal <|-- Duck\n Animal : +int age\n'
          ' class Duck {\n <<bird>>\n +quack()\n }\n Duck "1" --> "many" Egg : lays');
      expect(classes.shapes.first.words, 'Animal\n+int age');
      expect(classes.shapes[1].words, 'Duck «bird»\n+quack()');
      // The arrow is at what it is a kind of.
      final kind = classes.arrows.first;
      expect((kind.from, kind.to), (0, 1));
      expect(kind.extra!['tips'], ['hollow', 'none']);
      expect(classes.arrows.last.words, '1 : many\nlays');
    });

    test('numbers become charts', () {
      final pie = readMermaid('pie title Pets\n "Dogs" : 30\n "Cats" : 12.5')! as PlanChart;
      expect(pie.kind, ChartKind.pie);
      expect(pie.title, 'Pets');
      expect(pie.cells.skip(1), [['Dogs', '30'], ['Cats', '12.5']]);

      final xy = readMermaid('xychart-beta\n title "Sales"\n x-axis [jan, "feb, mar"]\n'
          ' y-axis "Money" 0 --> 9\n bar [1, 2]\n line [3, 4]')! as PlanChart;
      expect(xy.kind, ChartKind.bar);
      expect(xy.cells.skip(1), [['jan', '1', '3'], ['feb, mar', '2', '4']]);

      final flow = readMermaid('sankey-beta\n A,"B, C",10\n A,D,5')! as PlanChart;
      expect(flow.cells, [['A', 'B, C', '10'], ['A', 'D', '5']]);
    });

    test('writing that is not Mermaid is left as writing', () {
      for (final s in [
        'graph the results\nand hand them in',
        'pie for lunch\nthen a walk',
        'Mindmap\nis a word',
        'flowchart',
        'mindmap ideas for tomorrow\n- one',
        'TD\nA --> B',
      ]) {
        expect(readDiagramText(s), isNull, reason: s);
      }
      // Its first line is right, and then something is not.
      expect(readMermaid('flowchart TD\n a --> '), isNull);
      expect(readMermaid('flowchart TD\n subgraph x\n a'), isNull);
      expect(readMermaid('sequenceDiagram\n A->>B'), isNotNull);
      expect(readMermaid('sequenceDiagram\n A->>B: hi\n loop x'), isNull);
    });

    test('nothing takes long, or throws, whatever it is given', () {
      final odd = [
        'flowchart TD\n${'a' * 60000}',
        'flowchart TD\n a[${'(' * 20000}',
        'flowchart TD\n${List.generate(3000, (i) => 'n$i-->n${i + 1}').join('\n')}',
        'classDiagram\n ${'A ' * 8000}',
        'erDiagram\n ${'A ' * 8000}',
        'pie\n ${'"a" ' * 8000}',
        'mindmap\n${List.generate(300, (i) => '${' ' * i}x').join('\n')}',
      ];
      final t = Stopwatch()..start();
      odd.forEach(readMermaid);
      expect(t.elapsedMilliseconds, lessThan(8000));
    });
  });

  test('frames: what is in one is in it, and nothing else is', () {
    const s = Size(100, 40);
    final at = layOutFramed({
      'a': s, 'b': s, 'c': s, 'd': s, 'f': const Size(160, 0), 'g': const Size(160, 0), //
    }, [('a', 'b'), ('b', 'c'), ('c', 'd'), ('d', 'a')], DiagramLayout.down,
        {'b': 'f', 'c': 'g', 'g': 'f'});
    bool inside(String x, String y) =>
        at[y]!.contains(at[x]!.topLeft) && at[y]!.contains(at[x]!.bottomRight);
    expect(inside('b', 'f') && inside('g', 'f') && inside('c', 'g'), isTrue);
    expect(at['a']!.overlaps(at['f']!) || at['d']!.overlaps(at['f']!), isFalse);
    expect(at['b']!.overlaps(at['g']!), isFalse);
    // Its name has room over what is in it.
    expect(at['b']!.top - at['f']!.top, greaterThan(30));
  });

  test('up and left are down and right turned over', () {
    const s = {'a': Size(100, 40), 'b': Size(100, 40)};
    final up = layOutDiagram(s, [('a', 'b')], DiagramLayout.up);
    expect(up['b']!.dy, lessThan(up['a']!.dy));
    final left = layOutDiagram(s, [('a', 'b')], DiagramLayout.left);
    expect(left['b']!.dx, lessThan(left['a']!.dx));
  });

  group('on a page', () {
    var haveSqlite = false;
    setUpAll(() async {
      haveSqlite = initSqliteForTests();
      TestWidgetsFlutterBinding.ensureInitialized();
      await (FontLoader('Inter')
            ..addFont(rootBundle.load('assets/fonts/inter/Inter-Regular.ttf')))
          .load();
    });
    late Repository repo;
    late Directory tmp;
    late AppState app;
    final l = lookupL(const Locale('en'));

    setUp(() async {
      if (!haveSqlite) return;
      AppState.syncLogEnabled = false;
      tmp = Directory.systemTemp.createTempSync('onote_diagram_file_');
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
      if (!haveSqlite) return;
      app.cancelPendingSave();
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });

    List<Block> shapes() =>
        [for (final b in app.blocks) if (b.type == BlockType.shape) b];
    List<(String, String)> joins() {
      String of(String? id) => '${app.blockById(id!)!.content['text']}';
      return [
        for (final b in app.blocks)
          if (b.type == BlockType.connector)
            (of(flowFrom(b).id), of(flowTo(b).id))
      ];
    }

    test('a dropped file is a diagram, in one step of undo', () async {
      final f = File('${tmp.path}/a.drawio')..writeAsStringSync(_drawio);
      expect(await dropFilesOntoCanvas(app, [f.path], const Offset(100, 100)), 1);
      expect(shapes(), hasLength(5));
      final frame = shapes().singleWhere(
          (b) => FlowShape.ofBlock(b) == FlowShape.frame);
      expect(shapes().every((b) => b == frame || b.z > frame.z), isTrue);
      app.undo();
      expect(app.blocks, isEmpty);
    }, skip: !initSqliteForTests());

    test('a file that cannot be read is kept as a file', () async {
      final f = File('${tmp.path}/a.drawio')..writeAsStringSync('<mxfile>');
      expect(await dropFilesOntoCanvas(app, [f.path], const Offset(100, 100)), 1);
      expect(app.blocks.single.type, BlockType.file);
    }, skip: !initSqliteForTests());

    test('Mermaid in a code box can be drawn from the menu', () {
      expect(wordsFit('flowchart TD\n a --> b'), isTrue);
      expect(wordsFit('```mermaid\ngraph TD\n a --> b\n```'), isTrue);
      expect(wordsFit('just some words'), isFalse);
    });

    test('draw.io, Excalidraw and Mermaid come back as they went', () async {
      app.insertPlan(
          const DiagramPlan([
            PlanShape(FlowShape.start, 'Go'),
            PlanShape(FlowShape.decision, 'Ready & "set" <now>?'),
            PlanShape(FlowShape.data, 'Store'),
            PlanShape(FlowShape.frame, 'Round them'),
          ], [
            PlanArrow(0, 1),
            PlanArrow(1, 2, words: 'Yes', dashed: true),
          ]),
          const Offset(100, 100));
      final of = [...app.blocks];
      final was = joins();
      for (final f in [
        DiagramFormat.drawio, DiagramFormat.excalidraw, DiagramFormat.mermaid, //
      ]) {
        final file = (await diagramAs(app, of, f, l))!;
        app.blocks.clear();
        final read = readDiagram(file, 'x.${f.ext}');
        expect(read, isNotNull, reason: f.label);
        app.insertRead(read!, const Offset(100, 100));
        expect(joins(), was, reason: f.label);
        expect({for (final b in shapes()) b.content['text']},
            {for (final b in of) if (b.type == BlockType.shape) b.content['text']},
            reason: f.label);
        expect(
            app.blocks
                .where((b) => b.type == BlockType.connector && b.content['dash'] == true),
            hasLength(1),
            reason: f.label);
        if (f == DiagramFormat.drawio) {
          expect({for (final b in shapes()) FlowShape.ofBlock(b)},
              {FlowShape.start, FlowShape.decision, FlowShape.data, FlowShape.frame});
        }
      }
    }, skip: !initSqliteForTests());

    testWidgets('a PNG and an SVG are pictures that carry the diagram', (t) async {
      await t.runAsync(() async {
        app.insertDiagram(DiagramKind.mindMap, const Offset(100, 100));
        final chart = app.insertChart(ChartKind.bar, const [['', 'n'], ['a', '1'], ['b', '2']],
            const Offset(700, 100), from: (block: 'a-table', atom: null));
        for (final f in [DiagramFormat.png, DiagramFormat.svg, DiagramFormat.pdf]) {
          final file = (await diagramAs(app, [...app.blocks], f, l))!;
          if (f == DiagramFormat.pdf) {
            expect(ascii.decode(file.sublist(0, 5)), '%PDF-');
            continue; // Only a picture: nothing opens a PDF as a diagram.
          } else if (f == DiagramFormat.svg) {
            XmlDocument.parse(utf8.decode(file)); // Throws if it is not XML.
          } else {
            final image = (await (await instantiateImageCodec(file)).getNextFrame()).image;
            expect(image.width, greaterThan(500));
          }
          final read = readDiagram(file, 'x.${f.ext}')! as BoxesRead;
          expect(read.blocks, hasLength(app.blocks.length));
          // It followed a table that is not in the file.
          expect(
              read.blocks.singleWhere((b) => b.type == BlockType.chart).content,
              isNot(contains('table')));
        }
        expect(chart.content['table'], 'a-table');
      });
    }, skip: !initSqliteForTests());

    test('only what a diagram is made of comes out of a picture', () {
      final png = base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==');
      final evil = Block(type: BlockType.text, x: 0, y: 0, content: {'text': 'x'});
      expect(readDiagram(pngCarrying(png, carriedBy([evil], (_) => null)), 'a.png'), isNull);
      expect(readDiagram(png, 'a.png'), isNull);
      expect(readDiagram(pngCarrying(png, 'not base64!'), 'a.png'), isNull);
    });

    test('moving a frame moves what is in it, and an edit undoes as one', () {
      app.insertPlan(
          const DiagramPlan([
            PlanShape(FlowShape.frame, 'Team'),
            PlanShape(FlowShape.step, 'In', within: 0),
            PlanShape(FlowShape.step, 'Out'),
          ], [PlanArrow(1, 2)]),
          const Offset(100, 100));
      Block named(String s) =>
          app.blocks.singleWhere((b) => b.content['text'] == s);
      final inside = named('In').x, outside = named('Out').x;
      app.select(named('Team').id);
      app.moveSelectedBy(40, 0);
      expect(named('In').x, inside + 40);
      expect(named('Out').x, outside);
    }, skip: !initSqliteForTests());

    test('Tidy keeps what is in a frame in it', () {
      app.insertPlan(
          const DiagramPlan([
            PlanShape(FlowShape.frame, 'Team'),
            PlanShape(FlowShape.step, 'a', within: 0),
            PlanShape(FlowShape.step, 'b', within: 0),
            PlanShape(FlowShape.step, 'c'),
          ], [PlanArrow(1, 2), PlanArrow(2, 3), PlanArrow(1, 3)]),
          const Offset(100, 100));
      Block named(String s) =>
          app.blocks.singleWhere((b) => b.content['text'] == s);
      named('b').x += 15;
      app.tidyDiagram([named('a')]);
      final has = {for (final b in inFrame(named('Team'), app.blocks)) b.content['text']};
      expect(has, {'a', 'b'});
      expect(flowRectOf(named('c')).overlaps(flowRectOf(named('Team'))), isFalse);
    }, skip: !initSqliteForTests());

    test('a picture that will not open is still there when it is saved', () async {
      app.insertPlan(
          DiagramPlan([
            PlanShape(FlowShape.words, '',
                box: const Rect.fromLTWH(0, 0, 80, 60),
                picture: (bytes: Uint8List.fromList(List.filled(40, 7)), size: const Size(80, 60))),
          ], const []),
          const Offset(100, 100));
      final d = await diagramDrawing(app, app.blocks, l);
      expect(d!.marks.whereType<PictureMark>(), isEmpty);
      expect(d.marks.whereType<PathMark>().length, greaterThanOrEqualTo(3));
    }, skip: !initSqliteForTests());

    test('what is saved is all that is joined, with its frame', () {
      app.insertPlan(
          const DiagramPlan([
            PlanShape(FlowShape.frame, 'Team'),
            PlanShape(FlowShape.step, 'a', within: 0),
            PlanShape(FlowShape.step, 'b'),
            PlanShape(FlowShape.step, 'Alone'),
          ], [PlanArrow(1, 2)]),
          const Offset(100, 100));
      app.select(app.blocks.singleWhere((b) => b.content['text'] == 'b').id);
      expect({for (final b in diagramOf(app)) b.content['text']},
          {'Team', 'a', 'b', ''});
    }, skip: !initSqliteForTests());
  });
}
