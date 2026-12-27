// Obsidian's canvases, in and out.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/diagram/diagram_file.dart';
import 'package:openote/diagram/json_canvas.dart';
import 'package:openote/diagram/loose.dart';
import 'package:openote/model/diagram_plan.dart';
import 'package:openote/model/flowchart.dart';
import 'package:openote/model/models.dart';

Map<String, Object?> _card(String id, String text, int x, int y, [Map<String, Object?> more = const {}]) =>
    {'id': id, 'type': 'text', 'text': text, 'x': x, 'y': y, 'width': 250, 'height': 60, ...more};

DiagramRead? _read(Object? canvas) => readDiagram(
    Uint8List.fromList(utf8.encode(canvas is String ? canvas : jsonEncode(canvas))), 'a.canvas');
DiagramPlan _plan(List<Object?> nodes, [List<Object?> edges = const []]) =>
    (_read({'nodes': nodes, 'edges': edges}) as PlanRead).plan;

void main() {
  test('cards, groups and what joins them', () {
    final p = _plan([
      {'id': 'g', 'type': 'group', 'x': 0, 'y': 0, 'width': 700, 'height': 300, 'label': 'All of it', 'color': '4'},
      _card('a', 'One **bold**', 20, 40),
      _card('b', 'Two', 400, 40, {'color': '#112233'}),
      _card('c', 'Three', 900, 40, {'color': '1'}),
    ], [
      {'id': 'e', 'fromNode': 'a', 'fromSide': 'right', 'toNode': 'b', 'toSide': 'left', 'label': 'then'},
      {'id': 'f', 'fromNode': 'b', 'toNode': 'c', 'toEnd': 'none'},
      {'id': 'h', 'fromNode': 'b', 'toNode': 'nobody'},
    ]);
    int of(String w) => p.shapes.indexWhere((s) => s.words == w);
    expect(p.shapes[0].kind, FlowShape.frame);
    expect(p.shapes[of('All of it')].box!.bottom, lessThanOrEqualTo(p.shapes[0].box!.top));
    final a = p.shapes[of('One **bold**')];
    expect(a.box, const Rect.fromLTWH(20, 40, 250, 60));
    expect(p.shapes[of('Two')].color, '112233');
    expect(p.shapes[of('Three')].color, 'E93147');
    expect(p.arrows, hasLength(2));
    expect((p.arrows[0].from, p.arrows[0].to), (of('One **bold**'), of('Two')));
    expect((p.arrows[0].leaves, p.arrows[0].arrives), (FlowSide.right, FlowSide.left));
    expect((p.arrows[0].words, p.arrows[0].route, p.arrows[0].heads), ('then', 'curve', null));
    expect(p.arrows[1].heads, 'none');
  });

  test('a file, a link and a picture that are not in it say what they are', () {
    final p = _plan([
      {..._card('a', '', 0, 0), 'type': 'file', 'file': 'Notes/Cell biology.md'},
      {..._card('b', '', 0, 100), 'type': 'file', 'file': 'img/cell_1.png'},
      {..._card('c', '', 0, 200), 'type': 'link', 'url': 'https://openote.org'},
      _card('d', '![[Folder/Plan.md#Part]] and ![x](https://example.com/a.png)', 0, 300),
    ]);
    expect([for (final s in p.shapes) unplain(s.words)],
        ['Cell biology', 'cell_1.png', 'https://openote.org', 'Plan.md and x']);
  });

  test('a mark with a slash before it is a letter, here and back there', () {
    final p = _plan([_card('a', r'2\*3\*4 and `a\*b` and $\{x\}$', 0, 0)]);
    final words = p.shapes.single.words;
    expect(unplain(words), r'2*3*4 and `a\*b` and $\{x\}$');
    expect(words, isNot(unplain(words)));
    for (final s in ['a*b*c', '# not a heading', '- not a list', 'x == y', '1. no']) {
      final node = canvasNodeOf(Block(
          type: BlockType.shape, x: 0, y: 0, content: {'shape': 'step', 'text': plainly(s)}));
      final back = _plan([{...node}]).shapes.single.words;
      expect(unplain(back), s);
      expect(node['text'], isNot(contains(RegExp('[\u2060\ufeff]'))));
      expect(node['text'], contains(r'\'), reason: s);
    }
  });

  test('a shape changed there is what it is there', () {
    final b = Block(type: BlockType.shape, x: 10.25, y: 20, w: 200, h: 80,
        content: {'shape': 'data', 'text': 'Store', 'color': 'orchid'});
    final node = canvasNodeOf(b, own: true);
    final same = _plan([node]).shapes.single;
    expect((same.kind, same.box!.left, same.color), (FlowShape.data, 10.25, 'orchid'));
    final moved = _plan([{...node, 'x': 500}]).shapes.single;
    expect((moved.kind, moved.box!.left, moved.color), (FlowShape.data, 500, 'orchid'));
    final said = _plan([{...node, 'text': 'Shop'}]).shapes.single;
    expect((said.kind, said.words), (FlowShape.data, 'Shop'));
    expect(said.color, isNot('orchid'));
  });

  test('it is only for a diagram that it can hold', () {
    Block shape(String id) => Block(id: id, type: BlockType.shape, x: 0, y: 0, content: {'shape': 'step'});
    Block arrow(Object to) => Block(type: BlockType.connector, x: 0, y: 0, content: {'from': {'id': 'a'}, 'to': to});
    expect(canvasHolds([shape('a'), shape('b'), arrow({'id': 'b'})]), isTrue);
    expect(canvasHolds([shape('a'), arrow({'x': 5.0, 'y': 5.0})]), isFalse);
    expect(canvasHolds([shape('a'), Block(type: BlockType.ink, x: 0, y: 0, content: {})]), isFalse);
    expect(canvasHolds([]), isFalse);
  });

  test('a file that is broken or something else is refused, and none stops it', () {
    for (final bad in ['', '{', '[]', '{}', '{"nodes":[]}', '{"nodes":{}}', '{"nodes":[{"id":"a"}]}', 'null']) {
      expect(_read(bad), isNull, reason: bad);
    }
    final dice = math.Random(3);
    const odd = <Object?>[null, -1, 1e300, 'x', <Object?>[], <String, Object?>{}, true, '9', '-1'];
    for (var i = 0; i < 500; i++) {
      Object? any(Object? v) => dice.nextInt(4) == 0 ? odd[dice.nextInt(odd.length)] : v;
      final canvas = {
        'nodes': [
          for (final id in ['a', 'b'])
            {
              for (final MapEntry(:key, :value) in {
                ..._card(id, 'W', 0, 0, {'color': '1', 'styleAttributes': {'shape': 'pill'}}),
                'openote': {'sum': 'x', 'content': {}, 'at': [1]},
              }.entries)
                key: any(value)
            }
        ],
        'edges': [
          {
            for (final MapEntry(:key, :value) in {
              'fromNode': 'a', 'toNode': dice.nextBool() ? 'a' : 'b', 'fromSide': 'top', //
              'toSide': 'bottom', 'toEnd': 'arrow', 'color': '2', 'label': 'l'
            }.entries)
              key: any(value)
          }
        ],
      };
      expect(() => readJsonCanvas(jsonEncode(canvas)), returnsNormally, reason: jsonEncode(canvas));
    }
  });
}
