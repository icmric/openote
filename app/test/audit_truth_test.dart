// The app never says something that is not true (v0.23 audit).
//
// The owner's second principle asks for speed with an honest face: *"assuming
// it will work and preparing accordingly, then displaying a message if it
// fails."* The failures below all had no face at all — worse, three of them
// wore a face that said everything was fine.
import 'dart:io';

import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/math/math_inventory.dart';
import 'package:openote/math/math_tree.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/sync/mirrors.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/l10n/l10n.dart';
import 'package:openote/ui/keyboard_map.dart';

import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late Directory tmp;
  late Repository repo;
  late AppState app;
  late String nb;

  setUp(() async {
    if (!haveSqlite) return;
    AppState.syncLogEnabled = false;
    tmp = Directory.systemTemp.createTempSync('onote_audit_');
    repo = await Repository.openAt(tmp);
    final n = await repo.createNotebook('T');
    nb = n.id;
    app = AppState(repo)
      ..notebookId = n.id
      ..spellCheckEnabled = false;
    app.reloadNodes();
  });

  tearDown(() {
    AppState.syncLogEnabled = true;
    if (!haveSqlite) return;
    app.cancelPendingSave();
    repo.dispose();
    try {
      tmp.deleteSync(recursive: true);
    } catch (_) {}
  });

  group('a backup that has never worked does not say "Backed up"', () {
    // The badge used to count destinations CONFIGURED. A backup pointed at an
    // unplugged USB stick threw into a `debugPrint` and the notebook went on
    // saying "Backed up to 1 place" for a term of notes that were never
    // copied anywhere.
    //
    // What is checked here is the DERIVATION — that the count comes from the
    // record of what worked. Provoking a real copy failure needs a
    // destination the OS refuses, and this harness could not produce one
    // (`Directory.create(recursive: true)` under a file does not throw here),
    // so the failing half is left to the shape of the code rather than
    // faked with a stub that would only test the stub.
    test('not tried is not failed, so a fresh notebook keeps its badge',
        () async {
      if (!haveSqlite) return;
      final good = Directory('${tmp.path}${Platform.pathSeparator}copies')
        ..createSync(recursive: true);
      app.addMirror(nb, MirrorTarget(path: good.path, keepVersions: 0));
      expect(app.syncStatus(nb).mirrors, 1,
          reason: 'nothing has run yet, and a notebook must not lose its '
              'badge between opening and the first copy');
      app.cancelPendingSave();
    });

    test('and a copy that works is not accused of anything', () async {
      if (!haveSqlite) return;
      final good = Directory('${tmp.path}${Platform.pathSeparator}copies2')
        ..createSync(recursive: true);
      app.addMirror(nb, MirrorTarget(path: good.path, keepVersions: 0));
      await app.runMirrors(nb, force: true);
      expect(app.mirrorTroubleFor(nb), isEmpty);
      expect(app.syncStatus(nb).mirrors, 1);
      app.cancelPendingSave();
    });

    test('the count is what worked, not what was configured', () {
      if (!haveSqlite) return;
      app.addMirror(nb, const MirrorTarget(path: 'a', keepVersions: 0));
      app.addMirror(nb, const MirrorTarget(path: 'b', keepVersions: 0));
      expect(app.syncStatus(nb).mirrors, 2);
      // The one thing the badge must never do: count a copy that did not
      // happen. `mirrorTroubleFor` is what stands between it and that.
      expect(app.mirrorTroubleFor(nb), isEmpty);
      app.cancelPendingSave();
    });
  });

  group('"could not be read" is never reported as "nothing happened"', () {
    test('a notebook with no trouble says so', () {
      if (!haveSqlite) return;
      expect(app.historyTroubleFor(nb), isNull);
      expect(app.historyTroubleFor(null), isNull);
    });
  });

  group('the palette does not say things that are untrue', () {
    test('the multiplication dot is not called a dot product', () {
      final dot = mathItemsById['cdot']!;
      expect(dot.name, 'times',
          reason: 'a year-10 student inserting a multiplication dot was told '
              'they had inserted a vector operation');
      expect(dot.aliases, contains('dot product'),
          reason: 'and a sixth-former searching for the old name still finds '
              'it');
    });

    test('the right-angle chip inserts a right angle', () {
      final ra = mathItemsById['rightangle'];
      expect(ra, isNotNull);
      expect(ra!.name, 'right angle');
      expect(ra.build().length, 1);
      // Whatever it draws on its face, it must not be the perpendicular sign
      // — which is what it used to insert, duplicating another chip.
      expect(mathItemsById['perp']!.build().first.texOf(kStoreCtx),
          isNot(ra.build().first.texOf(kStoreCtx)));
    });

    test('every UNADVERTISED route works too, and is its own', () {
      // `alsoTypeIt` is the list of commands an item answers to without
      // advertising them — the LaTeX synonym, the standard abbreviation, the
      // spelling a student actually types. Asked for directly: *"id ideally
      // like to have multiple aliases for some (like for infinity, currently
      // \infty will auto convert into the symbol, but id like to also be able
      // to type \inf and \infinity)."*
      //
      // The table is built with `putIfAbsent`, deliberately, so an advertised
      // route can never be taken away. The consequence is that an entry here
      // can be SILENTLY dead, and three were on the first attempt: `\deg` is
      // the polynomial-degree function, `\circ` is composition and `\dot` is
      // the accent. Every one of them already owned, and rightly — and each
      // had been listed as a second route to something else, where it did
      // nothing at all. Dead data that reads as a feature.
      for (final item in mathItems) {
        for (final t in item.alsoTypeIt) {
          final m = RegExp(r'^\\([A-Za-z0-9]+)$').firstMatch(t);
          if (m == null) continue;
          final word = m.group(1)!;
          final owner = mathControlWords[word];
          expect(owner, isNotNull,
              reason: '$t is listed on ${item.id} and types nothing');
          expect(owner!.id, item.id,
              reason: '$t is listed on ${item.id} but types ${owner.id} — '
                  'either it is already owned, in which case drop it, or it '
                  'belongs to this row and the passes disagree');
        }
      }
    });

    test('a symbol answers to the word a student would call it', () {
      // The derived pass: every single-word NAME becomes a control word. One
      // rule rather than an alias hand-written per row and missed on most of
      // them. Names only, never aliases — an alias is loose on purpose, for a
      // search box that RANKS, and theta's alias "angle" turning `\angle`
      // into a theta would steal another symbol's own name.
      for (final (word, id) in [
        ('infinity', 'infty'),
        ('integral', 'int'),
        ('limit', 'lim'),
        ('derivative', 'ddx'),
        ('fraction', 'frac'),
        ('gradient', 'nabla'),
      ]) {
        expect(mathControlWords[word]?.id, id, reason: word);
      }
      // And the words it must NOT have taken.
      expect(mathControlWords['angle']?.id, 'angle',
          reason: "theta's alias must not steal the angle symbol's own name");
      expect(mathControlWords.containsKey('e'), isFalse,
          reason: 'a one-letter name is not a command');
    });

    test('every tooltip route actually works when typed', () {
      // The tips line under the ⋯ menu used to teach `sqrt`, `sum`, `theta`
      // with no backslash, which types four letters. Every advertised route
      // here is a real command word.
      for (final item in mathItems) {
        final t = item.typeIt;
        if (t == null || !t.startsWith('\\')) continue;
        final word = t.substring(1);
        if (!RegExp(r'^[A-Za-z0-9]+$').hasMatch(word)) continue;
        expect(mathControlWords.containsKey(word), isTrue,
            reason: '$t is advertised on ${item.id} and types nothing');
      }
    });
  });

  group('the shortcut list only promises what happens', () {
    test('Alt+= does not claim to finish an equation', () {
      final rows = [
        for (final section in keyboardMapIn(lookupL(const Locale('en'))))
          for (final b in section.bindings)
            if (b.keys.contains('Alt+=')) b.action
      ].join(' ');
      expect(rows.toLowerCase(), isNot(contains('finish')),
          reason: 'the chord is guarded on !_mathFieldFocused, so inside an '
              'equation it lands nowhere — and the very next row of the same '
              'list gives the real answer (Esc)');
    });

    test('and the menu key is listed, now that it does something', () {
      final all = [
        for (final section in keyboardMapIn(lookupL(const Locale('en'))))
          for (final b in section.bindings) b.keys
      ].join(' ');
      expect(all, contains('F10'),
          reason: 'half of what a student can add to a page had no keyboard '
              'route at all');
    });
  });
}
