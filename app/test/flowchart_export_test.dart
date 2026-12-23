// A flowchart leaves Openote as a flowchart: joined, labelled and in the right
// order, in every format that can say so.
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/export/open_export.dart';
import 'package:openote/model/block_schema.dart';
import 'package:openote/model/flowchart.dart';
import 'package:openote/model/models.dart';

Block shape(String id, String kind, String text, double x, double y) => Block(
    id: id,
    type: BlockType.shape,
    x: x,
    y: y,
    w: FlowShape.of(kind).size.width,
    h: FlowShape.of(kind).size.height,
    content: {'shape': kind, 'text': text});

Block arrow(String id, Object from, Object to,
        [Map<String, Object> more = const {}]) =>
    Block(id: id, type: BlockType.connector, x: 0, y: 0, content: {
      'from': from is String ? {'id': from} : from,
      'to': to is String ? {'id': to} : to,
      ...more,
    });

void main() {
  final chart = [
    shape('a', 'start', 'Wake up', 100, 100),
    shape('b', 'decision', 'Say "hi"?\n<now>', 100, 220),
    shape('c', 'io', '', 400, 220),
    arrow('ab', 'a', 'b'),
    arrow('bc', 'b', 'c', {'text': 'Yes', 'dash': true, 'heads': 'both'}),
    arrow('loose', 'c', {'x': 700.0, 'y': 300.0}),
  ];

  test('Mermaid carries every shape, arrow and word, and nothing in the words '
      'can break it', () {
    expect(
        flowToMermaid(chart),
        'flowchart LR\n'
        '  n1(["Wake up"])\n'
        '  n2{"Say &quot;hi&quot;?<br/>&lt;now&gt;"}\n'
        '  n3[/" "/]\n'
        '  n1 --> n2\n'
        '  n2 <-.->|"Yes"| n3\n'
        '  n3 --> x1[" "]\n');
    expect(flowToMermaid([]), isNull);
  });

  test('JSON Canvas joins the nodes, and leaves out an arrow to nowhere', () {
    final canvas = openJsonCanvasOf(chart);
    expect((canvas['nodes'] as List).map((n) => (n as Map)['id']),
        ['a', 'b', 'c']);
    final edges = canvas['edges'] as List;
    expect(edges, hasLength(2));
    expect(edges.first, {
      'id': 'ab',
      'fromNode': 'a',
      'fromSide': 'bottom',
      'fromEnd': 'none',
      'toNode': 'b',
      'toSide': 'top',
      'toEnd': 'arrow',
    });
    expect((edges.last as Map)['label'], 'Yes');
    expect((edges.last as Map)['fromEnd'], 'arrow');
  });

  test('an arrow framed for paper is where its shapes are', () {
    final framed = withFramedArrows(chart).firstWhere((b) => b.id == 'ab');
    expect(framed.y, lessThan(230));
    expect(framed.y, greaterThanOrEqualTo(140));
    expect(chart[3].y, 0, reason: 'the page itself is not touched');
  });

  test('what the schema documents is what the reader reads', () {
    for (final s in blockSchemas.where((s) => s.type == 'shape' || s.type == 'connector')) {
      final b = Block.fromJson({
        'id': 'x', 'type': s.type, 'x': 0, 'y': 0, 'w': 10,
        'content': s.example,
      });
      expect(checkBlockContent(b).errors, isEmpty);
      expect(checkBlockContent(b).warnings, isEmpty);
    }
    final kinds = blockSchemas.firstWhere((s) => s.type == 'shape').keys.first;
    for (final k in FlowShape.values) {
      expect(kinds.description, contains(k.wire));
    }
  });
}
