// The small sync fixes that need no redesign ("Before S1" in
// docs/planning/sync-core-rework.md): blob hashes checked at the one place blob
// files are reached (#78), a picture cut short in a shared folder is sent again
// (#71), and a pull reloads the open page only when it is that notebook's page
// (#109).
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:openote/export/export_request.dart' show blobsOfBlock;
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/notebook_writer.dart' show sha256Hex;
import 'package:openote/store/repository.dart';
import 'package:openote/sync/folder_bridge.dart';
import 'package:openote/sync/folder_publish.dart';
import 'package:openote/sync/op.dart';
import 'package:openote/sync/op_log.dart';

import 'support/dir_folder.dart';
import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late Directory root;
  setUp(() => root = Directory.systemTemp.createTempSync('onote_before_s1_'));
  tearDown(() {
    try {
      root.deleteSync(recursive: true);
    } catch (_) {}
  });

  group('#78: a blob hash is checked where blob files are reached', () {
    test('validBlobHash takes only a real hash', () {
      final h = 'ab' * 32;
      expect(validBlobHash(h), h);
      expect(validBlobHash('sha256:$h'), h);
      expect(validBlobHash('sha256:${h.toUpperCase()}'), h);
      expect(validBlobHash('sha256:../../decoy'), isNull);
      expect(validBlobHash('../../${h.substring(6)}'), isNull);
      expect(validBlobHash('/etc/passwd'), isNull);
      expect(validBlobHash(''), isNull);
      expect(validBlobHash('${h}0'), isNull);
      expect(validBlobHash('x sha256:$h'), isNull);
    });

    test('a traversal hash reads, matches and writes nothing outside blobs/',
        () {
      final store = OpLogStore(Directory(p.join(root.path, 'nb.onotebook')))
        ..blobsDir.createSync(recursive: true);
      // A file beside the notebook, where `blobs/../../decoy` lands.
      final decoy = File(p.join(root.path, 'decoy'))
        ..writeAsBytesSync([1, 2, 3]);
      const evil = 'sha256:../../decoy';
      expect(store.hasBlob(evil), isFalse);
      expect(store.readBlob(evil), isNull);
      expect(store.blobBytesMatch(evil), isFalse);
      expect(store.blobFile(evil), isNull);
      store.writeBlob('../../written', Uint8List.fromList([9]));
      expect(File(p.join(root.path, 'written')).existsSync(), isFalse);
      store.discardBlob(evil);
      expect(decoy.existsSync(), isTrue, reason: 'never deleted through a hash');
      expect(store.tidyRenamedCopies([evil]), 0);
    });

    test('an export names only real blob hashes', () {
      final h = 'cd' * 32;
      final b = Block(
          type: BlockType.image,
          x: 0,
          y: 0,
          content: {'blob': 'sha256:../../decoy', 'pdf': 'sha256:$h'});
      expect(blobsOfBlock(b), {h});
    });
  });

  group('#71: a picture cut short in the folder is sent again', () {
    Uint8List picture() =>
        Uint8List.fromList(List<int>.generate(200, (i) => (i * 7 + 3) % 251));

    test('push replaces a shorter copy under the same name', () async {
      final local = Directory(p.join(root.path, 'local'));
      final bytes = picture();
      final hash = sha256Hex(bytes);
      File(p.join(local.path, 'ops', 'me.oplog'))
        ..createSync(recursive: true)
        ..writeAsStringSync('{"op":"one"}\n');
      File(p.join(local.path, 'blobs', '$hash.blob'))
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes);
      final drive = Directory(p.join(root.path, 'drive'));
      Directory(p.join(drive.path, 'ops')).createSync(recursive: true);
      final there = File(p.join(drive.path, 'blobs', '$hash.blob'))
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes.sublist(0, 50));

      final bridge = FolderBridge(
          folder: DirFolder(drive, allowWrites: true),
          logDirPath: local.path,
          ownDevice: 'me');
      final r = await bridge.push();
      expect(r.blobs, 1);
      expect(there.readAsBytesSync(), bytes);

      // Whole now, so the next push leaves it alone.
      final again = await bridge.push();
      expect(again.blobs, 0);
    });

    test('a second publish replaces a picture an earlier try cut short',
        () async {
      final local = Directory(p.join(root.path, 'local'));
      final bytes = picture();
      final hash = sha256Hex(bytes);
      File(p.join(local.path, 'ops', 'dev-a.oplog'))
        ..createSync(recursive: true)
        ..writeAsStringSync('{"op":"one"}\n');
      File(p.join(local.path, 'blobs', '$hash.blob'))
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes);
      final drive = Directory(p.join(root.path, 'drive'))..createSync();
      final folder = DirFolder(drive, allowWrites: true);
      Future<PublishedFolder> go() => publishNotebookToFolder(folder,
          logDir: local,
          title: 'Study',
          notebookId: 'nb-1',
          manifest: {'notebookId': 'nb-1', 'title': 'Study'});
      final first = await go();
      final there = File(p.join(drive.path, first.root, 'blobs', '$hash.blob'));
      there.writeAsBytesSync(bytes.sublist(0, 10));
      folder.writes.clear();
      await go();
      expect(there.readAsBytesSync(), bytes);
      expect(folder.writes.map(p.basename), ['$hash.blob']);
    });
  });

  group('#109: the pull reloads only its own notebook\'s open page', () {
    test('a pull of another notebook with the same page id leaves the '
        'editor alone', () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final repo = await Repository.openAt(root);
      addTearDown(repo.dispose);
      final a = await repo.createNotebook('A');
      final b = await repo.createNotebook('B');
      final app = AppState(repo)..notebookId = a.id;
      app.reloadNodes();
      final sharedPageId =
          app.nodes.firstWhere((n) => n.kind == NodeKind.page).id;

      // Notebook B is open, on a page whose id is the same as A's (a
      // duplicated notebook keeps its page ids).
      app.notebookId = b.id;
      app.reloadNodes();
      app.pageId = sharedPageId;
      final mine = Block(
          id: 'mine', type: BlockType.text, x: 0, y: 0, content: {'text': 'B'});
      app.blocks = [mine];

      final refA = repo.notebooks.firstWhere((n) => n.id == a.id);
      OpLogStore.forNotebook(refA.file).append('other', [
        Op(
            device: 'other',
            seq: 1,
            lamport: 9,
            timestamp: 1,
            kind: OpKind.blockSet,
            data: {
              'pageId': sharedPageId,
              'block': {
                'id': 'theirs',
                'type': 'text',
                'x': 0,
                'y': 0,
                'w': 320,
                'content': {'text': 'from A'}
              }
            }),
      ]);
      expect(await app.syncPull(a.id), 1);

      expect(app.notebookId, b.id);
      expect(app.blocks.map((x) => x.id), ['mine'],
          reason: 'notebook A\'s page must not be loaded into B\'s editor');
      // And A itself got it.
      expect(repo.readPage(a.id, sharedPageId).blocks.map((x) => x.id),
          contains('theirs'));
    });
  });
}
