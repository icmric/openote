// The area eraser's surviving runs must cope with ragged channels (#73).
import 'package:flutter_test/flutter_test.dart';
import 'package:openote/canvas/ink_ops.dart';
import 'package:openote/model/models.dart';

void main() {
  Stroke stroke({List<int>? t, List<double>? p}) => Stroke(
        tool: 'pen',
        colorHex: '#000000',
        size: 2,
        x: [0, 1, 2, 3, 4, 5],
        y: [0, 1, 2, 3, 4, 5],
        p: p ?? [],
        t: t ?? [],
      );

  test('a stroke with an empty time channel splits without throwing (#73)', () {
    final r = strokeRun(stroke(), 1, 4);
    expect(r.x, [1, 2, 3]);
    expect(r.t, isEmpty);
  });

  test('a short channel is dropped from the run, not cut out of range', () {
    final r = strokeRun(stroke(t: [10, 20], p: [.5, .6]), 2, 5);
    expect(r.t, isEmpty);
    expect(r.p, isEmpty);
  });

  test('a full channel is cut with the points', () {
    final r = strokeRun(stroke(t: [0, 1, 2, 3, 4, 5], p: [0, 1, 2, 3, 4, 5]), 2, 5);
    expect(r.t, [2, 3, 4]);
    expect(r.p, [2, 3, 4]);
  });
}
