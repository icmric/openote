// A notebook this device can only read has a page that takes no typing
// (owner, 18 Dec 2026: "if they are read only they shouldn't be able to edit
// the page"). The page is drawn without an editor, its text still shows and
// can be selected, and a line above it says why.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/canvas/page_canvas.dart';
import 'package:openote/canvas/page_title_view.dart';
import 'package:openote/canvas/read_only_page.dart';
import 'package:openote/l10n/l10n.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/theme/onote_theme.dart';
import 'package:openote/ui/app_shell.dart';

import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late Directory tmp;
  late Repository repo;
  late AppState app;

  Finder inPage(Finder f) =>
      find.descendant(of: find.byType(ReadOnlyPage), matching: f);

  Future<void> shell(WidgetTester t, Size size) async {
    AppState.syncLogEnabled = false;
    await t.runAsync(() async {
      tmp = Directory.systemTemp.createTempSync('onote_readonly_');
      repo = await Repository.openAt(tmp);
      final nb = await repo.createNotebook('Shared');
      app = AppState(repo)
        ..notebookId = nb.id
        ..spellCheckEnabled = false;
      app.reloadNodes();
      await app.addSection();
      app.reloadNodes();
      await app.selectPage(
          app.nodes.firstWhere((n) => n.kind == NodeKind.page).id);
      app.addBlock(Block(
          type: BlockType.text,
          x: AppState.pageLeftMargin,
          y: AppState.contentTop,
          w: 300,
          content: {'text': 'Photosynthesis makes sugar'}));
      await app.flushSave();
    });
    app.markOnboardingSeen();
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    addTearDown(() {
      AppState.syncLogEnabled = true;
      app.cancelPendingSave();
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: kOnoteLocalizations,
      supportedLocales: kOnoteLocales,
      theme: onoteTheme(Brightness.light),
      home: AppShell(app: app),
    ));
    await t.pump(const Duration(milliseconds: 900));
    await t.pumpAndSettle();
  }

  for (final size in const [Size(1280, 800), Size(390, 844)]) {
    final where = size.width < 600 ? 'on a phone' : 'on a desktop';
    testWidgets('a read-only notebook: no editor, the text shows, and why $where',
        (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await shell(t, size);
      expect(find.byType(PageCanvas), findsOneWidget);
      expect(find.byType(ReadOnlyBar), findsOneWidget);
      expect(find.text('You can view this notebook but not change it.'),
          findsNothing,
          reason: 'a notebook that can be changed says nothing');

      app.debugMarkReadOnly(app.notebookId!);
      app.refresh();
      await t.pumpAndSettle();

      expect(find.byType(PageCanvas), findsNothing,
          reason: 'no editor to type into');
      expect(find.byType(ReadOnlyPage), findsOneWidget);
      expect(find.textContaining('Photosynthesis makes sugar'), findsWidgets,
          reason: 'what is on the page still shows');
      expect(find.text('This notebook can’t be changed right now.'),
          findsOneWidget,
          reason: 'one line says why');
      expect(inPage(find.byType(TextField)), findsNothing,
          reason: 'not even the title can be typed into');

      // A tap on the title opens nothing.
      final title = find.byType(PageTitleView);
      expect(title, findsOneWidget);
      await t.tap(title, warnIfMissed: false);
      await t.pumpAndSettle();
      expect(inPage(find.byType(TextField)), findsNothing);
      expect(app.titleEditing, isFalse);
      app.cancelPendingSave();
    });
  }
}
