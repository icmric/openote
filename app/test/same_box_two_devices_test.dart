// S9 (ADR-0009 §3): two people typing in one box before either has seen the
// other, through two real `AppState`s on one shared folder.
//
// Before S9 the replay showed one of the two versions and the other person's
// words were gone from every screen (they were still in history). Now the
// device whose edit was hidden merges it back in during its next pull, with
// ordinary ops every build reads.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/sync/sync_recorder.dart';

import 'support/sqlite.dart';

typedef Device = ({AppState app, Repository repo, String nb});

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late Directory root;
  setUp(() => root = Directory.systemTemp.createTempSync('onote_same_box_'));
  tearDown(() {
    try {
      root.deleteSync(recursive: true);
    } catch (_) {}
  });

  /// A notebook in a shared folder, open on two devices at one page with one
  /// text box. Returns the devices, the page and the box.
  Future<(Device, Device, String, String)> twoDevices(String text) async {
    final shared = Directory(p.join(root.path, 'FakeDrive'))..createSync();
    final repoA = await Repository.openAt(
        Directory(p.join(root.path, 'wsA'))..createSync());
    addTearDown(repoA.dispose);
    final nbA = (await repoA.createNotebook('Shared')).id;
    final a = AppState(repoA)..notebookId = nbA;
    addTearDown(a.dispose);
    a.reloadNodes();
    final page = a.nodes.firstWhere((n) => n.kind == NodeKind.page).id;
    await a.selectPage(page);
    final box = Block(type: BlockType.text, x: 0, y: 0, content: {'text': text});
    a.blocks = [box];
    a.markDirty();
    await a.flushSave();
    final path = await a.moveNotebookToFolder(nbA, shared.path);
    await a.setAutoSync(false);
    await a.selectPage(page);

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
    await b.selectPage(page);
    return (
      (app: a, repo: repoA, nb: nbA),
      (app: b, repo: repoB, nb: nbB),
      page,
      box.id
    );
  }

  /// Type [text] as the box's new text on [d] and save.
  Future<void> type(Device d, String id, String text) async {
    d.app.blocks = [
      for (final b in d.app.blocks)
        b.id == id
            ? (Block.fromJson(b.toJson())..content = {...b.content, 'text': text})
            : b
    ];
    d.app.markDirty();
    await d.app.flushSave();
  }

  String onScreen(Device d, String id) =>
      d.app.blocks.firstWhere((b) => b.id == id).content['text'] as String;
  String stored(Device d, String page, String id) =>
      d.repo.readPage(d.nb, page).blocks.firstWhere((b) => b.id == id).content['text']
          as String;

  Future<void> settle(Device a, Device b) async {
    for (var i = 0; i < 3; i++) {
      await a.app.syncPull(a.nb);
      await b.app.syncPull(b.nb);
    }
  }

  test('both people\'s words are kept, on both devices and on screen',
      () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (a, b, page, box) =
        await twoDevices('Meeting notes. Agenda follows.');
    expect(onScreen(b, box), 'Meeting notes. Agenda follows.');
    final repairs = SyncRecorder.debugRepairs;

    // Neither has pulled the other's edit.
    await type(a, box, 'Meeting notes, Monday. Agenda follows.');
    await type(b, box, 'Meeting notes. Agenda follows: budget.');
    await settle(a, b);

    const want = 'Meeting notes, Monday. Agenda follows: budget.';
    expect(SyncRecorder.debugRepairs, greaterThan(repairs),
        reason: 'one of the two edits was hidden and its author put it back');
    for (final d in [a, b]) {
      expect(onScreen(d, box), want);
      expect(stored(d, page, box), want);
    }
  });

  test('a box removed on one device while the other typed in it comes back '
      'with the words', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (a, b, page, box) = await twoDevices('draft');
    // A made the notebook, so its clock is ahead and its removal sorts
    // after B's edit: by the replay alone, the box and B's words are gone.
    await type(b, box, 'draft, with more');
    a.app.blocks = [
      for (final x in a.app.blocks)
        if (x.id != box) x
    ];
    a.app.markDirty();
    await a.app.flushSave();
    await settle(a, b);
    for (final d in [a, b]) {
      expect(stored(d, page, box), 'draft, with more');
    }
  });
}
