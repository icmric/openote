// Icons, pictures and fonts that a file asks for and that are not here: there
// is always something in their place, and nothing round them is lost.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openote/core/picture_bytes.dart';
import 'package:openote/diagram/diagram_file.dart';
import 'package:openote/diagram/loose.dart';
import 'package:openote/markdown/md_render.dart';
import 'package:openote/model/diagram_plan.dart';
import 'package:openote/model/flowchart.dart';

import 'support/wait.dart';

DiagramPlan _read(String s, String name) =>
    (readDiagram(Uint8List.fromList(utf8.encode(s)), name) as PlanRead).plan;

/// Two boxes and an arrow, the first of them in [style].
DiagramPlan _drawio(String style, [String value = '']) => _read('''
<mxfile><diagram><mxGraphModel><root><mxCell id="0"/><mxCell id="1" parent="0"/>
<mxCell id="a" value="$value" style="$style" vertex="1" parent="1"><mxGeometry width="80" height="80" as="geometry"/></mxCell>
<mxCell id="b" value="Next" vertex="1" parent="1"><mxGeometry x="200" width="80" height="80" as="geometry"/></mxCell>
<mxCell id="e" edge="1" source="a" target="b" parent="1"><mxGeometry relative="1" as="geometry"/></mxCell>
</root></mxGraphModel></diagram></mxfile>''', 'a.drawio');

DiagramPlan _excalidraw(List<Map<String, Object?>> of, [Map files = const {}]) =>
    _read(
        jsonEncode({
          'type': 'excalidraw',
          'elements': [
            for (final e in of) {'x': 0, 'y': 0, 'width': 120, 'height': 80, ...e}
          ],
          'files': files,
        }),
        'a.excalidraw');

/// The frame with a landscape in it, and not only the frame.
bool _standIn(PlanShape s) =>
    s.picture == null && (s.extra?['path'] as List?)?.length == 3;

final _png = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==');

void main() {
  test('a picture that is all there, and ones that are not', () {
    expect(looksWhole(_png), isTrue);
    expect(looksWhole(Uint8List.sublistView(_png, 0, 45)), isFalse);
    expect(looksWhole(utf8.encode('this is not a picture at all')), isFalse);
    expect(looksWhole(utf8.encode('<svg xmlns="http://www.w3.org/2000/svg"/>')), isTrue);
    expect(looksWhole(utf8.encode('<svg xmlns="http://www.w3.org/2000/svg"><g>')), isFalse);
    expect(looksWhole(Uint8List(0)), isFalse);
  });

  test('what a file is called says what it is of, unless it says nothing', () {
    expect(calledAfter('img/lib/azure2/compute/Virtual_Machine.svg'), 'Virtual Machine');
    expect(calledAfter('https://x.y/icons/load-balancer.png?v=2'), 'Load balancer');
    expect(calledAfter('fa-bell'), 'Bell');
    expect(calledAfter('https://x.y/3f9a77e2-1b2c-4d.png'), isNull);
    expect(calledAfter('image1.png'), isNull);
    expect(calledAfter('a%zz.png'), isNull);
    expect(calledAfter(''), isNull);
  });

  group('draw.io', () {
    test('an icon it has and the file does not is a box that says what it is', () {
      for (final style in [
        'image;aspect=fixed;image=img/lib/azure2/compute/Virtual_Machine.svg;',
        // The name of a style is not always first.
        'aspect=fixed;html=1;image;image=img/lib/azure2/compute/Virtual_Machine.svg;',
      ]) {
        final p = _drawio(style);
        expect(p.shapes.first.words, 'Virtual Machine');
        expect(p.arrows.single.from, 0);
      }
      final named = _drawio(
          'image;verticalLabelPosition=bottom;image=img/lib/Virtual_Machine.svg;',
          'Ours');
      expect(named.shapes.map((s) => s.words), containsAll(['Virtual Machine', 'Ours']));
      expect(named.arrows.single.from, isNotNull);
    });

    test('a picture that is not one leaves something in its place', () {
      for (final image in [
        '', 'https://x.y/3f9a77e2-1b2c-4d.png', 'data:image/png,AAAA', //
        'data:image/png,%', 'data:image/svg+xml,PHN2Zz48Zz4=',
      ]) {
        final p = _drawio('shape=image;image=$image;');
        expect(_standIn(p.shapes.first), isTrue, reason: image);
        expect(p.shapes.first.box!.size, const Size(80, 80));
        expect(p.arrows.single.from, 0);
        // Words of its own go where the landscape would be.
        final said = _drawio('shape=image;image=$image;', 'Ours').shapes.first;
        expect((said.words, _standIn(said)), ('Ours', false));
      }
    });
  });

  group('Excalidraw', () {
    test('a picture that is not there, or is not one', () {
      for (final url in [
        null, 'https://x.y/a.png', 'data:image/png;base64,AAAA', //
        'data:image/png;base64,?', 'data:image/svg+xml,%',
      ]) {
        final p = _excalidraw([
          {'id': 'i', 'type': 'image', 'fileId': 'f'},
          {'id': 'r', 'type': 'rectangle', 'x': 300},
          {
            'id': 'a', 'type': 'arrow', 'x': 120, 'y': 40, 'width': 180,
            'points': [[0, 0], [180, 0]],
            'startBinding': {'elementId': 'i'}, 'endBinding': {'elementId': 'r'},
          },
          {'id': 't', 'type': 'text', 'x': 30, 'y': 30, 'width': 40, 'height': 20,
            'text': 'Over', 'fontSize': 16},
        ], {if (url != null) 'f': {'dataURL': url}});
        expect(_standIn(p.shapes.first), isTrue, reason: url);
        expect((p.arrows.single.from, p.arrows.single.to), (0, 1));
        // Not written across the landscape's own box.
        expect(p.shapes.map((s) => s.words), ['', '', 'Over']);
      }
    });

    test('a shape newer than this is a box with its words', () {
      final p = _excalidraw([
        {'id': 'z', 'type': 'hologram'},
        {'id': 't', 'type': 'text', 'containerId': 'z', 'text': 'New', 'fontSize': 16},
      ]);
      expect((p.shapes.single.kind, p.shapes.single.words), (FlowShape.step, 'New'));
    });

    test('any font there is', () {
      for (final font in [99, -1, 'Papyrus', null, {}, 1.5]) {
        final p = _excalidraw([
          {'id': 't', 'type': 'text', 'text': 'Words', 'fontSize': 20, 'fontFamily': font},
        ]);
        expect(p.shapes.single.words, 'Words');
        expect(p.shapes.single.extra?['font'], isNull);
      }
    });
  });

  test('Mermaid: an icon goes beside its words, or is a word', () {
    final p = _read('''
flowchart TD
 a[fa:fa-car Car] --> b(fab:fa-some-brand)
 b --> c@{ shape: hologram, label: "New" }
 c --> d@{ icon: "aws:lambda" }
 d --> e@{ img: "https://x.y/our_office.png" }
''', 'a.mmd');
    expect(p.shapes.map((s) => s.words),
        ['Car', 'Some brand', 'New', 'Lambda', 'Our office']);
  });

  testWidgets('on the page, a picture that will not open or has not come', (t) async {
    for (final bytes in <Uint8List?>[null, Uint8List.fromList(List.filled(40, 7))]) {
      await t.runAsync(() async {
        await t.pumpWidget(MaterialApp(
            home: MarkdownView(
                text: '![](sha256:${'a' * 64} =90x60)',
                baseStyle: const TextStyle(),
                key: UniqueKey(),
                imageResolver: (_) => bytes)));
      });
      await pumpUntil(t, () => find.byType(MissingPicture).evaluate().isNotEmpty,
          what: 'the stand-in');
      expect(t.getSize(find.byType(MissingPicture)), const Size(90, 60));
      expect(find.textContaining('sha256', findRichText: true), findsNothing);
    }
  });
}
