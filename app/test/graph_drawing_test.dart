// A graph is one drawing, on the page, on paper and in a saved file. Paper
// used to have a drawing of its own, in another blue and with no numbers.
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:openote/export/diagram_drawing.dart';
import 'package:openote/export/drawing_svg.dart';
import 'package:openote/model/drawing.dart';
import 'package:openote/model/graph_drawing.dart';
import 'package:openote/model/models.dart';
import 'package:openote/ui/save_diagram.dart';

double _measure(String words, double size, bool bold) => words.length * size / 2;

Block _graph(String latex, {Map<String, dynamic>? view}) => Block(
    type: BlockType.graph,
    x: 0,
    y: 0,
    w: 360,
    h: 260,
    content: {
      'latex': latex,
      if (view != null) ...{'view': view, 'fitY': false}
    });

const _ten = {'x0': -10.0, 'x1': 10.0, 'y0': -10.0, 'y1': 10.0};
const _size = Size(360, 260);

void main() {
  Drawing draw(String latex, [Map<String, dynamic>? view]) =>
      graphDrawing(_graph(latex, view: view), _size, measure: _measure)!;
  Path curveOf(Drawing d) =>
      d.marks.whereType<PathMark>().singleWhere((m) => m.stroke == Tint.accent).path;

  test('the axes have their numbers, all of them on the drawing', () {
    final d = draw('y=x', _ten);
    final words = d.marks.whereType<WordMark>().toList();
    expect(words.map((w) => w.words), containsAll(['-10', '-5', '5']));
    for (final w in words) {
      expect(w.at.dx, greaterThanOrEqualTo(0), reason: w.words);
      expect(w.at.dx + _measure(w.words, w.size, false),
          lessThanOrEqualTo(_size.width),
          reason: w.words);
      expect(w.at.dy, inInclusiveRange(0, _size.height), reason: w.words);
    }
  });

  test('a curve is cut at the edges, and a pole is a gap', () {
    for (final latex in ['y=x^3', 'y=1/x', 'x=3', 'y=20x']) {
      final b = curveOf(draw(latex, _ten)).getBounds();
      expect(b.isEmpty && b.width == 0 && b.height == 0, isFalse, reason: latex);
      expect(b.left, greaterThanOrEqualTo(-.01), reason: latex);
      expect(b.top, greaterThanOrEqualTo(-.01), reason: latex);
      expect(b.right, lessThanOrEqualTo(_size.width + .01), reason: latex);
      expect(b.bottom, lessThanOrEqualTo(_size.height + .01), reason: latex);
    }
    expect(curveOf(draw('y=1/x', _ten)).computeMetrics().length, 2);
    // Off to one side, there is no line to draw.
    expect(curveOf(draw('x=30', _ten)).computeMetrics(), isEmpty);
  });

  test('an equation that cannot be graphed draws nothing', () {
    expect(graphDrawing(_graph('x^2+y^2=9'), _size, measure: _measure), isNull);
  });

  test('it saves as a picture, and not as a diagram app\'s file', () {
    final g = _graph('y=x^2');
    expect(formatsFor([g]), [DiagramFormat.png, DiagramFormat.svg, DiagramFormat.pdf]);
    final svg = drawingToSvg(draw('y=x^2'));
    expect(svg, contains('<text'));
    if (Platform.environment['ONOTE_LOOK'] case final to?) {
      File(to).writeAsStringSync(svg);
    }
    expect(drawingToPng(draw('y=x^2')), completes);
  });
}
