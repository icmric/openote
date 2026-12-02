// The JSON Canvas projection of a graph and a substitute block: a separate
// switch from the Markdown exporter's (`markdown_export_test.dart`), so
// covering one does not cover the other.
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/export/open_export.dart';
import 'package:openote/model/models.dart';

void main() {
  group('the JSON Canvas projection', () {
    test('a graph becomes a text node carrying its equation', () {
      final canvas = openJsonCanvasOf([
        Block(id: 'g1', type: BlockType.graph, x: 10, y: 20, w: 300, h: 200,
            content: {'latex': 'y=3x+10'}),
      ]);
      final nodes = canvas['nodes'] as List;
      expect(nodes, hasLength(1));
      final node = nodes.single as Map;
      expect(node['type'], 'text');
      expect(node['text'], contains('y=3x+10'));
      expect(node['x'], 10);
      expect(node['y'], 20);
    });

    test('a substitute block becomes a text node with the worked-out result',
        () {
      final canvas = openJsonCanvasOf([
        Block(id: 's1', type: BlockType.substitute, x: 0, y: 0, w: 260,
            content: {'latex': 'y=3x+10', 'value': '2'}),
      ]);
      final node = (canvas['nodes'] as List).single as Map;
      expect(node['type'], 'text');
      expect(node['text'], contains('y=3x+10'));
      expect(node['text'], contains('x = 2'));
    });

    test('every node keeps its own id, so an edge could still name it', () {
      final canvas = openJsonCanvasOf([
        Block(id: 'g1', type: BlockType.graph, x: 0, y: 0, w: 300, h: 200,
            content: {'latex': 'y=x'}),
        Block(id: 's1', type: BlockType.substitute, x: 0, y: 300, w: 260,
            content: {'latex': 'y=x', 'value': '1'}),
      ]);
      final ids = (canvas['nodes'] as List)
          .map((n) => (n as Map)['id'])
          .toSet();
      expect(ids, {'g1', 's1'});
    });
  });
}
