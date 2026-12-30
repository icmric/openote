// What a notebook from a link keeps of OneNote's own arrangement: the order of
// its sections and groups, and their colours. Both live in the tables of
// contents (`Open Notebook.onetoc2`) beside the section files.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:openote/export/import_sink.dart';
import 'package:openote/export/onenote_import.dart';
import 'package:openote/l10n/l10n.dart';
import 'package:openote/model/models.dart';
import 'package:openote/onenote/onetoc.dart';
import 'package:openote/onenote/share_files.dart';
import 'package:openote/onenote/share_import.dart';

/// One entry of a table of contents, laid out the way OneNote writes it: the
/// number of properties, their ids, then their values.
List<int> _entry(String name, int order, {int? colorRef}) {
  final b = BytesBuilder();
  void u32(int v) => b.add((ByteData(4)..setUint32(0, v, Endian.little)).buffer.asUint8List());
  void u16(int v) => b.add((ByteData(2)..setUint16(0, v, Endian.little)).buffer.asUint8List());
  u16(4);
  u32(0x1C001D94); // an identifier, 16 bytes
  u32(0x14001CB9); // order
  u32(0x1C001D6B); // name
  u32(0x14001CBE); // colour
  u32(16);
  b.add(List<int>.filled(16, 7));
  u32(order);
  final units = [...name.codeUnits, 0];
  u32(units.length * 2);
  for (final c in units) {
    u16(c);
  }
  u32(colorRef ?? 0xFFFFFFFF);
  return b.toBytes();
}

Uint8List _toc(List<List<int>> entries) => Uint8List.fromList([
      ...List<int>.filled(300, 0), // the rest of the file
      for (final e in entries) ...[...e, ...List<int>.filled(12, 0)],
    ]);

class _Sink implements ImportSink {
  @override
  final L words = lookupL(const Locale('en'));
  final List<TreeNode> written = [];
  @override
  List<TreeNode> nodes() => const [];
  @override
  TreeNode node(TreeNode n) {
    written.add(n);
    return n;
  }

  @override
  void page(String pageId, List<Block> blocks, PageProps props) {}
  @override
  String blob(dynamic bytes, String mime) => 'HASH';
  @override
  T batch<T>(T Function() body) => body();
  @override
  void purgeNode(String id) {}
}

Map<String, dynamic> _one() => {
      'ok': true,
      'pages': [
        {'title': 'p', 'level': 0, 'boxes': <Object>[], 'images': <Object>[], 'ink': <Object>[]}
      ]
    };

void main() {
  test('a table of contents gives each name its order and colour', () {
    final toc = readToc(_toc([
      _entry('B.one', 2),
      _entry('A.one', 1, colorRef: 0x9795EE), // 0x00BBGGRR
      _entry('Group', 5),
    ]));
    expect(toc['A.one']!.order, 1);
    expect(toc['A.one']!.colorRgb, 0xEE9597);
    expect(toc['B.one']!.order, 2);
    expect(toc['B.one']!.colorRgb, isNull, reason: 'all ones means none chosen');
    expect(toc['Group']!.order, 5);
  });

  test('a file that is not a table of contents gives nothing and does no harm', () {
    expect(readToc(Uint8List(0)), isEmpty);
    expect(readToc(Uint8List.fromList(List<int>.generate(5000, (i) => i * 31 % 256))), isEmpty);
    final cut = _toc([_entry('A.one', 1)]);
    expect(() => readToc(Uint8List.sublistView(cut, 0, cut.length - 30)), returnsNormally);
  });

  Future<List<Map<String, dynamic>>> read(List<String> files,
      Map<String, List<List<int>>> tocs) async {
    final dir = Directory.systemTemp.createTempSync('onote_order_');
    addTearDown(() => dir.deleteSync(recursive: true));
    for (final f in files) {
      File('${dir.path}/$f')
        ..createSync(recursive: true)
        ..writeAsBytesSync([1]);
    }
    for (final e in tocs.entries) {
      File('${dir.path}/${e.key.isEmpty ? '' : '${e.key}/'}$kTocName')
          .writeAsBytesSync(_toc(e.value));
    }
    debugParseOne = (_) async => _one();
    addTearDown(() => debugParseOne = null);
    final json = jsonDecode(await readSharedPackage(
        SharedNotebookFiles(name: 'N', files: [
          for (final f in files) ShareFile(path: f, size: 1, downloadUrl: ''),
        ]),
        dir)) as Map<String, dynamic>;
    return (json['sections'] as List).cast<Map<String, dynamic>>();
  }

  test('sections come in their folder\'s order, ahead of the groups', () async {
    // Listed (and before this, imported) alphabetically.
    final secs = await read([
      'Alpha.one',
      'Beta.one',
      'Year 1/Art.one',
      'Year 1/Maths.one',
      'Zed.one',
    ], {
      '': [
        _entry('Alpha.one', 3),
        _entry('Beta.one', 4),
        _entry('Zed.one', 1),
        _entry('Year 1', 2),
      ],
      'Year 1': [
        _entry('Maths.one', 1),
        _entry('Art.one', 2, colorRef: 0x0000FF),
      ],
    });
    expect([for (final s in secs) s['name']],
        ['Zed', 'Alpha', 'Beta', 'Maths', 'Art']);
    expect(secs.firstWhere((s) => s['name'] == 'Art')['color'], '#FF0000');
    expect(secs.first.containsKey('_file'), isFalse,
        reason: 'a working note, not part of the package');
  });

  test('groups keep the listing\'s order, whatever number they carry', () async {
    // As a real notebook had it: the second group numbered after all the rest.
    final secs = await read([
      'Y1 S1/a.one',
      'Y1 S2/b.one',
      'Y2 S1/c.one',
    ], {
      '': [_entry('Y1 S1', 16), _entry('Y2 S1', 18), _entry('Y1 S2', 22)],
      'Y1 S2': [_entry('b.one', 1)],
    });
    expect([for (final s in secs) s['group']], ['Y1 S1', 'Y1 S2', 'Y2 S1']);
  });

  test('with no tables of contents the order is what it was', () async {
    final dir = Directory.systemTemp.createTempSync('onote_order_none_');
    addTearDown(() => dir.deleteSync(recursive: true));
    for (final f in ['B.one', 'A.one']) {
      File('${dir.path}/$f').writeAsBytesSync([1]);
    }
    debugParseOne = (_) async => _one();
    addTearDown(() => debugParseOne = null);
    final json = jsonDecode(await readSharedPackage(
        const SharedNotebookFiles(name: 'N', files: [
          ShareFile(path: 'B.one', size: 1, downloadUrl: ''),
          ShareFile(path: 'A.one', size: 1, downloadUrl: ''),
        ]),
        dir)) as Map<String, dynamic>;
    expect([for (final s in json['sections'] as List) (s as Map)['name']], ['B', 'A']);
  });

  test('OneNote\'s own folder of deleted pages is never part of a notebook', () {
    expect(isOneNoteBin('OneNote_RecycleBin'), isTrue);
    expect(isOneNoteBin('onenote_recyclebin'), isTrue);
    expect(isOneNoteBin('Year 1'), isFalse);
  });

  test('sections take the colour OneNote gave, or the next of ours in turn', () async {
    final sink = _Sink();
    Map<String, dynamic> sec(String name, {String? color}) =>
        {'name': name, 'section': _one(), if (color != null) 'color': color};
    await buildNotebookFromPackage(sink, [
      sec('One'),
      sec('Two'),
      sec('Three', color: '#EE9597'),
      sec('Four'),
    ]);
    final colours = {for (final n in sink.written.where((n) => n.kind == NodeKind.section)) n.title: n.color};
    expect(colours['One'], isNotNull);
    expect(colours['Two'], isNot(colours['One']));
    expect(colours['Three'], 'rose', reason: 'a soft pink is closest to rose');
    expect(colours['Four'], isNot(colours['Two']));
  });
}
