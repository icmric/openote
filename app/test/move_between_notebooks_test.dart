// Moving a section, or a group, into another notebook (v1.0.3, S11 stage 2,
// owner 25 Nov): copied across first, checked, and only then sent to the
// recycle bin of the notebook it came from. A picture that cannot be read stops
// it before anything is written.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/export/notebook_move.dart';
import 'package:openote/l10n/l10n.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/ui/sidebar.dart';

import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late Repository repo;
  late AppState app;
  late String alpha, beta;
  late String section, page, group;
  late String hash;

  Future<void> build() async {
    final tmp = Directory.systemTemp.createTempSync('onote_move_');
    addTearDown(() {
      app.cancelPendingSave();
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    repo = await Repository.openAt(tmp);
    alpha = (await repo.createNotebook('Alpha')).id;
    beta = (await repo.createNotebook('Beta')).id;
    app = AppState(repo)..notebookId = alpha;
    app.nodes = repo.loadNodes(alpha);
    // The seeded section is Alpha's; give it a page with writing and a picture,
    // and put a group of two sections beside it.
    section = app.nodes.firstWhere((n) => n.kind == NodeKind.section).id;
    app.activeSectionId = section;
    hash = app.importBlob(
        alpha, Uint8List.fromList(List.generate(64, (i) => i)), 'image/png');
    page = app
        .importNode(
            alpha,
            TreeNode(
                kind: NodeKind.page, parentId: section, title: 'Notes'))
        .id;
    app.importPage(
        alpha,
        page,
        [
          Block(
              id: 'text-1',
              type: BlockType.text,
              x: 44,
              y: 100,
              content: {'text': 'Mitochondria'}),
          Block(
              id: 'pic-1',
              type: BlockType.image,
              x: 44,
              y: 300,
              content: {'blob': 'sha256:$hash'}),
        ],
        PageProps());
    group = app
        .importNode(alpha, TreeNode(kind: NodeKind.sectionGroup, title: 'Year 10'))
        .id;
    for (final t in ['Physics', 'Chemistry']) {
      app.importNode(alpha,
          TreeNode(kind: NodeKind.section, parentId: group, title: t));
    }
    app.reloadNodes();
  }

  test('a section arrives with its pages and picture, then leaves the old '
      'notebook', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await build();
    final r = await moveNodeToNotebook(app, section, beta);
    expect(r.done, isTrue);

    final there = app.treeOf(beta);
    expect(there.any((n) => n.id == section), isTrue);
    expect(there.any((n) => n.id == page && n.parentId == section), isTrue,
        reason: 'ids are kept, so a card keeps the days it has been learned');
    final blocks = app.readPageOf(beta, page).blocks;
    expect([for (final b in blocks) b.id], ['text-1', 'pic-1']);
    expect(app.blobOf(beta, hash), isNotNull, reason: 'the picture came too');
    expect(app.blobOf(beta, hash), app.blobOf(alpha, hash));

    expect(app.nodes.any((n) => n.id == section), isFalse,
        reason: 'it has left the notebook it came from');
    expect(app.nodes.any((n) => n.id == page), isFalse);
  });

  test('a group goes with every section in it', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await build();
    final r = await moveNodeToNotebook(app, group, beta);
    expect(r.done, isTrue);
    final titles = [
      for (final n in app.treeOf(beta).where((n) => n.parentId == group))
        n.title
    ]..sort();
    expect(titles, ['Chemistry', 'Physics']);
  });

  test('a section dropped into a group of the other notebook joins it',
      () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await build();
    final g = app
        .importNode(beta, TreeNode(kind: NodeKind.sectionGroup, title: 'Mine'))
        .id;
    final r = await moveNodeToNotebook(app, section, beta, intoGroupId: g);
    expect(r.done, isTrue);
    expect(app.treeOf(beta).firstWhere((n) => n.id == section).parentId, g);
  });

  test('a picture that cannot be read stops the move before anything is '
      'written', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await build();
    // The page names a picture the notebook does not hold.
    final other = 'f' * 64;
    app.importPage(
        alpha,
        page,
        [
          Block(
              id: 'pic-2',
              type: BlockType.image,
              x: 44,
              y: 100,
              content: {'blob': 'sha256:$other'}),
        ],
        PageProps());
    final r = await moveNodeToNotebook(app, section, beta);
    expect(r.refusal, NodeMoveRefusal.unreadable);
    expect(app.treeOf(beta).any((n) => n.id == section), isFalse,
        reason: 'nothing was written to the other notebook');
    expect(app.nodes.any((n) => n.id == section), isTrue,
        reason: 'and nothing was taken from this one');
  });

  test('onto the notebook it is already in does nothing', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await build();
    final r = await moveNodeToNotebook(app, section, alpha);
    expect(r.refusal, NodeMoveRefusal.sameNotebook);
    expect(app.nodes.any((n) => n.id == section), isTrue);
  });

  test('a page is not something that moves between notebooks here', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await build();
    final r = await moveNodeToNotebook(app, page, beta);
    expect(r.refusal, NodeMoveRefusal.notFound);
  });

  testWidgets('dragging a section onto another notebook in the navigator '
      'moves it, and says so', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await tester.runAsync(build);
    tester.view.physicalSize = const Size(720, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: kOnoteLocalizations,
      supportedLocales: kOnoteLocales,
      home: Scaffold(
          body: Align(
              alignment: Alignment.topLeft,
              child: ListenableBuilder(
                  listenable: app,
                  builder: (_, __) => Sidebar(app: app)))),
    ));
    await tester.pumpAndSettle();

    final from = tester.getCenter(find.byKey(ValueKey(section)));
    final to = tester.getCenter(find.byKey(ValueKey('nb-row-$beta')));
    final g = await tester.startGesture(from);
    await tester.pump(const Duration(milliseconds: 50));
    for (var i = 1; i <= 8; i++) {
      await g.moveTo(Offset.lerp(from, to, i / 8)!);
      await tester.pump(const Duration(milliseconds: 20));
    }
    await g.up();
    // The move reads and writes through real file and database calls.
    await tester.runAsync(() async {
      for (var i = 0; i < 20; i++) {
        // sleep-ok: waiting on real I/O the fake clock cannot advance
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    });
    await tester.pumpAndSettle();

    expect(app.treeOf(beta).any((n) => n.id == section), isTrue);
    expect(app.nodes.any((n) => n.id == section), isFalse);
    expect(find.textContaining('Moved'), findsOneWidget,
        reason: 'a toast says what happened');
    await tester.pump(const Duration(milliseconds: 500));
  });
}
