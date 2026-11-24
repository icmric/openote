// **A card with no answer yet is still studied, and says so.**
//
// The owner: "If it is missing an answer it simply wont appear in the review
// panel. It should still appear there but just have a placeholder value saying
// something like "No answer yet", this needs to also be adapted to all
// languages as with all text in the app." Through the whole app: a card is
// inserted, given only a question, and studied.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/editor/card_view.dart';
import 'package:openote/l10n/l10n.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/ui/app_shell.dart';
import 'package:openote/ui/study_panel.dart';

import 'support/app.dart';
import 'support/sqlite.dart';

Future<void> settle(WidgetTester t, {int frames = 6}) async {
  for (var i = 0; i < frames; i++) {
    await t.pump(const Duration(milliseconds: 60));
  }
}

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  Future<AppState> shell(WidgetTester t, {Locale? locale}) async {
    late Directory tmp;
    late Repository repo;
    late AppState app;
    AppState.syncLogEnabled = false;
    addTearDown(() => AppState.syncLogEnabled = true);
    await t.runAsync(() async {
      tmp = Directory.systemTemp.createTempSync('onote_halfcard_');
      repo = await Repository.openAt(tmp);
      final nb = await repo.createNotebook('S');
      app = AppState(repo)
        ..notebookId = nb.id
        ..spellCheckEnabled = false
        ..onboardingSeen = true;
      app.reloadNodes();
      final page = app.nodes.firstWhere((n) => n.kind == NodeKind.page);
      await app.selectPage(page.id);
    });
    addTearDown(() {
      app.cancelPendingSave();
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    t.view.physicalSize = const Size(1600, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(testApp(AppShell(app: app), locale: locale));
    await settle(t, frames: 20);
    // A card with a question and nothing on the back.
    app.insertFlashcard();
    await settle(t, frames: 10);
    t.testTextInput.enterText('What is osmosis?');
    await settle(t);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle(t, frames: 10);
    return app;
  }

  Finder inStudy(Finder f) =>
      find.descendant(of: find.byType(StudyPanel), matching: f);

  for (final (locale, placeholder) in const [
    (Locale('en'), 'No answer yet'),
    (Locale('de'), 'Noch keine Antwort'),
  ]) {
    testWidgets('${locale.languageCode}: it is in Study, and its back says '
        '"$placeholder"', (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final app = await shell(t, locale: locale);
      expect(app.study.deck().map((c) => c.front), ['What is osmosis?']);
      app.showPanel(SidePanelKind.study);
      await settle(t, frames: 10);
      // "Review 1", in whatever language the app is in.
      final l = L.of(t.element(find.byType(StudyPanel)));
      await t.tap(inStudy(find.text(l.studyReview('1'))));
      await settle(t, frames: 10);
      expect(inStudy(find.text('What is osmosis?')), findsWidgets,
          reason: 'the card is there to study');
      // Turn it over: the empty answer says so, in the reader's language.
      await t.tap(inStudy(find.byType(CardFlip)).first);
      await settle(t, frames: 15);
      expect(inStudy(find.text(placeholder)), findsWidgets);
      app.cancelPendingSave();
    });
  }
}
