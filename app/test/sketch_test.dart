// **Reading a rough drawing as a shape** (`lib/ink/sketch.dart`).
//
// Each shape is drawn here the way a hand draws it: a slow wobble, uneven
// spacing, corners a little round, and ends that miss or cross. The limits were
// set against some 30,000 public mouse sketches (Google's Quick, Draw!), which
// are not in the repository. What matters as much as reading a shape is
// leaving everything else alone, so the letters are here too.

import 'dart:math' as math;
import 'dart:ui' show Offset;

import 'package:flutter_test/flutter_test.dart';
import 'package:openote/ink/sketch.dart';

/// [path] as somebody would draw it, a different way for each [seed].
List<Offset> byHand(List<Offset> path, int seed, {double wobble = 1.6}) {
  final rnd = math.Random(seed);
  final a = rnd.nextDouble() * 6, b = rnd.nextDouble() * 6;
  final out = <Offset>[];
  var gone = 0.0;
  for (var i = 1; i < path.length; i++) {
    final d = path[i] - path[i - 1];
    final n = math.max(2, (d.distance / (3 + rnd.nextDouble() * 4)).round());
    for (var k = i == 1 ? 0 : 1; k <= n; k++) {
      final p = path[i - 1] + d * (k / n);
      final s = (gone + d.distance * k / n) / 38;
      out.add(p +
          Offset(math.sin(s + a), math.cos(s * 1.3 + b)) * wobble +
          Offset(rnd.nextDouble() - .5, rnd.nextDouble() - .5));
    }
    gone += d.distance;
  }
  return out;
}

List<Offset> round(Offset c, double rx, double ry,
        {double turn = 0, double from = 0, double by = 2 * math.pi}) =>
    [
      for (var i = 0; i <= 40; i++)
        () {
          final t = from + by * i / 40;
          final p = Offset(rx * math.cos(t), ry * math.sin(t));
          return c +
              Offset(p.dx * math.cos(turn) - p.dy * math.sin(turn),
                  p.dx * math.sin(turn) + p.dy * math.cos(turn));
        }()
    ];

List<Offset> corners(int n, double r, {double from = -math.pi / 2}) => [
      for (var i = 0; i <= n; i++)
        Offset(200 + r * math.cos(from + i * 2 * math.pi / n),
            200 + r * math.sin(from + i * 2 * math.pi / n))
    ];

const box = [
  Offset(100, 100), Offset(260, 104), Offset(257, 200), //
  Offset(98, 198), Offset(102, 103),
];

void main() {
  void reads(String what, List<Offset> path, SketchKind kind,
      [void Function(SketchShape s)? and]) {
    test('reads $what, however it is wobbled', () {
      for (var seed = 0; seed < 40; seed++) {
        for (final p in [path, path.reversed.toList()]) {
          if (kind == SketchKind.arrow && !identical(p, path)) continue;
          final s = readStroke(byHand(p, seed));
          expect(s?.kind, kind, reason: '$what, seed $seed');
          and?.call(s!);
        }
      }
    });
  }

  reads('a line', const [Offset(50, 60), Offset(260, 180)], SketchKind.line);
  reads('a nearly level line', const [Offset(50, 100), Offset(260, 104)],
      SketchKind.line, (s) {
    expect(s.corners.first.dy, s.corners.last.dy, reason: 'made level');
  });
  reads(
      'an arrow drawn without lifting',
      const [
        Offset(50, 100), Offset(220, 130), Offset(196, 106), //
        Offset(220, 130), Offset(190, 144),
      ],
      SketchKind.arrow, (s) {
    expect((s.corners.first - const Offset(50, 100)).distance, lessThan(8));
    expect((s.corners.last - const Offset(220, 130)).distance, lessThan(8));
  });
  reads(
      'an arrow whose head is one stroke across the tip',
      const [
        Offset(50, 100), Offset(220, 100), Offset(195, 82), //
        Offset(222, 101), Offset(196, 120),
      ],
      SketchKind.arrow);
  reads('a circle', round(const Offset(200, 200), 60, 57), SketchKind.ellipse,
      (s) {
    expect(s.rx, s.ry, reason: 'nearly round is round');
    expect(s.rx, closeTo(58.5, 5));
  });
  reads('a circle that is not quite closed',
      round(const Offset(200, 200), 60, 60, from: 1, by: 5.8), SketchKind.ellipse);
  reads('a circle drawn past its start',
      round(const Offset(200, 200), 60, 60, by: 6.9), SketchKind.ellipse);
  reads('an oval', round(const Offset(200, 200), 100, 50), SketchKind.ellipse,
      (s) {
    expect(s.angle, 0);
    expect(s.upright, isTrue);
  });
  reads('a leaning oval', round(const Offset(200, 200), 100, 45, turn: .7),
      SketchKind.ellipse, (s) => expect(s.angle, closeTo(.7, .12)));
  reads('a box', box, SketchKind.rectangle, (s) {
    expect(s.upright, isTrue);
    expect(s.bounds.width, closeTo(159, 8));
    expect(s.bounds.height, closeTo(96, 8));
    expect(s.corners[0].dy, closeTo(s.corners[1].dy, .001));
  });
  reads('a nearly square box is square', const [
    Offset(100, 100), Offset(204, 100), Offset(204, 200), //
    Offset(100, 200), Offset(100, 100),
  ], SketchKind.rectangle, (s) {
    expect(s.bounds.width, closeTo(s.bounds.height, .001));
  });
  reads('a turned box', const [
    Offset(100, 100), Offset(240, 180), Offset(200, 250), //
    Offset(60, 170), Offset(100, 100),
  ], SketchKind.rectangle, (s) => expect(s.upright, isFalse));
  reads('a diamond', const [
    Offset(200, 100), Offset(290, 160), Offset(200, 220), //
    Offset(110, 160), Offset(200, 100),
  ], SketchKind.diamond);
  reads('a triangle', const [
    Offset(200, 80), Offset(270, 200), Offset(125, 203), Offset(200, 80), //
  ], SketchKind.triangle, (s) {
    final low = [...s.corners]..sort((a, b) => b.dy.compareTo(a.dy));
    expect(low[0].dy, closeTo(low[1].dy, .001), reason: 'its base is level');
  });
  reads('a leaning four-sided shape', const [
    Offset(150, 100), Offset(290, 100), Offset(220, 190), //
    Offset(80, 190), Offset(150, 100),
  ], SketchKind.polygon, (s) => expect(s.corners.length, 4));
  reads('an L', const [
    Offset(100, 100), Offset(160, 100), Offset(160, 200), Offset(260, 200), //
    Offset(260, 260), Offset(100, 260), Offset(100, 100),
  ], SketchKind.polygon, (s) => expect(s.corners.length, 6));
  for (final n in [5, 6, 8]) {
    reads('a shape with $n sides', corners(n, 90), SketchKind.polygon, (s) {
      expect(s.corners.length, n);
      final side = (s.corners[1] - s.corners[0]).distance;
      for (var i = 1; i < n; i++) {
        expect((s.corners[(i + 1) % n] - s.corners[i]).distance,
            closeTo(side, .01),
            reason: 'nearly regular is made regular');
      }
    });
  }

  test('a rounded box is a box, and a squarish ring is a ring', () {
    List<Offset> squircle(double power) => [
          for (var i = 0; i <= 60; i++)
            () {
              final t = 2 * math.pi * i / 60;
              double f(double v) =>
                  v.sign * math.pow(v.abs(), 2 / power).toDouble();
              return Offset(
                  200 + 80 * f(math.cos(t)), 200 + 60 * f(math.sin(t)));
            }()
        ];
    expect(readStroke(squircle(2.2))?.kind, SketchKind.ellipse);
    expect(readStroke(squircle(8))?.kind, SketchKind.rectangle);
  });

  final letters = <String, List<Offset>>{
    'C': round(const Offset(200, 200), 40, 50, from: -.9, by: -4.4),
    'S': [
      ...round(const Offset(200, 175), 25, 25, from: -.4, by: -3.8),
      ...round(const Offset(200, 225), 25, 25, from: -1.6, by: 4),
    ],
    'U': const [
      Offset(100, 100), Offset(102, 170), Offset(120, 190), //
      Offset(145, 185), Offset(155, 165), Offset(155, 100),
    ],
    'L': const [Offset(100, 100), Offset(100, 200), Offset(160, 200)],
    'V': const [Offset(100, 100), Offset(130, 200), Offset(160, 100)],
    'M': const [
      Offset(100, 200), Offset(105, 100), Offset(140, 160), //
      Offset(175, 100), Offset(180, 200),
    ],
    '8': [
      ...round(const Offset(200, 170), 25, 25, from: 1.57, by: -6.28),
      ...round(const Offset(200, 222), 28, 27, from: -1.57, by: 6.28),
    ],
    '6': [
      const Offset(230, 100), const Offset(190, 150),
      ...round(const Offset(210, 200), 32, 30, from: 3.4, by: -6), //
    ],
    '9': [
      ...round(const Offset(200, 150), 28, 28, from: 0, by: -6.2),
      const Offset(228, 150), const Offset(224, 250), //
    ],
    'a tick': const [Offset(100, 150), Offset(125, 180), Offset(190, 90)],
    'a wave': [
      for (var i = 0; i < 60; i++)
        Offset(100 + i * 4, 200 + 18 * math.sin(i / 5)),
    ],
    'a cloud': [
      for (var i = 0; i <= 120; i++)
        Offset(200 + (80 + 9 * math.sin(i / 120 * 2 * math.pi * 9).abs() * 2) * math.cos(i / 120 * 2 * math.pi),
            200 + (50 + 9 * math.sin(i / 120 * 2 * math.pi * 9).abs() * 2) * math.sin(i / 120 * 2 * math.pi))
    ],
    'a star': [
      for (var i = 0; i <= 5; i++)
        Offset(200 + 80 * math.sin(i * 4 * math.pi / 5),
            200 - 80 * math.cos(i * 4 * math.pi / 5))
    ],
    'an arc': round(const Offset(200, 200), 90, 90, from: 0, by: 1.4),
  };
  for (final MapEntry(key: name, value: path) in letters.entries) {
    test('leaves $name alone', () {
      for (var seed = 0; seed < 40; seed++) {
        expect(readStroke(byHand(path, seed, wobble: 1))?.kind, isNull,
            reason: 'seed $seed');
      }
    });
  }

  test('nothing breaks on a dot, no points, or points that are not numbers', () {
    expect(readStroke(const []), isNull);
    expect(readStroke(const [Offset(5, 5)]), isNull);
    expect(readStroke(List.filled(50, const Offset(5, 5))), isNull);
    expect(
        readStroke(const [Offset(double.nan, 1), Offset(1, double.infinity)]),
        isNull);
    expect(readSketch(const []), isEmpty);
    expect(readSketch(const [[], []]), isEmpty);
    final rnd = math.Random(4);
    for (var i = 0; i < 2000; i++) {
      readStroke([
        for (var k = 0; k < rnd.nextInt(30); k++)
          Offset(rnd.nextDouble() * 200, rnd.nextDouble() * 200)
      ]);
    }
  });

  test('reads the same far down a page', () {
    final at = [for (final p in byHand(box, 1)) p + const Offset(900, 90000)];
    final s = readStroke(at)!;
    expect(s.kind, SketchKind.rectangle);
    expect(s.bounds.top, closeTo(90101, 6));
  });

  group('several strokes', () {
    const shaft = [Offset(50, 100), Offset(250, 100)];

    test('a line and a V are an arrow, whichever end the V is on', () {
      for (var seed = 0; seed < 30; seed++) {
        final right = readSketch([
          byHand(shaft, seed),
          byHand(const [Offset(225, 82), Offset(252, 100), Offset(226, 119)],
              seed + 1, wobble: .8),
        ]);
        expect(right.single.shape.kind, SketchKind.arrow);
        expect(right.single.strokes, [0, 1]);
        expect(right.single.shape.corners.last.dx, greaterThan(240));
        final left = readSketch([
          byHand(shaft, seed),
          byHand(const [Offset(75, 82), Offset(48, 100), Offset(74, 119)],
              seed + 1, wobble: .8),
        ]);
        expect(left.single.shape.corners.last.dx, lessThan(60));
      }
    });

    test('a line and two short ones, or a small triangle, are an arrow', () {
      expect(
          readSketch([
            shaft,
            const [Offset(250, 100), Offset(228, 85)],
            const [Offset(229, 116), Offset(251, 101)],
          ]).single.shape.kind,
          SketchKind.arrow);
      expect(
          readSketch([
            shaft,
            const [
              Offset(250, 88), Offset(272, 100), Offset(250, 112), //
              Offset(250, 88),
            ],
          ]).single.shape.kind,
          SketchKind.arrow);
    });

    test('a V the wrong way round, or nowhere near, is not a head', () {
      for (final v in const [
        [Offset(275, 82), Offset(252, 100), Offset(276, 119)],
        [Offset(125, 182), Offset(152, 200), Offset(126, 219)],
      ]) {
        final found = readSketch([shaft, v]);
        expect(found.single.shape.kind, SketchKind.line);
        expect(found.single.strokes, [0]);
      }
    });

    test('four lines that meet are a box, in any order and direction', () {
      final rnd = math.Random(2);
      for (var seed = 0; seed < 30; seed++) {
        final sides = [
          for (var i = 0; i < 4; i++)
            byHand(rnd.nextBool() ? [box[i], box[i + 1]] : [box[i + 1], box[i]],
                seed + i)
        ]..shuffle(rnd);
        final found = readSketch(sides);
        expect(found.single.shape.kind, SketchKind.rectangle,
            reason: 'seed $seed');
        expect(found.single.strokes, [0, 1, 2, 3]);
      }
    });

    test('three sides and a lid are a box', () {
      expect(
          readSketch([
            box.sublist(0, 4),
            [box[3], box[0]],
          ]).single.shape.kind,
          SketchKind.rectangle);
    });

    test('small round letters in a sketch are not shapes', () {
      final found = readSketch([
        box,
        round(const Offset(150, 150), 9, 11), // an o
        const [Offset(170, 135), Offset(170, 160)], // an l
      ]);
      expect(found.single.strokes, [0]);
    });
  });
}
