// A link to a OneNote page: a real page link when that page was imported, and
// otherwise the label with its address, never source text.
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:openote/export/import_sink.dart';
import 'package:openote/export/onenote_import.dart';
import 'package:openote/l10n/l10n.dart';
import 'package:openote/model/models.dart';
import 'package:openote/onenote/graph_links.dart';

class _Sink implements ImportSink {
  @override
  final L words = lookupL(const Locale('en'));
  final Map<String, List<Block>> pages = {};
  final List<TreeNode> written = [];
  @override
  List<TreeNode> nodes() => const [];
  @override
  TreeNode node(TreeNode n) {
    written.add(n);
    return n;
  }

  @override
  void page(String pageId, List<Block> blocks, PageProps props) =>
      pages[pageId] = blocks;
  @override
  String blob(dynamic bytes, String mime) => 'HASH';
  @override
  T batch<T>(T Function() body) => body();
  @override
  void purgeNode(String id) {}
}

const _guid = '5c59ff73-676f-4608-9b1e-8e1a8f62f047';
const _href =
    'onenote:https://example.test/Docs/Maths.one#Series&section-id={S}&page-id={$_guid}&end';

void main() {
  test('a link to an imported page becomes a page link; any other keeps its address', () {
    final text = 'see [Series]($_href) and [Other](onenote:https://example.test/x.one#P&page-id={00000000-0000-4000-8000-000000000000}&end).';
    final out = settleOneNoteLinks(text, {_guid: 'PAGE9'});
    expect(out, startsWith('see [[Series|PAGE9]] and Other (onenote:'));
    expect(out, isNot(contains('](onenote:')));
    expect(settleOneNoteLinks('no links here', {_guid: 'P'}), 'no links here');
  });

  test('written without the background job, a page link is its label and address at once', () {
    final sink = _Sink();
    resetImportReport();
    importPagesForTest(sink, 'sec', [
      {
        'title': 'Contents',
        'guid': _guid,
        'boxes': [
          {'kind': 'text', 'x': 60, 'y': 136, 'markdown': 'see [Series]($_href)'},
        ],
        'images': [],
        'ink': [],
      },
    ]);
    final text = sink.pages.values.single.single.content['text'] as String;
    expect(text, 'see Series ($_href)');
    expect(lastPageGuids[_guid], isNotNull, reason: 'the page is findable by its OneNote identity');
    expect(lastLinkPageIds, isEmpty);
  });

  test('in the background job the link is kept for the settling pass', () {
    final sink = _Sink();
    resetImportReport();
    settleLinksAfterImport = true;
    addTearDown(() => settleLinksAfterImport = false);
    importPagesForTest(sink, 'sec', [
      {
        'title': 'Contents',
        'boxes': [
          {'kind': 'text', 'x': 60, 'y': 136, 'markdown': 'see [Series]($_href)'},
        ],
        'images': [],
        'ink': [],
      },
    ]);
    final text = sink.pages.values.single.single.content['text'] as String;
    expect(text, 'see [Series]($_href)');
    expect(lastLinkPageIds.length, 1);
  });
}
