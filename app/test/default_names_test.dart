// The names Openote gives new things are in the language in use when each is
// made, and a saved name never changes (wording sweep, section 1).

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/l10n/l10n.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';

import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  test('new things are named in the chosen language', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    AppState.syncLogEnabled = false;
    final tmp = Directory.systemTemp.createTempSync('onote_names_');
    final repo = await Repository.openAt(tmp);
    repo.setSetting('uiLocale', 'de');
    final nb = await repo.createNotebook('T');
    final app = AppState(repo)
      ..uiLocale = AppState.parseLocale('de')
      ..notebookId = nb.id
      ..spellCheckEnabled = false;
    addTearDown(() {
      AppState.syncLogEnabled = true;
      app.cancelPendingSave();
      app.dispose();
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    app.reloadNodes();
    List<String> titles(NodeKind kind) => [
          for (final n in app.nodes)
            if (n.kind == kind) n.title
        ];

    expect(titles(NodeKind.section), ['Abschnitt 1']);
    expect(titles(NodeKind.page), ['Unbenannte Seite']);

    app.uiLocale = AppState.parseLocale('fr');
    await app.addSection();
    expect(titles(NodeKind.section), ['Abschnitt 1', 'Section 2']);
    expect(titles(NodeKind.page),
        containsAll(['Unbenannte Seite', 'Page sans titre']));
  });

  test('an unnamed page is known as one whichever language made it', () {
    for (final locale in kOnoteLocales) {
      expect(isDefaultPageName(lookupL(locale).defaultPageName), isTrue);
    }
    expect(isDefaultPageName('Chapter 3'), isFalse);
  });
}
