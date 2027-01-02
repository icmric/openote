import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:openote/diagram/diagram_file.dart';
import 'package:openote/diagram/loose.dart' show kDiagramMostParts;

/// A file somebody else made can hold any number of shapes, all drawn over
/// each other. Reading them compares each with each, so past a limit the file
/// is kept as a file rather than read.
String _drawio(int n) =>
    '<mxfile><diagram><mxGraphModel><root><mxCell id="0"/><mxCell id="1" parent="0"/>'
    '${List.generate(n, (i) => '<mxCell id="a$i" value="v" style="rounded=1;" vertex="1" parent="1"><mxGeometry x="$i" y="0" width="${6 + i}" height="${4 + i}" as="geometry"/></mxCell>').join()}'
    '</root></mxGraphModel></diagram></mxfile>';

String _canvas(int n) =>
    '{"nodes":[${List.generate(n, (i) => '{"id":"$i","type":"text","text":"t","x":$i,"y":0,"width":${9 + i},"height":${9 + i}}').join(',')}],"edges":[]}';

String _excalidraw(int n) =>
    '{"type":"excalidraw","elements":[${List.generate(n, (i) => '{"type":"rectangle","id":"$i","x":$i,"y":0,"width":${10 + i},"height":${10 + i}}').join(',')}]}';

void main() {
  const crowd = kDiagramMostParts + 200;
  for (final (name, text) in [
    ('a.drawio', _drawio(crowd)),
    ('a.canvas', _canvas(crowd)),
    ('a.excalidraw', _excalidraw(crowd)),
  ]) {
    test('$name with more than $kDiagramMostParts parts is kept as a file, at once', () {
      final sw = Stopwatch()..start();
      final said = diagramKeptAsFile.value;
      expect(readDiagram(Uint8List.fromList(utf8.encode(text)), name), isNull);
      // And it is said, so that nobody wonders why it did not become a drawing.
      expect(diagramKeptAsFile.value, said + 1);
      expect(sw.elapsedMilliseconds, lessThan(5000));
    });
  }

  test('a drawing with a few hundred parts is still read', () {
    expect(readDiagram(Uint8List.fromList(utf8.encode(_drawio(300))), 'a.drawio'),
        isA<PlanRead>());
  });
}
