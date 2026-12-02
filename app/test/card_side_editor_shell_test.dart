// **A card's side is written with the text box's own editor.**
//
// The owner, on the card as first built: list continuation did not work,
// Ctrl+B then typing did nothing, maths was raw LaTeX, a picture was its
// Markdown source once you backspaced into it, and none of it was new — *"most
// of these ive encountered and fixed in the past already with the content box.
// Cant we just insert one of our content boxes in there rather than rebuilding
// it all again?"* Each side is now an editing session from the text box's
// engine (see `OnoteTextEditor.openSession`, `part`). These tests drive it
// through the whole app with the platform's own text input and real keys, the
// way the owner types, and read what lands in the card.
//
// Settling is a fixed number of frames: the shell never goes idle.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/editor/card_view.dart';
import 'package:openote/model/inline_atom.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/ui/app_shell.dart';

import 'support/app.dart';
import 'support/sqlite.dart';
import 'support/typing.dart';

Future<void> settle(WidgetTester t, {int frames = 6}) async {
  for (var i = 0; i < frames; i++) {
    await t.pump(const Duration(milliseconds: 60));
  }
}

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late AppState app;
  /// The card, read live from its box: a card is an object in a text box,
  /// and the box made here as an old card box is upgraded to that as the
  /// page opens.
  Map<String, dynamic> card() => InlineAtom.allIn(app.blockById('card')!.content)
      .values
      .single
      .content;

  /// The whole app, with one empty box card open on its question side.
  Future<void> shell(WidgetTester t, {String front = ''}) async {
    late Directory tmp;
    late Repository repo;
    AppState.syncLogEnabled = false;
    addTearDown(() => AppState.syncLogEnabled = true);
    await t.runAsync(() async {
      tmp = Directory.systemTemp.createTempSync('onote_cardside_');
      repo = await Repository.openAt(tmp);
      final nb = await repo.createNotebook('C');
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
                id: 'card',
                type: BlockType.flashcard,
                x: 40,
                y: 80,
                w: 360,
                content: {'front': front, 'back': ''}),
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
    t.view.physicalSize = const Size(1400, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(testApp(AppShell(app: app)));
    await settle(t, frames: 20);
    expect(app.blockById('card')!.type, BlockType.text,
        reason: 'the old card box became a text box holding the card');
    final atomId =
        InlineAtom.allIn(app.blockById('card')!.content).keys.single;
    app.writeCard('card', atomId);
    await settle(t, frames: 10);
  }

  String front() => card()['front'] as String? ?? '';

  testWidgets('a list carries on when Enter is pressed, numbered or not',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(t);
    t.testTextInput.enterText('- apples');
    await settle(t);
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await settle(t);
    expect(front(), '- apples\n- ');

    // And Enter on the empty item ends the list, as in a text box.
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await settle(t);
    expect(front(), '- apples\n');

    t.testTextInput.enterText('1. first');
    await settle(t);
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await settle(t);
    expect(front(), '1. first\n2. ');
    app.cancelPendingSave();
  });

  testWidgets('Ctrl+B with nothing selected, then typing, writes bold',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(t);
    await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await t.sendKeyEvent(LogicalKeyboardKey.keyB);
    await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await settle(t);
    t.testTextInput.enterText('osmosis');
    await settle(t);
    expect(front(), '**osmosis**');
    app.cancelPendingSave();
  });

  testWidgets('Tab after words indents rather than making a table',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(t);
    t.testTextInput.enterText('- one');
    await settle(t);
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await settle(t);
    await t.sendKeyEvent(LogicalKeyboardKey.tab);
    await settle(t);
    expect(front(), isNot(contains('onote://atom/')),
        reason: 'a card side holds no objects of its own yet');
    expect(InlineAtom.allIn(app.blockById('card')!.content), hasLength(1),
        reason: 'only the card itself');
    app.cancelPendingSave();
  });

  testWidgets('a picture is drawn as a picture, and the card grows to hold it',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(t);
    final hash = app.addBlob(
        base64Decode(
            'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGP4z8DwHwAF'
            'AAH/iZk9HQAAAABJRU5ErkJggg=='),
        'image/png');
    // Through the Insert route, at the caret of the side.
    app.insertTextAtActiveCursor('![](sha256:$hash =200x240)');
    await settle(t);
    expect(front(), contains(hash));
    final picture = find.descendant(
        of: find.byKey(const ValueKey('card-front-field')),
        matching: find.byType(Image));
    expect(picture, findsOneWidget,
        reason: 'drawn as a picture in the side, not as its source');
    final cardRect = t.getRect(find.byType(CardEditor));
    final pic = t.getRect(picture);
    expect(pic.bottom, lessThanOrEqualTo(cardRect.bottom),
        reason: 'the card is as tall as what is in it while it is written');

    // **And once the card is closed.** The owner: "when no longer in edit
    // mode it just shows the markdown for the image". The card in a paragraph
    // was never given a way to look a picture up.
    app.select(null);
    await settle(t, frames: 8);
    expect(find.byType(CardEditor), findsNothing);
    expect(
        find.descendant(
            of: find.byType(CardFlip), matching: find.byType(Image)),
        findsOneWidget,
        reason: 'the closed card draws the picture');
    expect(find.textContaining('sha256:'), findsNothing,
        reason: 'and never its source');
    app.cancelPendingSave();
  });

  testWidgets('an Insert on one side survives typing on the other', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    // Insert saves a side without passing through its field's onChanged. A
    // card that kept its own copy of each side reported the stale copy on the
    // next keystroke anywhere, overwriting what was inserted.
    await shell(t, front: 'Area: ');
    app.insertTextAtActiveCursor('πr²');
    await settle(t);
    expect(front(), 'Area: πr²');
    await t.tap(find.byKey(const ValueKey('card-switch-answer')));
    await settle(t);
    t.testTextInput.enterText('pi times r squared');
    await settle(t);
    expect(card()['back'], 'pi times r squared');
    expect(front(), 'Area: πr²', reason: 'the question kept the insert');
    app.cancelPendingSave();
  });

  // **On a Mac, letters after the first one vanished.** The owner, on a 2014
  // MacBook Air: *"i can only type one character at a time. I then have to
  // click the mouse inside the box, type the next char, and do it again"*,
  // with Arrows and Backspace still working and Windows fine. Flutter keeps a
  // read-only field connected to the keyboard on macOS and reconnects it on
  // every rebuild, and the text box around the card was made read-only while
  // the card was written. See `_readOnlyKeepsKeyboard`.
  testWidgets('every letter reaches the card, on a Mac as everywhere',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(t);
    final keys = SystemTyping(t)..start();
    await keys.type('cell', () => settle(t));
    expect(front(), 'cell');
    expect(keys.reconnects, 0,
        reason: 'the card keeps the keyboard while it is typed into');
    app.cancelPendingSave();
  }, variant: const TargetPlatformVariant(
      {TargetPlatform.macOS, TargetPlatform.windows}));

  testWidgets('the Home buttons act on the side, and say what is there',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(t, front: 'a **bold** word');
    expect(app.writingInCard, isTrue);
    expect(app.canFormatText, isTrue);
    expect(app.inTextBox, isFalse,
        reason: 'tags, font and size belong to a line of a text box');
    app.cancelPendingSave();
  });
}
