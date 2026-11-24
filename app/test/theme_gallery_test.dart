// Settings > Appearance: the looks as a gallery, and "match my computer".
//
// One switch decides whether Openote follows the computer's light/dark
// setting. Off: one row of every look, one choice. On: the same cards split
// into "when my computer is light" and "when it is dark", one choice in each.
// Underneath nothing new is stored: `themeMode`, plus one appearance for the
// light slot and one for the dark slot.
import 'dart:io';
import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/ui/settings_dialog.dart';
import 'package:openote/ui/theme_gallery.dart';

import 'support/app.dart';
import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late Repository repo;

  Future<AppState> newApp(WidgetTester t) async {
    late AppState app;
    final tmp = Directory.systemTemp.createTempSync('onote_gallery_');
    addTearDown(() {
      app.cancelPendingSave();
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    await t.runAsync(() async {
      repo = await Repository.openAt(tmp);
      final nb = await repo.createNotebook('Gallery');
      app = AppState(repo)..notebookId = nb.id;
      app.reloadNodes();
      await app.selectPage(
          app.nodes.where((n) => n.kind == NodeKind.page).first.id);
    });
    return app;
  }

  Future<void> open(WidgetTester t, AppState app,
      {Size window = const Size(1100, 780)}) async {
    t.view.physicalSize = window;
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(testApp(Builder(
      builder: (context) => TextButton(
        onPressed: () => showSettingsDialog(context, app),
        child: const Text('go'),
      ),
    )));
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
  }

  // A setting is saved after a short delay, then the workspace after another;
  // let both run (in fake time) so no timer is left pending.
  Future<void> drain(WidgetTester t) async {
    for (var i = 0; i < 2; i++) {
      await t.pump(const Duration(milliseconds: 800));
    }
  }

  Finder card(String id) => find.byWidgetPredicate(
      (w) => w is LookCard && w.appearance.id == id,
      description: 'the $id card');

  // The page is a lazy list: bring a thing into view by scrolling it, since a
  // card below the fold has not been built yet.
  Future<void> reveal(WidgetTester t, Finder f) async {
    final page = find
        .descendant(of: find.byType(AlertDialog), matching: find.byType(Scrollable))
        .last;
    await t.scrollUntilVisible(f, 80, scrollable: page);
    await t.pumpAndSettle();
  }

  Future<void> tapCard(WidgetTester t, String id) async {
    await reveal(t, card(id));
    await t.tap(card(id));
    await t.pumpAndSettle();
    await drain(t);
  }

  Future<void> tapSwitch(WidgetTester t) async {
    // Back to the top first: the match switch is the first row, and a lazy list
    // forgets rows it has scrolled past.
    final page = find
        .descendant(of: find.byType(AlertDialog), matching: find.byType(Scrollable))
        .last;
    await t.drag(page, const Offset(0, 4000));
    await t.pumpAndSettle();
    final sw = find.byType(Switch).first;
    await reveal(t, sw);
    await t.tap(sw);
    await t.pumpAndSettle();
    await drain(t);
  }

  testWidgets('following the computer is the default, and shows both choices',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final app = await newApp(t);
    await open(t, app);

    expect(app.matchesComputer, isTrue);
    expect(find.text('Match my computer'), findsOneWidget);
    expect(find.text('When my computer is light'), findsOneWidget);
    expect(find.text('When my computer is dark'), findsOneWidget);
    expect(find.byType(LookCard), findsNWidgets(5));
    // One tick in each group: the light slot's and the dark slot's choice.
    expect(find.byIcon(Icons.check), findsNWidgets(2));
    expect(find.text('Your computer is light right now, so Openote shows Light.'),
        findsOneWidget);
  });

  testWidgets('turning it off leaves one row, with what is showing chosen',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final app = await newApp(t);
    await open(t, app);
    await tapSwitch(t);

    expect(app.matchesComputer, isFalse);
    expect(app.themeMode, ThemeMode.light,
        reason: 'the computer is light, so the light look stays on screen');
    expect(find.text('When my computer is light'), findsNothing);
    expect(find.byType(LookCard), findsNWidgets(5));
    expect(find.byIcon(Icons.check), findsOneWidget);
    final chosen = t.widget<LookCard>(find.byWidgetPredicate(
        (w) => w is LookCard && w.selected));
    expect(chosen.appearance.id, 'light');
  });

  testWidgets('turning it off on a dark computer keeps the dark look',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    t.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
    final app = await newApp(t);
    await open(t, app);
    expect(
        find.text('Your computer is dark right now, so Openote shows Night ink.'),
        findsOneWidget);
    await tapSwitch(t);

    expect(app.themeMode, ThemeMode.dark);
    final chosen = t.widget<LookCard>(find.byWidgetPredicate(
        (w) => w is LookCard && w.selected));
    expect(chosen.appearance.id, 'night-ink');
  });

  testWidgets('not following: a card is the one look, and it sticks',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final app = await newApp(t);
    await open(t, app);
    await tapSwitch(t);

    await tapCard(t, 'midnight');
    expect(app.themeMode, ThemeMode.dark, reason: 'Midnight is a dark look');
    expect(app.darkAppearance.id, 'midnight');
    expect(repo.getSetting('themeMode'), 'dark');
    expect(repo.getSetting('appearanceDark'), 'midnight');
    expect(
        t.widget<LookCard>(find.byWidgetPredicate(
            (w) => w is LookCard && w.selected)).appearance.id,
        'midnight');

    await tapCard(t, 'high-contrast-light');
    expect(app.themeMode, ThemeMode.light);
    expect(app.lightAppearance.id, 'high-contrast-light');
    expect(app.darkAppearance.id, 'midnight',
        reason: 'the other slot keeps what it had');
  });

  testWidgets('following: a card fills its own side and never moves the mode',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final app = await newApp(t);
    await open(t, app);

    await tapCard(t, 'midnight');
    expect(app.themeMode, ThemeMode.system);
    expect(app.darkAppearance.id, 'midnight');
    expect(app.lightAppearance.id, 'light');

    await tapCard(t, 'high-contrast-light');
    expect(app.themeMode, ThemeMode.system);
    expect(app.lightAppearance.id, 'high-contrast-light');
    expect(find.byIcon(Icons.check), findsNWidgets(2));
  });

  testWidgets('turning it back on goes back to following the computer',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final app = await newApp(t);
    await open(t, app);
    await tapSwitch(t);
    await tapCard(t, 'midnight');
    await tapSwitch(t);

    expect(app.themeMode, ThemeMode.system);
    expect(app.darkAppearance.id, 'midnight',
        reason: 'what you chose is kept for the dark side');
    expect(find.text('When my computer is dark'), findsOneWidget);
  });

  testWidgets('on the usual dialog width, all five cards sit in one row',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await open(t, await newApp(t));
    await tapSwitch(t);
    final tops = {
      for (final a in [
        'light',
        'high-contrast-light',
        'night-ink',
        'midnight',
        'high-contrast-dark'
      ])
        t.getTopLeft(card(a)).dy
    };
    expect(tops.length, 1, reason: 'one row, not four and a straggler');
  });

  testWidgets('cards show the hand and have a hover box, like every button',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await open(t, await newApp(t));
    final ink = t.widget<InkWell>(find.descendant(
        of: card('midnight'), matching: find.byType(InkWell)));
    expect(ink.mouseCursor, SystemMouseCursors.click);
  });

  testWidgets('screen readers hear each card as a button with its name and side',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final handle = t.ensureSemantics();
    await open(t, await newApp(t));

    final heard = {
      'light': 'Light',
      'high-contrast-light': 'High contrast, Light',
      'night-ink': 'Night ink, Dark',
      'midnight': 'Midnight, Dark',
      'high-contrast-dark': 'High contrast, Dark',
    };
    for (final e in heard.entries) {
      await reveal(t, card(e.key));
      final node = t.getSemantics(card(e.key));
      expect(node.label, e.value, reason: e.key);
      expect(node.flagsCollection.isButton, isTrue, reason: '${e.key} is a button');
    }
    // The chosen ones say so.
    await reveal(t, card('light'));
    expect(t.getSemantics(card('light')).flagsCollection.isSelected,
        Tristate.isTrue);
    expect(t.getSemantics(card('midnight')).flagsCollection.isSelected,
        Tristate.isFalse);
    handle.dispose();
  });

  group('narrow windows', () {
    for (final following in [true, false]) {
      testWidgets(
          'the cards wrap instead of overflowing (${following ? 'following' : 'one row'})',
          (t) async {
        if (!haveSqlite) return markTestSkipped('sqlite unavailable');
        final app = await newApp(t);
        await open(t, app, window: const Size(400, 640));
        if (!following) await tapSwitch(t);

        expect(t.takeException(), isNull);
        final width = t.view.physicalSize.width;
        for (final a in ['light', 'high-contrast-light', 'night-ink']) {
          await reveal(t, card(a));
          final r = t.getRect(card(a));
          expect(r.left, greaterThanOrEqualTo(0), reason: '$a is on screen');
          expect(r.right, lessThanOrEqualTo(width), reason: '$a fits the window');
        }
        // And a card can still be used there.
        await tapCard(t, 'high-contrast-dark');
        expect(app.darkAppearance.id, 'high-contrast-dark');
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('at the smallest a dialog is given, nothing overflows',
        (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await open(t, await newApp(t), window: const Size(320, 480));
      expect(t.takeException(), isNull);
      await tapSwitch(t);
      expect(t.takeException(), isNull);
    });
  });
}
