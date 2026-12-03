// S5 (sync-core-rework.md D6, #61): undo takes back the person's own
// changes, never another device's. The steps on the undo and redo stacks take
// each change another device makes to the open page, as the editor takes it,
// so undo and redo leave that change in place.
//
// `undo_rebase_test.dart` has the rules one by one; these drive the real
// AppState through a pull (`syncPull`, which lands the change in the editor
// in place, S4).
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
    tmp = Directory.systemTemp.createTempSync('onote_undo_pull_');
    if (haveSqlite) repo = await Repository.openAt(tmp);
  });
  tearDown(() {
    if (haveSqlite) repo.dispose();
    try {
      tmp.deleteSync(recursive: true);
    } catch (_) {}
  });

  Future<(AppState, String nb, String page, OpLogStore)> openNotebook() async {
    final nb = await repo.createNotebook('Undo');
    final app = AppState(repo)..notebookId = nb.id;
    app.reloadNodes();
    final page = app.nodes.firstWhere((n) => n.kind == NodeKind.page).id;
    app.pageId = page;
    final ref = repo.notebooks.firstWhere((n) => n.id == nb.id);
    return (app, nb.id, page, OpLogStore.forNotebook(ref.file));
  }

  var seq = 0;
  setUp(() => seq = 0);

  /// Another device's copy of a text block, written after everything here.
  Op theirs(String page, Block b) => Op(
      device: 'other',
      seq: ++seq,
      lamport: 1000 + seq,
      timestamp: 1,
      kind: OpKind.blockSet,
      data: {'pageId': page, 'block': b.toJson()});

  Block text(String id, String t, {double y = 0}) =>
      Block(id: id, type: BlockType.text, x: 0, y: y, content: {'text': t});

  String textOf(AppState app, String id) =>
      app.blocks.firstWhere((b) => b.id == id).content['text'] as String;

  Map<String, Map<String, dynamic>> replayed(OpLogStore store, String page) =>
      replaySorted(store.readAll()).pages[page]?.blocks ?? const {};

  /// Type: one undo step, then the change, then a save.
  Future<void> edit(AppState app, List<Block> next) async {
    app.pushUndo();
    app.blocks = next;
    app.markDirty();
    await app.flushSave();
  }

  test('undo after another device typed in the same box keeps their typing',
      () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (app, nb, page, store) = await openNotebook();
    await edit(app, [text('a', 'one')]);
    await edit(app, [text('a', 'one two')]);
    // They put a word in front, having seen "one two".
    store.append('other', [theirs(page, text('a', 'Hey one two'))]);
    await app.syncPull(nb);
    expect(textOf(app, 'a'), 'Hey one two');

    app.undo();
    expect(textOf(app, 'a'), 'Hey one',
        reason: 'my " two" goes, their "Hey " stays');
    await app.flushSave();
    expect(replayed(store, page)['a']!['content'], {'text': 'Hey one'});

    app.redo();
    expect(textOf(app, 'a'), 'Hey one two');
  });

  test('a box another device changed that I did not touch is left alone',
      () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (app, nb, page, store) = await openNotebook();
    await edit(app, [text('a', 'mine'), text('b', 'shared', y: 100)]);
    await edit(app, [text('a', 'mine, edited'), text('b', 'shared', y: 100)]);
    store.append('other', [theirs(page, text('b', 'shared, theirs', y: 100))]);
    await app.syncPull(nb);

    app.undo();
    expect(textOf(app, 'a'), 'mine');
    expect(textOf(app, 'b'), 'shared, theirs');
    await app.flushSave();
    expect(replayed(store, page)['b']!['content'], {'text': 'shared, theirs'});
  });

  test('a box another device removed stays removed through undo and redo',
      () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (app, nb, page, store) = await openNotebook();
    await edit(app, [text('a', 'one'), text('b', 'theirs to remove', y: 100)]);
    await edit(
        app, [text('a', 'one two'), text('b', 'theirs to remove', y: 100)]);
    store.append('other', [
      Op(
          device: 'other',
          seq: ++seq,
          lamport: 1000 + seq,
          timestamp: 1,
          kind: OpKind.blockRemove,
          data: {'pageId': page, 'blockId': 'b'}),
    ]);
    await app.syncPull(nb);
    expect(app.blocks.map((b) => b.id), ['a']);

    app.undo();
    expect(app.blocks.map((b) => b.id), ['a']);
    expect(textOf(app, 'a'), 'one');
    app.redo();
    expect(app.blocks.map((b) => b.id), ['a']);
    expect(textOf(app, 'a'), 'one two');
  });

  test('undo still takes away a box I added, and keeps one they added',
      () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (app, nb, page, store) = await openNotebook();
    await edit(app, [text('a', 'first')]);
    await edit(app, [text('a', 'first'), text('mine', 'added', y: 100)]);
    store.append('other', [theirs(page, text('new', 'theirs', y: 200))]);
    await app.syncPull(nb);
    expect(app.blocks.map((b) => b.id).toSet(), {'a', 'mine', 'new'});

    app.undo();
    expect(app.blocks.map((b) => b.id).toSet(), {'a', 'new'});
    await app.flushSave();
    expect(replayed(store, page).keys.toSet(), {'a', 'new'});
  });

  test('every step on the stack takes the change, not only the top one',
      () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (app, nb, page, store) = await openNotebook();
    await edit(app, [text('a', '1')]);
    await edit(app, [text('a', '1 2')]);
    store.append('other', [theirs(page, text('t', 'theirs', y: 100))]);
    await app.syncPull(nb);
    await edit(
        app, [...app.blocks.map((b) => b.id == 'a' ? text('a', '1 2 3') : b)]);

    app.undo();
    app.undo();
    expect(textOf(app, 'a'), '1');
    expect(app.blocks.map((b) => b.id).toSet(), {'a', 't'});
    await app.flushSave();
    expect(replayed(store, page).keys.toSet(), {'a', 't'});
  });

  test('a redo step takes a change made after the undo', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (app, nb, page, store) = await openNotebook();
    await edit(app, [text('a', 'one')]);
    await edit(app, [text('a', 'one two')]);
    app.undo();
    await app.flushSave();
    store.append('other', [theirs(page, text('t', 'theirs', y: 100))]);
    await app.syncPull(nb);

    app.redo();
    expect(textOf(app, 'a'), 'one two');
    expect(app.blocks.map((b) => b.id).toSet(), {'a', 't'});
  });

  test(
      'a change held while a box is resized, taken when the resize ends, '
      'is not undone', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (app, nb, page, store) = await openNotebook();
    await edit(app, [text('a', 'one'), text('b', 'old', y: 100)]);
    await edit(app, [text('a', 'one two'), text('b', 'old', y: 100)]);
    app.setResizing('b');
    store.append('other', [theirs(page, text('b', 'new', y: 100))]);
    await app.syncPull(nb);
    expect(textOf(app, 'b'), 'old', reason: 'held while resized (S4)');
    app.setResizing(null);
    expect(textOf(app, 'b'), 'new');

    app.undo();
    expect(textOf(app, 'a'), 'one');
    expect(textOf(app, 'b'), 'new');
  });
}
