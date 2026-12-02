// While a merge runs, the window draws without a single error.
//
// Found by the owner (1 Dec): "the layout freaked out during the merge with
// render overflows, fixed itself". The stripes were a symptom. Deleting the
// open notebook put it in the recycle bin BEFORE switching away from it, and a
// frame drawn in between asked a notebook no longer listed for its flashcard
// counts, its tags and its recycle bin; each threw, and the error boxes are
// what overflowed. Now the switch comes first (`AppState.deleteNotebook`), and
// a merge switches to where the sections went.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/l10n/l10n.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/free_space.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/theme/onote_theme.dart';
import 'package:openote/ui/app_shell.dart';
import 'package:openote/ui/merge_dialog.dart';

import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  testWidgets(
      'merging the open notebook away: no errors, no overflow, and '
      'the merged notebook is the one open', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    AppState.syncLogEnabled = false;
    FreeSpace.overrideForTest = (_) => 1 << 40;
    late Repository repo;
    late AppState app;
    late String bio, chem;
    final tmp = Directory.systemTemp.createTempSync('onote_mergewin_');
    addTearDown(() {
      AppState.syncLogEnabled = true;
      FreeSpace.overrideForTest = null;
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    await t.runAsync(() async {
      repo = await Repository.openAt(tmp);
      bio = (await repo.createNotebook('Biology')).id;
      chem = (await repo.createNotebook('Chemistry')).id;
      await repo.createNotebook('School');
      app = AppState(repo)..notebookId = bio;
      app.reloadNodes();
      for (final nb in [bio, chem]) {
        for (var i = 0; i < 6; i++) {
          final s = app.importNode(
              nb, TreeNode(kind: NodeKind.section, title: 'Section $i'));
          final p = app.importNode(
              nb, TreeNode(kind: NodeKind.page, parentId: s.id, title: 'Page'));
          app.importPage(nb, p.id, const [], PageProps());
        }
      }
      app.reloadNodes();
      await app
          .selectPage(app.nodes.firstWhere((n) => n.kind == NodeKind.page).id);
    });
    app.markOnboardingSeen();

    final errors = <String>[];
    final before = FlutterError.onError;
    FlutterError.onError = (d) => errors.add(d.exceptionAsString());
    addTearDown(() => FlutterError.onError = before);

    t.view.physicalSize = const Size(1366, 768);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: kOnoteLocalizations,
      supportedLocales: kOnoteLocales,
      theme: onoteTheme(Brightness.light),
      home: AppShell(app: app),
    ));
    for (var i = 0; i < 3; i++) {
      await t.pump(const Duration(milliseconds: 800));
    }

    showMergeDialog(t.element(find.byType(AppShell)), app, from: bio);
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.descendant(
        of: find.byType(MergeDialog), matching: find.text('Chemistry')));
    await t.pump();
    await t.enterText(find.byKey(const ValueKey('merge-name')), 'Year 12');
    await t.pump();
    await t.tap(find.byKey(const ValueKey('merge-go')));
    // Frame after frame while it works, which is what drew the stripes.
    for (var i = 0; i < 150; i++) {
      await t.runAsync(
          // sleep-ok: the merge runs on real file and database calls
          () => Future<void>.delayed(const Duration(milliseconds: 15)));
      await t.pump(const Duration(milliseconds: 16));
      if (find.text('Merged into Year 12.').evaluate().isNotEmpty) break;
    }
    FlutterError.onError = before;

    expect(find.text('Merged into Year 12.'), findsOneWidget);
    expect(errors, isEmpty, reason: errors.toSet().join('\n'));
    expect(app.notebooks.firstWhere((n) => n.id == app.notebookId).title,
        'Year 12');

    app.cancelPendingSave();
    await t.pump(const Duration(seconds: 6));
  });
}
