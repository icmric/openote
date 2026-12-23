// Ctrl+V into a field that is NOT a block editor, through the real shell.
//
// The report: *"there is a bug when trying to paste text into the page title
// it just doesn't let me paste (it lets me type)"*. Typing worked because
// characters arrive through the text-input channel; the paste is a KEY EVENT,
// and the key event was resolving to nothing.
//
// The cause was in the shell's text-intent overrides. `EditableText` maps
// `PasteTextIntent` to an `Action.overridable`, and Flutter resolves an
// overridable action's enabled state to the mapped override —
// `(override ?? default)._isEnabled(...)` — so an override that reports
// itself disabled does not fall back to the field's own paste, it SUPPRESSES
// it. The override was gated on "a block editor has the keyboard", and the
// page title is not inside a `BlockView`: the gate disabled itself exactly
// where the user pastes, and Ctrl+V (and Shift+Insert, and the context-menu
// paste) did nothing in the title. The navigator's search box had the same
// defect — also a plain field under the same `Actions`.
//
// The fix keeps the override enabled for ANY text field and declines inside
// `invoke`, which hands the keystroke to the field's own paste via
// `callingAction`. These two tests are the guard: the title first (the
// report, committed with Enter), the search box second (the same read found
// it).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/canvas/page_title_view.dart';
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

  Future<void> shell(WidgetTester t) async {
    AppState.syncLogEnabled = false;
    await t.runAsync(() async {
      tmp = Directory.systemTemp.createTempSync('onote_fieldpaste_shell_');
      repo = await Repository.openAt(tmp);
      final nb = await repo.createNotebook('B');
      app = AppState(repo)
        ..notebookId = nb.id
        ..spellCheckEnabled = false;
      app.readSystemClipboardText = () async => null;
      app.reloadNodes();
      await app.selectPage(app.nodes.firstWhere((n) => n.kind == NodeKind.page).id);
    });
    app.markOnboardingSeen();
    t.view.physicalSize = const Size(1400, 950);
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

  /// The system clipboard the FIELD's own paste reads, through the platform
  /// channel. The app's own probe (`readSystemClipboardText`, above) is a
  /// different route and stays empty: this test is about the field's paste,
  /// not the block clipboard's.
  void mockClipboard(WidgetTester t, String text) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.getData') {
        return {'text': text};
      }
      return null;
    });
    addTearDown(() => TestDefaultBinaryMessengerBinding.instance
        .defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));
  }

  Future<void> ctrl(WidgetTester t, LogicalKeyboardKey k) async {
    await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await t.sendKeyEvent(k);
    await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 60));
    }
    app.cancelPendingSave();
  }

  testWidgets('Ctrl+V in the page title pastes, and the paste sticks',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(t);
    mockClipboard(t, 'Osmosis');

    // Open the title: one tap on its words.
    final title = find.descendant(
        of: find.byType(PageTitleView), matching: find.text('Untitled page'));
    expect(title, findsOneWidget, reason: 'precondition: a fresh page');
    await t.tapAt(t.getCenter(title));
    await t.pump();
    await t.pump(const Duration(milliseconds: 60));

    final field = find.descendant(
        of: find.byType(PageTitleView), matching: find.byType(TextField));
    expect(field, findsOneWidget, reason: 'the title field is open');
    final controller = t.widget<TextField>(field).controller!;
    expect(app.titleEditing, isTrue, reason: 'the title holds the keyboard');

    await ctrl(t, LogicalKeyboardKey.keyV);

    expect(controller.text, 'Osmosis',
        reason: 'the shell must not swallow Ctrl+V in a non-block field');

    // Leave the title the way anybody does — click the page — which commits
    // it, and check the page carries the pasted name.
    await t.tapAt(app.canvas.pageToScreen(const Offset(300, 500)));
    await t.pump();
    await t.pumpAndSettle();
    expect(app.node(app.pageId!)?.title, 'Osmosis');
  });

  testWidgets('Ctrl+V in the navigator search box pastes too', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(t);
    mockClipboard(t, 'diffusion');

    // The search box is the first TextField in the tree (the title's field
    // only exists while the title is being edited).
    final search = find.byType(TextField).first;
    await t.tapAt(t.getCenter(search));
    await t.pump();
    await t.pump(const Duration(milliseconds: 60));
    final controller = t.widget<TextField>(search).controller!;

    await ctrl(t, LogicalKeyboardKey.keyV);

    expect(controller.text, 'diffusion');
  });
}