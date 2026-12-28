// **The command row** (style guide §7a.2c), through the whole app.
//
// One rule for every tab: a control shows its name, its value, or is a glyph
// every editor uses. With room, the named commands carry their names and the
// row is 60px; without it, the names go on EVERY tab at once and the row is
// 44px, so switching tabs or opening an equation never moves the page. Only
// then does anything fold into More.
//
// Settling is a fixed number of frames: the shell never goes idle.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/l10n/l10n.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/ui/app_shell.dart';
import 'package:openote/ui/math_bar.dart';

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

  late AppState app;
  final l = lookupL(const Locale('en'));

  Future<void> shell(WidgetTester t, double width) async {
    late Directory tmp;
    late Repository repo;
    AppState.syncLogEnabled = false;
    addTearDown(() => AppState.syncLogEnabled = true);
    await t.runAsync(() async {
      tmp = Directory.systemTemp.createTempSync('onote_row_');
      repo = await Repository.openAt(tmp);
      final nb = await repo.createNotebook('R');
      app = AppState(repo)
        ..notebookId = nb.id
        ..spellCheckEnabled = false
        ..onboardingSeen = true;
      app.reloadNodes();
      final page = app.nodes.firstWhere((n) => n.kind == NodeKind.page);
      app.importPage(
          nb.id,
          page.id,
          [
            Block(
                id: 'words',
                type: BlockType.text,
                x: 60,
                y: 100,
                w: 300,
                content: {'text': 'Some words'}),
            Block(
                id: 'eq',
                type: BlockType.math,
                x: 60,
                y: 300,
                w: 300,
                content: {'latex': 'x+1'}),
          ],
          PageProps());
      app.reloadNodes();
      await app.selectPage(page.id);
    });
    addTearDown(() {
      app.cancelPendingSave();
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    t.view.physicalSize = Size(width, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(testApp(AppShell(app: app)));
    await settle(t, frames: 20);
  }

  double rowHeight(WidgetTester t) =>
      t.getSize(find.byKey(const ValueKey('command-row'))).height;

  Future<void> tab(WidgetTester t, String name) async {
    await t.tap(find.text(name).first);
    await settle(t);
  }

  Future<void> openEquation(WidgetTester t) async {
    app.select('eq', edit: true);
    await settle(t, frames: 10);
    app.refreshChrome();
    await settle(t, frames: 4);
    app.cancelPendingSave();
  }

  testWidgets('a wide window shows every name, in a 60px row', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(t, 1600);
    expect(rowHeight(t), 60);
    // Home has no names: nothing on it had one but Tag, which stood out
    // (owner, 1 Dec 2026). Its icons grow into the row instead.
    expect(find.text(l.barTag), findsNothing);
    final bold = t.getSize(find.ancestor(
        of: find.byIcon(Icons.format_bold), matching: find.byType(IconButton)));
    expect(bold.height, 36);
    await tab(t, l.barTabInsert);
    expect(find.text(l.insertPicture), findsOneWidget);
    await tab(t, l.barTabDraw);
    expect(find.text(l.drawPen), findsOneWidget);
    await tab(t, l.barTabPage);
    expect(find.text(l.pageSnap), findsOneWidget);
    expect(rowHeight(t), 60);
  });

  testWidgets('larger icons still fit with large text', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await shell(t, 1600);
    // No overflow stripes: the test fails on any layout exception.
    for (final name in [l.barTabInsert, l.barTabDraw, l.barTabPage]) {
      await tab(t, name);
    }
    final glyph = t.getSize(find.byIcon(Icons.settings_outlined).first);
    expect(glyph.height, greaterThan(0));
  });

  testWidgets('named icons are 24px and glyph icons 26px on the 60px row',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(t, 1600);
    final bold = t.getSize(find.byIcon(Icons.format_bold));
    expect(bold.height, 26);
    await tab(t, l.barTabInsert);
    final pic = t.getSize(find.byIcon(Icons.image_outlined).first);
    expect(pic.height, 24);
  });

  testWidgets('a 1366px window keeps the names and the 60px row', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    // The pen size control (#56) once widened Draw enough to tip this common
    // laptop width into the slim row, with smaller icons (owner, 27 Dec).
    await shell(t, 1366);
    expect(rowHeight(t), 60);
  });

  testWidgets('a narrow window takes the names off every tab at once',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(t, 1000);
    expect(rowHeight(t), 44);
    expect(find.text(l.barTag), findsNothing);
    for (final (name, word) in [
      (l.barTabInsert, l.insertPicture),
      (l.barTabDraw, l.drawPen),
      (l.barTabPage, l.pageSnap),
    ]) {
      await tab(t, name);
      expect(find.text(word), findsNothing, reason: '$name keeps no names');
      expect(rowHeight(t), 44, reason: '$name is the same height');
    }
  });

  testWidgets('an equation brings its tab, and the row keeps its height',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    for (final width in [1600.0, 1000.0]) {
      await shell(t, width);
      final before = rowHeight(t);
      await openEquation(t);
      expect(find.byType(MathBar), findsOneWidget,
          reason: 'the Equation tab opens by itself');
      expect(find.text(l.barEquationBadge), findsOneWidget);
      expect(rowHeight(t), before, reason: 'the page does not move');
      // Home sticks while the equation is open, and the tab is the way back.
      await tab(t, l.barTabHome);
      expect(find.byType(MathBar), findsNothing);
      await t.tap(find.text(l.barEquationBadge));
      await settle(t);
      expect(find.byType(MathBar), findsOneWidget);
      // Leaving the equation takes the tab away.
      app.select(null);
      await settle(t, frames: 8);
      app.refreshChrome();
      await settle(t, frames: 4);
      expect(find.text(l.barEquationBadge), findsNothing);
      app.cancelPendingSave();
    }
  });

  testWidgets('Home has no heading buttons, code or card button any more',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(t, 1600);
    expect(find.byTooltip(l.barInlineCode), findsNothing);
    expect(find.text('H1'), findsNothing);
    expect(find.byIcon(Icons.style_outlined), findsNothing);
    expect(find.byTooltip(l.barClickIntoTextBox), findsWidgets,
        reason: 'greyed controls say why');
    expect(find.text(l.barClickIntoTextBox), findsNothing,
        reason: 'no hint line at the end of the row');
  });

  testWidgets('the size field shows the size the text is drawn at',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(t, 1600);
    // The owner: "the font size always shows a - by default, id like it to
    // show the actual font size". A box with no size of its own is drawn at
    // kTextBlockFontPx, which the field gives in points.
    app.select('words', edit: true);
    await settle(t, frames: 10);
    app.refreshChrome();
    await settle(t, frames: 4);
    expect(find.text(l.barFontSizePt('9')), findsOneWidget);
    expect(find.text('–'), findsNothing);
    app.cancelPendingSave();
  });

  testWidgets('PDF lists its three places once each, and says what the '
      'viewer is', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(t, 1600);
    await tab(t, l.barTabInsert);
    await t.tap(find.text(l.insertPdfSlides));
    await settle(t);
    expect(find.text(l.insertPdfPrintout), findsOneWidget);
    expect(find.text(l.insertPdfPerPage), findsOneWidget);
    expect(find.text(l.insertPdfAsCard), findsOneWidget);
    expect(find.text(l.insertPdfSlides), findsOneWidget,
        reason: 'the button, not a fourth entry repeating the printout');
    expect(find.byTooltip(l.insertPdfAsCardTip), findsOneWidget);
  });
}
