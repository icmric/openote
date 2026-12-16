// The code cell's language picker: search, Recent, and the keyboard.
//
// The owner: *"keep the current list but add the search and recents?
// Clicking enter while searching should select the top result, I should
// also be able to traverse the list with tab and the arrow keys."*
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openote/editor/code_language_picker.dart';
import 'package:openote/l10n/l10n.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'support/sqlite.dart';

void main() {
  group('search', () {
    late L l;
    setUpAll(() async => l = await L.delegate.load(const Locale('en')));

    List<String> ids(String q) =>
        searchCodeLanguages(q, l).map((x) => x.id).toList();

    test('a name, an id or an alias finds its language, first', () {
      expect(ids('py').first, 'python');
      expect(ids('Python').first, 'python');
      expect(ids('node').first, 'js', reason: 'an alias');
      expect(ids('c++').first, 'cpp');
      expect(ids('c#').first, 'csharp');
      expect(ids('cs').first, 'csharp',
          reason: 'an exact alias beats CSS, which only starts with it');
    });

    test('an exact name beats a longer one that starts with it', () {
      expect(ids('c').first, 'c');
      expect(ids('java').first, 'java',
          reason: 'JavaScript starts with it too, and comes after');
      expect(ids('java'), contains('js'));
    });

    test('the teaching languages are found by their usual names', () {
      expect(ids('vb').first, 'vb');
      expect(ids('vb.net').first, 'vb');
      expect(ids('visual').first, 'vb');
      expect(ids('pseudo').first, 'pseudocode');
      expect(ids('arduino').first, 'cpp');
      expect(ids('octave').first, 'matlab');
      expect(ids('mips').first, 'asm');
      expect(ids('assembly').first, 'asm');
      expect(ids('r').first, 'r');
      expect(ids('scheme').first, 'racket');
      expect(ids('hask').first, 'haskell');
      expect(ids('vhdl').first, 'vhdl');
      expect(ids('veri').first, 'verilog');
      expect(ids('prolog').first, 'prolog');
    });

    test('a later word of a name counts: "text" finds Plain text', () {
      expect(ids('text'), contains('text'));
    });

    test('nothing typed, or nothing that matches, finds nothing', () {
      expect(ids(''), isEmpty);
      expect(ids('   '), isEmpty);
      expect(ids('zzzz'), isEmpty);
    });
  });

  group('the dialog', () {
    String? picked;

    Future<void> open(WidgetTester tester,
        {String current = 'text', List<String> recent = const []}) async {
      picked = null;
      await tester.pumpWidget(MaterialApp(
        localizationsDelegates: kOnoteLocalizations,
        supportedLocales: kOnoteLocales,
        home: Scaffold(body: Builder(builder: (ctx) {
          return TextButton(
            onPressed: () async => picked = await showCodeLanguagePicker(ctx,
                current: current, recent: recent),
            child: const Text('open'),
          );
        })),
      ));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    Future<void> key(WidgetTester tester, LogicalKeyboardKey k) async {
      await tester.sendKeyEvent(k);
      await tester.pumpAndSettle();
    }

    testWidgets('the grouped list is still there, with Recent above it',
        (tester) async {
      await open(tester, recent: ['python', 'sql']);
      expect(find.text('Recent'), findsOneWidget);
      expect(find.text('Runs on this device'), findsOneWidget);
      expect(find.text('C family'), findsOneWidget);
      expect(find.text('Python'), findsOneWidget,
          reason: 'under Recent; its own group is further down, unbuilt');
      final recentY = tester.getTopLeft(find.text('Recent')).dy;
      final runsY = tester.getTopLeft(find.text('Runs on this device')).dy;
      expect(recentY, lessThan(runsY));
    });

    testWidgets('no Recent heading before anything was picked', (tester) async {
      await open(tester);
      expect(find.text('Recent'), findsNothing);
    });

    testWidgets('typing narrows the list, and Enter takes the top result',
        (tester) async {
      await open(tester);
      expect(tester.testTextInput.hasAnyClients, isTrue,
          reason: 'the search box has the keyboard from the start');
      await tester.enterText(find.byType(TextField), 'pyt');
      await tester.pumpAndSettle();
      expect(find.text('C family'), findsNothing,
          reason: 'a search is one list, best match first');
      expect(find.text('Python'), findsOneWidget);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(picked, 'python');
    });

    testWidgets('Enter on an empty search picks nothing', (tester) async {
      await open(tester);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget, reason: 'still open');
      expect(picked, isNull);
    });

    testWidgets('a search that finds nothing says so', (tester) async {
      await open(tester);
      await tester.enterText(find.byType(TextField), 'zzzz');
      await tester.pumpAndSettle();
      expect(find.text('No matching languages.'), findsOneWidget);
    });

    testWidgets('arrow keys walk the rows and Enter picks one', (tester) async {
      await open(tester, recent: ['python', 'sql']);
      await key(tester, LogicalKeyboardKey.arrowDown); // Recent: Python
      await key(tester, LogicalKeyboardKey.arrowDown); // Recent: SQL
      await key(tester, LogicalKeyboardKey.arrowDown); // Runs here: SQL
      await key(tester, LogicalKeyboardKey.arrowDown); // JavaScript
      await key(tester, LogicalKeyboardKey.arrowUp); // back to SQL
      await key(tester, LogicalKeyboardKey.arrowDown); // JavaScript
      await key(tester, LogicalKeyboardKey.enter);
      expect(picked, 'js');
    });

    testWidgets('up from the first row goes back to the search box',
        (tester) async {
      await open(tester);
      await key(tester, LogicalKeyboardKey.arrowDown);
      bool searchHasFocus() {
        final f = FocusManager.instance.primaryFocus?.context;
        return f != null &&
            (f.widget is EditableText ||
                f.findAncestorWidgetOfExactType<TextField>() != null);
      }

      expect(searchHasFocus(), isFalse, reason: 'down went to a row');
      await key(tester, LogicalKeyboardKey.arrowUp);
      expect(searchHasFocus(), isTrue);
    });

    testWidgets('Tab walks the rows too, and Space picks', (tester) async {
      await open(tester);
      await key(tester, LogicalKeyboardKey.tab); // SQL
      await key(tester, LogicalKeyboardKey.tab); // JavaScript
      await key(tester, LogicalKeyboardKey.tab); // C
      await key(tester, LogicalKeyboardKey.space);
      expect(picked, 'c');
    });

    testWidgets('a search result can be reached with the arrows as well',
        (tester) async {
      await open(tester);
      await tester.enterText(find.byType(TextField), 'java');
      await tester.pumpAndSettle();
      await key(tester, LogicalKeyboardKey.arrowDown); // Java
      await key(tester, LogicalKeyboardKey.arrowDown); // JavaScript
      await key(tester, LogicalKeyboardKey.enter);
      expect(picked, 'js');
    });

    testWidgets('Escape closes without a pick', (tester) async {
      await open(tester);
      await key(tester, LogicalKeyboardKey.escape);
      expect(find.byType(TextField), findsNothing);
      expect(picked, isNull);
    });
  });

  group('what Recent remembers', () {
    var haveSqlite = false;
    setUpAll(() => haveSqlite = initSqliteForTests());

    test('newest first, each once, four at most, and kept',
        () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      AppState.syncLogEnabled = false;
      final tmp = Directory.systemTemp.createTempSync('onote_recentlang_');
      final repo = await Repository.openAt(tmp);
      final app = AppState(repo);
      try {
        expect(app.recentCodeLanguages, isEmpty);
        for (final id in ['python', 'sql', 'c', 'python', 'rust', 'go']) {
          app.rememberCodeLanguage(id);
        }
        expect(app.recentCodeLanguages, ['go', 'rust', 'python', 'c']);
        expect(app.lastCodeLanguage, 'go');
        expect(repo.getSetting('recentCodeLanguages'),
            ['go', 'rust', 'python', 'c'],
            reason: 'kept with the settings, so it outlives a restart');
      } finally {
        AppState.syncLogEnabled = true;
        app.cancelPendingSave();
        repo.dispose();
        try {
          tmp.deleteSync(recursive: true);
        } catch (_) {}
      }
    });
  });
}
