// **A card inside a paragraph is written where it sits.**
//
// The owner: *"Existing cards are all in a paragraph from what i can tell, so
// they are all still edited in the dialogue"*, and of a `?[]()` line that had
// just become a card: *"it has the old popup editor rather than in place
// editor"*. The pencil now swaps the card for the same on-card editor a box
// card has, inside the paragraph, the way a table's cells are typed into.
//
// What must hold, beyond "it can be typed into":
//  * the card's sides go into the card's own object, and the paragraph's text
//    and its other objects are untouched (a side is a PART of the box, and the
//    box's objects belong to its text);
//  * the paragraph stands down while the card has the keyboard, and gets it
//    back afterwards;
//  * the side is the text box's editor: a list carries on.
//
// Through the whole app, with a real mouse and the platform's own text input,
// because nested editors are where focus bugs live.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/editor/card_view.dart';
import 'package:openote/editor/code_cell.dart';
import 'package:openote/editor/inline_table.dart';
import 'package:openote/export/md_common.dart';
import 'package:openote/model/inline_atom.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/ui/app_shell.dart';

import 'support/app.dart';
import 'support/sqlite.dart';
import 'support/wait.dart';

Future<void> settle(WidgetTester t, {int frames = 6}) async {
  for (var i = 0; i < frames; i++) {
    await t.pump(const Duration(milliseconds: 60));
  }
}

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late AppState app;
  late TestGesture mouse;

  Block para() => app.blockById('para')!;
  InlineAtom card() => InlineAtom.allIn(para().content)
      .values
      .firstWhere((a) => a.type == 'card');

  /// The whole app, with a paragraph holding a card between two lines and a
  /// table after them, open for editing.
  Future<void> shell(WidgetTester t) async {
    late Directory tmp;
    late Repository repo;
    AppState.syncLogEnabled = false;
    addTearDown(() => AppState.syncLogEnabled = true);
    await t.runAsync(() async {
      tmp = Directory.systemTemp.createTempSync('onote_inlinecard_');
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
                id: 'para',
                type: BlockType.text,
                x: 40,
                y: 80,
                w: 460,
                // Upgraded to a card object when the page opens.
                content: {
                  'text': 'Before\n?[What is osmosis?](Water crossing a '
                      'membrane)\nAfter'
                }),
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
    mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(1, 1));
    addTearDown(mouse.removePointer);
    app.select('para', edit: true);
    await settle(t, frames: 10);
  }

  Future<void> click(WidgetTester t, Finder f) async {
    await mouse.moveTo(t.getCenter(f));
    await settle(t, frames: 2);
    await mouse.down(t.getCenter(f));
    await t.pump(const Duration(milliseconds: 40));
    await mouse.up();
    await settle(t);
  }

  testWidgets('the pencil opens the card for writing in the paragraph, '
      'not in a dialog', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(t);
    expect(card().content['front'], 'What is osmosis?');
    final textBefore = para().content['text'];

    await click(t, find.byKey(const ValueKey('card-pencil')));
    expect(find.byType(Dialog), findsNothing);
    expect(find.byType(CardEditor), findsOneWidget);
    expect(app.writingInCard, isTrue);

    t.testTextInput.enterText('- osmosis');
    await settle(t);
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await settle(t);
    expect(card().content['front'], '- osmosis\n- ',
        reason: 'the side is the text box editor: the list carried on');
    expect(card().content['back'], 'Water crossing a membrane');
    expect(para().content['text'], textBefore,
        reason: 'the paragraph itself is not touched by writing the card');
    app.cancelPendingSave();
  });

  testWidgets('Esc ends the writing, and the paragraph has the keyboard back',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(t);
    await click(t, find.byKey(const ValueKey('card-pencil')));
    t.testTextInput.enterText('Osmosis?');
    await settle(t);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle(t);
    expect(find.byType(CardEditor), findsNothing);
    expect(find.byType(CardFlip), findsOneWidget);
    expect(card().content['front'], 'Osmosis?');
    expect(app.writingInCard, isFalse);

    // Typed at nobody in particular: whoever holds the keyboard now.
    final before = para().content['text'] as String;
    expect(app.editingBlockId, 'para',
        reason: 'Escape finished the card, not the paragraph');
    t.testTextInput.enterText('${before}x');
    await settle(t);
    expect(para().content['text'], endsWith('x'),
        reason: 'the paragraph is the one being typed into again');
    expect(card().content['front'], 'Osmosis?');
    app.cancelPendingSave();
  });

  testWidgets('leaving the paragraph while its card is open loses nothing',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(t);
    final before = para().content['text'] as String;
    await click(t, find.byKey(const ValueKey('card-pencil')));
    t.testTextInput.enterText('Osmosis?');
    await settle(t);
    // Out of the box altogether, the way the shell's Escape ladder does it:
    // the focus let go first, then the box closed. Nothing may be left
    // holding a keyboard connection to a field that is gone.
    FocusManager.instance.primaryFocus?.unfocus();
    app.select(null);
    await settle(t, frames: 10);
    expect(para().content['text'], before);
    expect(card().content['front'], 'Osmosis?');
    expect(t.testTextInput.hasAnyClients, isFalse);
    app.cancelPendingSave();
  });

  testWidgets('a click in the paragraph\'s words ends the card, and the caret '
      'is where the click was', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(t);
    await click(t, find.byKey(const ValueKey('card-pencil')));
    t.testTextInput.enterText('Osmosis?');
    await settle(t);
    // The first line, "Before": the top-left of the paragraph's own field.
    final field = find
        .ancestor(of: find.byType(CardEditor), matching: find.byType(TextField))
        .first;
    final r = t.getRect(field);
    await mouse.moveTo(r.topLeft + const Offset(6, 8));
    await mouse.down(r.topLeft + const Offset(6, 8));
    await t.pump(const Duration(milliseconds: 40));
    await mouse.up();
    await settle(t, frames: 8);
    expect(find.byType(CardEditor), findsNothing);
    expect(app.editingBlockId, 'para');
    expect(app.writingInCard, isFalse);
    expect(app.activeEditor?.controller.selection.baseOffset, lessThan(7),
        reason: 'on the first line, where the click was');
    expect(card().content['front'], 'Osmosis?');
    app.cancelPendingSave();
  });

  testWidgets('Ctrl+Z while writing a card undoes, and the card stays open',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    // The owner deleted a picture in a card, pressed Ctrl+Z, and was thrown
    // out of the card: an undo rebuilds the box, and the card being written
    // went with it.
    await shell(t);
    await click(t, find.byKey(const ValueKey('card-pencil')));
    t.testTextInput.enterText('Changed');
    await settle(t);
    app.undo();
    await settle(t, frames: 10);
    expect(card().content['front'], 'What is osmosis?');
    expect(app.editingBlockId, 'para', reason: 'still in the box');
    expect(find.byType(CardEditor), findsOneWidget,
        reason: 'and still writing the card');
    expect(app.writingInCard, isTrue);
    app.cancelPendingSave();
  });

  testWidgets('a card pasted as Markdown becomes a card when you leave the box',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    // What every export writes, arriving from another app or an export.
    await shell(t);
    app.insertTextAtActiveCursor('\n<details class="onote-card">\n'
        '<summary>Capital of France?</summary>\n\nParis\n\n</details>\n');
    await settle(t);
    app.select(null);
    await settle(t, frames: 10);
    final cards = InlineAtom.allIn(para().content)
        .values
        .where((a) => a.type == 'card')
        .toList();
    expect(cards, hasLength(2));
    expect(cards.map((c) => c.content['front']),
        contains('Capital of France?'));
    expect(para().content['text'], isNot(contains('<details')));
    app.cancelPendingSave();
  });

  testWidgets('a card cut from its own box and pasted beside writing stays a '
      'card', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(t);
    app.select(null);
    await settle(t);
    final made = app.insertFlashcard();
    await settle(t, frames: 8);
    t.testTextInput.enterText('Pasted card?');
    await settle(t);
    app.select(null);
    await settle(t);
    app.select(made.id);
    app.cutSelectedBlocks();
    await settle(t);
    expect(app.blockById(made.id), isNull);
    app.select('para', edit: true);
    await settle(t, frames: 8);
    expect(app.pasteBlocksIntoText(), isTrue);
    await settle(t);
    final fronts = InlineAtom.allIn(para().content)
        .values
        .where((a) => a.type == 'card')
        .map((a) => a.content['front']);
    expect(fronts, containsAll(['What is osmosis?', 'Pasted card?']),
        reason: 'drawn as a card, not its <details> Markdown');
    expect(para().content['text'], isNot(contains('<details')));
    app.cancelPendingSave();
  });

  // **The keys themselves, pressed.** Everything above types through the
  // platform's text input, which is how the owner's two reports got past:
  // "I am generally unable to backspace to delete text, pressing it just does
  // nothing", and Left arrow "will lock up then put the current flashcard
  // inside a new flashcard". A card's side is a field inside the paragraph's
  // field, and the paragraph was answering its editing keys (see
  // `OwnEditingKeys`).
  group('editing keys belong to the card, not the paragraph', () {
    Future<TextEditingController> openAtEnd(WidgetTester t) async {
      await shell(t);
      await click(t, find.byKey(const ValueKey('card-pencil')));
      final c = app.activeEditor!.controller;
      c.selection = TextSelection.collapsed(offset: c.text.length);
      await settle(t);
      return c;
    }

    testWidgets('Backspace deletes, one character a press', (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await openAtEnd(t);
      for (var i = 0; i < 3; i++) {
        await t.sendKeyEvent(LogicalKeyboardKey.backspace);
        await settle(t);
      }
      expect(card().content['front'], 'What is osmos');
      app.cancelPendingSave();
    });

    testWidgets('Ctrl+Backspace deletes a word', (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final c = await openAtEnd(t);
      c.selection = const TextSelection.collapsed(offset: 15); // before "?"
      await settle(t);
      await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await t.sendKeyEvent(LogicalKeyboardKey.backspace);
      await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await settle(t);
      expect(card().content['front'], 'What is ?');
      app.cancelPendingSave();
    });

    testWidgets('Left and Right move the caret and change nothing',
        (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final textBefore = para().content['text'];
      final c = await openAtEnd(t);
      for (var i = 0; i < 20; i++) {
        await t.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await settle(t, frames: 1);
      }
      expect(c.selection.baseOffset, 0);
      await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await settle(t);
      expect(c.selection.baseOffset, 1);
      expect(card().content['front'], 'What is osmosis?',
          reason: 'never the paragraph\'s text');
      expect(InlineAtom.allIn(para().content), hasLength(1),
          reason: 'no card inside the card');
      expect(para().content['text'], textBefore);
      app.cancelPendingSave();
    });

    testWidgets('Shift+Left and Ctrl+Shift+Left select in the card',
        (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final c = await openAtEnd(t);
      await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await t.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await t.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await settle(t);
      expect(c.text, 'What is osmosis?');
      expect(c.selection.isCollapsed, isFalse);
      expect(card().content['front'], 'What is osmosis?');
      app.cancelPendingSave();
    });
  });

  // **A code block in a card is the page's own code block.** The owner: "It
  // should be identical to using it on the main canvas as it is the same
  // button so therefore should behave the same here."
  group('code in a card', () {
    Future<InlineAtom> insertCode(WidgetTester t) async {
      await shell(t);
      await click(t, find.byKey(const ValueKey('card-pencil')));
      final c = app.activeEditor!.controller;
      c.selection = TextSelection.collapsed(offset: c.text.length);
      await settle(t);
      expect(app.insertCodeInCard(), isTrue);
      await settle(t, frames: 8);
      return InlineAtom.allIn(card().content).values.single;
    }

    bool focusInCode() {
      var inCode = false;
      FocusManager.instance.primaryFocus?.context?.visitAncestorElements((e) {
        if (e.widget is CodeCell) {
          inCode = true;
          return false;
        }
        return true;
      });
      return inCode;
    }

    testWidgets('Insert ▸ Code puts the code block in the card, ready to type',
        (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final code = await insertCode(t);
      expect(code.type, 'code');
      expect(card().content['front'], contains('onote://atom/${code.id}'));
      expect(card().content['front'], isNot(contains('```')),
          reason: 'not fenced text: the code block itself');
      expect(find.descendant(
              of: find.byType(CardEditor), matching: find.byType(CodeCell)),
          findsOneWidget);
      expect(focusInCode(), isTrue, reason: 'it has the keyboard');
      expect(InlineAtom.allIn(para().content), hasLength(1),
          reason: 'kept inside the card, not beside it in the paragraph');

      t.testTextInput.enterText('SELECT 1;');
      await settle(t);
      expect(InlineAtom.allIn(card().content)[code.id]!.content['source'],
          'SELECT 1;');

      // Backspace is the code block's own, inside a side inside a paragraph.
      await t.sendKeyEvent(LogicalKeyboardKey.backspace);
      await settle(t);
      expect(InlineAtom.allIn(card().content)[code.id]!.content['source'],
          'SELECT 1');
      app.cancelPendingSave();
    });

    testWidgets('Esc leaves the code block for the side, then the card',
        (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await insertCode(t);
      t.testTextInput.enterText('print(1)');
      await settle(t);
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle(t);
      expect(focusInCode(), isFalse);
      expect(find.byType(CardEditor), findsOneWidget,
          reason: 'still writing the card');
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle(t);
      expect(find.byType(CardEditor), findsNothing);
      expect(app.editingBlockId, 'para');
      app.cancelPendingSave();
    });

    testWidgets('the closed card, the deck and an export all have the code',
        (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final code = await insertCode(t);
      t.testTextInput.enterText('x = 1');
      await settle(t);
      app.select(null);
      await settle(t, frames: 8);
      expect(
          find.descendant(
              of: find.byType(CardFlip), matching: find.byType(CodeCell)),
          findsOneWidget,
          reason: 'the closed card draws the code block');
      final md = expandAtoms(para().content['text'] as String, para().content);
      expect(md, contains('x = 1'));
      expect(md, contains('```'));
      expect(md, isNot(contains('onote://atom/${code.id}')));
      final deckCard =
          app.study.deck().firstWhere((c) => c.objects.containsKey(code.id));
      expect(deckCard.objects[code.id]!.content['source'], 'x = 1');
      app.cancelPendingSave();
    });
  });

  // **A table in a card is the paragraph's table**, made by the same code
  // (`startInlineTable`, through the host the side draws its objects from).
  group('tables in a card', () {
    /// The cells of the one table the card holds.
    List<List<String>> cells() => TableData.from(InlineAtom.allIn(card().content)
            .values
            .singleWhere((a) => a.type == 'table')
            .content)
        .cells;

    Future<void> openCard(WidgetTester t, String front) async {
      await shell(t);
      await click(t, find.byKey(const ValueKey('card-pencil')));
      t.testTextInput.enterText(front);
      await settle(t);
    }

    testWidgets('Tab after words makes a table in the side, kept in the card',
        (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await openCard(t, 'Element');
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await settle(t);
      final table = InlineAtom.allIn(card().content).values.single;
      expect(table.type, 'table');
      expect(cells(), [
        ['Element', '']
      ]);
      expect(InlineAtom.allIn(para().content), hasLength(1),
          reason: 'in the card, not beside it in the paragraph');

      // The caret went to the second cell, as in a paragraph.
      t.testTextInput.enterText('Symbol');
      await settle(t);
      expect(cells(), [
        ['Element', 'Symbol']
      ]);
      app.cancelPendingSave();
    });

    testWidgets('Insert ▸ Table works in a card, and the closed card draws it',
        (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await openCard(t, '');
      // What Insert ▸ Table runs while writing (see insert_catalog.dart).
      expect(app.canFormatText, isTrue);
      expect(app.activeSession!.startInlineTable(), isTrue);
      await settle(t);
      t.testTextInput.enterText('H');
      await settle(t);
      expect(cells(), isNotEmpty);
      app.select(null);
      await settle(t, frames: 8);
      expect(
          find.descendant(
              of: find.byType(CardFlip), matching: find.byType(InlineTable)),
          findsOneWidget);
      final md = expandAtoms(para().content['text'] as String, para().content);
      expect(md, contains('| H'), reason: 'exported as a GFM table');
      app.cancelPendingSave();
    });
  });

  // **Anything moves between the page and a card.** The owner: "id like to be
  // able to cut a code block, image, whatever and paste it into a flashcard or
  // vice versa".
  group('cut and paste between the page and a card', () {
    Future<void> cutBlock(WidgetTester t, Block b) async {
      app.select(null);
      await settle(t);
      app.addBlock(b);
      app.select(b.id);
      app.cutSelectedBlocks();
      await settle(t);
    }

    Future<void> openCardAtEnd(WidgetTester t) async {
      app.select('para', edit: true);
      await settle(t, frames: 8);
      await click(t, find.byKey(const ValueKey('card-pencil')));
      final c = app.activeEditor!.controller;
      c.selection = TextSelection.collapsed(offset: c.text.length);
      await settle(t);
    }

    testWidgets('a code block from the page pastes into a card as itself',
        (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await shell(t);
      await cutBlock(
          t,
          Block(
              type: BlockType.code,
              x: 600,
              y: 400,
              w: 300,
              content: {'language': 'python', 'source': 'print(1)'}));
      await openCardAtEnd(t);
      expect(app.pasteBlocksIntoText(), isTrue);
      await settle(t, frames: 8);
      final code = InlineAtom.allIn(card().content)
          .values
          .singleWhere((a) => a.type == 'code');
      expect(code.content['source'], 'print(1)');
      expect(code.content['language'], 'python');
      expect(InlineAtom.allIn(para().content).values.map((a) => a.type),
          ['card'], reason: 'into the card, nothing left in the paragraph');
      expect(
          find.descendant(
              of: find.byType(CardEditor), matching: find.byType(CodeCell)),
          findsOneWidget);
      app.cancelPendingSave();
    });

    testWidgets('Ctrl+V in a card pastes a cut code block as itself',
        (t) async {
      // The owner: "If i cut and paste a code block into the flashcard it
      // just does it as standard markdown code". The test above called the
      // paste directly; the key went to the card field's own plain paste.
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await shell(t);
      await cutBlock(
          t,
          Block(
              type: BlockType.code,
              x: 600,
              y: 400,
              w: 300,
              content: {'language': 'python', 'source': 'print(2)'}));
      await openCardAtEnd(t);
      await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await t.sendKeyEvent(LogicalKeyboardKey.keyV);
      await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      // The paste decides after reading the clipboard, which is real I/O.
      await pumpUntil(
          t,
          () => InlineAtom.allIn(card().content)
              .values
              .any((a) => a.type == 'code'),
          what: 'the pasted code block reaches the card');
      await settle(t);
      final code = InlineAtom.allIn(card().content)
          .values
          .where((a) => a.type == 'code')
          .toList();
      expect(code, hasLength(1), reason: 'the code block, not its Markdown');
      expect(code.single.content['source'], 'print(2)');
      expect(card().content['front'], isNot(contains('```')));
      app.cancelPendingSave();
    });

    testWidgets('a table from a card pastes into the page as the same table',
        (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await shell(t);
      await openCardAtEnd(t);
      expect(app.activeSession!.startInlineTable(), isTrue);
      await settle(t);
      t.testTextInput.enterText('Na');
      await settle(t);
      final tableId = InlineAtom.allIn(card().content).keys.single;
      final ref = InlineAtom.referencesIn(card().content['front'] as String)
          .single;
      final refText =
          (card().content['front'] as String).substring(ref.start, ref.end);
      // Out of the card, and its reference (what a copy of the side's text
      // carries) pasted into another box on the page.
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle(t);
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle(t);
      app.select(null);
      await settle(t);
      final other = app.addBlock(Block(
          type: BlockType.text, x: 600, y: 80, w: 300, content: {'text': ''}));
      app.select(other.id, edit: true);
      await settle(t, frames: 8);
      app.insertTextAtActiveCursor(refText);
      await settle(t);
      final pasted = InlineAtom.allIn(app.blockById(other.id)!.content);
      expect(pasted[tableId]?.type, 'table',
          reason: 'found inside the card it was copied from');
      // The line the caret was on became the first cell, as in a paragraph.
      expect(TableData.from(pasted[tableId]!.content).cells.first,
          ['What is osmosis?', 'Na']);
      app.cancelPendingSave();
    });

    testWidgets('a card pasted into a card never nests', (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await shell(t);
      final cardRef = (para().content['text'] as String)
          .split('\n')
          .firstWhere((l) => l.contains(InlineAtom.scheme));
      await openCardAtEnd(t);
      app.insertTextAtActiveCursor(cardRef);
      await settle(t);
      expect(InlineAtom.allIn(card().content), isEmpty,
          reason: 'no card is ever kept inside a card');
      app.cancelPendingSave();
    });
  });

  // **Everything that can be pasted into a card, pasted with Ctrl+V.** The
  // owner: "Ensure there is proper testing for all things that can be pasted
  // into it." Each case cuts a box off the page, opens the card, presses the
  // real keys, and reads what the card holds.
  group('Ctrl+V into a card: every kind of box', () {
    /// The page with the paragraph card, plus the boxes [make] builds cut to
    /// the clipboard; [make] is handed a picture already in the notebook.
    Future<void> cutThen(
        WidgetTester t, List<Block> Function(String picture) make) async {
      await shell(t);
      final picture = app.addBlob(
          base64Decode(
              'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGP4z8Dw'
              'HwAFAAH/iZk9HQAAAABJRU5ErkJggg=='),
          'image/png');
      app.select(null);
      await settle(t);
      final boxes = make(picture);
      for (final b in boxes) {
        app.addBlock(b);
      }
      for (final b in boxes) {
        app.select(b.id, additive: true);
      }
      app.cutSelectedBlocks();
      await settle(t);
      app.select('para', edit: true);
      await settle(t, frames: 8);
      await click(t, find.byKey(const ValueKey('card-pencil')));
      final c = app.activeEditor!.controller;
      c.selection = TextSelection.collapsed(offset: c.text.length);
      await settle(t);
    }

    Future<void> ctrlV(WidgetTester t, bool Function() landed, String what) async {
      await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await t.sendKeyEvent(LogicalKeyboardKey.keyV);
      await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await pumpUntil(t, landed, what: what);
      await settle(t);
    }

    String front() => card().content['front'] as String;
    Iterable<InlineAtom> objects(String type) =>
        InlineAtom.allIn(card().content).values.where((a) => a.type == type);
    void nothingLeftInTheParagraph() => expect(
        InlineAtom.allIn(para().content).values.map((a) => a.type), ['card'],
        reason: 'all of it went into the card');

    testWidgets('a picture', (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      late String hash;
      await cutThen(t, (picture) {
        hash = picture;
        return [
          Block(
              type: BlockType.image,
              x: 600,
              y: 300,
              w: 120,
              h: 80,
              content: {'blob': 'sha256:$picture'})
        ];
      });
      await ctrlV(t, () => front().contains('sha256:'), 'the picture');
      expect(front(), contains('![](sha256:$hash =120x80)'));
      expect(
          find.descendant(
              of: find.byType(CardEditor), matching: find.byType(Image)),
          findsOneWidget,
          reason: 'drawn as a picture');
      app.cancelPendingSave();
    });

    testWidgets('a table box', (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await cutThen(t, (_) => [
        Block(type: BlockType.table, x: 600, y: 300, w: 200, content: {
          'cells': [
            ['Element', 'Symbol'],
            ['Sodium', 'Na']
          ]
        })
      ]);
      await ctrlV(t, () => objects('table').isNotEmpty, 'the table');
      expect(TableData.from(objects('table').single.content).cells, [
        ['Element', 'Symbol'],
        ['Sodium', 'Na']
      ]);
      expect(
          find.descendant(
              of: find.byType(CardEditor), matching: find.byType(InlineTable)),
          findsOneWidget);
      nothingLeftInTheParagraph();
      app.cancelPendingSave();
    });

    testWidgets('an equation', (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await cutThen(t, (_) => [
        Block(
            type: BlockType.math,
            x: 600,
            y: 300,
            w: 200,
            content: {'latex': r'x^2+1'})
      ]);
      await ctrlV(t, () => front().contains('x^2+1'), 'the equation');
      expect(front(), contains('\$\$\nx^2+1\n\$\$'));
      app.cancelPendingSave();
    });

    testWidgets('a text box with words, a table and a picture in it',
        (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      const tableId = '01a20000-0000-7000-8000-0000000000t1';
      await cutThen(t, (_) => [
        Block(type: BlockType.text, x: 600, y: 300, w: 300, content: {
          'text': 'Some words\n'
              '![2x1 table](onote://atom/$tableId)',
          'atoms': {
            tableId: {
              'id': tableId,
              'type': 'table',
              'content': {
                'cells': [
                  ['a', 'b']
                ]
              }
            }
          },
        }),
      ]);
      await ctrlV(t, () => objects('table').isNotEmpty, 'the box');
      expect(front(), contains('Some words'));
      expect(TableData.from(objects('table').single.content).cells, [
        ['a', 'b']
      ]);
      expect(objects('table').single.id, isNot(tableId),
          reason: 'a paste makes its own copy');
      nothingLeftInTheParagraph();
      app.cancelPendingSave();
    });

    testWidgets('several boxes at once, in the order they sat', (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await cutThen(t, (_) => [
        Block(
            type: BlockType.text,
            x: 600,
            y: 300,
            w: 200,
            content: {'text': 'First words'}),
        Block(
            type: BlockType.code,
            x: 600,
            y: 400,
            w: 200,
            content: {'language': 'sql', 'source': 'SELECT 1;'}),
      ]);
      await ctrlV(t, () => objects('code').isNotEmpty, 'both boxes');
      final code = objects('code').single;
      expect(code.content['source'], 'SELECT 1;');
      expect(front().indexOf('First words'),
          lessThan(front().indexOf('onote://atom/${code.id}')));
      app.cancelPendingSave();
    });

    testWidgets('a card arrives as its words: a card never holds a card',
        (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      const other = 'c0000000000000000000000p2';
      await cutThen(t, (_) => [
        Block(type: BlockType.text, x: 600, y: 300, w: 300, content: {
          'text': '![update Openote to see the card](onote://atom/$other)',
          'atoms': {
            other: {
              'id': other,
              'type': 'card',
              'content': {'front': 'Capital of Peru?', 'back': 'Lima'}
            }
          },
        }),
      ]);
      await ctrlV(t, () => front().contains('Lima'), 'the card\'s words');
      expect(front(), contains('Capital of Peru?\nLima'));
      expect(front(), isNot(contains('onote://atom/')),
          reason: 'no reference left with nothing behind it');
      expect(InlineAtom.allIn(card().content), isEmpty);
      app.cancelPendingSave();
    });

    testWidgets('plain text from another program', (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.getData') {
          return {'text': 'Copied elsewhere'};
        }
        if (call.method == 'Clipboard.hasStrings') return {'value': true};
        return null;
      });
      addTearDown(() => t.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null));
      await shell(t);
      await click(t, find.byKey(const ValueKey('card-pencil')));
      final c = app.activeEditor!.controller;
      c.selection = TextSelection.collapsed(offset: c.text.length);
      await settle(t);
      await ctrlV(t, () => front().contains('Copied elsewhere'), 'the text');
      expect(front(), 'What is osmosis?Copied elsewhere');
      app.cancelPendingSave();
    });

    testWidgets('a box with no writing in it (handwriting) changes nothing',
        (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await cutThen(t, (_) => [
        Block(type: BlockType.ink, x: 600, y: 300, w: 100, content: {}),
      ]);
      final before = front();
      await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await t.sendKeyEvent(LogicalKeyboardKey.keyV);
      await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await settle(t, frames: 10);
      expect(front(), before);
      expect(InlineAtom.allIn(card().content), isEmpty);
      app.cancelPendingSave();
    });
  });

  testWidgets('the text is the same size written and read', (t) async {
    // The owner: "it seems to shrink the text when in viewing mode compared
    // to editing mode. It pulls it in horizontally a bit and makes it a bit
    // smaller". The face drew 14px with one letter spacing, the editor 16px
    // with another.
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(t);
    TextStyle read() {
      final rich = t.widget<RichText>(find
          .descendant(
              of: find.byType(CardFlip),
              matching: find.byWidgetPredicate((w) =>
                  w is RichText &&
                  w.text.toPlainText().contains('What is osmosis?')))
          .first);
      return rich.text.style!;
    }

    final shown = read();
    await click(t, find.byKey(const ValueKey('card-pencil')));
    final written = t
        .widget<EditableText>(find.descendant(
            of: find.byType(CardEditor), matching: find.byType(EditableText)))
        .style;
    expect(written.fontSize, shown.fontSize);
    expect(written.letterSpacing, shown.letterSpacing);
    expect(written.height, shown.height);
    app.cancelPendingSave();
  });

  testWidgets('one visit to the card is one undo step', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(t);
    await click(t, find.byKey(const ValueKey('card-pencil')));
    t.testTextInput.enterText('A');
    await settle(t);
    t.testTextInput.enterText('AB');
    await settle(t);
    t.testTextInput.enterText('ABC');
    await settle(t);
    expect(card().content['front'], 'ABC');
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle(t);
    app.undo();
    await settle(t);
    expect(card().content['front'], 'What is osmosis?');
    app.cancelPendingSave();
  });
}
