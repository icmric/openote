// A page the source no longer lists comes across marked `in_bin`; the import
// remembers its id so the job can put it in the recycle bin. Listed pages are
// never named.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/widgets.dart' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:openote/export/import_sink.dart';
import 'package:openote/export/onenote_import.dart';
import 'package:openote/l10n/l10n.dart';
import 'package:openote/model/models.dart';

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

  final Map<String, List<Block>> pages = {};
  final List<String> blobMimes = [];
  @override
  void page(String pageId, List<Block> blocks, PageProps props) =>
      pages[pageId] = blocks;
  @override
  String blob(dynamic bytes, String mime) {
    blobMimes.add(mime);
    return 'HASH${blobMimes.length}';
  }
  @override
  T batch<T>(T Function() body) => body();
  @override
  void purgeNode(String id) {}
}

void main() {
  test('only the pages marked in_bin are remembered for the recycle bin', () {
    final sink = _Sink();
    resetImportReport();
    importPagesForTest(sink, 'sec', [
      {'title': 'Listed', 'boxes': [], 'images': [], 'ink': []},
      {'title': 'Gone', 'in_bin': true, 'boxes': [], 'images': [], 'ink': []},
    ]);
    final pages = sink.written.where((n) => n.kind == NodeKind.page).toList();
    expect(pages.length, 2);
    final gone = pages.firstWhere((n) => n.title == 'Gone');
    expect(lastBinnedPageIds, [gone.id]);
  });

  test('an attached file becomes a file block; one too big keeps its name and says so', () {
    final sink = _Sink();
    resetImportReport();
    final pdf = utf8.encode('%PDF-1.4 made up');
    importPagesForTest(sink, 'sec', [
      {
        'title': 'With files',
        'boxes': [
          {'kind': 'file', 'x': 60, 'y': 144, 'file': 0},
          {'kind': 'file', 'x': 60, 'y': 200, 'file': 1},
          {'kind': 'file', 'x': 60, 'y': 256, 'file': 2},
        ],
        'images': [],
        'ink': [],
        'files': [
          {'name': 'Notes.pdf', 'size': pdf.length, 'data_base64': base64Encode(pdf)},
          {'name': 'Huge.zip', 'size': 99999999, 'problem': 'too_big'},
          {'name': 'Gone.bin', 'size': 0, 'problem': 'unreadable'},
        ],
      },
    ]);
    final blocks = sink.pages.values.single.where((b) => b.type == BlockType.file).toList();
    expect(blocks.length, 3);
    expect(blocks[0].content['name'], 'Notes.pdf');
    expect(blocks[0].content['mime'], 'application/pdf');
    expect((blocks[0].content['blob'] as String).startsWith('sha256:'), isTrue);
    expect(blocks[1].content['name'], 'Huge.zip');
    expect(blocks[1].content['notImported'], 'tooBig');
    expect(blocks[1].content.containsKey('blob'), isFalse);
    expect(blocks[2].content['notImported'], 'unreadable');
    expect(sink.blobMimes, ['application/pdf'], reason: 'only the file that came is stored');
    expect(blocks.map((b) => b.y), [144, 200, 256]);
  });

  test('a picture the file holds no pixels for keeps its place: a card, or words in the text', () {
    final sink = _Sink();
    resetImportReport();
    importPagesForTest(sink, 'sec', [
      {
        'title': 'Missing',
        'boxes': [
          {'kind': 'text', 'x': 60, 'y': 144, 'w': 600, 'markdown': 'Before\n\n![image](onote-img://1 =200x80)\n\nAfter'},
        ],
        'images': [
          {'missing': true, 'in_flow': false, 'x': 700.0, 'y': 300.0, 'disp_w': 120.0, 'disp_h': 60.0, 'width': 0, 'height': 0, 'data_base64': ''},
          {'missing': true, 'in_flow': true, 'x': 0.0, 'y': 0.0, 'disp_w': 200.0, 'disp_h': 80.0, 'width': 0, 'height': 0, 'data_base64': ''},
        ],
        'ink': [],
      },
    ]);
    final blocks = sink.pages.values.single;
    final card = blocks.singleWhere((b) => b.type == BlockType.file);
    expect(card.content['notImported'], 'noPicture');
    expect((card.x, card.y, card.w, card.h), (700.0, 300.0, 120.0, 60.0));
    final text = blocks.singleWhere((b) => b.type == BlockType.text);
    expect(text.content['text'], contains(kMissingPictureToken));
    expect(lastLinkPageIds, isNotEmpty, reason: 'the page is settled once the words are known');
  });

  test('pictures that went through JSON as lists of numbers still import', () {
    // The link import turns its parsed sections into JSON for the writer. A
    // picture already decoded to bytes comes back from that as a plain list,
    // and the last step of the import failed on it ("List<dynamic> is not a
    // subtype of Uint8List?").
    final sink = _Sink();
    resetImportReport();
    final png = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==');
    final page = {
      'title': 'Pictures',
      'boxes': <Object>[],
      'ink': <Object>[],
      'images': [
        {'x': 100.0, 'y': 100.0, 'disp_w': 50.0, 'disp_h': 50.0, 'width': 1, 'height': 1, 'bytes': Uint8List.fromList(png)},
        {'x': 200.0, 'y': 100.0, 'disp_w': 50.0, 'disp_h': 50.0, 'width': 1, 'height': 1, 'data_base64': base64Encode(png)},
      ],
    };
    final back = (jsonDecode(jsonEncode(page)) as Map).cast<String, dynamic>();
    expect((back['images'] as List).first['bytes'], isA<List<dynamic>>());
    decodePageImagesInPlace(back);
    for (final img in back['images'] as List) {
      expect(img['bytes'], isA<Uint8List>());
    }
    importPagesForTest(sink, 'sec', [back]);
    expect(sink.pages.values.single.where((b) => b.type == BlockType.image).length, 2);
  });
}
