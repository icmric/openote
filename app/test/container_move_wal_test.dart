// A container move must not copy a main file whose `-wal` is not folded in
// (#109). SQLite's checkpoint does not throw when a reader blocks it; it
// reports "busy". `checkpointAndClose` used to swallow that, and the mover then
// copied the main file, deleted the original, and lost what the `-wal` held.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as raw;

import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';

import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  test('a blocked checkpoint stops the move and leaves the original alone',
      () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final root = Directory.systemTemp.createTempSync('onote_move_wal_');
    addTearDown(() {
      try {
        root.deleteSync(recursive: true);
      } catch (_) {}
    });
    final ws = Directory(p.join(root.path, 'ws'))..createSync();
    final shared = Directory(p.join(root.path, 'Drive'))..createSync();

    // A notebook, then put its container where an older build left it: in the
    // synced folder, with the registry pointing there.
    final repo = await Repository.openAt(ws);
    final nb = await repo.createNotebook('Mover');
    final app = AppState(repo)..notebookId = nb.id;
    app.reloadNodes();
    app.pageId = app.nodes.firstWhere((n) => n.kind == NodeKind.page).id;
    app.blocks = [
      Block(type: BlockType.text, x: 0, y: 0, content: {'text': 'precious'})
    ];
    app.markDirty();
    await app.flushSave();
    final ref = repo.notebooks.firstWhere((n) => n.id == nb.id);
    final logs = Directory(ref.logDirPath);
    final oldFile = ref.file;
    await repo.flushWorkspace();
    repo.dispose();

    final inDrive = p.join(shared.path, 'Mover.onote');
    File(oldFile).copySync(inDrive);
    for (final f in [oldFile, '$oldFile-wal', '$oldFile-shm']) {
      try {
        File(f).deleteSync();
      } catch (_) {}
    }
    final logsInDrive = Directory(p.join(shared.path, 'Mover.onotebook'))
      ..createSync(recursive: true);
    for (final e in logs.listSync(recursive: true).whereType<File>()) {
      final t = p.join(logsInDrive.path, p.relative(e.path, from: logs.path));
      Directory(p.dirname(t)).createSync(recursive: true);
      e.copySync(t);
    }
    logs.deleteSync(recursive: true);
    final wsFile = File(p.join(ws.path, 'workspace.json'));
    final j = jsonDecode(wsFile.readAsStringSync()) as Map<String, dynamic>;
    ((j['notebooks'] as List).single as Map)['file'] = inDrive;
    wsFile.writeAsStringSync(jsonEncode(j));

    final repo2 = await Repository.openAt(ws);
    addTearDown(repo2.dispose);
    final app2 = AppState(repo2);
    addTearDown(app2.dispose);

    // Another connection reads while a third writes after it: the checkpoint
    // cannot finish past the reader's snapshot.
    final reader = raw.sqlite3.open(inDrive);
    final writer = raw.sqlite3.open(inDrive);
    addTearDown(() {
      try {
        reader.dispose();
      } catch (_) {}
      writer.dispose();
    });
    reader.execute('BEGIN');
    reader.select('SELECT count(*) FROM nodes');
    writer.execute("INSERT OR REPLACE INTO notebook_meta VALUES ('probe','x')");

    final bytesBefore = File(inDrive).readAsBytesSync();
    await expectLater(
        repo2.moveContainerOutOfSyncFolder(nb.id), throwsA(isA<StateError>()));

    expect(File(inDrive).existsSync(), isTrue,
        reason: 'the original must not be deleted');
    expect(File(inDrive).readAsBytesSync(), bytesBefore);
    expect(repo2.notebooks.single.file, inDrive,
        reason: 'the registry still names the original');
    expect(
        Directory(ws.path)
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.onote')),
        isEmpty,
        reason: 'no half-made copy is left in the workspace');

    // Once the reader lets go, the same move works and keeps the notes.
    reader.execute('ROLLBACK');
    final moved = await repo2.moveContainerOutOfSyncFolder(nb.id);
    expect(p.isWithin(ws.path, moved), isTrue);
    final pages =
        repo2.loadNodes(nb.id).where((n) => n.kind == NodeKind.page).toList();
    expect(repo2.readPage(nb.id, pages.first.id).blocks.single.content['text'],
        'precious');
  });
}
