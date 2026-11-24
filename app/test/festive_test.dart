// Seasonal decorations: a small hat around Christmas, switchable off, driven
// by an injectable clock (never DateTime.now() in a widget).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/theme/festive.dart';

import 'support/sqlite.dart';

Widget _host(bool enabled) => MaterialApp(
      home: Scaffold(
        body: Center(
          child: festiveDecorated(
              enabled: enabled, child: const Icon(Icons.menu_book_outlined)),
        ),
      ),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());
  tearDown(() => festiveClock = DateTime.now);

  group('the season', () {
    test('runs from a week before Christmas to three days after', () {
      for (final d in [18, 19, 24, 25, 26, 27, 28]) {
        expect(festivalOn(DateTime(2026, 12, d)), Festival.christmas,
            reason: '$d December');
      }
      for (final d in [1, 10, 17, 29, 31]) {
        expect(festivalOn(DateTime(2026, 12, d)), isNull,
            reason: '$d December');
      }
      expect(festivalOn(DateTime(2026, 11, 25)), isNull);
      expect(festivalOn(DateTime(2027, 1, 2)), isNull);
      expect(festivalOn(DateTime(2026, 7, 4)), isNull);
    });

    test('is the same in any year', () {
      expect(festivalOn(DateTime(2031, 12, 20)), Festival.christmas);
      expect(festivalOn(DateTime(2031, 12, 2)), isNull);
    });
  });

  group('the hat', () {
    testWidgets('shows in season, on top of the icon', (t) async {
      festiveClock = () => DateTime(2026, 12, 21);
      await t.pumpWidget(_host(true));
      expect(find.byType(SantaHat), findsOneWidget);
      expect(find.byIcon(Icons.menu_book_outlined), findsOneWidget,
          reason: 'the icon itself is untouched');
    });

    testWidgets('is not there out of season', (t) async {
      festiveClock = () => DateTime(2026, 7, 21);
      await t.pumpWidget(_host(true));
      expect(find.byType(SantaHat), findsNothing);
    });

    testWidgets('is not there when the student turned decorations off',
        (t) async {
      festiveClock = () => DateTime(2026, 12, 21);
      await t.pumpWidget(_host(false));
      expect(find.byType(SantaHat), findsNothing);
    });

    testWidgets('never takes a tap or reads out loud', (t) async {
      festiveClock = () => DateTime(2026, 12, 21);
      var taps = 0;
      await t.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Center(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => taps++,
              child: festiveDecorated(
                  enabled: true,
                  child: const SizedBox(
                      key: ValueKey('target'), width: 40, height: 40)),
            ),
          ),
        ),
      ));
      // The hat overhangs the top-left of the box; a tap under it must still
      // reach the box.
      final box = t.getTopLeft(find.byKey(const ValueKey('target')));
      await t.tapAt(box + const Offset(4, 2));
      expect(taps, 1, reason: 'a tap under the hat goes through it');
      await t.tapAt(box + const Offset(20, 20));
      expect(taps, 2);
    });
  });

  group('the setting', () {
    test('is on by default, persists, and init restores it', () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final dir = Directory.systemTemp.createTempSync('onote_festive_');
      addTearDown(() {
        try {
          dir.deleteSync(recursive: true);
        } catch (_) {}
      });
      final repo = await Repository.openAt(dir);
      addTearDown(repo.dispose);
      final app = AppState(repo);
      addTearDown(app.dispose);
      expect(app.festiveDecorations, isTrue);

      app.setFestiveDecorations(false);
      expect(repo.getSetting('festiveDecorations'), false);

      final again = AppState(repo);
      addTearDown(again.dispose);
      await again.init();
      expect(again.festiveDecorations, isFalse,
          reason: 'turning it off survives the next launch');
      again.cancelPendingSave();
    });
  });
}
