// Merging notebooks (v1.0.3, owner 1 Dec): every section and group of the
// chosen notebooks moves into another, each old notebook as one group named
// after it, and the emptied old notebooks go to the recycle bin. Everything is
// checked before anything moves; one Ctrl+Z takes the whole merge back.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:openote/export/notebook_merge.dart';
import 'package:openote/model/models.dart';
import 'package:openote/model/tree_shape.dart';
import 'package:openote/onenote/unfinished_import.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/free_space.dart';
import 'package:openote/store/repository.dart';

import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late Repository repo;
  late AppState app;
  late String alpha, beta, gamma;
  late String alphaSection, alphaPage, alphaGroup, betaSection, betaPage;
  late String hash;

  setUp(() => FreeSpace.overrideForTest = (_) => 1 << 40);
  tearDown(() => FreeSpace.overrideForTest = null);

  String pageIn(String nb, String section, String title, List<Block> blocks) {
    final id = app
        .importNode(
            nb, TreeNode(kind: NodeKind.page, parentId: section, title: title))
        .id;
    app.importPage(nb, id, blocks, PageProps());
    return id;
  }

  Block picture(String id, String h) => Block(
      id: id,
      type: BlockType.image,
      x: 44,
      y: 300,
      content: {'blob': 'sha256:$h'});

  Future<void> build() async {
    final tmp = Directory.systemTemp.createTempSync('onote_merge_');
    addTearDown(() {
      app.cancelPendingSave();
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    repo = await Repository.openAt(tmp);
    alpha = (await repo.createNotebook('Biology')).id;
    beta = (await repo.createNotebook('Chemistry')).id;
    gamma = (await repo.createNotebook('School')).id;
    app = AppState(repo)..notebookId = alpha;
    app.nodes = repo.loadNodes(alpha);

    // Biology: its seeded section with a page holding a picture, and a group
    // of two sections.
    alphaSection = app.nodes.firstWhere((n) => n.kind == NodeKind.section).id;
    hash = app.importBlob(
        alpha, Uint8List.fromList(List.generate(64, (i) => i)), 'image/png');
    alphaPage = pageIn(alpha, alphaSection, 'Cells', [
      Block(
          id: 'text-1',
          type: BlockType.text,
          x: 44,
          y: 100,
          content: {'text': 'Mitochondria'}),
      picture('pic-1', hash),
    ]);
    alphaGroup = app
        .importNode(
            alpha, TreeNode(kind: NodeKind.sectionGroup, title: 'Year 10'))
        .id;
    for (final t in ['Genetics', 'Ecology']) {
      app.importNode(alpha,
          TreeNode(kind: NodeKind.section, parentId: alphaGroup, title: t));
    }
    // Chemistry: its seeded section, with a page.
    betaSection =
        app.importNodes(beta).firstWhere((n) => n.kind == NodeKind.section).id;
    betaPage = pageIn(beta, betaSection, 'Acids', [
      Block(
          id: 'text-2',
          type: BlockType.text,
          x: 44,
          y: 100,
          content: {'text': 'pH'}),
    ]);
    app.reloadNodes();
  }

  /// A picture whose file is there but cannot be trusted (its bytes do not
  /// match its name), so it cannot be read: the case a move must refuse,
  /// unlike a picture that was already gone.
  String unreadableIn(String nb) {
    final hash = 'a' * 64;
    final ref = repo.notebooks.firstWhere((n) => n.id == nb);
    final f = File(p.join(ref.logDirPath, 'blobs', '$hash.blob'));
    f.parent.createSync(recursive: true);
    f.writeAsBytesSync([1, 2, 3]);
    repo.holdBlobUntilVerified(nb, hash);
    return hash;
  }

  bool binned(String id) => app.trashedNotebooks.any((n) => n.id == id);
  bool live(String id) => app.notebooks.any((n) => n.id == id);
  List<TreeNode> tree(String nb) {
    app.forgetTrees();
    return app.importNodes(nb);
  }

  Future<void> until(bool Function() done) async {
    for (var i = 0; i < 150 && !done(); i++) {
      // sleep-ok: undo and redo finish on real file and database calls
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
  }

  test(
      'two notebooks into a new one: each a group, the old ones in the '
      'recycle bin', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await build();
    final r =
        await mergeNotebooks(app, sources: [alpha, beta], newTitle: 'Year 12');
    expect(r.refusal, isNull);
    expect(r.merged, ['Biology', 'Chemistry']);
    expect(r.left, isEmpty);
    final nb = r.targetId!;
    expect(r.targetTitle, 'Year 12');

    final t = tree(nb);
    final groups = t
        .where((n) => n.kind == NodeKind.sectionGroup && n.parentId == null)
        .toList()
      ..sort((a, b) => a.position.compareTo(b.position));
    expect(
        [for (final g in groups) g.title], ['Biology', 'Year 10', 'Chemistry'],
        reason: "each notebook's group, then its own groups, then the next");
    final bio = groups.firstWhere((g) => g.title == 'Biology').id;
    expect(t.firstWhere((n) => n.id == alphaSection).parentId, bio,
        reason: 'a section goes under the group named after its notebook');
    expect(t.firstWhere((n) => n.id == alphaGroup).parentId, isNull,
        reason: 'a group never goes inside a group: the sidebar shows one '
            'level, so it would be hidden (owner, 1 Dec)');
    expect(t.where((n) => n.parentId == alphaGroup).length, 2);
    expect(hiddenInSidebar(t), isEmpty,
        reason: 'everything that arrived can be seen');
    expect(t.any((n) => n.id == alphaPage), isTrue,
        reason: 'ids are kept, so flashcards and passcodes follow');
    expect(t.any((n) => n.id == betaPage), isTrue);
    expect(app.blobOf(nb, hash), isNotNull, reason: 'the picture came too');
    expect(t.where((n) => n.parentId == null && n.kind == NodeKind.section),
        isEmpty,
        reason: "the new notebook's starter section is gone");

    expect(binned(alpha), isTrue);
    expect(binned(beta), isTrue);
    expect(live(gamma), isTrue, reason: 'only the chosen ones');
  });

  test('anything that would end up hidden takes the whole merge back',
      () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await build();
    // A group already inside a group (what the first build of the merge left
    // behind): it would arrive hidden, so nothing may move.
    final inner = app
        .importNode(
            alpha,
            TreeNode(
                kind: NodeKind.sectionGroup,
                parentId: alphaGroup,
                title: 'Hidden'))
        .id;
    app.reloadNodes();
    final r =
        await mergeNotebooks(app, sources: [alpha, beta], newTitle: 'Year 12');
    expect(r.refusal, MergeRefusal.wouldHide);
    expect(r.problemNotebook, 'Biology');
    expect(live(alpha) && live(beta), isTrue, reason: 'nothing moved');
    expect(tree(alpha).any((n) => n.id == alphaSection), isTrue);
    expect(tree(alpha).any((n) => n.id == inner), isTrue);
    expect(tree(beta).any((n) => n.id == betaPage), isTrue);
    expect(app.notebooks.any((n) => n.title == 'Year 12'), isFalse,
        reason: 'the notebook it made has gone again');
  });

  test('a notebook with only groups gets no empty group of its own', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await build();
    // Biology down to its group alone.
    app.importPurgeNode(alpha, alphaSection);
    app.reloadNodes();
    final r = await mergeNotebooks(app, sources: [alpha], intoId: gamma);
    expect(r.refusal, isNull);
    final titles = [
      for (final g in tree(gamma))
        if (g.kind == NodeKind.sectionGroup) g.title
    ];
    expect(titles, ['Year 10'], reason: 'no empty "Biology" group');
    expect(hiddenInSidebar(tree(gamma)), isEmpty);
  });

  test(
      'into an existing notebook as loose sections: a name already there '
      'gets (2)', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await build();
    final before = tree(gamma)
        .where((n) => n.parentId == null && n.kind == NodeKind.section)
        .map((n) => n.title)
        .toList();
    expect(before, hasLength(1), reason: 'precondition: its seeded section');
    final seeded = before.single;

    final r = await mergeNotebooks(app,
        sources: [alpha, beta], intoId: gamma, asGroups: false);
    expect(r.refusal, isNull);
    final top = tree(gamma).where((n) => n.parentId == null).toList();
    final names = [for (final n in top) n.title];
    expect(names, contains(seeded));
    expect(names, contains('$seeded (2)'));
    expect(names, contains('$seeded (3)'));
    expect(names, contains('Year 10'));
    expect(
        top.any((n) => n.kind == NodeKind.sectionGroup && n.title == 'Biology'),
        isFalse,
        reason: 'no groups made');
    expect(binned(alpha) && binned(beta), isTrue);
  });

  test(
      'a picture that cannot be read in the LAST notebook means nothing '
      'moved at all', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await build();
    app.importPage(
        beta, betaPage, [picture('pic-2', unreadableIn(beta))], PageProps());
    final count = app.notebooks.length;
    final r =
        await mergeNotebooks(app, sources: [alpha, beta], newTitle: 'Year 12');
    expect(r.refusal, MergeRefusal.unreadable);
    expect(r.problemNotebook, 'Chemistry');
    expect(r.problemPageId, betaPage);
    expect(r.nothingMoved, isTrue);
    expect(app.notebooks.length, count, reason: 'no new notebook was made');
    expect(tree(alpha).any((n) => n.id == alphaSection), isTrue,
        reason: 'Biology, checked first and fine, did not move either');
    expect(live(alpha) && live(beta), isTrue);
  });

  test(
      'a picture that was already gone does not stop it: the words naming '
      'it move, and it is counted', () async {
    // The owner's edge-case page (1 Dec): `![a picture](sha256:000…)` in a
    // text box, a picture that never had bytes, stopped every merge.
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await build();
    final text = '![a picture](sha256:${'0' * 64})';
    app.importPage(
        beta,
        betaPage,
        [
          Block(
              id: 'text-gone',
              type: BlockType.text,
              x: 44,
              y: 100,
              content: {'text': text}),
        ],
        PageProps());
    final r = await mergeNotebooks(app, sources: [alpha, beta], intoId: gamma);
    expect(r.refusal, isNull);
    expect(r.merged, ['Biology', 'Chemistry']);
    expect(r.missing, 1);
    expect(app.readPageOf(gamma, betaPage).blocks.single.content['text'], text,
        reason: 'the words are exactly as they were, name and all');
  });

  test('not enough room, or room that cannot be measured: nothing moves',
      () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await build();
    FreeSpace.overrideForTest = (_) => 1024;
    var r = await mergeNotebooks(app, sources: [alpha], intoId: gamma);
    expect(r.refusal, MergeRefusal.noRoom);
    expect(r.neededBytes, greaterThan(1024));
    FreeSpace.overrideForTest = (_) => null;
    r = await mergeNotebooks(app, sources: [alpha], intoId: gamma);
    expect(r.refusal, MergeRefusal.cannotMeasure);
    expect(live(alpha), isTrue);
    expect(tree(alpha).any((n) => n.id == alphaSection), isTrue);
  });

  test('a notebook still coming in from OneNote cannot take part', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await build();
    app.recordUnfinishedImport(
      beta,
      UnfinishedImport(
        graphNotebookId: 'NB',
        notebookName: 'Chemistry',
        pagesDone: 2,
        pagesTotal: 9,
        donePageIds: const [],
        linkMap: const {},
        reason: UnfinishedReason.throttled,
        lastTryMs: DateTime.now().millisecondsSinceEpoch,
      ),
    );
    expect(whyNotMergeable(app, beta), MergeRefusal.importing);
    expect(whyNotMergeable(app, alpha), isNull);
    final r = await mergeNotebooks(app, sources: [alpha, beta], intoId: gamma);
    expect(r.refusal, MergeRefusal.importing);
    expect(r.problemNotebook, 'Chemistry');
    expect(live(alpha), isTrue);
  });

  Future<void> undoMerge() async {
    app.undo();
    await until(() => live(alpha) && live(beta) && app.canRedo);
  }

  test('merge, undo, merge again into the same notebook: it goes through',
      () async {
    // Owner, 1 Dec. The undo leaves the copies in the target's recycle bin
    // under the same ids; the second merge wrote over rows still marked
    // deleted, found nothing, and stopped.
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await build();
    expect(
        (await mergeNotebooks(app, sources: [alpha, beta], intoId: gamma))
            .refusal,
        isNull);
    await undoMerge();
    // The page changes after the undo, as the owner's did: the copy in the
    // bin is now an older subset of what will arrive.
    app.importPage(
        beta,
        betaPage,
        [
          ...app.readPageOf(beta, betaPage).blocks,
          Block(
              id: 'added-later',
              type: BlockType.text,
              x: 44,
              y: 300,
              content: {'text': 'New'}),
        ],
        PageProps());
    final r = await mergeNotebooks(app, sources: [alpha, beta], intoId: gamma);
    expect(r.refusal, isNull);
    expect(r.merged, ['Biology', 'Chemistry']);
    expect(app.readPageOf(gamma, betaPage).blocks.map((b) => b.id),
        contains('added-later'));
  });

  test(
      'a copy in the bin changed after it arrived stops the merge before '
      'anything moves', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await build();
    await mergeNotebooks(app, sources: [alpha, beta], intoId: gamma);
    await undoMerge();
    // Someone wrote on the copy before the undo: that writing exists only in
    // gamma's recycle bin now.
    app.importPage(
        gamma,
        betaPage,
        [
          Block(
              id: 'only-in-the-copy',
              type: BlockType.text,
              x: 44,
              y: 100,
              content: {'text': 'Mine'}),
        ],
        PageProps());
    final r = await mergeNotebooks(app, sources: [alpha, beta], intoId: gamma);
    expect(r.refusal, MergeRefusal.changedCopyInBin);
    expect(r.problemPageId, betaPage);
    expect(r.nothingMoved, isTrue);
    expect(live(alpha) && live(beta), isTrue);
    expect(app.readPageOf(gamma, betaPage).blocks.single.id, 'only-in-the-copy',
        reason: 'the changed copy is untouched');
  });

  test('cancelled between sections: what arrived stays, the rest stays home',
      () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await build();
    var moved = 0;
    final r = await mergeNotebooks(app,
        sources: [alpha, beta],
        intoId: gamma,
        onProgress: (p) => moved = p.done,
        shouldCancel: () => moved >= 1);
    expect(r.cancelled, isTrue);
    expect(r.left, ['Biology'], reason: 'partly moved, so it stays');
    expect(r.merged, isEmpty);
    expect(live(alpha) && live(beta), isTrue);
    expect(tree(beta).any((n) => n.id == betaSection), isTrue,
        reason: 'Chemistry was never started');
    final inGamma = tree(gamma);
    expect(
        inGamma.any((n) => n.id == alphaSection) !=
            tree(alpha).any((n) => n.id == alphaSection),
        isTrue,
        reason: 'each section is in exactly one place');
  });

  test('one Ctrl+Z takes the whole merge back, and redo merges again',
      () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await build();
    final r =
        await mergeNotebooks(app, sources: [alpha, beta], newTitle: 'Year 12');
    final nb = r.targetId!;
    expect(binned(alpha) && binned(beta), isTrue);

    app.undo();
    // Done when the step has also put the redo stack back.
    await until(() => live(alpha) && live(beta) && binned(nb) && app.canRedo);
    expect(live(alpha) && live(beta), isTrue,
        reason: 'the old notebooks are back');
    expect(binned(nb), isTrue, reason: 'the notebook the merge made has gone');
    expect(tree(alpha).any((n) => n.id == alphaSection), isTrue);
    expect(tree(alpha).any((n) => n.id == alphaPage), isTrue);
    expect(tree(alpha).any((n) => n.id == alphaGroup), isTrue);
    expect(tree(beta).any((n) => n.id == betaPage), isTrue);

    app.redo();
    await until(() => binned(alpha) && binned(beta) && live(nb));
    expect(live(nb), isTrue);
    expect(binned(alpha) && binned(beta), isTrue);
    expect(tree(nb).any((n) => n.id == alphaPage), isTrue);
  });
}
