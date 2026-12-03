// Backups that keep themselves (restore plan, step C): pictures and files
// stored once and shared, the rest compressed, each copy checked, nothing
// taken when nothing changed, and a default backup on every notebook.
//
// Everything is in folders this test makes. No real notebook is touched.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/sync/mirrors.dart';

import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  group('the backup folder', () {
    late Directory root, src, dest;
    late String holder;

    setUp(() {
      root = Directory.systemTemp.createTempSync('onote_backup_store_');
      src = Directory(p.join(root.path, 'Notes.onotebook'))..createSync();
      Directory(p.join(src.path, 'ops')).createSync();
      File(p.join(src.path, 'ops', 'dev-a.oplog')).writeAsStringSync('{"op":"one"}\n' * 200);
      Directory(p.join(src.path, 'blobs')).createSync();
      File(p.join(src.path, 'blobs', 'aa.blob')).writeAsStringSync('picture A');
      File(p.join(src.path, 'manifest.json'))
          .writeAsStringSync('{"notebookId":"nb-1"}');
      dest = Directory(p.join(root.path, 'backups'))..createSync();
      holder = p.join(dest.path, 'Notes.onotebook');
    });
    tearDown(() {
      try {
        root.deleteSync(recursive: true);
      } catch (_) {}
    });

    MirrorTarget target({int keep = 10}) => MirrorTarget(
        path: dest.path, keepVersions: keep, every: const Duration(hours: 1));

    /// Make every file in the notebook look last written at [t].
    void touchAll(DateTime t) {
      for (final f in src.listSync(recursive: true).whereType<File>()) {
        f.setLastModifiedSync(t);
      }
    }

    Map list(String copy) =>
        jsonDecode(File(p.join(copy, 'files.json')).readAsStringSync()) as Map;

    test('pictures are stored once and shared; the rest is compressed',
        () async {
      final first = await mirrorNotebook(src.path, target(),
          now: DateTime(2026, 11, 1, 9), force: true);
      final second = await mirrorNotebook(src.path, target(),
          now: DateTime(2026, 11, 1, 12), force: true);

      expect(File(p.join(holder, 'store', 'blobs', 'aa.blob')).readAsStringSync(),
          'picture A');
      for (final copy in [first!, second!]) {
        expect(list(copy)['blobs'], ['aa.blob']);
        expect(Directory(p.join(copy, 'blobs')).existsSync(), isFalse,
            reason: 'not a second copy of the picture');
        final gz = File(p.join(copy, 'ops', 'dev-a.oplog.gz'));
        expect(utf8.decode(gzip.decode(gz.readAsBytesSync())),
            '{"op":"one"}\n' * 200);
        expect(gz.lengthSync(),
            lessThan(File(p.join(src.path, 'ops', 'dev-a.oplog')).lengthSync()));
        expect(File(p.join(copy, 'manifest.json')).existsSync(), isTrue);
      }
    });

    test('nothing changed means no copy, however long it has been', () async {
      final at = DateTime(2026, 11, 1, 9);
      touchAll(at.subtract(const Duration(hours: 1)));
      await mirrorNotebook(src.path, target(), now: at, force: true);
      // A week later, nothing written since the copy.
      expect(
          await mirrorNotebook(src.path, target(),
              now: at.add(const Duration(days: 7))),
          isNull);
      // Then something is.
      touchAll(at.add(const Duration(days: 2)));
      expect(
          await mirrorNotebook(src.path, target(),
              now: at.add(const Duration(days: 7))),
          isNotNull);
    });

    /// A second notebook whose folder has the same NAME as [src], so both
    /// land in one holder under a backup target (#109).
    Directory sameNameOther() {
      final o = Directory(p.join(root.path, 'elsewhere', 'Notes.onotebook'))
        ..createSync(recursive: true);
      Directory(p.join(o.path, 'ops')).createSync();
      File(p.join(o.path, 'ops', 'dev-b.oplog'))
          .writeAsStringSync('{"op":"two"}\n' * 50);
      File(p.join(o.path, 'manifest.json'))
          .writeAsStringSync('{"notebookId":"nb-2"}');
      return o;
    }

    test('one notebook\'s backup never prunes another\'s copies (#109)',
        () async {
      final other = sameNameOther();
      final a = await mirrorNotebook(src.path, target(keep: 1),
          now: DateTime(2026, 11, 1, 9), force: true);
      final b = await mirrorNotebook(other.path, target(keep: 1),
          now: DateTime(2026, 11, 1, 12), force: true);
      expect(Directory(b!).existsSync(), isTrue);
      expect(Directory(a!).existsSync(), isTrue,
          reason: 'notebook A\'s only copy belongs to A, not to B\'s count');
    });

    test('another notebook\'s recent copy does not make this one "not due"'
        ' (#109)', () async {
      final other = sameNameOther();
      await mirrorNotebook(src.path, target(),
          now: DateTime(2026, 11, 1, 9), force: true);
      // Half an hour later, under the one-hour interval: B has no copy of its
      // own, so it is due whatever A's newest copy says.
      final b = await mirrorNotebook(other.path, target(),
          now: DateTime(2026, 11, 1, 9, 30));
      expect(b, isNotNull);
    });

    test('a failed container snapshot fails the backup and prunes nothing (#88)',
        () async {
      final container = File(p.join(root.path, 'Notes.onote'))
        ..writeAsStringSync('live WAL-mode file');
      final first = await mirrorNotebook(src.path, target(keep: 1),
          containerPath: container.path,
          snapshot: (dest) {
            File(dest).writeAsStringSync('snapshot');
            return true;
          },
          now: DateTime(2026, 11, 1, 9),
          force: true);
      expect(first, isNotNull);

      await expectLater(
          mirrorNotebook(src.path, target(keep: 1),
              containerPath: container.path,
              snapshot: (dest) => false,
              now: DateTime(2026, 11, 2, 9),
              force: true),
          throwsA(isA<FileSystemException>()));

      expect(Directory(first!).existsSync(), isTrue,
          reason: 'the older, good copy must not be pruned behind a bad one');
      expect(
          Directory(holder)
              .listSync()
              .whereType<Directory>()
              .where((d) => !p.basename(d.path).startsWith('store'))
              .length,
          1,
          reason: 'no partial or promoted bad copy is left');
    });

    test('a picture goes from the store once no copy needs it', () async {
      final at = DateTime(2026, 11, 1, 9);
      await mirrorNotebook(src.path, target(keep: 1), now: at, force: true);
      final a = File(p.join(holder, 'store', 'blobs', 'aa.blob'));
      // Stored more than a day ago, so not one a copy in progress could need.
      a.setLastModifiedSync(at.subtract(const Duration(days: 3)));
      File(p.join(src.path, 'blobs', 'aa.blob')).deleteSync();
      File(p.join(src.path, 'blobs', 'bb.blob')).writeAsStringSync('picture B');

      await mirrorNotebook(src.path, target(keep: 1),
          now: at.add(const Duration(hours: 2)), force: true);
      expect(datedCopiesIn(holder), hasLength(1));
      expect(a.existsSync(), isFalse);
      expect(File(p.join(holder, 'store', 'blobs', 'bb.blob')).existsSync(), isTrue);
    });

    test('a copy whose list cannot be read stops anything being removed',
        () async {
      final at = DateTime(2026, 11, 1, 9);
      await mirrorNotebook(src.path, target(), now: at, force: true);
      final a = File(p.join(holder, 'store', 'blobs', 'aa.blob'))
        ..setLastModifiedSync(at.subtract(const Duration(days: 3)));
      // A dated copy with a damaged list.
      final odd = Directory(p.join(holder, '2026-10-01_090000'))..createSync();
      File(p.join(odd.path, 'files.json')).writeAsStringSync('{not json');
      File(p.join(src.path, 'blobs', 'aa.blob')).deleteSync();

      await mirrorNotebook(src.path, target(),
          now: at.add(const Duration(hours: 2)), force: true);
      expect(a.existsSync(), isTrue, reason: 'unsure, so nothing goes');
    });

    test('a copy opens as a new notebook from the store, unpacked elsewhere',
        () async {
      final copy = (await mirrorNotebook(src.path, target(),
          now: DateTime(2026, 11, 1, 9), force: true))!;
      // Give it a notebook file to open (a real one is the SQLite snapshot).
      final gz = File(p.join(copy, 'Notes.onote.gz'))
        ..writeAsBytesSync(gzip.encode(utf8.encode('the notebook file')));
      final scratch = p.join(root.path, 'scratch');
      final before = gz.readAsBytesSync();

      final out = (await unpackBackup(copy, scratch))!;
      expect(File(out.container).readAsStringSync(), 'the notebook file');
      expect(File(p.join(out.logDir, 'blobs', 'aa.blob')).readAsStringSync(),
          'picture A');
      expect(p.isWithin(scratch, out.container), isTrue);
      expect(gz.readAsBytesSync(), before, reason: 'the backup is only read');
    });

    test('a copy missing a picture it lists opens nothing', () async {
      final copy = (await mirrorNotebook(src.path, target(),
          now: DateTime(2026, 11, 1, 9), force: true))!;
      File(p.join(copy, 'Notes.onote.gz'))
          .writeAsBytesSync(gzip.encode(utf8.encode('x')));
      File(p.join(holder, 'store', 'blobs', 'aa.blob')).deleteSync();
      expect(await unpackBackup(copy, p.join(root.path, 'scratch')), isNull);
    });

    test('a copy whose list names a path outside the store opens nothing (#70)',
        () async {
      final copy = (await mirrorNotebook(src.path, target(),
          now: DateTime(2026, 11, 1, 9), force: true))!;
      File(p.join(copy, 'Notes.onote.gz'))
          .writeAsBytesSync(gzip.encode(utf8.encode('x')));
      // A decoy the traversal would read, beside the store.
      File(p.join(root.path, 'decoy.txt')).writeAsStringSync('secret');
      final scratch = p.join(root.path, 'scratch');
      for (final bad in <Object?>[
        '../../decoy.txt',
        p.join(root.path, 'decoy.txt'),
        'a/b.blob',
        42,
      ]) {
        File(p.join(copy, 'files.json'))
            .writeAsStringSync(jsonEncode({'v': 1, 'blobs': [bad], 'media': []}));
        expect(await unpackBackup(copy, scratch), isNull, reason: '$bad');
        expect(File(p.join(root.path, 'decoy.txt')).readAsStringSync(), 'secret');
      }
      // A list that is not a list.
      File(p.join(copy, 'files.json'))
          .writeAsStringSync(jsonEncode({'v': 1, 'blobs': 'x', 'media': []}));
      expect(await unpackBackup(copy, scratch), isNull);
      expect(Directory(scratch).existsSync() &&
              Directory(scratch).listSync(recursive: true).any(
                  (e) => e.path.endsWith('decoy.txt')),
          isFalse);
    });

    test('two notebooks backed up in the same second keep both copies (#109)',
        () async {
      final other = sameNameOther();
      final at = DateTime(2026, 11, 1, 9);
      final a = await mirrorNotebook(src.path, target(), now: at, force: true);
      final b = await mirrorNotebook(other.path, target(), now: at, force: true);
      expect(a, isNot(b));
      expect(Directory(a!).existsSync(), isTrue);
      expect(File(p.join(a, 'manifest.json')).readAsStringSync(), contains('nb-1'));
      expect(File(p.join(b!, 'manifest.json')).readAsStringSync(), contains('nb-2'));
    });

    test('a whole-folder copy from before still opens as it is', () async {
      final old = Directory(p.join(holder, '2026-01-01_090000'))
        ..createSync(recursive: true);
      Directory(p.join(old.path, 'ops')).createSync();
      File(p.join(old.path, 'ops', 'dev-a.oplog')).writeAsStringSync('{}\n');
      File(p.join(old.path, 'Notes.onote')).writeAsStringSync('old file');
      final out = (await unpackBackup(old.path, p.join(root.path, 'scratch')))!;
      expect(out.container, p.join(old.path, 'Notes.onote'));
      expect(out.logDir, old.path);
    });

    test('the Git history is left out of a copy', () async {
      // Owner, 1 Dec 2026: 30 MB of Git in every copy of a 2 MB notebook.
      Directory(p.join(src.path, '.git', 'objects')).createSync(recursive: true);
      File(p.join(src.path, '.git', 'objects', 'pack'))
          .writeAsStringSync('x' * 5000);
      final copy = await mirrorNotebook(src.path, target(),
          now: DateTime(2026, 11, 1, 9), force: true);
      expect(Directory(p.join(copy!, '.git')).existsSync(), isFalse);
      expect(File(p.join(copy, 'ops', 'dev-a.oplog.gz')).existsSync(), isTrue,
          reason: 'the rest of the notebook is still there');
    });

    test('existing copies lose their Git history and nothing else', () async {
      final copy = (await mirrorNotebook(src.path, target(),
          now: DateTime(2026, 11, 1, 9), force: true))!;
      // As a copy taken before 1 Dec 2026 has it.
      File(p.join(copy, '.git', 'objects', 'pack'))
        ..createSync(recursive: true)
        ..writeAsStringSync('x' * 5000);
      // A `.git` anywhere else is not ours to remove.
      final other = Directory(p.join(holder, 'not-a-copy', '.git'))
        ..createSync(recursive: true);
      final before = Directory(copy)
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => !f.path.contains('.git'))
          .map((f) => f.path)
          .toSet();

      final r = await dropGitFromBackups(holder);
      expect(r.failed, isFalse);
      expect(r.freed, 5000);
      expect(Directory(p.join(copy, '.git')).existsSync(), isFalse);
      expect(other.existsSync(), isTrue);
      expect(
          Directory(copy).listSync(recursive: true).whereType<File>().map((f) => f.path).toSet(),
          before);
      // Run again: nothing left to do.
      expect((await dropGitFromBackups(holder)).freed, 0);
    });

    test('deleting a notebook takes its shared pictures too', () async {
      await mirrorNotebook(src.path, target(),
          now: DateTime(2026, 11, 1, 9), force: true);
      await deleteBackupsOf(dest.path, src.path, notebookId: 'nb-1');
      expect(Directory(holder).existsSync(), isFalse);
    });
  });

  group('the default backup', () {
    late Directory tmp;
    late Repository repo;
    late AppState app;

    tearDown(() {
      app.dispose();
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });

    Future<String> boot() async {
      tmp = Directory.systemTemp.createTempSync('onote_backup_default_');
      repo = await Repository.openAt(tmp);
      final nb = (await repo.createNotebook('Biology')).id;
      app = AppState(repo)..notebookId = nb;
      app.reloadNodes();
      await app.selectPage(app.nodes.firstWhere((n) => n.kind == NodeKind.page).id);
      // Off until it is turned on: nothing is written anywhere on its own.
      expect(app.mirrorsFor(nb), isEmpty);
      expect(app.backsUpOnThisDevice(nb), isFalse);
      // Something written, so the notebook has a history to back up.
      app.blocks = [
        Block(type: BlockType.text, x: 50, y: 100, content: {'text': 'cells'})
      ];
      app.markDirty();
      await app.flushSave();
      await app.awaitMirrorRun(nb);
      expect(app.mirrorsFor(nb), isEmpty);
      app.setBackupOnThisDevice(nb, true);
      await app.awaitMirrorRun(nb);
      return nb;
    }

    test('one switch turns on a backup on this device',
        () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final nb = await boot();
      expect(app.mirrorTroubleFor(nb), isEmpty);

      final t = app.mirrorsFor(nb).single;
      expect(t.isDefault, isTrue);
      expect(t.path, p.join(tmp.path, '.backups'));
      expect(datedCopiesIn(backupHolderOf(t.path, app.notebookLogDir(nb)!)),
          hasLength(1));
      // On the same device it is no protection against losing it: the dot
      // does not call the notebook backed up.
      expect(app.syncStatus(nb).mirrors, 0);
    });

    test('the default is five copies, one a day, and can be restored from',
        () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final nb = await boot();
      final t = app.mirrorsFor(nb).single;
      expect(t.keepVersions, 5);
      expect(t.every, const Duration(days: 1));
      final c = app.backupCopiesAt(nb, t.path)!;
      expect(c.count, 1);
      expect(c.holder, backupHolderOf(t.path, app.notebookLogDir(nb)!));
      expect(app.backupCopiesAt(nb, '/somewhere/else'), isNull);
    });

    test('Restore a backup lists it, and leaves out a folder with no copies',
        () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final nb = await boot();
      final t = app.mirrorsFor(nb).single;
      // Something in Openote's own backup folder that holds no dated copy.
      Directory(p.join(t.path, 'Empty.onotebook')).createSync(recursive: true);
      expect(app.backupFoldersWithCopies(),
          [backupHolderOf(t.path, app.notebookLogDir(nb)!)]);
    });

    test('switched off, it stays off and its copies stay restorable',
        () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final nb = await boot();
      final holder = app.backupFoldersWithCopies().single;
      app.setBackupOnThisDevice(nb, false);
      await app.runMirrors(nb, force: true);
      expect(app.mirrorsFor(nb), isEmpty);
      expect(app.backsUpOnThisDevice(nb), isFalse);
      expect(app.backupFoldersWithCopies(), [holder]);
    });
  });

  group('an old default backup', () {
    const path = '/b';
    MirrorTarget? read(Map<String, Object?> j) => MirrorTarget.fromJson(j);

    test('nobody changed it: it moves to the new default', () {
      for (final j in [
        {'path': path, 'keep': 10, 'everyMinutes': 2880, 'label': 'default'},
        // Saved before backups had a schedule.
        {'path': path, 'keep': 10, 'label': 'default'},
      ]) {
        expect(isUntouchedOldDefault(read(j)!, j), isTrue, reason: '$j');
      }
    });

    test('changed by someone, or not the default: left as it is', () {
      for (final j in [
        {'path': path, 'keep': 10, 'everyMinutes': 1440, 'label': 'default'},
        {'path': path, 'keep': 3, 'everyMinutes': 2880, 'label': 'default'},
        {'path': path, 'keep': 10, 'everyMinutes': 2880},
      ]) {
        expect(isUntouchedOldDefault(read(j)!, j), isFalse, reason: '$j');
      }
    });
  });
}
