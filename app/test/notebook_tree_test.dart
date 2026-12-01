// Several notebooks in the navigator (v1.0.3, S11 stage 1, owner 25 Nov):
// every shown notebook is a folding row with its sections inside, each with
// its own icon and colour; a hidden notebook can be shown for a look; the
// navigator folds one step at a time.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/l10n/l10n.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/theme/section_palette.dart';
import 'package:openote/theme/onote_theme.dart';
import 'package:openote/ui/sidebar.dart';

import 'support/sqlite.dart';
import 'support/wait.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late Repository repo;
  late AppState app;
  late String alpha, beta;

  Future<void> build(WidgetTester tester, {double width = 320}) async {
    final tmp = Directory.systemTemp.createTempSync('onote_tree_');
    addTearDown(() {
      app.cancelPendingSave();
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    await tester.runAsync(() async {
      repo = await Repository.openAt(tmp);
      alpha = (await repo.createNotebook('Alpha')).id;
      beta = (await repo.createNotebook('Beta')).id;
      app = AppState(repo)..notebookId = alpha;
      app.nodes = repo.loadNodes(alpha);
      app.activeSectionId =
          app.nodes.firstWhere((n) => n.kind == NodeKind.section).id;
    });
    tester.view.physicalSize = Size(width + 400, 800);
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

  /// Settings writes arm a 400 ms workspace save; let it fire before the
  /// test ends.
  Future<void> drain(WidgetTester tester) =>
      tester.pump(const Duration(milliseconds: 500));

  Finder inNav(Finder f) => find.descendant(of: find.byType(Sidebar), matching: f);

  testWidgets('both notebooks are rows, each with the notebook mark, and '
      'every section has the open ring', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await build(tester);
    expect(inNav(find.text('Alpha')), findsOneWidget);
    expect(inNav(find.text('Beta')), findsOneWidget);
    expect(inNav(find.byType(NotebookIcon)), findsWidgets);
    expect(inNav(find.byIcon(Icons.menu_book_outlined)), findsNothing,
        reason: 'the stock book glyph is not a notebook\'s mark any more');
    final rings = inNav(find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is SectionRingPainter));
    expect(rings, findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a section in another notebook opens that notebook there',
      (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await build(tester);
    app.setNotebookUnfolded(beta, true);
    await tester.pumpAndSettle();
    final betaSection =
        repo.loadNodes(beta).firstWhere((n) => n.kind == NodeKind.section);
    // Alpha's section has the same default name; Beta's is the second.
    await tester.tap(inNav(find.text(betaSection.title)).last);
    // sleep-ok: the notebook switch does real disk work outside fake time.
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();
    expect(app.notebookId, beta);
    expect(app.activeSectionId, betaSection.id);
    await drain(tester);
    // Opening a notebook starts its sync timers; ending the app stops them.
    await tester.pumpWidget(const SizedBox());
    app.dispose();
  });

  Future<void> settleOnce(WidgetTester tester) async {
    // sleep-ok: moving a notebook to the bin does real disk work, step by step.
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump();
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await settleOnce(tester);
    }
    await tester.pumpAndSettle();
  }

  testWidgets('Delete with a notebook row clicked moves THE NOTEBOOK to the '
      'bin, with an Undo, and leaves the page alone', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await build(tester);
    await tester.tap(inNav(find.text('Beta')));
    await settle(tester);
    expect(app.notebookId, beta);
    final pageBefore = app.nodes.where((n) => n.kind == NodeKind.page).length;
    await tester.sendKeyEvent(LogicalKeyboardKey.delete);
    // Not [settle]: its pumpAndSettle moves the test clock on for as long as
    // anything still animates, and on a slow machine a save still under way
    // carried it past the notice's 4 seconds, so the notice had closed before
    // it was looked for (CI, 1 December 2026). Wait in real time instead, and
    // look while it is up.
    final notice = find.text('Moved “Beta” to the recycle bin.');
    await pumpUntil(tester, () => notice.evaluate().isNotEmpty,
        what: 'the moved-to-bin notice');
    await tester.pump(const Duration(milliseconds: 300)); // slides in
    expect(notice, findsOneWidget);
    expect(app.trashedNotebooks.map((n) => n.id), [beta]);
    expect(app.notebookId, alpha, reason: 'falls back to the other notebook');
    expect(app.nodes.where((n) => n.kind == NodeKind.page).length, pageBefore,
        reason: 'no page was deleted');
    await tester.tap(find.text(L.of(tester.element(find.byType(Sidebar))).navUndo));
    await settle(tester);
    expect(app.trashedNotebooks, isEmpty);
    expect(inNav(find.text('Beta')), findsOneWidget);
    await drain(tester);
    await tester.pumpWidget(const SizedBox());
    app.dispose();
  });

  testWidgets('Ctrl+Z brings a deleted notebook back, and opens it again; '
      'redo bins it again', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await build(tester);
    await tester.tap(inNav(find.text('Beta')));
    await settle(tester);
    // Each step waits until it has FINISHED, not a fixed time: a slow CI runner
    // had not reopened the notebook yet (1 December 2026). The delete records
    // its undo step a moment after the notebook shows as binned, just before
    // the notice; undo and redo put their step on the other stack only when
    // they are done.
    bool binned() =>
        app.trashedNotebooks.map((n) => n.id).join() == beta &&
        app.notebookId == alpha;
    bool back() => app.trashedNotebooks.isEmpty && app.notebookId == beta;
    final notice = find.text('Moved “Beta” to the recycle bin.');
    await tester.sendKeyEvent(LogicalKeyboardKey.delete);
    await pumpUntil(tester, () => binned() && notice.evaluate().isNotEmpty,
        what: 'the delete to finish');
    expect(app.trashedNotebooks.map((n) => n.id), [beta]);
    expect(app.notebookId, alpha);
    app.undo();
    await pumpUntil(tester, () => back() && app.canRedo,
        what: 'the undo to finish');
    expect(app.trashedNotebooks, isEmpty);
    expect(app.notebookId, beta, reason: 'it was the open one, so it opens');
    app.redo();
    await pumpUntil(tester, () => binned() && app.canUndo,
        what: 'the redo to finish');
    expect(app.trashedNotebooks.map((n) => n.id), [beta]);
    expect(app.notebookId, alpha);
    app.undo();
    await pumpUntil(tester, () => app.trashedNotebooks.isEmpty && app.canRedo,
        what: 'the second undo to finish');
    expect(app.trashedNotebooks, isEmpty);
    await drain(tester);
    await tester.pumpWidget(const SizedBox());
    app.dispose();
  });

  testWidgets('the Delete in a notebook menu is red', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await build(tester);
    await tester.tap(inNav(find.text('Beta')), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    final l = L.of(tester.element(find.byType(Sidebar)));
    final text = tester.widget<Text>(find.text(l.nbMoveToBin));
    expect(text.style?.color, OnoteColors.danger);
    await tester.tapAt(const Offset(700, 700));
    await tester.pumpAndSettle();
    await drain(tester);
  });

  testWidgets('right-clicking a notebook offers Delete, which bins it',
      (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await build(tester);
    await tester.tap(inNav(find.text('Beta')), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    final l = L.of(tester.element(find.byType(Sidebar)));
    await tester.tap(find.text(l.nbMoveToBin));
    await settle(tester);
    expect(app.trashedNotebooks.map((n) => n.id), [beta]);
    await drain(tester);
    await tester.pumpWidget(const SizedBox());
    app.dispose();
  });

  testWidgets('the last notebook cannot be binned, and says so',
      (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await build(tester);
    await tester.runAsync(() => app.deleteNotebook(beta));
    await tester.pumpAndSettle();
    await tester.tap(inNav(find.text('Alpha')));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.delete);
    await settle(tester);
    expect(app.trashedNotebooks.map((n) => n.id), [beta]);
    expect(app.orderedNotebooks.length, 1);
    await drain(tester);
    await tester.pumpWidget(const SizedBox());
    app.dispose();
  });

  testWidgets('a hidden notebook leaves the tree; the eye shows it for a look, '
      'and its own eye shows it again', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await build(tester);
    expect(inNav(find.byIcon(Icons.visibility_off_outlined)), findsNothing,
        reason: 'no eye while nothing is hidden');

    app.setNotebookHidden(beta, true);
    await tester.pumpAndSettle();
    expect(inNav(find.text('Beta')), findsNothing);

    // The eye beside Notebooks… peeks.
    await tester.tap(inNav(find.byIcon(Icons.visibility_off_outlined)));
    await tester.pumpAndSettle();
    expect(app.revealHidden, isTrue);
    expect(inNav(find.text('Beta')), findsOneWidget, reason: 'shown, dimmed');

    // Its own eye-off mark unhides it, and the peek ends with nothing hidden.
    final rowEye = find.descendant(
        of: find.byKey(ValueKey('nb-row-$beta')),
        matching: find.byIcon(Icons.visibility_off_outlined));
    await tester.tap(rowEye);
    await tester.pumpAndSettle();
    expect(app.isNotebookHidden(beta), isFalse);
    expect(app.revealHidden, isFalse);
    await drain(tester);
  });

  testWidgets('the navigator folds one step at a time and opens one step',
      (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await build(tester);
    const close = ValueKey('nav-step-close');
    const open = ValueKey('nav-step-open');
    expect(find.byKey(open), findsNothing, reason: 'nothing folded yet');

    await tester.tap(find.byKey(close));
    await tester.pumpAndSettle();
    expect(app.navSectionsCollapsed, isTrue);
    expect(app.navCollapsed, isFalse);
    expect(find.byKey(open), findsOneWidget);

    await tester.tap(find.byKey(close));
    await tester.pumpAndSettle();
    expect(app.navCollapsed, isTrue, reason: 'the second step: the strip');
    expect(inNav(find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is SectionRingPainter)),
        findsWidgets, reason: 'the strip shows the section rings');

    await tester.tap(find.byKey(open));
    await tester.pumpAndSettle();
    expect(app.navCollapsed, isFalse);
    expect(app.navSectionsCollapsed, isTrue, reason: 'one step, not all the way');
    await tester.pump(const Duration(milliseconds: 500));
  });

  testWidgets('a notebook folds smoothly: its rows slide away and the rows '
      'below follow the edge, then they are gone', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await build(tester);
    final alphaSection =
        app.nodes.firstWhere((n) => n.kind == NodeKind.section);
    final row = find.byKey(ValueKey(alphaSection.id));
    expect(row, findsOneWidget);
    double betaTop() =>
        tester.getTopLeft(find.byKey(ValueKey('nb-row-$beta'))).dy;
    final openTop = betaTop();

    app.setNotebookUnfolded(alpha, false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 110));
    final midTop = betaTop();
    expect(row, findsOneWidget, reason: 'still there, halfway out');
    expect(midTop, lessThan(openTop), reason: 'Beta moves up with the fold');

    await tester.pumpAndSettle();
    expect(row, findsNothing, reason: 'folded away, not just hidden');
    expect(betaTop(), lessThan(midTop));

    app.setNotebookUnfolded(alpha, true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 110));
    expect(betaTop(), allOf(greaterThan(midTop - 40), lessThan(openTop)),
        reason: 'and pushed back down as it opens');
    await tester.pumpAndSettle();
    expect(betaTop(), openTop);
    await drain(tester);
  });

  testWidgets('a notebook row dragged onto another takes its place, in the '
      'one order the manager shares', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await build(tester);
    List<String> order() => [for (final n in app.orderedNotebooks) n.id];
    expect(order(), [alpha, beta]);
    final from = tester.getCenter(find.byKey(ValueKey('nb-row-$beta')));
    final to = tester.getCenter(find.byKey(ValueKey('nb-row-$alpha')));
    final g = await tester.startGesture(from);
    await tester.pump(const Duration(milliseconds: 50));
    for (var i = 1; i <= 8; i++) {
      await g.moveTo(Offset.lerp(from, to, i / 8)!);
      await tester.pump(const Duration(milliseconds: 20));
    }
    await g.up();
    await tester.pumpAndSettle();
    expect(order(), [beta, alpha]);
    await drain(tester);
  });

  testWidgets('a notebook dragged below the last one goes last, as a page or '
      'a section does', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await build(tester);
    List<String> order() => [for (final n in app.orderedNotebooks) n.id];
    expect(order(), [alpha, beta]);
    final from = tester.getCenter(find.byKey(ValueKey('nb-row-$alpha')));
    // Well below the last row, in the empty part of the list.
    final to = Offset(from.dx, 700);
    final g = await tester.startGesture(from);
    await tester.pump(const Duration(milliseconds: 50));
    for (var i = 1; i <= 8; i++) {
      await g.moveTo(Offset.lerp(from, to, i / 8)!);
      await tester.pump(const Duration(milliseconds: 20));
    }
    await g.up();
    await tester.pumpAndSettle();
    expect(order(), [beta, alpha]);
    await drain(tester);
  });

  testWidgets('a notebook dropped on the sections of another is placed beside '
      'the whole notebook, and the list redraws at once', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await build(tester);
    List<String> order() => [for (final n in app.orderedNotebooks) n.id];
    app.setNotebookUnfolded(alpha, true);
    await tester.pumpAndSettle();
    // Beta dragged onto a section row inside Alpha's fold: it goes above Alpha
    // (a notebook is never put "into" another), not wherever the row happens
    // to be.
    final section = app.nodes.firstWhere((n) => n.kind == NodeKind.section).id;
    final from = tester.getCenter(find.byKey(ValueKey('nb-row-$beta')));
    final to = tester.getCenter(find.byKey(ValueKey(section)));
    final g = await tester.startGesture(from);
    await tester.pump(const Duration(milliseconds: 50));
    for (var i = 1; i <= 8; i++) {
      await g.moveTo(Offset.lerp(from, to, i / 8)!);
      await tester.pump(const Duration(milliseconds: 20));
    }
    await g.up();
    // No tap on anything else: the rows are already where they were put.
    await tester.pump();
    expect(order(), [beta, alpha]);
    final betaAt = tester.getTopLeft(find.byKey(ValueKey('nb-row-$beta'))).dy;
    final alphaAt = tester.getTopLeft(find.byKey(ValueKey('nb-row-$alpha'))).dy;
    expect(betaAt, lessThan(alphaAt), reason: 'drawn in the new order');
    await drain(tester);
  });

  testWidgets('groups in a notebook that is not open fold, and stay as they '
      'were when you switch', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await build(tester);
    final g = app
        .importNode(beta, TreeNode(kind: NodeKind.sectionGroup, title: 'Year 10'))
        .id;
    app.importNode(beta,
        TreeNode(kind: NodeKind.section, parentId: g, title: 'Physics'));
    app.forgetTrees();
    app.setNotebookUnfolded(beta, true);
    await tester.pumpAndSettle();
    expect(inNav(find.text('Physics')), findsOneWidget);

    // Fold it from here, while Alpha is the notebook that is open.
    await tester.tap(inNav(find.text('Year 10')));
    await tester.pumpAndSettle();
    expect(app.collapsedGroups.contains(g), isTrue);
    expect(inNav(find.text('Physics')), findsNothing);

    // Switching to Beta leaves it folded, and unfolding there works too.
    await tester.runAsync(() => app.selectNotebook(beta));
    await tester.pumpAndSettle();
    expect(inNav(find.text('Physics')), findsNothing,
        reason: 'switching notebook must not throw every group open');
    await tester.tap(inNav(find.text('Year 10')));
    await tester.pumpAndSettle();
    expect(inNav(find.text('Physics')), findsOneWidget);
    await drain(tester);
  });

  testWidgets('the notebooks row and its eye fit the narrowest navigator',
      (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await build(tester);
    app.navSectionsW = 96; // the narrowest it can be dragged
    app.setNotebookHidden(beta, true);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'no overflow');
    expect(inNav(find.text('Manage')), findsOneWidget);
    await drain(tester);
  });
}
