// Saving a page that is not on screen must not multiply its handwriting.
//
// Found 1 December 2026, building the demo notebook through the AI connector:
// a page with 20 strokes held 400 after one edit and 8,000 after two. A closed
// page is read with each stroke as its own block, still carrying the reference
// to the whole drawing, and the bulk save wrote those blocks as they were. Read
// again, every one of them opened the whole drawing.
//
// The same save is behind ticking a to-do from the planner, duplicating a
// page and locking a PDF across pages, and it shipped in 1.0.2. So there are
// two things to hold: the save no longer does it, and a page it already did it
// to comes back as it was.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:openote/ink/ink_codec.dart';
import 'package:openote/ink/ink_storage.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';

import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late Directory tmp;
  late Repository repo;
  late AppState app;
  late String nb;
  late String sectionId;

  setUp(() async {
    if (!haveSqlite) return;
    AppState.syncLogEnabled = false;
    tmp = Directory.systemTemp.createTempSync('onote_inkoff_');
    repo = await Repository.openAt(tmp);
    final ref = await repo.createNotebook('T');
    nb = ref.id;
    app = AppState(repo)
      ..notebookId = nb
      ..spellCheckEnabled = false;
    app.reloadNodes();
    sectionId = app.nodes.firstWhere((n) => n.kind == NodeKind.section).id;
  });

  tearDown(() {
    AppState.syncLogEnabled = true;
    if (!haveSqlite) return;
    app.cancelPendingSave();
    repo.dispose();
    try {
      tmp.deleteSync(recursive: true);
    } catch (_) {}
  });

  Block stroke(double x) {
    final b = Block(type: BlockType.ink, x: x, y: 100, content: {
      'strokes': [
        Stroke(
          tool: 'pen',
          colorHex: '#211F1B',
          size: 2,
          x: [x, x + 10, x + 20],
          y: [100, 105, 110],
          p: const [1, 1, 1],
          t: const [0, 1, 2],
        ).toJson()
      ]
    });
    b.updatedAt = 100;
    return b;
  }

  /// A closed page holding [count] separate strokes, stored the way the
  /// editor's own save leaves them: one block, one drawing.
  String inkPage(int count) {
    final n = app.importNode(
        nb,
        TreeNode(
            kind: NodeKind.page,
            parentId: sectionId,
            title: 'Ink',
            position: 'b0'));
    final stored = InkStorage.persistAll(
        [for (var i = 0; i < count; i++) stroke(i * 30.0)],
        (bytes) => app.importBlob(nb, bytes, inkMimeType));
    repo.writePage(nb, n.id, stored, PageProps());
    app.reloadNodes();
    return n.id;
  }

  /// Where each stroke on the page starts, left to right.
  List<double> starts(String pageId) => [
        for (final b in repo.readPage(nb, pageId).blocks)
          for (final s in InkStorage.strokesOf(b.content))
            (((s as Map)['x'] as List).first as num).toDouble()
      ]..sort();

  const five = [0.0, 30.0, 60.0, 90.0, 120.0];

  test('A CLOSED PAGE SAVED AGAIN HAS THE SAME HANDWRITING', () {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final id = inkPage(5);
    for (var round = 0; round < 3; round++) {
      final data = repo.readPage(nb, id);
      app.importPage(nb, id, data.blocks, data.props);
      expect(starts(id), five, reason: 'round $round');
    }
  });

  test('and so does a copy of it', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final id = inkPage(5);
    final copy = await app.duplicatePage(id);
    expect(starts(copy!), five);
    expect(starts(id), five);
  });

  test('a stroke taken off a closed page stays off', () {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final id = inkPage(3);
    final data = repo.readPage(nb, id);
    app.importPage(nb, id, [data.blocks.first], data.props);
    expect(starts(id), [0.0]);
  });

  test('A PAGE ALREADY MULTIPLIED COMES BACK AS IT WAS', () {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final id = inkPage(5);
    final good = repo.readPage(nb, id);
    // What 1.0.2 wrote, after two saves: for every stroke, a block for every
    // stroke, each still pointing at the whole drawing.
    final broken = [
      for (var i = 0; i < 5; i++)
        for (var j = 0; j < 5; j++)
          Block.fromJson(good.blocks[j].toJson()
            ..['id'] = '${good.blocks[i].id}$kLooseSep$j')
    ];
    repo.writePage(nb, id, broken, good.props);

    expect(starts(id), five, reason: 'once each, and not five times over');

    // And the next save leaves nothing of it behind.
    final data = repo.readPage(nb, id);
    app.importPage(nb, id, data.blocks, data.props);
    expect(starts(id), five);
    expect(repo.readPage(nb, id).blocks, hasLength(5));
  });
}
