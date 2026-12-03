// "Delete permanently" asks first, and the answer can arrive after the item was
// restored (#105): Ctrl+Z behind the dialog, a restore from another device.
// `purgeDeleted` ends in an unconditional DELETE, so it must look again.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';

import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  test('purging an item that was restored meanwhile leaves it alone', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final tmp = Directory.systemTemp.createTempSync('onote_purge_recheck_');
    final repo = await Repository.openAt(tmp);
    addTearDown(() {
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    final nb = await repo.createNotebook('Bin');
    final app = AppState(repo)..notebookId = nb.id;
    app.reloadNodes();
    final section = app.nodes.firstWhere((n) => n.kind == NodeKind.section).id;
    final page = app
        .importNode(
            nb.id,
            TreeNode(
                kind: NodeKind.page,
                parentId: section,
                title: 'Keep me',
                position: 'a000000000001000'))
        .id;
    app.importPage(nb.id, page, [
      Block(type: BlockType.text, x: 0, y: 0, content: {'text': 'precious'})
    ], PageProps());
    app.reloadNodes();

    await app.deleteNode(page);
    expect(app.deletedNodes().map((d) => d.id), contains(page));

    // The dialog is open. The page is restored. Then "Delete permanently".
    await app.restoreDeleted(page);
    app.purgeDeleted(page);

    expect(repo.loadNodes(nb.id).map((n) => n.id), contains(page),
        reason: 'a live page must survive (read from the store, not memory)');
    expect(app.deletedNodes(), isEmpty);
    app.cancelPendingSave();
  });
}
