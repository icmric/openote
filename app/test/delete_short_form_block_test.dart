// Deleting a box another device wrote in a shorter form (fewer fields than
// `Block.toJson` writes, as an older build or a hand-made op does) is
// recorded. It used to be dropped: the save compared the replay's copy with
// the editor's stored copy as text, called them different, and treated the
// box as changed elsewhere. The box went from this container and stayed in
// the log, so it came back on every other device.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/sync/op.dart';
import 'package:openote/sync/op_log.dart';

import 'support/sqlite.dart';
import 'sync_harness/digest.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late Directory tmp;
  late Repository repo;
  setUp(() async {
    tmp = Directory.systemTemp.createTempSync('onote_short_form_');
    if (haveSqlite) repo = await Repository.openAt(tmp);
  });
  tearDown(() {
    if (haveSqlite) repo.dispose();
    try {
      tmp.deleteSync(recursive: true);
    } catch (_) {}
  });

  Op shortBlock(String page, String text, {required int seq}) => Op(
          device: 'other',
          seq: seq,
          lamport: 100 + seq,
          timestamp: 1,
          kind: OpKind.blockSet,
          data: {
            'pageId': page,
            // Only what an older build wrote: no height, no style, no tags.
            'block': {
              'id': 'theirs',
              'type': 'text',
              'x': 0,
              'y': 0,
              'w': 320,
              'content': {'text': text}
            }
          });

  Future<(AppState, String, String, OpLogStore)> open() async {
    final nb = await repo.createNotebook('Short');
    final app = AppState(repo)..notebookId = nb.id;
    app.reloadNodes();
    final page = app.nodes.firstWhere((n) => n.kind == NodeKind.page).id;
    app.pageId = page;
    final store = OpLogStore.forNotebook(
        repo.notebooks.firstWhere((n) => n.id == nb.id).file);
    app.blocks = [
      Block(
          id: 'mine', type: BlockType.text, x: 0, y: 0, content: {'text': 'a'})
    ];
    app.markDirty();
    await app.flushSave();
    return (app, nb.id, page, store);
  }

  Set<String> replayed(OpLogStore store, String page) =>
      (replaySorted(store.readAll()).pages[page]?.blocks.keys ??
              const <String>[])
          .toSet();

  test('deleting it is recorded', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (app, nb, page, store) = await open();
    store.append('other', [shortBlock(page, 'from an older build', seq: 1)]);
    await app.syncPull(nb);
    expect(app.blocks.map((b) => b.id).toSet(), {'mine', 'theirs'});

    app.blocks = [app.blocks.firstWhere((b) => b.id == 'mine')];
    app.markDirty();
    await app.flushSave();
    expect(replayed(store, page), {'mine'},
        reason: 'the delete must reach the log, or it comes back everywhere');
  });

  test('one changed over there since it was seen here is still kept', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (app, nb, page, store) = await open();
    store.append('other', [shortBlock(page, 'first', seq: 1)]);
    await app.syncPull(nb);
    // They change it again; this device has not pulled that yet.
    store.append('other', [shortBlock(page, 'changed again', seq: 2)]);

    app.blocks = [app.blocks.firstWhere((b) => b.id == 'mine')];
    app.markDirty();
    await app.flushSave();
    expect(replayed(store, page), {'mine', 'theirs'},
        reason: 'a removal never takes somebody else\'s newer work with it');
  });
}
