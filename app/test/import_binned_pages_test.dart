// A page the source no longer lists comes across marked `in_bin`; the import
// remembers its id so the job can put it in the recycle bin. Listed pages are
// never named.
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

  @override
  void page(String pageId, List<Block> blocks, PageProps props) {}
  @override
  String blob(dynamic bytes, String mime) => 'HASH';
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
}
