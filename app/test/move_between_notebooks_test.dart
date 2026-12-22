// Moving a section, or a group, into another notebook (v1.0.3, S11 stage 2,
// owner 25 Nov): copied across first, checked, and only then sent to the
// recycle bin of the notebook it came from. A picture that cannot be read stops
// it before anything is written.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' show sha256;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:openote/export/notebook_move.dart';
import 'package:openote/ink/ink_codec.dart' show inkMimeType;
import 'package:openote/ink/ink_storage.dart';
import 'package:openote/l10n/l10n.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/ui/sidebar.dart';

import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());
  tearDown(() => moveRetryDelay = const Duration(milliseconds: 600));

  late Repository repo;
  late AppState app;
  late String alpha, beta;
  late String section, page, group;
  late String hash;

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

  test('the section you are in, with its page open, moves too', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await build();
    await app.selectPage(page);
    app.blocks.add(Block(id: 'empty', type: BlockType.text, x: 44, y: 500, content: {'text': ''}));
    expect(app.pageId, page);
    final r = await moveNodeToNotebook(app, section, beta);
    expect(r.refusal, isNull);
    expect(app.treeOf(beta).any((n) => n.id == section), isTrue);
    expect(app.nodes.any((n) => n.id == section), isFalse);
    expect(app.pageId, isNot(page), reason: 'the open page left with it');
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

  test('a picture a cloud drive has not finished fetching is waited for, not '
      'refused', () async {
    // Owner, 6 Dec: a drag "errors on the first try and works on a retry".
    // The file is there but not yet readable; a moment later it is.
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await build();
    moveRetryDelay = const Duration(milliseconds: 150);
    final bytes = Uint8List.fromList(List.generate(40, (i) => i * 3));
    final late = sha256.convert(bytes).toString();
    final ref = repo.notebooks.firstWhere((n) => n.id == alpha);
    final f = File(p.join(ref.logDirPath, 'blobs', '$late.blob'));
    f.parent.createSync(recursive: true);
    f.writeAsBytesSync([9, 9, 9]);
    repo.holdBlobUntilVerified(alpha, late);
    app.importPage(
        alpha,
        page,
        [
          Block(
              id: 'pic-late',
              type: BlockType.image,
              x: 44,
              y: 100,
              content: {'blob': 'sha256:$late'}),
        ],
        PageProps());
    // The file arrives while the move waits for its second try.
    final arrives = Timer(
        const Duration(milliseconds: 100), () => f.writeAsBytesSync(bytes));
    addTearDown(arrives.cancel);
    final r = await moveNodeToNotebook(app, section, beta);
    expect(r.refusal, isNull, reason: 'the second try found the file');
    expect(app.treeOf(beta).any((n) => n.id == section), isTrue);
    expect(app.nodes.any((n) => n.id == section), isFalse);
  });

  test('a picture that cannot be read stops the move before anything is '
      'written', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await build();
    // The page names a picture whose file is there but cannot be read. One
    // that was already gone is the next test.
    moveRetryDelay = Duration.zero;
    final other = unreadableIn(alpha);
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

  test('a picture that was already gone moves as the words naming it',
      () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await build();
    final gone = 'sha256:${'0' * 64}';
    app.importPage(
        alpha,
        page,
        [
          Block(
              id: 'pic-gone',
              type: BlockType.image,
              x: 44,
              y: 100,
              content: {'blob': gone}),
        ],
        PageProps());
    final r = await moveNodeToNotebook(app, section, beta);
    expect(r.done, isTrue);
    expect(r.missing, 1);
    expect(app.readPageOf(beta, page).blocks.single.content['blob'], gone);
  });

  test('a drawing of separate strokes arrives with each stroke once',
      () async {
    // Owner, 1 Dec: a merge stopped on a test page. A page read for working
    // has each loose stroke as its own block, each naming the whole drawing;
    // written like that, every stroke came back twice.
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await build();
    Block stroke(double x) {
      final b = Block(type: BlockType.ink, x: 0, y: 0, content: {
        'strokes': [
          Stroke(
            tool: 'pen',
            colorHex: '#211F1B',
            size: 2,
            x: [x, x + 10, x + 20],
            y: const [10, 15, 20],
            p: const [1, 1, 1],
            t: const [0, 1, 2],
          ).toJson()
        ]
      });
      b.updatedAt = 100;
      return b;
    }

    app.importPage(
        alpha,
        page,
        InkStorage.persistAll([stroke(10), stroke(60), stroke(110)],
            (bytes) => app.importBlob(alpha, bytes, inkMimeType)),
        PageProps());
    int strokes(List<Block> l) => l
        .where((b) => b.type == BlockType.ink)
        .fold(0, (n, b) => n + InkStorage.strokesOf(b.content).length);
    expect(strokes(app.readPageOf(alpha, page).blocks), 3,
        reason: 'precondition: three strokes');

    final r = await moveNodeToNotebook(app, section, beta);
    expect(r.done, isTrue);
    expect(strokes(app.readPageOf(beta, page).blocks), 3,
        reason: 'each stroke once, not once per block');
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

  Future<void> until(bool Function() done) async {
    for (var i = 0; i < 100 && !done(); i++) {
      // sleep-ok: undo and redo finish on real file and database calls
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
  }

  test('Ctrl+Z takes a move back, and redo does it again', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await build();
    expect((await moveNodeToNotebook(app, section, beta)).done, isTrue);
    expect(app.nodes.any((n) => n.id == section), isFalse);

    app.undo();
    await until(() {
      app.forgetTrees();
      return app.nodes.any((n) => n.id == section) &&
          !app.treeOf(beta).any((n) => n.id == section);
    });
    await Future<void>.delayed(Duration.zero);
    expect(app.nodes.any((n) => n.id == section), isTrue,
        reason: 'the original is back, from its recycle bin');
    expect(app.nodes.any((n) => n.id == page), isTrue);
    app.forgetTrees();
    expect(app.treeOf(beta).any((n) => n.id == section), isFalse,
        reason: 'and the copy has gone from the other notebook');

    app.redo();
    await until(() {
      app.forgetTrees();
      return !app.nodes.any((n) => n.id == section) &&
          app.treeOf(beta).any((n) => n.id == section);
    });
    app.forgetTrees();
    expect(app.nodes.any((n) => n.id == section), isFalse);
    expect(app.treeOf(beta).any((n) => n.id == section), isTrue);
  });

  test('dropped beside a section it takes that place, above or below',
      () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await build();
    final x = app.importNode(beta,
        TreeNode(kind: NodeKind.section, title: 'X', position: 'a000000000000100')).id;
    final y = app.importNode(beta,
        TreeNode(kind: NodeKind.section, title: 'Y', position: 'a000000000000200')).id;
    List<String> order() {
      app.forgetTrees();
      final s = app
          .treeOf(beta)
          .where((n) => n.kind == NodeKind.section && n.parentId == null)
          .toList()
        ..sort((a, b) => a.position.compareTo(b.position));
      return [for (final n in s) n.id];
    }

    expect(order().where((i) => i == x || i == y), [x, y]);
    final r = await moveNodeToNotebook(app, section, beta, besideId: y, after: false);
    expect(r.done, isTrue);
    final o = order();
    expect(o.indexOf(section), o.indexOf(y) - 1, reason: 'just above Y');
    expect(o.indexOf(x) < o.indexOf(section), isTrue);
  });

  test('dropped below the last section it goes last, and no room between two '
      'neighbours still works', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await build();
    final x = app.importNode(beta,
        TreeNode(kind: NodeKind.section, title: 'X', position: 'a000000000000100')).id;
    final y = app.importNode(beta,
        TreeNode(kind: NodeKind.section, title: 'Y', position: 'a000000000000101')).id;
    final r = await moveNodeToNotebook(app, group, beta, besideId: y);
    expect(r.done, isTrue, reason: 'a group ignores a place beside a section');
    final r2 = await moveNodeToNotebook(app, section, beta, besideId: x);
    expect(r2.done, isTrue);
    app.forgetTrees();
    final s = app
        .treeOf(beta)
        .where((n) => n.kind == NodeKind.section && n.parentId == null)
        .toList()
      ..sort((a, b) => a.position.compareTo(b.position));
    final ids = [for (final n in s) n.id];
    expect(ids.indexOf(section), ids.indexOf(x) + 1);
    expect(ids.indexOf(section) < ids.indexOf(y), isTrue);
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

  testWidgets('the section you are in, dragged onto another notebook, moves too', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await tester.runAsync(() async {
      await build();
      await app.selectPage(page);
    });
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

    // Clicked first, as a person does: the row has focus and is the open one.
    await tester.tap(find.byKey(ValueKey(section)));
    await tester.pump(const Duration(milliseconds: 400));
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

  Future<void> pumpSidebar(WidgetTester tester) async {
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
  }

  Future<void> drag(WidgetTester tester, Offset from, Offset to) async {
    final g = await tester.startGesture(from);
    await tester.pump(const Duration(milliseconds: 50));
    for (var i = 1; i <= 8; i++) {
      await g.moveTo(Offset.lerp(from, to, i / 8)!);
      await tester.pump(const Duration(milliseconds: 20));
    }
    await g.up();
    await tester.runAsync(() async {
      for (var i = 0; i < 20; i++) {
        // sleep-ok: waiting on real I/O the fake clock cannot advance
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    });
    await tester.pumpAndSettle();
  }

  testWidgets('a section dropped on the section of another notebook lands above '
      'or below it, by the half it is dropped on', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await tester.runAsync(build);
    final bSection =
        app.treeOf(beta).firstWhere((n) => n.kind == NodeKind.section).id;
    app.setNotebookUnfolded(beta, true);
    await pumpSidebar(tester);
    final row = tester.getRect(find.byKey(ValueKey('nb-row-$beta')));
    final target = find.text('Section 1').last;
    final rect = tester.getRect(target);
    await drag(tester, tester.getCenter(find.byKey(ValueKey(section))),
        Offset(rect.center.dx, rect.top + 1));
    app.forgetTrees();
    final roots = app
        .treeOf(beta)
        .where((n) => n.kind == NodeKind.section && n.parentId == null)
        .toList()
      ..sort((a, b) => a.position.compareTo(b.position));
    expect([for (final n in roots) n.id], [section, bSection],
        reason: 'dropped on the top half, so above it ($row)');
    await tester.pump(const Duration(milliseconds: 500));
  });

  testWidgets('a section dropped on its own notebook leaves its group and '
      'goes last', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await tester.runAsync(build);
    final inGroup = app.nodes
        .firstWhere((n) => n.parentId == group && n.title == 'Physics')
        .id;
    await pumpSidebar(tester);
    await drag(tester, tester.getCenter(find.byKey(ValueKey(inGroup))),
        tester.getCenter(find.byKey(ValueKey('nb-row-$alpha'))));
    expect(app.nodes.firstWhere((n) => n.id == inGroup).parentId, isNull);
    await tester.pump(const Duration(milliseconds: 500));
  });
}
