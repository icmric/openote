// Smoke tests for the three dialogs that had none.
//
// The v0.3 plan lists `sync_dialog`, `onboarding` and the notebook manager
// among "the surfaces with no tests", and the last review made the case for why
// that is worth more than it looks: BOTH bugs that shipped in the command bar
// were layout failures — a `Spacer` under an unbounded constraint, and a `Row`
// overflowing at 560px — and neither was visible to any state test or to
// reading the code. A dialog is exactly the same shape of risk: it is built
// once, in a window size the author happened to have.
//
// So these are deliberately shallow. They mount each dialog for real, at a
// couple of window sizes, and assert it lays out and shows its own name. That
// is the whole class of bug they exist to catch.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/ui/notebook_manager.dart';
import 'package:openote/ui/onboarding.dart';
import 'package:openote/ui/sync_dot.dart';

import 'support/app.dart';
import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  Future<AppState> newApp(WidgetTester tester) async {
    late AppState app;
    late Repository repo;
    final tmp = Directory.systemTemp.createTempSync('onote_dialogs_');
    addTearDown(() {
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    await tester.runAsync(() async {
      repo = await Repository.openAt(tmp);
      final nb = await repo.createNotebook('Smoke');
      app = AppState(repo)..notebookId = nb.id;
      app.reloadNodes();
      await app.selectPage(
          app.nodes.where((n) => n.kind == NodeKind.page).first.id);
    });
    return app;
  }

  /// Mount a host whose button opens [open], tap it, and settle.
  Future<void> openDialog(
    WidgetTester tester,
    AppState app,
    Future<void> Function(BuildContext, AppState) open, {
    required Size window,
  }) async {
    tester.view.physicalSize = window;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(testApp(Scaffold(
      body: Builder(
        builder: (context) => TextButton(
          onPressed: () => open(context, app),
          child: const Text('open'),
        ),
      ),
    )));
    await tester.tap(find.text('open'));
    // The debounced workspace write (400ms) is drained too, so a dialog that
    // touches settings doesn't leave a pending timer behind — BEFORE settling
    // for anything armed on the way in, and again after, because a dialog can
    // arm it during its own first frames (the sync dialog caches whether git
    // is installed the first time it is opened) and a timer armed during the
    // settle would still be pending when the test ends.
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 450));
  }

  // A laptop with the navigator open, and a small window. Both are ordinary,
  // and the second is where the command bar's overflow bug lived.
  const sizes = [Size(1280, 800), Size(900, 620)];

  testWidgets('the eye of a hidden notebook in the manager list shows it again',
      (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final app = await newApp(tester);
    app.setNotebookHidden(app.notebookId!, true);
    await openDialog(tester, app, (c, a) => showNotebookManager(c, a),
        window: const Size(1280, 800));
    final eye = find.byIcon(Icons.visibility_off_outlined);
    expect(eye, findsWidgets, reason: 'a hidden notebook is marked in the list');
    await tester.tap(eye.first);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 450));
    expect(app.isNotebookHidden(app.notebookId!), isFalse);
  });

  for (final size in sizes) {
    final label = '${size.width.toInt()}x${size.height.toInt()}';

    testWidgets('the notebook manager opens and lists notebooks ($label)',
        (tester) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final app = await newApp(tester);
      await openDialog(tester, app, (c, a) => showNotebookManager(c, a),
          window: size);

      expect(tester.takeException(), isNull);
      expect(find.text('Notebooks'), findsOneWidget);
      expect(find.text('Smoke'), findsWidgets, reason: 'the notebook is listed');
      // Every action it offers must be reachable, not clipped off the edge.
      for (final label in ['Add notebook', 'Recycle bin', 'Check notebooks']) {
        expect(find.text(label), findsOneWidget, reason: '"$label" is missing');
      }
    });

    testWidgets('the details of a notebook open ($label)', (tester) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final app = await newApp(tester);
      await openDialog(tester, app, (c, a) => showNotebookManager(c, a, focusId: a.notebookId),
          window: size);

      expect(tester.takeException(), isNull,
          reason: 'the details failed to lay out at $label');
      // One layout for every notebook: the colour, where it lives, the two
      // folds, and the row of actions with the recycle bin last.
      for (final label in ['This device only', 'Files and space',
          'Advanced', 'Duplicate', 'Move to recycle bin']) {
        expect(find.text(label), findsWidgets, reason: '"$label" is missing');
      }
      // Both folds open at once, and still lay out: what it takes and the
      // tidying tools in one, git, server, paths and storage in the other.
      for (final fold in ['Files and space', 'Advanced']) {
        await tester.ensureVisible(find.text(fold));
        await tester.pumpAndSettle();
        await tester.tap(find.text(fold));
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull,
          reason: 'the open folds failed to lay out at $label');
      for (final label in ['TIDY UP', 'BACKUPS', 'LOCATIONS',
          'STORAGE', 'Free up space', 'Open folder']) {
        expect(find.text(label), findsWidgets, reason: '"$label" is missing');
      }
      // The bar is really drawn: a childless ColoredBox in a centred Row was
      // zero pixels high, and the figures under it hid that.
      final bar = find.byKey(const ValueKey('nbd-space-bar'));
      if (bar.evaluate().isNotEmpty) {
        for (final seg in find
            .descendant(of: bar, matching: find.byType(ColoredBox))
            .evaluate()) {
          expect((seg.renderObject! as RenderBox).size.height, 6,
              reason: 'a segment of the space bar has no height');
        }
      }
      expect(find.text('Sync log'), findsNothing,
          reason: 'no part is called a log that looks safe to clear');
      // Adding a notebook is on the list beside it.
      expect(find.text('Add notebook'), findsOneWidget);
    });

    // EVERY SURFACE, WITH A GIT REMOTE AND NO CLOUD FOLDER.
    //
    // The bug this exists for: when git started counting as synced,
    // `SyncStatus.folder` stayed null while `isSynced` became true — and three
    // separate places dereferenced `folder!` behind an `isSynced` check. Two
    // were fixed by reading the code, the third took the status bar down on
    // the first frame with "Null check operator used on a null value".
    //
    // Reading harder was not the answer; rendering the git-only state was. So
    // this drives it through the widgets rather than asserting on SyncStatus,
    // which is what makes it catch the next one.
    testWidgets('the details open for a git-only notebook ($label)',
        (tester) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final app = await newApp(tester);
      // Written straight to the setting: `setGitEnabled` would try to run git.
      // What is under test is how a git-synced notebook RENDERS.
      app.debugSetGitSetting(
          app.notebookId!, 'https://github.com/you/notes.git');

      await openDialog(tester, app, (c, a) => showNotebookManager(c, a, focusId: a.notebookId),
          window: size);

      expect(tester.takeException(), isNull,
          reason: 'a notebook synced through git, not a folder, at $label');
      expect(find.text('Advanced'), findsOneWidget);
    });

    testWidgets('a git-only notebook reads as synced everywhere ($label)',
        (tester) async {
      // The non-widget half, over the same state: label, icon and tooltip all
      // used to reach for a folder that is not there.
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final app = await newApp(tester);
      final nb = app.notebookId!;
      app.debugSetGitSetting(nb, 'https://github.com/you/notes.git');
      // Writing a setting arms the debounced workspace save (400ms). Nothing
      // is mounted here to pump it out, so drain it or the test ends holding a
      // pending timer.
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 450));

      final s = app.syncStatus(nb);
      expect(s.isSynced, isTrue, reason: 'the notes are somewhere else');
      expect(s.isFolderSynced, isFalse, reason: 'but not in a folder');
      expect(s.folder, isNull);
      expect(s.where, 'github.com/you/notes');
      expect(s.label(app.strings), 'github.com/you/notes');
      expect(() => s.icon, returnsNormally);
      expect(syncStateOf(app, nb), SyncState.synced);
      expect(syncStateTooltip(app, nb), contains('github.com/you/notes'));
      // THE ONE THAT CRASHED. It was `_SyncChip._tooltip`, private on a
      // private widget, and nothing in the suite mounts the status bar — so
      // this is the assertion that only became possible by moving it out.
      expect(syncChipTooltip(s, app.strings),
          contains('github.com/you/notes'));
      expect(syncChipTooltip(s, app.strings),
          isNot(contains('This device only')));
    });

    testWidgets('the welcome flow opens ($label)', (tester) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final app = await newApp(tester);
      await openDialog(tester, app, (c, a) => showOnboarding(c, a),
          window: size);

      expect(tester.takeException(), isNull,
          reason: 'onboarding failed to lay out at $label');
      expect(find.byType(Dialog), findsWidgets);
    });
  }
}
