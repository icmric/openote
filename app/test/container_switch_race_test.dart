// A notebook's container is copied, the copy is checked, and only then does the registry name the copy.
// Both the copy and its check wait on the disk, and a save, a scan or the folder watcher touching the
// notebook in between opens the OLD file and may write to it. The write lands in the old file's `-wal`,
// which the byte comparison does not read, so the copy does not have it, and the old file is dropped
// afterwards. Each of the three places that switch a container has to notice and copy again.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as raw;

import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/free_space.dart';
import 'package:openote/store/repository.dart';

import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  Future<(Repository, AppState, String, Directory)> fixture(String name) async {
    final tmp = Directory.systemTemp.createTempSync(name);
    final repo = await Repository.openAt(tmp);
    final nb = await repo.createNotebook('Racer');
    final app = AppState(repo)
      ..notebookId = nb.id
      ..spellCheckEnabled = false;
    addTearDown(() async {
      try {
        await app.settleBackgroundWork();
        await repo.flushWorkspace();
      } catch (_) {}
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    app.reloadNodes();
    app.pageId = app.nodes.firstWhere((n) => n.kind == NodeKind.page).id;
    FreeSpace.overrideForTest = (_) => 8 * 1024 * 1024 * 1024;
    app.blocks = [
      Block(type: BlockType.text, x: 0, y: 0, content: {'text': 'before'})
    ];
    app.markDirty();
    await app.flushSave();
    await app.settleBackgroundWork();
    return (repo, app, nb.id, tmp);
  }

  String fileOf(Repository repo, String nb) =>
      repo.notebooks.firstWhere((n) => n.id == nb).file;

  /// Something typed while the copy is being made: a section written the way a save writes it.
  /// False when the write was refused: Windows keeps a file being copied closed to writers, and a
  /// refused write is an error the person sees, not a silent loss, so there is nothing to keep.
  bool typeLate(Repository repo, String nb) {
    try {
      repo.upsertNode(
          nb,
          TreeNode(
              id: 'late-section',
              kind: NodeKind.section,
              title: 'Typed during the copy',
              position: 'z'));
      return true;
    } catch (_) {
      return false;
    }
  }

  bool hasLate(String file) {
    final db = raw.sqlite3.open(file);
    try {
      return db
          .select("SELECT 1 FROM nodes WHERE id = 'late-section'")
          .isNotEmpty;
    } finally {
      db.dispose();
    }
  }

  test('undoing the storage change keeps what was written while it copied',
      () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (repo, app, nb, _) = await fixture('onote_race_undemote_');
    expect((await app.reclaimContainerBlobs(nb)).refusal, isNull);
    expect((await app.demoteContainerToCache(nb)).done, isTrue);
    final pending = repo.undemoteContainerFromCache(nb);
    final wrote = typeLate(repo, nb);
    final back = await pending;
    expect(back.done, isTrue, reason: '${back.refusal} ${back.details}');
    expect(!wrote || hasLate(fileOf(repo, nb)), isTrue,
        reason: 'the file the notebook now uses must hold what was typed');
  });

  test('switching the storage keeps what was written while it copied',
      () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (repo, app, nb, _) = await fixture('onote_race_demote_');
    expect((await app.reclaimContainerBlobs(nb)).refusal, isNull);
    final pending = repo.demoteContainerToCache(nb);
    final wrote = typeLate(repo, nb);
    final out = await pending;
    expect(out.done, isTrue, reason: '${out.refusal} ${out.details}');
    expect(!wrote || hasLate(fileOf(repo, nb)), isTrue,
        reason: 'the file the notebook now uses must hold what was typed');
  });

  test('moving a container out of a synced folder keeps what was written while it copied',
      () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final root = Directory.systemTemp.createTempSync('onote_race_move_');
    addTearDown(() {
      try {
        root.deleteSync(recursive: true);
      } catch (_) {}
    });
    final ws = Directory(p.join(root.path, 'ws'))..createSync();
    final drive = Directory(p.join(root.path, 'Drive'))..createSync();
    final repo = await Repository.openAt(ws);
    final nb = await repo.createNotebook('Racer');
    final ref = repo.notebooks.firstWhere((n) => n.id == nb.id);
    final logs = Directory(ref.logDirPath);
    final oldFile = ref.file;
    await repo.flushWorkspace();
    repo.dispose();

    // The container where an older build left it: in the synced folder.
    final inDrive = p.join(drive.path, 'Racer.onote');
    File(oldFile).copySync(inDrive);
    for (final f in [oldFile, '$oldFile-wal', '$oldFile-shm']) {
      try {
        File(f).deleteSync();
      } catch (_) {}
    }
    final logsInDrive = Directory(p.join(drive.path, 'Racer.onotebook'))
      ..createSync(recursive: true);
    for (final e in (logs.existsSync()
        ? logs.listSync(recursive: true).whereType<File>()
        : const <File>[])) {
      final t = p.join(logsInDrive.path, p.relative(e.path, from: logs.path));
      Directory(p.dirname(t)).createSync(recursive: true);
      e.copySync(t);
    }
    if (logs.existsSync()) logs.deleteSync(recursive: true);
    final wsFile = File(p.join(ws.path, 'workspace.json'));
    final j = jsonDecode(wsFile.readAsStringSync()) as Map<String, dynamic>;
    ((j['notebooks'] as List).single as Map)['file'] = inDrive;
    wsFile.writeAsStringSync(jsonEncode(j));

    final repo2 = await Repository.openAt(ws);
    addTearDown(repo2.dispose);
    expect(repo2.notebooks.single.file, inDrive);
    final pending = repo2.moveContainerOutOfSyncFolder(nb.id);
    final wrote = typeLate(repo2, nb.id);
    final moved = await pending;
    expect(p.isWithin(ws.path, moved), isTrue);
    expect(repo2.notebooks.single.file, moved);
    expect(!wrote || hasLate(moved), isTrue,
        reason: 'the file the notebook now uses must hold what was typed');
  });
}
