// The merge dialog (v1.0.3, owner 1 Dec; board "Merging notebooks"): the
// notebook it was opened from is ticked, a new notebook is the default target
// and needs a name, each notebook arrives as a group unless asked otherwise,
// it says before Merge that the old notebooks go to the recycle bin, and a
// notebook still coming in from OneNote is greyed with the reason.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/model/models.dart';
import 'package:openote/onenote/unfinished_import.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/free_space.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/ui/merge_dialog.dart';

import 'support/app.dart';
import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late Directory tmp;
  late Repository repo;
  late AppState app;
  late String bio, chem, school;

  Future<void> open(WidgetTester tester, {void Function()? before}) async {
    AppState.syncLogEnabled = false;
    FreeSpace.overrideForTest = (_) => 1 << 40;
    await tester.runAsync(() async {
      tmp = Directory.systemTemp.createTempSync('onote_mergedlg_');
      repo = await Repository.openAt(tmp);
      bio = (await repo.createNotebook('Biology')).id;
      chem = (await repo.createNotebook('Chemistry')).id;
      school = (await repo.createNotebook('School')).id;
      app = AppState(repo)..notebookId = school;
      app.reloadNodes();
    });
    before?.call();
    addTearDown(() {
      AppState.syncLogEnabled = true;
      FreeSpace.overrideForTest = null;
      app.cancelPendingSave();
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    tester.view.physicalSize = const Size(1280, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(testApp(Scaffold(
      body: Builder(
        builder: (context) => TextButton(
          onPressed: () => showMergeDialog(context, app, from: bio),
          child: const Text('open'),
        ),
      ),
    )));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  bool ticked(WidgetTester t, String id) =>
      t.widget<CheckboxListTile>(find.byKey(ValueKey('merge-from-$id'))).value!;

  ButtonStyleButton mergeButton(WidgetTester t) =>
      t.widget<ButtonStyleButton>(find.byKey(const ValueKey('merge-go')));

  testWidgets(
      'opened from a notebook: it is ticked, a new notebook is the '
      'target, and Merge waits for a name', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await open(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('Merge notebooks'), findsOneWidget);
    expect(ticked(tester, bio), isTrue);
    expect(ticked(tester, chem), isFalse);
    expect(find.text('A new notebook'), findsOneWidget);
    expect(find.byKey(const ValueKey('merge-name')), findsOneWidget);
    expect(mergeButton(tester).onPressed, isNull,
        reason: 'a new notebook needs a name first');
    expect(
        find.text('Biology then goes to the recycle bin, empty, for 30 days.'),
        findsOneWidget,
        reason: 'said before Merge, so it is never a surprise');

    await tester.enterText(find.byKey(const ValueKey('merge-name')), 'Year 12');
    await tester.pump();
    expect(mergeButton(tester).onPressed, isNotNull);
  });

  testWidgets('each as a group is chosen to start with', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await open(tester);
    final groups =
        tester.widget<RadioGroup<bool>>(find.byType(RadioGroup<bool>));
    expect(groups.groupValue, isTrue);
    expect(find.text('Each as a group'), findsOneWidget);
    expect(find.text('As loose sections'), findsOneWidget);
  });

  testWidgets(
      'a notebook still coming in from OneNote is greyed with the '
      'reason', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await open(tester, before: () {
      app.recordUnfinishedImport(
        chem,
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
    });
    expect(
        find.text('Finish bringing it in from OneNote first'), findsOneWidget);
    final row = tester
        .widget<CheckboxListTile>(find.byKey(ValueKey('merge-from-$chem')));
    expect(row.onChanged, isNull);
  });

  testWidgets(
      'merging two into a new notebook: the dialog closes, the new '
      'notebook opens, and a notice says so, with Undo', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await open(tester);
    await tester.tap(find.byKey(ValueKey('merge-from-$chem')));
    await tester.pump();
    expect(
        find.text(
            'Biology and Chemistry then go to the recycle bin, empty, for 30 days.'),
        findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('merge-name')), 'Year 12');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('merge-go')));
    for (var i = 0;
        i < 100 && find.text('Merged into Year 12.').evaluate().isEmpty;
        i++) {
      await tester.runAsync(
          // sleep-ok: the merge runs on real file and database calls
          () => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump();
    }
    expect(find.text('Merged into Year 12.'), findsOneWidget,
        reason: 'a notice, not a screen to click through');
    expect(find.text('Undo'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 300)); // its closing fade
    expect(find.byType(MergeDialog), findsNothing, reason: 'it has gone');
    expect(app.notebooks.firstWhere((n) => n.id == app.notebookId).title,
        'Year 12',
        reason: 'the merged notebook is open');
    expect(app.trashedNotebooks.map((n) => n.title).toSet(),
        {'Biology', 'Chemistry'});
    final made = app.notebooks.firstWhere((n) => n.title == 'Year 12').id;
    expect(
        app
            .importNodes(made)
            .where((n) => n.kind == NodeKind.sectionGroup)
            .map((n) => n.title)
            .toSet(),
        {'Biology', 'Chemistry'});
    expect(app.notebooks.any((n) => n.id == school), isTrue);
    app.cancelPendingSave();
    await tester.pump(const Duration(seconds: 5));
  });
}
