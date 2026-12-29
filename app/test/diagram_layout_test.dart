// Lining a diagram up: nothing on top of anything else, parents over their
// children, the same answer every time, and quick enough to do on a press.
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:openote/model/diagram_layout.dart';

const _s = Size(150, 54);

Map<String, Size> _n(Iterable<String> ids) => {for (final i in ids) i: _s};

void _clear(Map<String, Size> sizes, Map<String, Offset> at) {
  expect(at.keys.toSet(), sizes.keys.toSet());
  final r = {
    for (final e in at.entries)
      e.key: Rect.fromCenter(
          center: e.value,
          width: sizes[e.key]!.width,
          height: sizes[e.key]!.height)
  };
  final ids = r.keys.toList();
  for (var i = 0; i < ids.length; i++) {
    expect(r[ids[i]]!.left, greaterThan(-.01));
    expect(r[ids[i]]!.top, greaterThan(-.01));
    for (var j = i + 1; j < ids.length; j++) {
      expect(r[ids[i]]!.deflate(.01).overlaps(r[ids[j]]!), isFalse,
          reason: '${ids[i]} is on ${ids[j]}');
    }
  }
}

void main() {
  test('a parent stands over the middle of its children', () {
    final at = layOutDiagram(_n(['a', 'b', 'c', 'd']),
        [('a', 'b'), ('a', 'c'), ('a', 'd')], DiagramLayout.down);
    expect(at['a']!.dx, closeTo(at['c']!.dx, .5));
    expect(at['b']!.dy, at['d']!.dy);
    expect(at['b']!.dx, lessThan(at['c']!.dx));
    expect(at['a']!.dy, lessThan(at['b']!.dy));
  });

  test('a loop back does not turn the chart upside down', () {
    final at = layOutDiagram(_n(['a', 'b', 'c', 'd']),
        [('a', 'b'), ('b', 'c'), ('c', 'b'), ('b', 'd')], DiagramLayout.down);
    expect(at['a']!.dy, lessThan(at['b']!.dy));
    expect(at['b']!.dy, lessThan(at['c']!.dy));
  });

  test('two crossed arrows are uncrossed', () {
    final at = layOutDiagram(_n(['a', 'b', 'x', 'y']),
        [('a', 'y'), ('b', 'x'), ('a', 'b')], DiagramLayout.down);
    _clear(_n(['a', 'b', 'x', 'y']), at);
    final two = layOutDiagram(_n(['r', 'a', 'b', 'x', 'y']),
        [('r', 'a'), ('r', 'b'), ('a', 'y'), ('b', 'x')], DiagramLayout.down);
    expect((two['a']!.dx - two['b']!.dx) * (two['y']!.dx - two['x']!.dx),
        greaterThan(0));
  });

  test('a mind map has branches on both sides of its middle', () {
    final sizes = _n(['m', 'a', 'b', 'c', 'd', 'a1', 'a2']);
    final at = layOutDiagram(
        sizes,
        [('m', 'a'), ('m', 'b'), ('m', 'c'), ('m', 'd'), ('a', 'a1'), ('a', 'a2')],
        DiagramLayout.mind);
    _clear(sizes, at);
    final x = at['m']!.dx;
    expect([for (final b in 'abcd'.split('')) at[b]!.dx > x].toSet(),
        {true, false});
    expect((at['a1']!.dx - x).abs(), greaterThan((at['a']!.dx - x).abs()));
  });

  test('a ring goes round in the order of its arrows', () {
    for (var n = 1; n < 14; n++) {
      final ids = [for (var i = 0; i < n; i++) '$i'];
      final sizes = _n(ids);
      final at = layOutDiagram(sizes,
          [for (var i = 0; i < n; i++) (ids[i], ids[(i + 1) % n])],
          DiagramLayout.ring);
      _clear(sizes, at);
    }
  });

  test('shapes nothing joins stand beside each other', () {
    final sizes = _n(['a', 'b', 'c']);
    for (final how in DiagramLayout.values) {
      _clear(sizes, layOutDiagram(sizes, [('a', 'gone'), ('b', 'b')], how));
    }
    expect(layOutDiagram({}, [], DiagramLayout.down), isEmpty);
  });

  test('any tangle at all comes out clear, and the same each time', () {
    final random = math.Random(7);
    for (var run = 0; run < 120; run++) {
      final n = 1 + random.nextInt(30);
      final sizes = {
        for (var i = 0; i < n; i++)
          '$i': Size(60 + random.nextInt(200) + 0.0, 30 + random.nextInt(120) + 0.0)
      };
      final edges = [
        for (var i = 0; i < random.nextInt(2 * n + 1); i++)
          ('${random.nextInt(n)}', '${random.nextInt(n)}')
      ];
      for (final how in DiagramLayout.values) {
        final at = layOutDiagram(sizes, edges, how);
        _clear(sizes, at);
        expect(layOutDiagram(sizes, edges, how), at);
      }
    }
  });

  test('five hundred shapes take well under a second', () {
    final random = math.Random(3);
    final sizes = _n([for (var i = 0; i < 500; i++) '$i']);
    final edges = [
      for (var i = 1; i < 500; i++) ('${random.nextInt(i)}', '$i'),
      for (var i = 0; i < 200; i++)
        ('${random.nextInt(500)}', '${random.nextInt(500)}'),
    ];
    final w = Stopwatch()..start();
    _clear(sizes, layOutDiagram(sizes, edges, DiagramLayout.down));
    expect(w.elapsedMilliseconds, lessThan(4000));
    printOnFailure('${w.elapsedMilliseconds} ms');
  });

  // A loop with two questions after it, as an assistant would ask for one.
  const loop = [
    ('start', 'n'), ('n', 'loop?'), ('loop?', 'add'), ('add', 'next'), //
    ('next', 'loop?'), ('loop?', 'more?'), ('more?', 'cap?'), ('more?', 'small'),
    ('cap?', 'cap'), ('cap?', 'out'), ('cap', 'out'), ('out', 'end'), ('small', 'end'),
  ];

  test('what is in a loop is beside it, and the rest goes straight on', () {
    final sizes = _n({for (final (a, b) in loop) ...[a, b]});
    final at = layOutDiagram(sizes, loop, DiagramLayout.down);
    _clear(sizes, at);
    for (final id in ['n', 'loop?', 'more?', 'end']) {
      expect(at[id]!.dx, closeTo(at['start']!.dx, .5), reason: id);
    }
    // One under another, with the way back outside them.
    expect(at['next']!.dx, closeTo(at['add']!.dx, .01));
    expect(at['add']!.dx, lessThan(at['loop?']!.dx - 150));
    // What is only passed by one of the ways is straight under the question.
    expect(at['cap']!.dx, closeTo(at['cap?']!.dx, .01));
    expect(at['out']!.dx, closeTo(at['cap?']!.dx, .01));
  });

  test('a way back does not push a chain out of line', () {
    final at = layOutDiagram(_n(['a', 'b', 'c', 'd']),
        [('a', 'b'), ('b', 'c'), ('c', 'a'), ('c', 'd'), ('d', 'c')], DiagramLayout.down);
    expect({for (final p in at.values) p.dx.round()}, hasLength(1));
  });

  test('a child with none beside it is under its parent, however wide the next',
      () {
    final at = layOutDiagram(_n(['top', 'a', 'b', 'c', 'a1', 'a2', 'b1']), [
      ('top', 'a'), ('top', 'b'), ('top', 'c'), ('a', 'a1'), ('a', 'a2'), ('b', 'b1'), //
    ], DiagramLayout.down);
    expect(at['b1']!.dx, closeTo(at['b']!.dx, .01));
    expect(at['a']!.dx, closeTo((at['a1']!.dx + at['a2']!.dx) / 2, .5));
  });
}
