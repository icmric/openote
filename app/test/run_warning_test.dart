// Ask before running code (backlog §1.20): every run, in any language, first
// says the code is not fully sandboxed. Don't run is the default; the tick box
// is one app-wide setting that only counts when Run is pressed.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/code/code_runner.dart';
import 'package:openote/editor/code_block_view.dart';
import 'package:openote/l10n/l10n.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';

import 'support/sqlite.dart';
import 'support/wait.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late Directory tmp;
  late Repository repo;
  late AppState app;

  setUp(() async {
    if (!haveSqlite) return;
    AppState.syncLogEnabled = false;
    tmp = Directory.systemTemp.createTempSync('onote_runwarn_');
    repo = await Repository.openAt(tmp);
    final nb = await repo.createNotebook('T');
    app = AppState(repo)
      ..notebookId = nb.id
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

  Future<Block> pump(WidgetTester tester, {String language = 'sql'}) async {
    final b = Block(type: BlockType.code, x: 0, y: 0, w: 420, content: {
      'language': language,
      'source': 'SELECT 1',
    });
    app.blocks.add(b);
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: kOnoteLocalizations,
      supportedLocales: kOnoteLocales,
      home: Scaffold(
        body: ListenableBuilder(
          listenable: app,
          builder: (_, __) => Align(
            alignment: Alignment.topLeft,
            child: SizedBox(width: 420, child: CodeBlockView(block: b, app: app)),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    return b;
  }

  final warning = find.text('Code runs on your computer and is not fully '
      'sandboxed. Only run code you understand and trust.');

  Future<void> tapRun(WidgetTester tester) async {
    await tester.tap(find.byIcon(Icons.play_arrow));
    // Not pumpAndSettle: a run in progress shows a spinner that never settles.
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// A run is a real isolate: wait for its output on the real clock.
  Future<void> letItRun(WidgetTester tester, Block b) => pumpUntil(
      tester, () => b.content['output'] != null,
      what: 'the run to finish');

  testWidgets('choosing or showing a language asks nothing; only a run does',
      (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final b = await pump(tester);
    expect(warning, findsNothing);
    expect(b.content['output'], isNull);
  });

  testWidgets('Run asks first; Don\'t run runs nothing and remembers nothing, '
      'even with the box ticked', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final b = await pump(tester);
    await tapRun(tester);
    expect(warning, findsOneWidget);
    expect(find.text('Run this code?'), findsOneWidget);

    await tester.tap(find.text('Don\'t show this again'));
    await tester.pump();
    await tester.tap(find.text('Don\'t run'));
    await tester.pumpAndSettle();

    expect(warning, findsNothing);
    expect(b.content['output'], isNull, reason: 'nothing ran');
    expect(app.codeRunWarningSilenced, isFalse, reason: 'nothing remembered');
    expect(find.byType(CircularProgressIndicator), findsNothing);

    await tapRun(tester);
    expect(warning, findsOneWidget, reason: 'it asks again');
    await tester.tap(find.text('Don\'t run'));
    await tester.pumpAndSettle();
  });

  testWidgets('Esc is Don\'t run', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final b = await pump(tester);
    await tapRun(tester);
    expect(warning, findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(warning, findsNothing);
    expect(b.content['output'], isNull);
  });

  testWidgets('Run runs it, and asks again next time', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final b = await pump(tester);
    await tapRun(tester);
    await tester.tap(find.text('Run'));
    await tester.pump();
    await letItRun(tester, b);
    await tester.pumpAndSettle();
    expect(b.content['output'], isNotNull, reason: 'it ran');
    expect(app.codeRunWarningSilenced, isFalse);

    await tapRun(tester);
    expect(warning, findsOneWidget);
    await tester.tap(find.text('Don\'t run'));
    await tester.pumpAndSettle();
  });

  testWidgets('ticked and Run: no run in any language asks again, and it is '
      'remembered', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final b = await pump(tester);
    await tapRun(tester);
    await tester.tap(find.text('Don\'t show this again'));
    await tester.pump();
    await tester.tap(find.text('Run'));
    await tester.pump();
    await letItRun(tester, b);
    await tester.pumpAndSettle();
    expect(app.codeRunWarningSilenced, isTrue);
    expect(repo.getSetting('codeRunWarning'), kCodeRunWarningVersion);

    // The other language, a second block: straight through.
    b.content.remove('output');
    final js = await pump(tester, language: 'js');
    await tapRun(tester);
    expect(warning, findsNothing, reason: 'no question for JavaScript either');
    await letItRun(tester, js);
    await tester.pump(const Duration(milliseconds: 100));
    expect(js.content['output'], isNotNull);
    app.cancelPendingSave();
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('a dismissal of an OLDER warning asks once more', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    app.codeRunWarningDismissed = kCodeRunWarningVersion - 1;
    expect(app.codeRunWarningSilenced, isFalse);
    final b = await pump(tester);
    await tapRun(tester);
    expect(warning, findsOneWidget);
    await tester.tap(find.text('Don\'t run'));
    await tester.pumpAndSettle();
    expect(b.content['output'], isNull);
  });

  testWidgets('Ctrl+Enter while editing asks too', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final b = await pump(tester);
    app.editingBlockId = b.id;
    app.notifyListeners();
    await tester.pumpAndSettle();
    await tester.tap(find.byType(EditableText));
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(warning, findsOneWidget);
    // Pressing it again while the question is open does not stack a second.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(warning, findsOneWidget);
    await tester.tap(find.text('Don\'t run'));
    await tester.pumpAndSettle();
    expect(b.content['output'], isNull);
  });
}
