// The appearance registry — the plumbing half of the theme catalogue (#12).
//
// What this file pins is the contract every palette rests on:
//
//   * there are TWO choices, one per slot (light, dark); Auto / Light / Dark
//     picks which slot shows and never changes what a slot holds;
//   * the theme served for a slot IS the chosen entry — asserted by identity
//     (its own colours), not just by brightness, so a third entry cannot be
//     silently swapped for the first;
//   * a saved id this build does not know, or one saved in the wrong slot,
//     falls back to that slot's default rather than crashing or painting the
//     wrong family;
//   * each choice persists and comes back on init.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/theme/appearances.dart';
import 'package:openote/theme/onote_theme.dart';
import 'package:openote/theme/tokens.dart';

import 'support/sqlite.dart';

/// Stand-ins for catalogue entries that do not exist yet: two per family,
/// distinguishable by their page colour.
OnoteAppearance _fake(String id, Brightness b, Color canvas) =>
    OnoteAppearance(
      id: id,
      brightness: b,
      name: (_) => id,
      surfaces: OnoteSurfaces(
        canvas: canvas,
        chrome: canvas,
        chrome2: canvas,
        raised: canvas,
        border: canvas,
        borderStrong: canvas,
        textPrimary: Colors.grey,
        textStrong: Colors.grey,
        textSecondary: Colors.grey,
        textDisabled: Colors.grey,
      ),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  final lightA = _fake('light-a', Brightness.light, const Color(0xFFF0F0F0));
  final lightB = _fake('light-b', Brightness.light, const Color(0xFFFFFFF0));
  final darkA = _fake('dark-a', Brightness.dark, const Color(0xFF101010));
  final darkB = _fake('dark-b', Brightness.dark, const Color(0xFF000000));
  final all = [lightA, lightB, darkA, darkB];

  test('the registry holds the appearances that ship', () {
    expect(appearances.map((a) => a.id), [
      'light',
      'night-ink',
      'midnight',
      'high-contrast-light',
      'high-contrast-dark',
    ], reason: 'removing one reverts somebody\'s saved choice');
    expect(appearancesOf(Brightness.light).map((a) => a.id),
        ['light', 'high-contrast-light']);
    expect(appearancesOf(Brightness.dark).map((a) => a.id),
        ['night-ink', 'midnight', 'high-contrast-dark']);
    expect(appearances.map((a) => a.id).toSet().length, appearances.length,
        reason: 'ids are unique, since a saved choice is only an id');
  });

  test('every registry entry paints with its own roles and its own family', () {
    for (final a in appearances) {
      final t = a.buildTheme();
      expect(t.colorScheme.brightness, a.brightness);
      expect(t.surfaces, same(a.surfaces),
          reason: '${a.id}\'s theme carries ITS roles, not its family\'s');
    }
  });

  test('today\'s pair is the one the app has always been built with', () {
    final pair = defaultThemes();
    final oldLight = onoteTheme(Brightness.light);
    final oldDark = onoteTheme(Brightness.dark);
    expect(pair.light.colorScheme, oldLight.colorScheme);
    expect(pair.dark.colorScheme, oldDark.colorScheme);
    expect(pair.light.surfaces.canvas, oldLight.surfaces.canvas);
    expect(pair.dark.surfaces.canvas, oldDark.surfaces.canvas);
  });

  group('lookup', () {
    test('an id the build does not know answers with the slot\'s default', () {
      expect(appearanceById(null, Brightness.light).id, 'light');
      expect(appearanceById('from-the-future', Brightness.dark).id,
          'night-ink');
    });

    test('an id from the other slot is not accepted', () {
      expect(appearanceById('night-ink', Brightness.light).id, 'light',
          reason: 'a dark id in the light slot must not paint a dark theme');
      expect(appearanceById('light', Brightness.dark).id, 'night-ink');
    });

    test('with several entries in a family, the named one is returned', () {
      expect(appearanceById('light-b', Brightness.light, all), same(lightB));
      expect(appearanceById('dark-b', Brightness.dark, all), same(darkB));
      expect(appearanceById('dark-b', Brightness.light, all), same(lightA),
          reason: 'and an id from the other family falls back to the default');
      expect(appearancesOf(Brightness.dark, all), [darkA, darkB]);
    });
  });

  group('themesFor — each slot serves the chosen entry', () {
    for (final light in [lightA, lightB]) {
      for (final dark in [darkA, darkB]) {
        test('${light.id} + ${dark.id}', () {
          final pair = themesFor(light, dark);
          expect(pair.light.surfaces.canvas, light.surfaces.canvas);
          expect(pair.dark.surfaces.canvas, dark.surfaces.canvas);
          expect(pair.light.colorScheme.brightness, Brightness.light);
          expect(pair.dark.colorScheme.brightness, Brightness.dark);
        });
      }
    }

    testWidgets(
        'whatever the mode and the computer say, a chosen dark theme is '
        'never lost to the light slot', (t) async {
      // The bug the review found in the PR: a single choice, collapsed onto
      // both slots by the mode and the platform brightness. Here the platform
      // is light and the mode is Auto; the dark slot must still hold darkB.
      t.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
      final pair = themesFor(lightA, darkB);
      expect(pair.dark.surfaces.canvas, darkB.surfaces.canvas);
      expect(pair.light.surfaces.canvas, lightA.surfaces.canvas);
    });
  });

  group('persistence (the settings store)', () {
    Future<Repository> open() async {
      final dir = Directory.systemTemp.createTempSync('onote_appearance_');
      addTearDown(() {
        try {
          dir.deleteSync(recursive: true);
        } catch (_) {}
      });
      final repo = await Repository.openAt(dir);
      addTearDown(repo.dispose);
      return repo;
    }

    test('each slot is chosen on its own, persisted, and restored by init',
        () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final repo = await open();
      final app = AppState(repo);
      addTearDown(app.dispose);
      expect(app.lightAppearance.id, 'light');
      expect(app.darkAppearance.id, 'night-ink');

      expect(app.setAppearance('night-ink'), isTrue);
      expect(repo.getSetting('appearanceDark'), isNull,
          reason: 'choosing what is already chosen writes nothing');
      expect(repo.getSetting('appearanceLight'), isNull);

      final again = AppState(repo);
      addTearDown(again.dispose);
      await again.init();
      expect(again.lightAppearance.id, 'light');
      expect(again.darkAppearance.id, 'night-ink');
      again.cancelPendingSave();
    });

    test('an unknown id changes nothing and reports it', () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final repo = await open();
      final app = AppState(repo);
      addTearDown(app.dispose);
      expect(app.setAppearance('rose-pine'), isFalse);
      expect(app.lightAppearance.id, 'light');
      expect(app.darkAppearance.id, 'night-ink');
      expect(repo.getSetting('appearanceLight'), isNull);
      expect(repo.getSetting('appearanceDark'), isNull);
    });

    test('init falls back on an unknown id, and on an id in the wrong slot',
        () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final repo = await open();
      repo.setSetting('appearanceLight', 'night-ink'); // the wrong family
      repo.setSetting('appearanceDark', 'from-the-future');
      final app = AppState(repo);
      addTearDown(app.dispose);
      await app.init();
      expect(app.lightAppearance.id, 'light');
      expect(app.darkAppearance.id, 'night-ink');
      app.cancelPendingSave();
    });
  });
}
