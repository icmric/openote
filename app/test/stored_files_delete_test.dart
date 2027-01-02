// Deleting a notebook's files on purpose (Largest files ▸ Delete).
//
// Made-up notebooks in temporary folders. Two devices are one real app and a
// second device's log written beside it, the way sync_blobs_test.dart does it.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/core/bytes.dart' show sha256Hex;
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/sync/materializer.dart';
import 'package:openote/sync/op.dart';
import 'package:openote/sync/op_log.dart';

import 'support/sqlite.dart';

Op _op(OpKind k, int seq, int lc, Map<String, dynamic> d,
        {String dev = 'dev-a'}) =>
    Op(
        device: dev,
        seq: seq,
        lamport: lc,
        timestamp: 1000 + seq,
        kind: k,
        data: d);

String _hash(int n) => n.toRadixString(16).padLeft(64, '0');

void main() {
  group('blob.forget in the log', () {
    test('the later of put and forget decides, in any arrival order', () {
      final h = _hash(1);
      final put1 = _op(OpKind.blobPut, 1, 10, {'hash': 'sha256:$h'});
      final forget = _op(OpKind.blobForget, 2, 20, {'hash': 'sha256:$h'});
      final put2 = _op(OpKind.blobPut, 3, 30, {'hash': 'sha256:$h'});

      for (final order in [
        [put1, forget],
        [forget, put1],
      ]) {
        final m = Materializer();
        for (final o in order) {
          m.apply(o);
        }
        expect(m.blobs, isEmpty, reason: 'forgotten after it was put');
        expect(m.forgotten, {h});
      }
      for (final order in [
        [put1, forget, put2],
        [put2, forget, put1],
        [forget, put2, put1],
      ]) {
        final m = Materializer();
        for (final o in order) {
          m.apply(o);
        }
        expect(m.blobs, {'sha256:$h'},
            reason: 'the same picture added again comes back');
        expect(m.forgotten, isEmpty);
      }
    });

    test('an older build reads the record as an unknown kind and skips it', () {
      final line = _op(OpKind.blobForget, 1, 1, {'hash': 'sha256:${_hash(2)}'})
          .encode()
          .replaceFirst('blob.forget', 'blob.forget-from-the-future');
      final op = Op.decode(line)!;
      expect(op.kind, OpKind.unknown);
      final m = Materializer()..apply(op);
      expect(m.blobs, isEmpty);
      expect(m.skipped, hasLength(1));
      expect(m.unsupported, isEmpty, reason: 'skippable, never read-only');
    });
  });

  group('OpLogStore.deleteBlob', () {
    test('removes every spelling and nothing else', () {
      final dir = Directory.systemTemp.createTempSync('onote_forget_');
      addTearDown(() => dir.deleteSync(recursive: true));
      final store = OpLogStore(Directory('${dir.path}/x.onotebook'));
      final h = _hash(5), other = _hash(6);
      store.writeBlob(h, Uint8List.fromList([1, 2, 3]));
      store.writeBlob(other, Uint8List.fromList([9]));
      File('${dir.path}/x.onotebook/blobs/$h').writeAsBytesSync([1, 2, 3]);
      File('${dir.path}/x.onotebook/blobs/$h (1).pdf').writeAsBytesSync([1]);
      expect(store.deleteBlob(h), 7);
      expect(store.hasBlob(h), isFalse);
      expect(store.hasBlob(other), isTrue);
      expect(store.deleteBlob('../../etc/passwd'), 0);
    });
  });

  group('in the app', () {
    var haveSqlite = false;
    setUpAll(() => haveSqlite = initSqliteForTests());

    Future<(Repository, AppState, String, String, OpLogStore)> fixture() async {
      final tmp = Directory.systemTemp.createTempSync('onote_delete_');
      addTearDown(() {
        try {
          tmp.deleteSync(recursive: true);
        } catch (_) {}
      });
      final repo = await Repository.openAt(tmp);
      addTearDown(() async {
        await repo.flushWorkspace();
        repo.dispose();
      });
      final nb = await repo.createNotebook('Shared');
      final app = AppState(repo)..notebookId = nb.id;
      app.reloadNodes();
      final pageId = app.nodes.firstWhere((n) => n.kind == NodeKind.page).id;
      await app.selectPage(pageId);
      final ref = repo.notebooks.firstWhere((n) => n.id == nb.id);
      return (repo, app, nb.id, pageId, OpLogStore.forNotebook(ref.file));
    }

    Uint8List bytes(int seed) =>
        Uint8List.fromList(List.generate(4096, (i) => (i * 7 + seed) % 256));

    /// The other device adds a file box showing [bytes] to [pageId].
    String otherAddsFile(OpLogStore store, String pageId, Uint8List data,
        {int from = 1, String boxId = 'file-box'}) {
      final hash = sha256Hex(data);
      store.writeBlob(hash, data);
      store.append('other-device', [
        _op(OpKind.blobPut, from, 500 + from,
            {'hash': 'sha256:$hash', 'mime': 'application/pdf', 'size': data.length},
            dev: 'other-device'),
        _op(OpKind.blockSet, from + 1, 501 + from, {
          'pageId': pageId,
          'block': {
            'id': boxId,
            'type': 'file',
            'x': 0.0,
            'y': 0.0,
            'w': 200.0,
            'content': {'blob': 'sha256:$hash', 'name': 'week2.pdf'}
          }
        }, dev: 'other-device'),
      ]);
      return hash;
    }

    test('deleting a file takes its box off the page, records it, frees it',
        () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (repo, app, nb, pageId, store) = await fixture();
      final data = bytes(1);
      final hash = otherAddsFile(store, pageId, data);
      await app.syncPull(nb);
      expect(repo.readPage(nb, pageId).blocks.any((b) => b.id == 'file-box'),
          isTrue);
      expect(store.hasBlob(hash), isTrue);

      final plan = app.planFileDelete(nb, {hash: data.length});
      expect(plan.hashes, [hash]);
      expect(plan.pages, 1);

      final r = await app.deleteStoredFiles(nb, {hash: data.length});
      expect(r.deleted, 1);
      expect(r.freed, data.length);
      expect(r.pages, 1);
      expect(store.hasBlob(hash), isFalse);
      expect(repo.readPage(nb, pageId).blocks.any((b) => b.id == 'file-box'),
          isFalse);

      // The log says so, so no device expects the file any more.
      final m = Materializer();
      for (final op in store.readAll()) {
        m.apply(op);
      }
      expect(m.forgotten, contains(hash));
      expect(m.blobs, isEmpty);
      expect(m.pages[pageId]?.blocks.containsKey('file-box') ?? false, isFalse);
    });

    test('a file named in a text box is refused, not guessed at', () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (repo, app, nb, pageId, store) = await fixture();
      final data = bytes(2);
      final hash = sha256Hex(data);
      store.writeBlob(hash, data);
      store.append('other-device', [
        _op(OpKind.blobPut, 1, 501,
            {'hash': 'sha256:$hash', 'mime': 'image/png', 'size': data.length},
            dev: 'other-device'),
        _op(OpKind.blockSet, 2, 502, {
          'pageId': pageId,
          'block': {
            'id': 'words',
            'type': 'text',
            'x': 0.0,
            'y': 0.0,
            'w': 300.0,
            'content': {'text': 'See ![](sha256:$hash) for the plan'}
          }
        }, dev: 'other-device'),
      ]);
      await app.syncPull(nb);
      final plan = app.planFileDelete(nb, {hash: data.length});
      expect(plan.isEmpty, isTrue);
      expect(plan.refusedHashes, {hash});
      final r = await app.deleteStoredFiles(nb, {hash: data.length});
      expect(r.deleted, 0);
      expect(store.hasBlob(hash), isTrue);
      expect(repo.readPage(nb, pageId).blocks.any((b) => b.id == 'words'),
          isTrue);
    });

    test('a file another device deleted is freed here when the pull lands',
        () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (repo, app, nb, pageId, store) = await fixture();
      final data = bytes(3);
      final hash = otherAddsFile(store, pageId, data);
      await app.syncPull(nb);
      expect(store.hasBlob(hash), isTrue);

      // The other device takes the box off and forgets the file; the bytes
      // here are a copy it never touched (a server device, say).
      store.append('other-device', [
        _op(OpKind.blockRemove, 3, 600,
            {'pageId': pageId, 'blockId': 'file-box'}, dev: 'other-device'),
        _op(OpKind.blobForget, 4, 601, {'hash': 'sha256:$hash'},
            dev: 'other-device'),
      ]);
      await app.syncPull(nb);
      expect(store.hasBlob(hash), isFalse);
    });

    // Two devices: this one deletes while the other is offline and edits the
    // same page. Its edits arrive afterwards.
    test('an offline device that only added a text box loses nothing, and the '
        'file stays gone', () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (repo, app, nb, pageId, store) = await fixture();
      final data = bytes(5);
      final hash = otherAddsFile(store, pageId, data);
      await app.syncPull(nb);

      final r = await app.deleteStoredFiles(nb, {hash: data.length});
      expect(r.deleted, 1);

      // Written while offline, arrives after: a note on the same page.
      store.append('other-device', [
        _op(OpKind.blockSet, 3, 900, {
          'pageId': pageId,
          'block': {
            'id': 'offline-note',
            'type': 'text',
            'x': 0.0,
            'y': 300.0,
            'w': 300.0,
            'content': {'text': 'typed on the train'}
          }
        }, dev: 'other-device'),
      ]);
      await app.syncPull(nb);
      final ids = [for (final b in repo.readPage(nb, pageId).blocks) b.id];
      expect(ids, contains('offline-note'), reason: 'their typing is kept');
      expect(ids, isNot(contains('file-box')));
      expect(store.hasBlob(hash), isFalse);
    });

    test('an offline device that moved the file box after the delete brings '
        'the box back, never loses its own edit', () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (repo, app, nb, pageId, store) = await fixture();
      final data = bytes(6);
      final hash = otherAddsFile(store, pageId, data);
      await app.syncPull(nb);
      await app.deleteStoredFiles(nb, {hash: data.length});

      store.append('other-device', [
        _op(OpKind.blockSet, 3, 900, {
          'pageId': pageId,
          'block': {
            'id': 'file-box',
            'type': 'file',
            'x': 50.0,
            'y': 50.0,
            'w': 200.0,
            'content': {'blob': 'sha256:$hash', 'name': 'week2.pdf'}
          }
        }, dev: 'other-device'),
      ]);
      await app.syncPull(nb);
      // Their later edit wins over the removal. The page must still open, and
      // the log must say what is true: the file was forgotten, then a box
      // named it again. Nothing throws and nothing else on the page changes.
      final page = repo.readPage(nb, pageId);
      expect(page.blocks.any((b) => b.id == 'file-box'), isTrue);
      expect(app.notebookIsReadOnly(nb), isFalse);
    });

    test('a forgotten file still named by a page is not deleted by the pull',
        () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (repo, app, nb, pageId, store) = await fixture();
      final data = bytes(4);
      final hash = otherAddsFile(store, pageId, data);
      await app.syncPull(nb);
      // A forget with the box still on the page: the page wins, the bytes stay.
      store.append('other-device', [
        _op(OpKind.blobForget, 3, 600, {'hash': 'sha256:$hash'},
            dev: 'other-device'),
      ]);
      await app.syncPull(nb);
      expect(store.hasBlob(hash), isTrue);
    });

    test('earlier saves of drawings go only when old and shown nowhere',
        () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (repo, app, nb, pageId, store) = await fixture();
      Uint8List drawing(int n) =>
          Uint8List.fromList([0x4F, 0x49, 0x53, 0x31, 1, 0, n, n, n, n]);
      final old = drawing(1), fresh = drawing(2), shown = drawing(3);
      final oldH = sha256Hex(old), freshH = sha256Hex(fresh);
      final shownH = sha256Hex(shown);
      for (final e in {oldH: old, freshH: fresh, shownH: shown}.entries) {
        store.writeBlob(e.key, e.value);
      }
      final long = DateTime.now().subtract(const Duration(days: 40));
      store.blobFile(oldH)!.setLastModifiedSync(long);
      store.blobFile(shownH)!.setLastModifiedSync(long);
      // One page still shows `shown` as a drawing.
      store.append('other-device', [
        _op(OpKind.blockSet, 1, 501, {
          'pageId': pageId,
          'block': {
            'id': 'ink-1',
            'type': 'ink',
            'x': 0.0,
            'y': 0.0,
            'w': 100.0,
            'content': {
              'ink': {'v': 1, 'base': 'sha256:$shownH', 'n': 1}
            }
          }
        }, dev: 'other-device'),
      ]);
      await app.syncPull(nb);

      final can = await app.deletableEarlierSaves(nb);
      expect(can.keys, [oldH]);

      final r = await app.deleteStoredFiles(nb, can);
      expect(r.deleted, 1);
      expect(store.hasBlob(oldH), isFalse);
      expect(store.hasBlob(freshH), isTrue, reason: 'too recent');
      expect(store.hasBlob(shownH), isTrue, reason: 'a page shows it');
    });
  });
}
