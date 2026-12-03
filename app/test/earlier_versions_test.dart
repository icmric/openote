// Earlier versions and restore (restore plan, steps B, D and E).
//
// Everything runs on a notebook this test makes in a temporary folder. No
// real notebook and no cloud folder is touched.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:openote/ink/ink_storage.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/sync/earlier_versions.dart';
import 'package:openote/sync/materializer.dart';
import 'package:openote/sync/mirrors.dart';
import 'package:openote/sync/op.dart';
import 'package:openote/sync/op_log.dart';

import 'support/sqlite.dart';

/// Ops as one device writes them, at times the test chooses.
class _Writer {
  _Writer(this.device);
  final String device;
  int lamport = 0, seq = 0;

  Op op(OpKind kind, Map<String, dynamic> data, {required int at}) => Op(
        device: device,
        seq: ++seq,
        lamport: ++lamport,
        timestamp: at,
        kind: kind,
        data: data,
      );
}

const _min = 60 * 1000;

/// Every op its own stretch of work: the app's clock can't be set, so the
/// tests that save through it split stretches by op instead of by time.
const _eachOp = Duration(milliseconds: -1);

Block _text(String id, String text, {double y = 100}) =>
    Block(id: id, type: BlockType.text, x: 50, y: y, content: {'text': text});

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  group('stretches of work', () {
    test('a pause of half an hour starts a new one; another device joins it',
        () {
      final a = _Writer('dev-a'), b = _Writer('dev-b');
      final ops = [
        a.op(OpKind.nodeUpsert, {'id': 's', 'kind': 'section'}, at: 0),
        a.op(OpKind.nodeUpsert, {'id': 'p', 'kind': 'page', 'parentId': 's'}, at: 1),
        a.op(OpKind.blockSet, {'pageId': 'p', 'block': {'id': 'b1'}}, at: 10 * _min),
        // 31 minutes later: a new stretch.
        a.op(OpKind.blockSet, {'pageId': 'p', 'block': {'id': 'b1', 'v': 2}}, at: 41 * _min),
        // Another device straight after: the same stretch, as two people
        // writing side by side are one piece of work.
        b.op(OpKind.blockSet, {'pageId': 'p', 'block': {'id': 'b2'}}, at: 42 * _min),
        // Half an hour on: the newest stretch, which is now.
        b.op(OpKind.blockSet, {'pageId': 'p', 'block': {'id': 'b3'}}, at: 80 * _min),
      ];
      final points = versionPoints(ops, 'p');
      expect(points.map((v) => v.devices), [
        ['dev-a', 'dev-b'],
        ['dev-a'],
      ]);
      expect(points.first.cut, VersionCut.of(ops[4]));
      expect(points.last.cut, VersionCut.of(ops[2]));
      expect(points.last.made, isTrue, reason: 'the stretch that made the page');
    });

    test('two people writing all afternoon still have points an hour apart',
        () {
      final a = _Writer('dev-a'), b = _Writer('dev-b');
      final ops = [
        a.op(OpKind.nodeUpsert, {'id': 'p', 'kind': 'page'}, at: 0),
        for (var m = 1; m <= 240; m += 5)
          (m ~/ 5).isEven
              ? a.op(OpKind.blockSet, {'pageId': 'p', 'block': {'id': 'a$m'}}, at: m * _min)
              : b.op(OpKind.blockSet, {'pageId': 'p', 'block': {'id': 'b$m'}}, at: m * _min),
      ];
      final points = versionPoints(ops, 'p');
      expect(points.length, 3, reason: 'four hours, at most an hour each');
      for (final v in points) {
        expect(v.endMs - v.startMs, lessThanOrEqualTo(60 * _min));
        expect(v.devices, unorderedEquals(['dev-a', 'dev-b']));
      }
    });

    test('a version is a change, not a place in a list', () {
      final a = _Writer('dev-a'), b = _Writer('dev-b');
      final a1 = a.op(OpKind.blockSet, {'pageId': 'p'}, at: 0);
      final a2 = a.op(OpKind.blockSet, {'pageId': 'p'}, at: 0);
      final cut = VersionCut.of(a2);
      // A change another device made earlier turns up late, and lands before
      // the cut in the total order: the cut still names the same moment, and
      // that change is part of the notebook as of it.
      final late = b.op(OpKind.blockSet, {'pageId': 'p'}, at: 0); // lamport 1
      final after = a.op(OpKind.blockSet, {'pageId': 'p'}, at: 0);
      expect(cut.includes(a1), isTrue);
      expect(cut.includes(late), isTrue);
      expect(cut.includes(after), isFalse);
      expect(cut, VersionCut.of(a2));
    });

    test('a page moved out of a section still counts in its history', () {
      final a = _Writer('dev-a');
      final ops = [
        a.op(OpKind.nodeUpsert, {'id': 's', 'kind': 'section'}, at: 0),
        a.op(OpKind.nodeUpsert, {'id': 't', 'kind': 'section'}, at: 0),
        a.op(OpKind.nodeUpsert, {'id': 'p', 'kind': 'page', 'parentId': 's'}, at: 0),
        a.op(OpKind.nodeUpsert, {'id': 'p', 'kind': 'page', 'parentId': 't'}, at: 0),
      ];
      expect(scopeOf(ops, 's'), {'s', 'p'});
      expect(scopeOf(ops, 't'), {'t', 'p'});
    });

    test('changes outside it are not its history', () {
      final a = _Writer('dev-a');
      final ops = [
        a.op(OpKind.nodeUpsert, {'id': 'p', 'kind': 'page'}, at: 0),
        a.op(OpKind.nodeUpsert, {'id': 'q', 'kind': 'page'}, at: 60 * _min),
        a.op(OpKind.blockSet, {'pageId': 'q', 'block': {'id': 'x'}}, at: 120 * _min),
      ];
      expect(versionPoints(ops, 'p'), isEmpty,
          reason: 'one stretch on p, and that one is now');
    });
  });

  group('in a real notebook', () {
    late Directory tmp;
    late Repository repo;
    late AppState app;
    late String nb, file, section, page;

    Future<void> boot() async {
      tmp = Directory.systemTemp.createTempSync('onote_versions_');
      repo = await Repository.openAt(tmp);
      final created = await repo.createNotebook('Versions');
      nb = created.id;
      file = created.file;
      app = AppState(repo)..notebookId = nb;
      app.reloadNodes();
      page = app.nodes.firstWhere((n) => n.kind == NodeKind.page).id;
      section = app.node(page)!.parentId!;
      await app.selectPage(page);
    }

    void shutdown() {
      app.dispose();
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    }

    Future<void> save(List<Block> blocks) async {
      app.blocks = blocks;
      app.markDirty();
      await app.flushSave();
    }

    /// Where the history is now: a version to come back to.
    VersionCut mark() => VersionCut.of(OpLogStore.forNotebook(file).readAll().last);

    Map<String, String> texts() =>
        {for (final b in app.blocks) b.id: '${b.content['text']}'};

    test('a page: one box back on its own, Undo, then everything', () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await boot();
      addTearDown(shutdown);
      await save([_text('b1', 'one'), _text('b2', 'two', y: 200)]);
      final then = mark();
      await save([_text('b1', 'ONE'), _text('b3', 'three', y: 300)]);

      final list = await app.earlierVersionsOf(page, gap: _eachOp);
      expect(list!.points.map((v) => v.cut), contains(then));
      final view = (await app.earlierVersion(page, then))!;
      expect(view.rebuilt, isTrue);
      expect({for (final d in view.boxes) d.id: d.change},
          {'b1': VersionChange.changed, 'b2': VersionChange.removed});
      expect(view.boxesAdded, 1);

      // Just b2: the rest stays as it is now.
      final done = await app.applyRestore(view.perItem['b2']!);
      final after = done?.after;
      expect(after, isNotNull);
      expect(done!.before, view.nowCut,
          reason: 'nothing happened in between, so the moment before is the view\'s');
      expect(texts(), {'b1': 'ONE', 'b2': 'two', 'b3': 'three'});

      // Undo puts it back to the moment before.
      expect(await app.undoRestore(page, view.nowCut!, after!, item: 'b2'),
          UndoRestore.done);
      expect(texts(), {'b1': 'ONE', 'b3': 'three'});

      // Restore all: exactly as it was.
      final again = (await app.earlierVersion(page, then))!;
      expect(await app.applyRestore(again.all), isNotNull);
      expect(texts(), {'b1': 'one', 'b2': 'two'});

      // Still reproducible from the history: the restore was recorded.
      expect((await app.earlierVersion(page, then))!.rebuilt, isTrue);
    });

    test('a restore planned before something arrived writes nothing, and the '
        'baseline Undo returns to is the real moment before', () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await boot();
      addTearDown(shutdown);
      await save([_text('b1', 'one'), _text('b2', 'two', y: 200)]);
      final then = mark();
      await save([_text('b1', 'ONE')]);
      final view = (await app.earlierVersion(page, then))!;

      // A card arrives (here: an edit) after the comparison was made.
      await save([_text('b1', 'ONE'), _text('b9', 'synced meanwhile', y: 400)]);
      await expectLater(
          app.applyRestore(view.all, plannedAt: view.nowCut),
          throwsA(isA<RestoreStale>()));
      expect(texts(), {'b1': 'ONE', 'b9': 'synced meanwhile'},
          reason: 'nothing was written over it');

      // Compared again, it applies, and Undo goes back to *this* moment, with
      // the card still there.
      final fresh = (await app.earlierVersion(page, then))!;
      final done = (await app.applyRestore(fresh.all, plannedAt: fresh.nowCut))!;
      expect(done.before, fresh.nowCut);
      expect(done.before, isNot(view.nowCut));
      expect(texts(), {'b1': 'one', 'b2': 'two'});
      expect(await app.undoRestore(page, done.before, done.after),
          UndoRestore.done);
      expect(texts(), {'b1': 'ONE', 'b9': 'synced meanwhile'});
    });

    test('Undo refuses when the page changed since, and changes nothing',
        () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await boot();
      addTearDown(shutdown);
      await save([_text('b1', 'one'), _text('b2', 'two', y: 200)]);
      final then = mark();
      await save([_text('b1', 'one')]);
      final view = (await app.earlierVersion(page, then))!;
      final after = (await app.applyRestore(view.perItem['b2']!))!.after;
      // Someone works on the box after it was restored.
      await save([_text('b1', 'one'), _text('b2', 'two, and a classmate', y: 200)]);

      expect(await app.undoRestore(page, view.nowCut!, after, item: 'b2'),
          UndoRestore.changedSince);
      expect(texts(), {'b1': 'one', 'b2': 'two, and a classmate'},
          reason: 'their edit is not taken away');
    });

    test('A PAGE WITH HANDWRITING can be compared, and its strokes restored',
        () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await boot();
      addTearDown(shutdown);
      List<double> starts() => [
            for (final b in app.blocks)
              for (final s in InkStorage.strokesOf(b.content))
                (((s as Map)['x'] as List).first as num).toDouble()
          ]..sort();
      Block stroke(double x) =>
          Block(type: BlockType.ink, x: x, y: 300, content: {
            'strokes': [
              Stroke(
                      tool: 'pen',
                      colorHex: '#211F1B',
                      size: 2,
                      x: [x, x + 10],
                      y: [300, 310],
                      p: const [1, 1],
                      t: const [0, 1])
                  .toJson()
            ]
          });
      await save(
          [_text('b1', 'one'), stroke(50), stroke(90), stroke(130)]);
      final then = mark();
      // As the page is edited after opening it: loaded, then two rubbed out.
      await app.selectPage(section);
      await app.selectPage(page);
      var kept = false;
      app.blocks.removeWhere((b) {
        if (b.type != BlockType.ink) return false;
        final first = !kept;
        kept = true;
        return !first;
      });
      app.markDirty();
      await app.flushSave();
      expect(starts(), hasLength(1));

      final view = (await app.earlierVersion(page, then))!;
      expect(view.rebuilt, isTrue,
          reason: 'handwriting is not a reason to refuse');
      final ink = view.boxes.single;
      expect(ink.change, VersionChange.changed);

      // The one box: all three strokes, once each, and nothing beside them.
      final after = (await app.applyRestore(view.perItem[ink.id]!))?.after;
      expect(after, isNotNull);
      expect(starts(), [50.0, 90.0, 130.0]);

      // And Undo.
      expect(await app.undoRestore(page, view.nowCut!, after!, item: ink.id),
          UndoRestore.done);
      expect(starts(), hasLength(1));

      final again = (await app.earlierVersion(page, then))!;
      expect(again.rebuilt, isTrue);
      expect(await app.applyRestore(again.all), isNotNull);
      expect(starts(), [50.0, 90.0, 130.0]);
    });

    test('a restore from another device arrives as ordinary changes',
        () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await boot();
      addTearDown(shutdown);
      await save([_text('b1', 'one')]);
      final then = mark();
      await save([_text('b1', 'ONE')]);
      final view = (await app.earlierVersion(page, then))!;
      await app.applyRestore(view.all);
      // What another device would replay: the log alone, folded from scratch.
      final fresh = Materializer()..applyAll(OpLogStore.forNotebook(file).readAll());
      expect(fresh.pages[page]!.blocks['b1']!['content'], {'text': 'one'});
    });

    test('a section: one row each, back from the bin, added to the bin',
        () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await boot();
      addTearDown(shutdown);
      await save([_text('b1', 'first page')]);
      await app.addPage(sectionId: section);
      final second = app.pageId!;
      await save([_text('c1', 'second page')]);
      final then = mark();

      // Since then: the first page changed, the second went to the bin, a
      // third was added.
      await app.selectPage(page);
      await save([_text('b1', 'edited')]);
      await app.deleteNode(second);
      await app.addPage(sectionId: section);
      final third = app.pageId!;

      final view = (await app.earlierVersion(section, then))!;
      expect(view.rebuilt, isTrue);
      expect({for (final r in view.rows) r.id: r.change}, {
        page: VersionChange.changed,
        second: VersionChange.removed,
        third: VersionChange.added,
      });
      expect(view.rows.firstWhere((r) => r.id == second).inBin, isTrue);

      // One row: the second page comes back, nothing else changes.
      expect(await app.applyRestore(view.perItem[second]!), isNotNull);
      expect(app.node(second), isNotNull);
      expect(app.node(third), isNotNull);

      // All: the third goes to the recycle bin, not away.
      final all = (await app.earlierVersion(section, then))!;
      expect(await app.applyRestore(all.all), isNotNull);
      expect(app.node(third), isNull);
      expect(app.deletedNodes().map((d) => d.id), contains(third));
      await app.selectPage(page);
      expect(texts(), {'b1': 'first page'});
    });

    test('a group: a section renamed and one added, one row each', () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await boot();
      addTearDown(shutdown);
      await save([_text('b1', 'in the group')]);
      final group = app.groupSectionAlone(section)!;
      final then = mark();
      app.renameNode(section, 'Renamed');
      await app.addSection(groupId: group);
      final added = app.nodes
          .where((n) => n.kind == NodeKind.section && n.parentId == group)
          .firstWhere((n) => n.id != section)
          .id;

      final view = (await app.earlierVersion(group, then))!;
      expect({for (final r in view.rows) r.id: r.change}, {
        section: VersionChange.changed,
        added: VersionChange.added,
      });
      expect(await app.applyRestore(view.all), isNotNull);
      expect(app.node(section)!.title, isNot('Renamed'));
      expect(app.node(added), isNull, reason: 'to the recycle bin');
    });

    test('deleted permanently is gone: never listed, never brought back',
        () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await boot();
      addTearDown(shutdown);
      await app.addPage(sectionId: section);
      final doomed = app.pageId!;
      await save([_text('d1', 'gone for good')]);
      final then = mark();
      await app.deleteNode(doomed);
      app.purgeDeleted(doomed);

      final view = (await app.earlierVersion(section, then))!;
      expect(view.rows.where((r) => r.id == doomed), isEmpty);
      expect(view.all.whereType<BackFromBin>(), isEmpty);
      expect(view.thenPages.containsKey(doomed), isFalse,
          reason: 'not even in a copy');
    });

    test('restore as a copy changes nothing that is there now', () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await boot();
      addTearDown(shutdown);
      await save([_text('b1', 'old words')]);
      final then = mark();
      await save([_text('b1', 'new words')]);

      final view = (await app.earlierVersion(page, then))!;
      final copy = await app.restoreVersionAsCopy(page, view, 'Copy (then)');
      expect(copy, isNotNull);
      expect(app.node(copy!)!.title, 'Copy (then)');
      expect(app.pageId, copy);
      expect(app.blocks.single.content['text'], 'old words');
      expect(app.blocks.single.id, isNot('b1'), reason: 'new ids for boxes');
      await app.selectPage(page);
      expect(texts(), {'b1': 'new words'});
    });

    // Transport review P2: another device's op that is in the log but not yet
    // written into the container used to make every comparison refuse, which
    // with a live collaborator is almost always. The check is now against what
    // the container has folded (sync-core S3, `through:`).
    test('works while another device\'s newest edit is not folded in yet',
        () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await boot();
      addTearDown(shutdown);
      await save([_text('b1', 'one')]);
      final then = mark();
      await save([_text('b1', 'ONE')]);
      final store = OpLogStore.forNotebook(file);
      store.append('other', [
        Op(
            device: 'other',
            seq: 1,
            lamport: 1,
            timestamp: 1,
            kind: OpKind.blockSet,
            data: {'pageId': page, 'block': _text('t1', 'folded').toJson()}),
      ]);
      await app.syncPull(nb);
      store.append('other', [
        Op(
            device: 'other',
            seq: 2,
            lamport: 9999,
            timestamp: 2,
            kind: OpKind.blockSet,
            data: {'pageId': page, 'block': _text('t2', 'not yet').toJson()}),
      ]);
      final view = (await app.earlierVersion(page, then))!;
      expect(view.rebuilt, isTrue);
    });

    test('refuses when the history does not reproduce the notebook', () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await boot();
      addTearDown(shutdown);
      await save([_text('b1', 'recorded')]);
      final then = mark();
      await save([_text('b1', 'recorded twice')]);
      // Written behind the history's back.
      repo.writePage(nb, page, [_text('b1', 'never recorded')], PageProps());

      final view = (await app.earlierVersion(page, then))!;
      expect(view.rebuilt, isFalse);
      expect(view.all, isEmpty);
      expect(view.perItem, isEmpty);
    });
  });

  group('backups and deleting', () {
    late Directory tmp, backups;
    late Repository repo;
    late AppState app;

    setUp(() {});

    Future<String> boot() async {
      tmp = Directory.systemTemp.createTempSync('onote_versions_bk_');
      backups = Directory(p.join(tmp.path, 'backups'))..createSync();
      repo = await Repository.openAt(Directory(p.join(tmp.path, 'ws'))..createSync());
      final keep = await repo.createNotebook('Keep');
      final doomed = await repo.createNotebook('Biology');
      app = AppState(repo)..notebookId = keep.id;
      app.addMirror(doomed.id,
          MirrorTarget(path: backups.path, keepVersions: 10));
      await app.awaitMirrorRun(doomed.id);
      await app.runMirrors(doomed.id, force: true);
      return doomed.id;
    }

    void shutdown() {
      app.dispose();
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    }

    String holder() => backupHolderOf(backups.path,
        repo.notebooks.firstWhere((n) => n.title == 'Biology').logDirPath);

    test('the recycle bin keeps them; deleting permanently takes them',
        () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final id = await boot();
      addTearDown(shutdown);
      final h = holder();
      expect(datedCopiesIn(h), isNotEmpty);
      // Something a person put there, which is not Openote's to delete.
      Directory(p.join(h, 'my notes')).createSync();

      expect(await app.deleteNotebook(id), isTrue);
      expect(datedCopiesIn(h), isNotEmpty, reason: 'in the bin it can come back');
      expect(app.backupsToDeleteWith(id).count, datedCopiesIn(h).length);

      await app.purgeNotebook(id);
      expect(datedCopiesIn(h), isEmpty);
      expect(Directory(p.join(h, 'my notes')).existsSync(), isTrue);
      expect(app.mirrorsFor(id), isEmpty);
    });

    test('a copy of another notebook in the same folder is left alone',
        () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final id = await boot();
      addTearDown(shutdown);
      final h = holder();
      final stranger = Directory(p.join(h, '2020-01-01_090000'))..createSync();
      File(p.join(stranger.path, 'manifest.json'))
          .writeAsStringSync('{"notebookId":"someone-else"}');

      await app.deleteNotebook(id);
      await app.purgeNotebook(id);
      expect(stranger.existsSync(), isTrue);
    });

    test('a dated copy opens as a new notebook, and the copy is unchanged',
        () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await boot();
      addTearDown(shutdown);
      final copy = datedCopiesIn(holder()).first.path;
      final before = Directory(copy)
          .listSync(recursive: true)
          .map((e) => e.path)
          .toList()
        ..sort();

      final ref = await app.openBackupAsNewNotebook(copy, 'Biology (then)');
      expect(ref, isNotNull);
      expect(repo.notebooks.map((n) => n.title), contains('Biology (then)'));
      expect(app.notebookCounts(ref!.id).pages, greaterThan(0));
      final after = Directory(copy)
          .listSync(recursive: true)
          .map((e) => e.path)
          .toList()
        ..sort();
      expect(after, before);
    });

    test('a copy with no notebook file opens nothing', () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await boot();
      addTearDown(shutdown);
      final empty = Directory(p.join(tmp.path, 'old', '2020-01-01_090000'))
        ..createSync(recursive: true);
      expect(await app.openBackupAsNewNotebook(empty.path, 'X'), isNull);
    });
  });
}
