// The live-editing sync review's findings, each as a test that names it
// (docs/reviews/2026-12-sync-live-editing-review.md §4; the plan is
// docs/planning/sync-core-rework.md). Each one failed on the code before its
// step, for the reason it states; the `skip:` names the step that fixes it and
// is removed in that step.
//
//  A  #62  a pull overwrites the local edit made just before it        (S2)
//  B  #69  replicas do not converge when ops arrive out of order       (S1)
//  C       a save racing the end of a pull loses one side's work      (S3)
//  E  #60  cold start records `block.remove` for another device's work (S2)
//  F  #61  undo after a pull removes the other device's blocks         (S5)
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/sync/op.dart';
import 'package:openote/sync/op_log.dart';
import 'package:openote/sync/sync_recorder.dart';

import 'support/sqlite.dart';
import 'support/wait.dart';
import 'sync_harness/digest.dart';

/// Another device's `block.set` of a text block.
Op theirBlock(String pageId, String id, String text,
        {int seq = 1, int lamport = 9, String device = 'other'}) =>
    Op(
        device: device,
        seq: seq,
        lamport: lamport,
        timestamp: 1,
        kind: OpKind.blockSet,
        data: {
          'pageId': pageId,
          'block': {
            'id': id,
            'type': 'text',
            'x': 0,
            'y': 0,
            'w': 320,
            'content': {'text': text}
          }
        });

Block textBlock(String id, String text) =>
    Block(id: id, type: BlockType.text, x: 0, y: 0, content: {'text': text});

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late Directory tmp;
  late Repository repo;
  setUp(() async {
    tmp = Directory.systemTemp.createTempSync('onote_findings_');
    if (haveSqlite) repo = await Repository.openAt(tmp);
  });
  tearDown(() {
    if (haveSqlite) repo.dispose();
    try {
      tmp.deleteSync(recursive: true);
    } catch (_) {}
  });

  /// A notebook, its first page open, and its log.
  Future<(AppState, String nb, String page, OpLogStore)> openNotebook() async {
    final nb = await repo.createNotebook('Findings');
    final app = AppState(repo)..notebookId = nb.id;
    app.reloadNodes();
    final page = app.nodes.firstWhere((n) => n.kind == NodeKind.page).id;
    app.pageId = page;
    final ref = repo.notebooks.firstWhere((n) => n.id == nb.id);
    return (app, nb.id, page, OpLogStore.forNotebook(ref.file));
  }

  /// The page as a fresh sorted replay of every log has it.
  Map<String, Map<String, dynamic>> replayed(OpLogStore store, String page) =>
      replaySorted(store.readAll()).pages[page]?.blocks ?? const {};

  List<String> idsInContainer(String nb, String page) =>
      [for (final b in repo.readPage(nb, page).blocks) b.id]..sort();

  test(
      'A (#62): an edit typed just before a pull is kept, in the container '
      'and in the log', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (app, nb, page, store) = await openNotebook();
    app.blocks = [textBlock('mine', 'typed just before the pull')];
    app.markDirty();
    // Another device changed the same page; the pull flushes this save first.
    store
        .append('other', [theirBlock(page, 'theirs', 'from the other device')]);
    await app.syncPull(nb);

    expect(idsInContainer(nb, page), ['mine', 'theirs']);
    expect(replayed(store, page).keys.toSet(), {'mine', 'theirs'},
        reason: 'the edit must be in the log, or every other device loses it '
            'and so does this one at its next rebuild');
    expect(app.blocks.map((b) => b.id).toSet(), {'mine', 'theirs'});
  });

  test(
      'B (#69): a foreign op that sorts before a local one does not win '
      'because it arrived later', () {
    final dir = Directory(p.join(tmp.path, 'b'))..createSync();
    final settings = <String, Object?>{'deviceId': 'me'};
    final rec = SyncRecorder.open(
      notebookId: 'nb',
      notebookPath: p.join(dir.path, 'nb.onote'),
      title: 'B',
      readSetting: (k) => settings[k],
      writeSetting: (k, v) => settings[k] = v,
      materialiseBlobs: false,
    );
    // Local edit, at Lamport 2 (the title op took 1).
    rec.page('pg', [textBlock('x', 'local, later')], PageProps());
    final local = rec.store.readDevice('me').last;
    expect(local.lamport, greaterThan(1));
    // The other device's edit of the same block, written concurrently at a
    // LOWER Lamport, arrives afterwards.
    final theirs = theirBlock('pg', 'x', 'theirs, earlier', lamport: 1);
    rec.store.append('other', [theirs]);
    rec.applyForeign([theirs]);

    final fresh = replaySorted(rec.store.readAll());
    expect(
        fresh.pages['pg']!.blocks['x']!['content'], {'text': 'local, later'});
    expect(digestDiff(stateDigest(rec.state), stateDigest(fresh)), isEmpty,
        reason: 'a long-running device must hold what a fresh join holds');
  });

  test('C: a save racing the end of a pull loses neither side\'s work',
      () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (app, nb, page, store) = await openNotebook();
    app.blocks = [textBlock('mine', 'first')];
    app.markDirty();
    await app.flushSave();
    final section = app.nodes.firstWhere((n) => n.kind == NodeKind.section).id;
    // The other device: a block on this page, and enough other pages that the
    // pull's container writes take many turns of the event loop.
    var seq = 0;
    final ops = <Op>[
      theirBlock(page, 'theirs', 'from the other device', seq: ++seq)
    ];
    for (var i = 0; i < 200; i++) {
      ops.add(Op(
          device: 'other',
          seq: ++seq,
          lamport: 10 + i,
          timestamp: 1,
          kind: OpKind.nodeUpsert,
          data: {
            'id': 'p$i',
            'kind': 'page',
            'parentId': section,
            'title': 'p$i'
          }));
      ops.add(theirBlock('p$i', 'b$i', 'filler', seq: ++seq, lamport: 10 + i));
    }
    store.append('other', ops);

    final pull = app.syncPull(nb);
    await eventually(() => app.debugPullIsWriting, what: 'the pull writing');
    // The user types while the pull is writing; the save waits for it.
    app.blocks = [textBlock('mine', 'second')];
    app.markDirty();
    final save = app.flushSave();
    await pull;
    await save;
    await app.flushSave();

    final own = store.readDevice(app.localDeviceId());
    expect(
        own.where((o) =>
            o.kind == OpKind.blockRemove && o.map['blockId'] == 'theirs'),
        isEmpty,
        reason: 'this device never removed their block');
    expect(replayed(store, page).keys.toSet(), {'mine', 'theirs'});
    expect(replayed(store, page)['mine']!['content'], {'text': 'second'});
    expect(idsInContainer(nb, page), ['mine', 'theirs']);
  });

  test(
      'E (#60): the first save after a start does not remove blocks another '
      'device wrote', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (app, nb, page, store) = await openNotebook();
    // Their block is in the log but not yet in this device's container: the
    // state a restart leaves a notebook that is not in a Drive folder in.
    store
        .append('other', [theirBlock(page, 'theirs', 'from the other device')]);
    app.blocks = [
      ...repo.readPage(nb, page).blocks,
      textBlock('mine', 'typed after the start'),
    ];
    app.markDirty();
    await app.flushSave();

    final own = store.readDevice(app.localDeviceId());
    expect(
        own.where((o) =>
            o.kind == OpKind.blockRemove && o.map['blockId'] == 'theirs'),
        isEmpty,
        reason: 'the save removed a block this device never had');
    await app.syncPull(nb);
    expect(replayed(store, page).keys.toSet(), {'mine', 'theirs'});
    expect(idsInContainer(nb, page), ['mine', 'theirs']);
  });

  test('F (#61): undo after a pull leaves the other device\'s blocks alone',
      () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (app, nb, page, store) = await openNotebook();
    app.blocks = [textBlock('mine', 'one')];
    app.markDirty();
    await app.flushSave();
    app.pushUndo();
    app.blocks = [textBlock('mine', 'one two')];
    app.markDirty();
    await app.flushSave();
    store
        .append('other', [theirBlock(page, 'theirs', 'from the other device')]);
    await app.syncPull(nb);
    expect(app.blocks.map((b) => b.id).toSet(), {'mine', 'theirs'});

    app.undo();
    expect(app.blocks.map((b) => b.id).toSet(), {'mine', 'theirs'},
        reason: 'the editor keeps the other device\'s block through an undo');
    expect(app.blocks.firstWhere((b) => b.id == 'mine').content['text'], 'one');
    await app.flushSave();
    expect(replayed(store, page).keys.toSet(), {'mine', 'theirs'},
        reason: 'undo is "undo my change", not "go back to before the pull"');
    expect(replayed(store, page)['mine']!['content'], {'text': 'one'});
    expect(idsInContainer(nb, page), ['mine', 'theirs']);

    // Redo puts my change back and still leaves theirs.
    app.redo();
    expect(app.blocks.map((b) => b.id).toSet(), {'mine', 'theirs'});
    expect(app.blocks.firstWhere((b) => b.id == 'mine').content['text'],
        'one two');
  });
}
