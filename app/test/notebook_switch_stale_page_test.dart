// Switching notebook while the old page still has something to save.
//
// `selectNotebook` flushed, then set `notebookId`, then let `selectPage` run.
// `selectPage` first drops the empty text box the person was in, which marks
// the page dirty, and only then flushes: with `notebookId` already the new
// notebook and `pageId` still the old page. The save wrote `(new notebook, old
// page id)`: a foreign-key failure at best, the old page's content into a
// duplicated notebook at worst. A page also loads with `pageId` set and
// `blocks` empty, so a stray `markDirty` then would have written an empty page.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';

import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late Directory tmp;
  late Repository repo;
  late AppState app;

  setUp(() {
    AppState.syncLogEnabled = false;
  });
  tearDown(() async {
    AppState.syncLogEnabled = true;
    if (!haveSqlite) return;
    app.cancelPendingSave();
    repo.dispose();
    try {
      tmp.deleteSync(recursive: true);
    } catch (_) {}
  });

  /// Two notebooks; the first has one page holding a text box.
  Future<(String, String, String)> twoNotebooks() async {
    tmp = Directory.systemTemp.createTempSync('onote_nbswitch_');
    repo = await Repository.openAt(tmp);
    final a = await repo.createNotebook('A');
    final b = await repo.createNotebook('B');
    app = AppState(repo)
      ..notebookId = a.id
      ..spellCheckEnabled = false;
    app.reloadNodes();
    final section = app.nodes.firstWhere((n) => n.kind == NodeKind.section);
    final page = app.importNode(
        a.id,
        TreeNode(
            kind: NodeKind.page,
            parentId: section.id,
            title: 'Page',
            position: 'a0'));
    app.importPage(
        a.id,
        page.id,
        [
          Block(type: BlockType.text, x: 0, y: 0, content: {'text': 'kept'})
        ],
        PageProps());
    app.reloadNodes();
    await app.selectPage(page.id);
    return (a.id, b.id, page.id);
  }

  test('an empty box left behind is dropped and saved in its own notebook',
      () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (a, b, page) = await twoNotebooks();
    final empty =
        app.addBlock(Block(type: BlockType.text, x: 0, y: 200, content: {}));
    app.editingBlockId = empty.id;
    app.pendingEmptyBlockId = empty.id;

    await app.selectNotebook(b);
    await app.flushSave();

    expect(app.notebookId, b);
    expect(app.saveError, isNull,
        reason: 'nothing was written into the wrong notebook');
    final back = repo.readPage(a, page);
    expect(back.blocks.map((x) => x.content['text']), ['kept'],
        reason: 'the empty box is gone from the notebook it was made in');
    expect(repo.loadNodes(b).any((n) => n.id == page), isFalse);
  });

  test('a save never runs while the page is still loading', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (a, _, page) = await twoNotebooks();
    app.markDirty();
    app.pageLoading = true;
    app.blocks = [];
    await app.flushSave();
    app.pageLoading = false;
    expect(repo.readPage(a, page).blocks, isNotEmpty,
        reason: 'an empty stand-in for a page that has not arrived was saved');
  });

  test('a page is never written into a notebook it was not opened in',
      () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (_, b, page) = await twoNotebooks();
    app.markDirty();
    app.notebookId = b; // something moved the notebook under the open page
    await app.flushSave();
    expect(app.saveError, isNull);
    expect(repo.loadNodes(b).any((n) => n.id == page), isFalse);
    app.notebookId = null;
  });
}
