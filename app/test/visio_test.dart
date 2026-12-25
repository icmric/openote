// Visio's drawings, and the metafiles that are in them.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/core/emf.dart';
import 'package:openote/diagram/diagram_file.dart';
import 'package:openote/model/diagram_plan.dart';
import 'package:openote/model/flowchart.dart';

const _main = 'xmlns="http://schemas.microsoft.com/office/visio/2012/main" '
    'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"';

String _cells(Map<String, Object> of) =>
    [for (final MapEntry(:key, :value) in of.entries) '<Cell N="$key" V="$value"/>'].join();

/// A shape [w] by [h] inches with its middle at [x], [y], which is up from the
/// bottom of the page.
String _shape(int id, double x, double y, double w, double h,
        {String words = '',
        String more = '',
        String inside = '',
        String has = '',
        Map<String, Object> cells = const {}}) =>
    '<Shape ID="$id" Type="Shape" $has>${_cells({
          'PinX': x, 'PinY': y, 'Width': w, 'Height': h, //
          'LocPinX': w / 2, 'LocPinY': h / 2, ...cells
        })}$more${words.isEmpty ? '' : '<Text>$words</Text>'}$inside</Shape>';

String _path(List<(String, double, double)> rows) =>
    '<Section N="Geometry" IX="0">${[
      for (final (i, (t, x, y)) in rows.indexed)
        '<Row T="$t" IX="${i + 1}">${_cells({'X': x, 'Y': y})}</Row>'
    ].join()}</Section>';

String _box(double w, double h) => _path([
      ('MoveTo', 0, 0), ('LineTo', w, 0), ('LineTo', w, h), //
      ('LineTo', 0, h), ('LineTo', 0, 0)
    ]);

Uint8List _file(List<String> pages,
    {String joins = '', Map<String, Object> more = const {}, String attributes = ''}) {
  final a = Archive();
  void add(String name, Object of) {
    final b = of is String ? utf8.encode(of) : of as List<int>;
    a.addFile(ArchiveFile(name, b.length, b));
  }

  add('visio/document.xml', '<VisioDocument $_main/>');
  add(
      'visio/pages/pages.xml',
      '<Pages $_main>${[
        for (var i = 0; i < pages.length; i++)
          '<Page ID="$i" Name="P$i" $attributes><PageSheet>'
              '${_cells({'PageWidth': 8.5, 'PageHeight': 11})}'
              '</PageSheet><Rel r:id="rId$i"/></Page>'
      ].join()}</Pages>');
  add(
      'visio/pages/_rels/pages.xml.rels',
      '<Relationships>${[
        for (var i = 0; i < pages.length; i++)
          '<Relationship Id="rId$i" Target="page$i.xml"/>'
      ].join()}</Relationships>');
  for (final (i, p) in pages.indexed) {
    add('visio/pages/page$i.xml',
        '<PageContents $_main><Shapes>$p</Shapes><Connects>$joins</Connects></PageContents>');
  }
  more.forEach(add);
  return Uint8List.fromList(ZipEncoder().encode(a));
}

DiagramPlan _plan(Uint8List b) => (readDiagram(b, 'a.vsdx') as PlanRead).plan;

/// A metafile: a red box, and `Hi`.
Uint8List _emf() {
  final out = BytesBuilder();
  void record(int type, List<int> words, [List<int> tail = const []]) {
    final d = ByteData(8 + words.length * 4);
    d
      ..setUint32(0, type, Endian.little)
      ..setUint32(4, d.lengthInBytes + tail.length, Endian.little);
    for (final (i, w) in words.indexed) {
      d.setInt32(8 + i * 4, w, Endian.little);
    }
    out
      ..add(d.buffer.asUint8List())
      ..add(tail);
  }

  record(1, [
    0, 0, 100, 50, 0, 0, 2646, 1323, 0x464D4520, 0x10000, 0, 0, //
    0, 0, 0, 1000, 1000, 265, 265, 0, 0, 0
  ]);
  record(39, [1, 0, 0x0000FF, 0]); // A brush. Its red is the first byte.
  record(37, [1]);
  record(43, [10, 5, 90, 45]);
  record(14, [0, 0, 20]);
  return out.toBytes();
}

void main() {
  test('shapes, their words and what joins them', () {
    final p = _plan(_file([
      _shape(1, 2, 9, 2, 1, words: 'Start &amp; go\n', more: _box(2, 1)) +
          _shape(2, 2, 6, 2, 1.5,
              words: 'Ready?',
              more: _path([
                ('MoveTo', 0, .75), ('LineTo', 1, 1.5), ('LineTo', 2, .75), //
                ('LineTo', 1, 0), ('LineTo', 0, .75)
              ])) +
          _shape(3, 2, 7.625, 0, 1.75, words: 'then', cells: {
            'BeginX': 2, 'BeginY': 8.5, 'EndX': 2, 'EndY': 6.75, //
            'EndArrow': 4, 'ObjType': 2
          }, more: _path([('MoveTo', 0, 1.75), ('LineTo', 0, 0)]))
    ], joins: '<Connect FromSheet="3" FromCell="BeginX" ToSheet="1" ToCell="PinX"/>'
        '<Connect FromSheet="3" FromCell="EndX" ToSheet="2" ToCell="PinX"/>'));
    final start = p.shapes.indexWhere((s) => s.words == 'Start & go');
    final ready = p.shapes.indexWhere((s) => s.words == 'Ready?');
    expect(p.shapes[start].kind, FlowShape.step);
    expect(p.shapes[ready].kind, FlowShape.decision);
    expect(p.shapes[start].box!.width, closeTo(192, 2)); // With its outline.
    expect(p.shapes[start].box!.height, closeTo(96, 2));
    // Up is more there, and less here.
    expect(p.shapes[start].box!.top, lessThan(p.shapes[ready].box!.top));
    expect((p.arrows.single.from, p.arrows.single.to), (start, ready));
    expect(p.arrows.single.words, 'then');
  });

  test('a shape has from its master what it does not say itself', () {
    final p = _plan(_file([
      '<Shape ID="1" Type="Shape" Master="7">${_cells({
            'PinX': 2, 'PinY': 9, 'FillForegnd': '#00aa00' //
          })}<Text>Mine</Text></Shape>'
    ], more: {
      'visio/masters/masters.xml': '<Masters $_main><Master ID="7" NameU="Box"><Rel r:id="m"/></Master></Masters>',
      'visio/masters/_rels/masters.xml.rels':
          '<Relationships><Relationship Id="m" Target="master1.xml"/></Relationships>',
      'visio/masters/master1.xml': '<MasterContents $_main><Shapes>'
          '${_shape(5, 0, 0, 3, 1, words: 'Theirs', cells: {'FillPattern': 1, 'FillForegnd': '#ff0000'}, more: _box(3, 1))}'
          '</Shapes></MasterContents>',
    }));
    final s = p.shapes.single;
    expect(s.words, 'Mine');
    expect(s.box!.width, closeTo(288, 2));
    expect('${s.color} ${s.extra}'.toLowerCase(), contains('00aa00'));
  });

  test('pages are one below another, and what is not shown stays out', () {
    final p = _plan(_file([
      _shape(1, 2, 9, 2, 1, words: 'One', more: _box(2, 1)),
      _shape(1, 2, 9, 2, 1, words: 'Two', more: _box(2, 1)) +
          _shape(2, 2, 5, 2, 1, words: 'Gone', has: 'Del="1"', more: _box(2, 1)),
    ]));
    final by = {for (final s in p.shapes) s.words: s.box!};
    expect(by.keys, {'One', 'Two'});
    expect(by['Two']!.top, greaterThan(by['One']!.bottom));
  });

  test('words are only words, whatever they look like', () {
    final p = _plan(_file([_shape(1, 2, 9, 3, 1, words: 'a*b*c [[x]]', more: _box(3, 1))]));
    expect(p.shapes.single.words, isNot('a*b*c [[x]]'));
    expect(p.shapes.single.words.replaceAll(RegExp('[\u2060\ufeff]'), ''), 'a*b*c [[x]]');
  });

  test('a picture is in it, and one that is not there leaves the rest', () {
    Uint8List file(Map<String, Object> more) => _file([
          _shape(1, 2, 9, 2, 1, words: 'Beside', more: _box(2, 1)) +
              _shape(2, 5, 9, 2, 1, inside: '<ForeignData ForeignType="EnhMetaFile"><Rel r:id="i"/></ForeignData>')
                  .replaceFirst('ID="2" Type="Shape"', 'ID="2" Type="Foreign"'),
        ], more: {
          'visio/pages/_rels/page0.xml.rels':
              '<Relationships><Relationship Id="i" Target="../media/image1.emf"/></Relationships>',
          ...more
        });
    final there = _plan(file({'visio/media/image1.emf': _emf()}));
    expect(there.shapes.where((s) => s.picture != null), hasLength(1));
    final without = _plan(file(const {}));
    expect(without.shapes.map((s) => s.words), contains('Beside'));
  });

  test('a file that is broken, cut short or something else is refused', () {
    final whole = _file([_shape(1, 2, 9, 2, 1, words: 'A', more: _box(2, 1))]);
    expect(readDiagram(whole, 'a.vsdm'), isA<PlanRead>());
    for (final bad in [
      Uint8List(0),
      Uint8List.fromList(utf8.encode('not a zip')),
      Uint8List.sublistView(whole, 0, whole.length ~/ 2),
      _file(const []),
      _file(['<oops']),
    ]) {
      expect(readDiagram(bad, 'a.vsdx'), isNot(isA<PlanRead>()));
    }
    // Damage anywhere may lose something, but never throws.
    final dice = math.Random(4);
    for (var i = 0; i < 400; i++) {
      final b = Uint8List.fromList(whole);
      for (var k = 0; k <= i % 6; k++) {
        b[dice.nextInt(b.length)] = dice.nextInt(256);
      }
      readDiagram(b, 'a.vsdx');
    }
  });

  test('numbers that make no sense do no harm', () {
    for (final n in const ['NaN', 'Infinity', '-1e308', '1e308', '', 'x']) {
      readDiagram(
          _file([
            _shape(1, 2, 9, 2, 1, words: 'A', more: _box(2, 1)) +
                _shape(2, 2, 9, 2, 1, words: 'B', more: _box(2, 1), cells: {
                  'PinX': n, 'PinY': n, 'Width': n, 'Height': n, 'Angle': n //
                })
          ]),
          'a.vsdx');
    }
  });

  group('metafile', () {
    test('comes out as an SVG', () {
      final svg = utf8.decode(emfAsSvg(_emf())!);
      expect(svg, startsWith('<svg'));
      expect(svg.toLowerCase(), contains('#ff0000'));
    });

    test('one that is broken is left', () {
      final whole = _emf();
      expect(emfAsSvg(Uint8List(200)), isNull);
      final dice = math.Random(9);
      for (var i = 0; i < 400; i++) {
        emfAsSvg(Uint8List.sublistView(whole, 0, dice.nextInt(whole.length)));
        final b = Uint8List.fromList(whole);
        b[dice.nextInt(b.length)] = dice.nextInt(256);
        emfAsSvg(b);
      }
    });
  });
}
