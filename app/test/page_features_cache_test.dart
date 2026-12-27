// Which pages hold tags, cards, tables or old ink is remembered per page, so
// the screens that ask on every page switch do not search the whole notebook
// each time. The remembered answer must follow every write of a page, in both
// directions, or a card or a tag would go missing from study and the agenda.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';

import 'support/sqlite.dart';

Block _text(String t, {List<Map<String, dynamic>>? tags}) =>
    Block(type: BlockType.text, x: 40, y: 100, w: 400, content: {
      'text': t,
      if (tags != null) 'tags': tags,
    });

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  test('remembered page answers follow every write, both ways', () async {
    if (!haveSqlite) return;
    AppState.syncLogEnabled = false;
    final tmp = Directory.systemTemp.createTempSync('onote_features_');
    final repo = await Repository.openAt(tmp);
    final nb = await repo.createNotebook('Features');
    final app = AppState(repo)..notebookId = nb.id;
    app.reloadNodes();
    final section = app.nodes.firstWhere((n) => n.kind == NodeKind.section);

    String page(String title, List<Block> blocks) {
      final n = app.importNode(
          nb.id,
          TreeNode(
              kind: NodeKind.page,
              parentId: section.id,
              title: title,
              position: 'a$title'));
      app.importPage(nb.id, n.id, blocks, PageProps());
      return n.id;
    }

    final tagged = page('A', [
      _text('buy milk', tags: [
        {'kind': 'todo', 'line': 0, 'checked': false}
      ])
    ]);
    final plain = page('B', [_text('nothing here')]);
    final table = page('C', [
      Block(type: BlockType.table, x: 40, y: 100, w: 300, content: {
        'cells': [
          ['a', 'b']
        ]
      })
    ]);

    expect(repo.pageIdsWithTags(nb.id), [tagged]);
    expect(repo.pageIdsWithCards(nb.id), [tagged]);
    expect(repo.pageIdsWithTableBlocks(nb.id), [table]);
    // Asked again with nothing changed: the same answer.
    expect(repo.pageIdsWithTags(nb.id), [tagged]);

    // A page gains a tag: it appears at once.
    repo.writePage(nb.id, plain, [
      _text('now tagged', tags: [
        {'kind': 'todo', 'line': 0, 'checked': false}
      ])
    ], PageProps());
    expect(repo.pageIdsWithTags(nb.id).toSet(), {tagged, plain});

    // A page loses its tag: it goes at once.
    repo.writePage(nb.id, tagged, [_text('no tag now')], PageProps());
    expect(repo.pageIdsWithTags(nb.id), [plain]);
    expect(repo.pageIdsWithCards(nb.id), [plain]);

    // A page that was never asked about for one question is tested for it when
    // the question is first asked, not assumed empty.
    expect(repo.pageIdsWithTableBlocks(nb.id), [table]);
    repo.writePage(nb.id, table, [_text('table gone')], PageProps());
    expect(repo.pageIdsWithTableBlocks(nb.id), isEmpty);

    app.cancelPendingSave();
    repo.dispose();
    try {
      tmp.deleteSync(recursive: true);
    } catch (_) {}
    AppState.syncLogEnabled = true;
  });

  test('answers read beside the window are the same as asking one by one',
      () async {
    if (!haveSqlite) return;
    AppState.syncLogEnabled = false;
    final tmp = Directory.systemTemp.createTempSync('onote_features_warm_');
    final repo = await Repository.openAt(tmp);
    final nb = await repo.createNotebook('Warm');
    final app = AppState(repo)..notebookId = nb.id;
    app.reloadNodes();
    final section = app.nodes.firstWhere((n) => n.kind == NodeKind.section);
    String page(String title, List<Block> blocks) {
      final n = app.importNode(
          nb.id,
          TreeNode(
              kind: NodeKind.page,
              parentId: section.id,
              title: title,
              position: 'a$title'));
      app.importPage(nb.id, n.id, blocks, PageProps());
      return n.id;
    }

    final tagged = page('A', [
      _text('buy milk', tags: [
        {'kind': 'todo', 'line': 0, 'checked': false}
      ])
    ]);
    final plain = page('B', [_text('nothing here')]);
    expect(repo.pageFeaturesReady(nb.id), isFalse);
    await repo.warmPageFeatures(nb.id);
    expect(repo.pageFeaturesReady(nb.id), isTrue);
    expect(repo.pageIdsWithTags(nb.id), [tagged]);
    expect(repo.pageIdsWithCards(nb.id), [tagged]);
    expect(repo.pageIdsWithTableBlocks(nb.id), isEmpty);
    // A write after the warm answer is still followed, both ways.
    repo.writePage(nb.id, plain, [
      _text('now tagged', tags: [
        {'kind': 'todo', 'line': 0, 'checked': false}
      ])
    ], PageProps());
    repo.writePage(nb.id, tagged, [_text('no tag now')], PageProps());
    expect(repo.pageIdsWithTags(nb.id), [plain]);

    app.cancelPendingSave();
    repo.dispose();
    try {
      tmp.deleteSync(recursive: true);
    } catch (_) {}
    AppState.syncLogEnabled = true;
  });
}
