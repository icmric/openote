// The pieces of the in-place apply (sync-core-rework.md D5, S4): the caret
// mapping, the block reconciliation, and a block held by a drag.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/sync/op.dart';
import 'package:openote/sync/op_log.dart';
import 'package:openote/sync/remote_apply.dart';

import 'support/sqlite.dart';

/// One creation time for every copy, as copies of one block from the log
/// have: `createdAt` cannot change in place.
Block text(String id, String t, {double y = 0}) => Block(
    id: id,
    type: BlockType.text,
    x: 0,
    y: y,
    content: {'text': t},
    createdAt: 1);

void main() {
  group('mapThroughSplice', () {
    int map(String old, String now, int o) =>
        mapThroughSplice(spliceBetween(old, now)!, o);

    test('before, after and inside the change', () {
      // "Remote " put in front: everything moves by 7.
      expect(map('alXpha', 'Remote alXpha', 3), 10);
      // A change after the caret leaves it alone.
      expect(map('alpha text', 'alpha TEXT', 3), 3);
      // Text inserted exactly at the caret goes after it.
      expect(map('ab', 'aXb', 1), 1);
      // A caret inside replaced text goes to the end of the new text.
      expect(map('one two three', 'one 2 three', 6), 5);
      // Text taken away before the caret.
      expect(map('xxabc', 'abc', 4), 2);
    });

    test('never lands between the halves of an emoji', () {
      // The caret after 😀 (two code units); another device adds 🎉 in front.
      const old = 'a😀b', now = '🎉a😀b';
      final at = map(old, now, 3);
      expect(at, 5);
      // And an emoji changed into another one under the caret.
      final s = spliceBetween('x😀y', 'x😃y')!;
      expect(s.at, 1, reason: 'the splice starts at the whole character');
      expect(mapThroughSplice(s, 3), 3);
    });
  });

  group('reconcileBlocks', () {
    test('keeps the objects, adds, removes, and takes the incoming order', () {
      final a = text('a', 'one'), b = text('b', 'two'), c = text('c', 'three');
      final taken = <String>[];
      final r = reconcileBlocks(
        current: [a, b, c],
        incoming: [text('c', 'three'), text('a', 'ONE'), text('d', 'new')],
        held: (_) => false,
        keepWhenRemoved: (_) => false,
        taken: (x) => taken.add(x.id),
      );
      expect(r.blocks.map((x) => x.id), ['c', 'a', 'd']);
      expect(identical(r.blocks[0], c), isTrue);
      expect(identical(r.blocks[1], a), isTrue, reason: 'taken in place');
      expect(a.content['text'], 'ONE');
      expect(r.changed, {'a', 'd'});
      expect(r.removed, {'b'});
      expect(taken, ['a']);
    });

    test('a held block keeps its copy and the incoming one is parked', () {
      final a = text('a', 'mine');
      final r = reconcileBlocks(
        current: [a],
        incoming: [text('a', 'theirs')],
        held: (x) => x.id == 'a',
        keepWhenRemoved: (_) => false,
      );
      expect(a.content['text'], 'mine');
      expect(r.parked['a']!.content['text'], 'theirs');
      expect(r.changed, isEmpty);
    });

    test('a block removed over there but being edited here stays in place', () {
      final a = text('a', '1'), b = text('b', '2'), c = text('c', '3');
      final r = reconcileBlocks(
        current: [a, b, c],
        incoming: [text('a', '1'), text('c', '3')],
        held: (_) => false,
        keepWhenRemoved: (x) => x.id == 'b',
      );
      expect(r.blocks.map((x) => x.id), ['a', 'b', 'c']);
      expect(r.kept, {'b'});
      expect(r.removed, isEmpty);
    });

    test('a block whose type changed is replaced, not mutated', () {
      final a = text('a', 'x');
      final other = Block(id: 'a', type: BlockType.math, x: 0, y: 0);
      final r = reconcileBlocks(
        current: [a],
        incoming: [other],
        held: (_) => false,
        keepWhenRemoved: (_) => false,
      );
      expect(identical(r.blocks.single, other), isTrue);
      expect(a.type, BlockType.text);
    });
  });

  group('held by a drag', () {
    var haveSqlite = false;
    setUpAll(() => haveSqlite = initSqliteForTests());

    test('a box being dragged waits, then keeps where it was put and takes '
        'the other device\'s text', () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final tmp = Directory.systemTemp.createTempSync('onote_drag_hold_');
      final repo = await Repository.openAt(tmp);
      addTearDown(() {
        repo.dispose();
        try {
          tmp.deleteSync(recursive: true);
        } catch (_) {}
      });
      final nb = await repo.createNotebook('Drag');
      final app = AppState(repo)..notebookId = nb.id;
      addTearDown(app.dispose);
      app.reloadNodes();
      final page = app.nodes.firstWhere((n) => n.kind == NodeKind.page).id;
      app.pageId = page;
      final box = text('box', 'hello', y: 300);
      app.blocks = [box];
      app.markDirty();
      await app.flushSave();
      await app.selectPage(page);
      final mine = app.blockById('box')!;

      app.select('box');
      app.setDragging(true);
      app.moveSelectedBy(50, 0);

      final store = OpLogStore.forNotebook(
          repo.notebooks.firstWhere((n) => n.id == nb.id).file);
      store.append('other', [
        Op(
            device: 'other',
            seq: 1,
            lamport: 100000,
            timestamp: 1,
            kind: OpKind.blockPatch,
            version: opPatchVersion,
            data: {
              'pageId': page,
              'blockId': 'box',
              'k': 'text',
              'base': textFingerprint('hello'),
              'at': 5,
              'del': 0,
              'ins': ' world',
            })
      ]);
      await app.syncPull(nb.id);
      expect(mine.content['text'], 'hello',
          reason: 'nothing changes under the drag');
      expect(identical(app.blockById('box'), mine), isTrue);

      app.setDragging(false);
      expect(mine.content['text'], 'hello world');
      expect(mine.x, 50, reason: 'where the person put it');

      await app.flushSave();
      await app.syncPull(nb.id);
      final saved = repo.readPage(nb.id, page).blocks.single;
      expect(saved.content['text'], 'hello world');
      expect(saved.x, 50);
    });
  });
}
