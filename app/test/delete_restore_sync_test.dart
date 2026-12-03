// S6 (sync-core-rework.md finding G, #67): deleting, restoring and purging
// reach the other device, through two real `AppState`s on one shared folder.
//
// Before S6 only deletions reached another device's container. A restore
// stayed in its recycle bin, a purge stayed until the thirty days ran out, a
// page added under a section the other device deleted was dropped wherever
// the section had no row, and an edit to a page purged elsewhere was lost.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/sync/op.dart';
import 'package:openote/sync/op_log.dart';

import 'support/sqlite.dart';

typedef Device = ({AppState app, Repository repo, String nb});

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late Directory root;
  setUp(() => root = Directory.systemTemp.createTempSync('onote_del_sync_'));
  tearDown(() {
    try {
      root.deleteSync(recursive: true);
    } catch (_) {}
  });

  /// A notebook in a shared folder, open on two devices: a section with two
  /// pages. Returns the devices, the section and the pages.
  Future<(Device, Device, String, String, String, String)> twoDevices() async {
    final shared = Directory(p.join(root.path, 'FakeDrive'))..createSync();
    final repoA = await Repository.openAt(
        Directory(p.join(root.path, 'wsA'))..createSync());
    addTearDown(repoA.dispose);
    final nbA = (await repoA.createNotebook('Shared')).id;
    final a = AppState(repoA)..notebookId = nbA;
    addTearDown(a.dispose);
    a.reloadNodes();
    final section = a.nodes.firstWhere((n) => n.kind == NodeKind.section).id;
    final p1 = a.nodes.firstWhere((n) => n.kind == NodeKind.page).id;
    await a.selectPage(p1);
    a.blocks = [
      Block(type: BlockType.text, x: 0, y: 0, content: {'text': 'one'})
    ];
    a.markDirty();
    await a.flushSave();
    await a.addPage(sectionId: section, recordUndo: false, focusTitle: false);
    final p2 = a.pageId!;
    a.blocks = [
      Block(type: BlockType.text, x: 0, y: 0, content: {'text': 'two'})
    ];
    a.markDirty();
    await a.flushSave();
    final path = await a.moveNotebookToFolder(nbA, shared.path);
    await a.setAutoSync(false);

    final repoB = await Repository.openAt(
        Directory(p.join(root.path, 'wsB'))..createSync());
    addTearDown(repoB.dispose);
    final b = AppState(repoB);
    addTearDown(b.dispose);
    await b.openExistingNotebook(path);
    await b.setAutoSync(false);
    final nbB = repoB.notebooks.firstWhere((n) => n.title == 'Shared').id;
    if (b.notebookId != nbB) await b.selectNotebook(nbB);
    await b.syncPull(nbB);
    expect(b.nodes.map((n) => n.id), containsAll([section, p1, p2]));
    // Neither device has a page of the section open: a purge waits while
    // the page it takes is open (tested on its own below).
    await a.selectPage(null);
    await b.selectPage(null);
    return (
      (app: a, repo: repoA, nb: nbA),
      (app: b, repo: repoB, nb: nbB),
      section,
      p1,
      p2,
      path
    );
  }

  Future<void> pull(Device d) => d.app.syncPull(d.nb);
  Set<String> live(Device d) => {for (final n in d.app.nodes) n.id};
  Set<String> bin(Device d) => {for (final x in d.app.deletedNodes()) x.id};
  Set<String> rows(Device d) => d.repo.nodeIdsIn(d.nb);
  String textOf(Device d, String page) => [
        for (final b in d.repo.readPage(d.nb, page).blocks)
          b.content['text'] ?? ''
      ].join('|');

  test('a page restored on one device is restored on the other', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (a, b, _, p1, _, _) = await twoDevices();
    await a.app.deleteNode(p1, record: false);
    await pull(b);
    expect(live(b), isNot(contains(p1)));
    expect(bin(b), contains(p1));

    await a.app.restoreDeleted(p1);
    await pull(b);
    expect(live(b), contains(p1), reason: 'restored over there');
    expect(bin(b), isNot(contains(p1)));
  });

  test('restoring a page whose section was deleted brings the section back '
      'on the other device too', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (a, b, section, p1, p2, _) = await twoDevices();
    await a.app.deleteNode(p1, record: false);
    await a.app.deleteNode(section, record: false);
    await pull(b);
    expect(live(b), isNot(contains(section)));

    // Restoring the page alone takes its section out of the bin with it.
    await a.app.restoreDeleted(p1);
    expect(live(a), containsAll([section, p1]));
    await pull(b);
    expect(live(b), containsAll([section, p1]),
        reason: 'the same tree on both devices');
    expect(live(b).contains(p2), live(a).contains(p2));
  });

  test('a purge on one device purges on the other', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (a, b, _, p1, _, _) = await twoDevices();
    await a.app.deleteNode(p1, record: false);
    await pull(b);
    expect(bin(b), contains(p1));

    a.app.purgeDeleted(p1);
    await pull(b);
    expect(rows(b), isNot(contains(p1)), reason: 'gone for good there too');
  });

  test('purging a section purges its pages in the log, not only the section',
      () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (a, b, section, p1, p2, _) = await twoDevices();
    await a.app.deleteNode(section, record: false);
    a.app.purgeDeleted(section);
    final ref = a.repo.notebooks.firstWhere((n) => n.id == a.nb);
    final store = OpLogStore.forNotebook(ref.file, logDir: ref.logDir);
    final purged = {
      for (final o in store.readDevice(a.app.localDeviceId()))
        if (o.kind == OpKind.nodePurge) o.map['id']
    };
    expect(purged, containsAll([section, p1, p2]));
    await pull(b);
    expect(rows(b), isNot(anyOf(contains(section), contains(p1), contains(p2))));
  });

  test('a page added under a section another device deleted goes to the '
      'recycle bin with it (#67)', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (a, b, section, _, _, _) = await twoDevices();
    // B adds a page; A deletes the section before it has seen the page.
    await b.app.addPage(sectionId: section, recordUndo: false, focusTitle: false);
    final added = b.app.pageId!;
    b.app.blocks = [
      Block(type: BlockType.text, x: 0, y: 0, content: {'text': 'late'})
    ];
    b.app.markDirty();
    await b.app.flushSave();
    await a.app.deleteNode(section, record: false);
    await pull(a);
    await pull(b);

    for (final d in [a, b]) {
      expect(live(d), isNot(contains(added)));
      expect(rows(d), contains(added), reason: 'still there, in the bin');
      expect(bin(d), contains(section));
    }
    await a.app.restoreDeleted(section);
    expect(live(a), contains(added), reason: 'it comes back with its section');
    expect(textOf(a, added), 'late');

    // A container without the section's row at all: the thirty days emptied
    // B's bin (which the log is not told about), or the notebook was joined
    // from git. The page must still reach it.
    await pull(b);
    b.repo.purgeNode(b.nb, section);
    expect(rows(b), isNot(contains(added)));
    await a.app.deleteNode(section, record: false);
    await pull(b);
    expect(rows(b), containsAll([section, added]),
        reason: 'not dropped as an orphan');
    expect(bin(b), contains(section));
    expect(live(b), isNot(contains(added)));
  });

  test('an edit to a page another device purged comes back in the recycle '
      'bin, marked, on both devices', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (a, b, section, p1, _, _) = await twoDevices();
    // B edits the page and saves; A has not pulled that.
    await b.app.selectPage(p1);
    b.app.blocks = [
      ...b.app.blocks,
      Block(type: BlockType.text, x: 0, y: 80, content: {'text': 'B was here'})
    ];
    b.app.markDirty();
    await b.app.flushSave();
    await b.app.selectPage(null);
    // A deletes the section and empties it from the bin.
    await a.app.deleteNode(section, record: false);
    a.app.purgeDeleted(section);
    expect(rows(a), isNot(contains(p1)));

    await pull(b);
    expect(live(b), isNot(contains(p1)), reason: 'it was deleted over there');
    expect(rows(b), contains(p1), reason: 'B kept its work, in the bin');
    expect(bin(b), contains(section));
    expect(b.app.deletedAfterPurgeElsewhere(section), isTrue);
    expect(textOf(b, p1), contains('B was here'));

    await pull(a);
    expect(live(a), isNot(contains(p1)));
    expect(bin(a), contains(section), reason: 'back in the bin over there too');
    expect(a.app.deletedAfterPurgeElsewhere(section), isTrue);
    expect(textOf(a, p1), contains('B was here'));

    // Purged again, having seen it: that purge stands.
    a.app.purgeDeleted(section);
    await pull(b);
    expect(rows(b), isNot(contains(p1)));
    expect(rows(b), isNot(contains(section)));
  });

  test('a purge stands where the other device had nothing new', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (a, b, section, p1, p2, _) = await twoDevices();
    await a.app.deleteNode(section, record: false);
    a.app.purgeDeleted(section);
    await pull(b);
    expect(rows(b), isNot(anyOf(contains(section), contains(p1), contains(p2))));
    expect(bin(b), isEmpty);
  });

  test('a purge waits while the page it takes is open', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (a, b, _, p1, _, _) = await twoDevices();
    await b.app.selectPage(p1);
    await a.app.deleteNode(p1, record: false);
    a.app.purgeDeleted(p1);
    await pull(b);
    expect(rows(b), contains(p1), reason: 'open here: not taken from under it');
    await b.app.selectPage(null);
    await pull(b);
    expect(rows(b), isNot(contains(p1)));
  });
}
