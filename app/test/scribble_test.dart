// Scribble to erase (#53): what counts as a scribble.
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:openote/canvas/scribble.dart';

List<Offset> zigzag(int turns, {double w = 80, double h = 20, double step = 4}) {
  final out = <Offset>[];
  var x = 0.0, dir = 1.0, y = 0.0, row = 0;
  for (var t = 0; t <= turns; t++) {
    final end = dir > 0 ? w : 0.0;
    while ((dir > 0 && x < end) || (dir < 0 && x > end)) {
      out.add(Offset(x, y));
      x += dir * step;
    }
    dir = -dir;
    y += h / turns;
    row++;
  }
  return out;
}

void main() {
  test('a zigzag in one place is a scribble', () {
    expect(isScribble(zigzag(8)), isTrue);
  });
  test('a plain line, an arc and a circle are not', () {
    expect(isScribble([for (var i = 0; i < 60; i++) Offset(i * 4.0, 0)]), isFalse);
    expect(
        isScribble([
          for (var i = 0; i < 60; i++)
            Offset(60 * math.cos(i / 30 * math.pi), 60 * math.sin(i / 30 * math.pi))
        ]),
        isFalse);
  });
  test('a "w" (three turns) is writing, not a scribble', () {
    expect(isScribble(zigzag(3, h: 20)), isFalse);
  });
  test('a huge zigzag (a drawn line across the page) is not', () {
    expect(isScribble(zigzag(8, w: 900, step: 10)), isFalse);
  });
  test('too few points is not', () {
    expect(isScribble(const [Offset(0, 0), Offset(10, 0)]), isFalse);
  });
}
