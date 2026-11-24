// A card that is an object in a paragraph (an inline atom of type `card`).
//
// What this pins, in the order a person meets it:
//   * it is DRAWN, in the reading view and in the editor, as the card it is;
//   * it turns over when tapped;
//   * editing it keeps every character, so a bracket in an answer is just a
//     bracket (the old one-line form stripped them);
//   * study finds it, on the open page and on a closed one, under an id of its
//     own that does not depend on the line it sits on.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/editor/card_view.dart';
import 'package:openote/editor/text_block_view.dart';
import 'package:openote/l10n/l10n.dart';
import 'package:openote/model/inline_atom.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/study/flashcards.dart';
import 'package:openote/theme/onote_theme.dart';
import 'package:openote/ui/app_shell.dart';

import 'support/sqlite.dart';

const _atomId = '01a1f2ee-0000-7000-8000-0000000000c1';

Block cardBlock({String front = 'What is osmosis?', String back = 'Water moving'}) =>
    Block(type: BlockType.text, x: 60, y: 160, w: 460, content: {
      'text': 'Before.\n'
          '![update Openote to see the card](onote://atom/$_atomId)\n'
          'After.',
      'autoWidth': false,
      'atoms': {
        _atomId: {
          'id': _atomId,
          'type': 'card',
          'content': {'front': front, 'back': back, 'madeIn': '1.0.3'}
        }
      },
    });

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late Directory tmp;
  late Repository repo;
  late AppState app;

  setUp(() async {
    if (!haveSqlite) return;
    AppState.syncLogEnabled = false;
    tmp = Directory.systemTemp.createTempSync('onote_cardobj_');
    repo = await Repository.openAt(tmp);
    final nb = await repo.createNotebook('F');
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

  Future<Block> pump(WidgetTester t, Block card) async {
    final nb = app.notebookId!;
    final page = app.nodes.firstWhere((n) => n.kind == NodeKind.page);
    app.importPage(nb, page.id, [card], PageProps());
    app.reloadNodes();
    await app.selectPage(page.id);
    app.markOnboardingSeen();
    t.view.physicalSize = const Size(1600, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: kOnoteLocalizations,
      supportedLocales: kOnoteLocales,
      theme: onoteTheme(Brightness.light),
      home: AppShell(app: app),
    ));
    await t.pump(const Duration(milliseconds: 900));
    await t.pumpAndSettle();
    app.cancelPendingSave();
    return app.blocks.single;
  }

  testWidgets('it is drawn as a card, and turns over when tapped', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await pump(t, cardBlock());
    expect(find.byType(CardFlip), findsOneWidget);
    expect(find.text('What is osmosis?'), findsOneWidget);
    // Both sides are built (so the card is as tall as the taller), and the side
    // showing is named: QUESTION now, ANSWER once it has turned.
    expect(find.text('QUESTION'), findsOneWidget);
    expect(find.text('ANSWER'), findsNothing);
    // The reference text is machinery: nobody reads "update Openote…" here.
    expect(find.textContaining('onote://atom'), findsNothing);

    await t.tap(find.byType(CardFlip));
    await t.pumpAndSettle();
    expect(find.text('ANSWER'), findsOneWidget);
    expect(find.text('QUESTION'), findsNothing);
    app.cancelPendingSave();
  });

  testWidgets('still drawn while its box is being edited', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final b = await pump(t, cardBlock());
    app.select(b.id, edit: true);
    await t.pumpAndSettle();
    expect(find.byType(CardFlip), findsOneWidget);
    app.select(null);
    await t.pumpAndSettle();
    app.cancelPendingSave();
  });

  testWidgets('editing keeps every character, brackets and parentheses '
      'included', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final b = await pump(t, cardBlock());
    // As with the old card, the pencil is there once the box is open.
    app.select(b.id, edit: true);
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.edit_outlined));
    await t.pumpAndSettle();
    // Written on the card, in the paragraph: no dialog.
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(CardEditor), findsOneWidget);

    const front = 'What is f(x) = [x]?';
    const back = 'A function (a rule)\nthat maps [x] to f(x)';
    Finder side(String key) => find.descendant(
        of: find.byKey(ValueKey(key)), matching: find.byType(EditableText));
    await t.enterText(side('card-front-field'), front);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('card-switch-answer')));
    await t.pumpAndSettle();
    await t.enterText(side('card-back-field'), back);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('card-done')));
    await t.pumpAndSettle();

    final atom = InlineAtom.allIn(app.blockById(b.id)!.content)[_atomId]!;
    expect(atom.content['front'], front, reason: 'nothing was stripped');
    expect(atom.content['back'], back, reason: 'nor the line break');
    expect(atom.content['madeIn'], '1.0.3', reason: 'what was there stays');
    expect(find.text(front), findsOneWidget);
    app.cancelPendingSave();
  });

  testWidgets('Insert ▸ Flashcard makes a text box holding a card, opened '
      'ready to type, never the old line', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final page = app.nodes.firstWhere((n) => n.kind == NodeKind.page);
    await app.selectPage(page.id);
    final made = app.insertFlashcard();
    // One kind of card: an object in a text box, so you can write beside it.
    expect(made.type, BlockType.text);
    Map<String, dynamic> side() =>
        InlineAtom.allIn(app.blockById(made.id)!.content).values.single.content;
    expect(side()['front'], '');
    expect(side()['back'], '');
    expect(app.isSoleCard(made.id), isTrue);
    expect(made.content['text'], isNot(contains('?[')));
    expect(app.editingBlockId, made.id, reason: 'it opens ready to type');
    expect(app.study.deck(), isEmpty,
        reason: 'a card with nothing on it is not studied');

    // Show it, type the question, then the answer.
    t.view.physicalSize = const Size(1600, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    app.markOnboardingSeen();
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: kOnoteLocalizations,
      supportedLocales: kOnoteLocales,
      theme: onoteTheme(Brightness.light),
      home: AppShell(app: app),
    ));
    await t.pump(const Duration(milliseconds: 900));
    await t.pumpAndSettle();
    Finder field(String key) => find.descendant(
        of: find.byKey(ValueKey(key)), matching: find.byType(EditableText));
    expect(field('card-front-field'), findsOneWidget,
        reason: 'the card opened on its question, in the box');
    await t.enterText(field('card-front-field'), 'What is a prime number?');
    await t.pumpAndSettle();
    expect(side()['front'], 'What is a prime number?',
        reason: 'saved as you type');

    await t.tap(find.byKey(const ValueKey('card-switch-answer')));
    await t.pumpAndSettle();
    await t.enterText(
        field('card-back-field'), 'A number with exactly two factors.');
    await t.pumpAndSettle();
    expect(side()['back'], 'A number with exactly two factors.');

    // The tick finishes; the card is all the box holds, so the box is
    // finished too. It is a card now, and in the deck.
    await t.tap(find.byKey(const ValueKey('card-done')));
    await t.pumpAndSettle();
    expect(app.editingBlockId, isNull);
    expect(find.byType(CardFlip), findsOneWidget);
    expect(find.text('What is a prime number?'), findsOneWidget);
    expect(app.study.deck().map((c) => c.front), ['What is a prime number?']);
    app.cancelPendingSave();
  });

  testWidgets('Esc on a card that is all its box holds leaves the box',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final page = app.nodes.firstWhere((n) => n.kind == NodeKind.page);
    await app.selectPage(page.id);
    final made = app.insertFlashcard();
    t.view.physicalSize = const Size(1600, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    app.markOnboardingSeen();
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: kOnoteLocalizations,
      supportedLocales: kOnoteLocales,
      theme: onoteTheme(Brightness.light),
      home: AppShell(app: app),
    ));
    await t.pump(const Duration(milliseconds: 900));
    await t.pumpAndSettle();
    await t.enterText(
        find.descendant(
            of: find.byKey(const ValueKey('card-front-field')),
            matching: find.byType(EditableText)),
        'Typed, then Esc');
    await t.pumpAndSettle();
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(app.editingBlockId, isNull,
        reason: 'nothing beside the card to go back to');
    expect(
        InlineAtom.allIn(app.blockById(made.id)!.content)
            .values
            .single
            .content['front'],
        'Typed, then Esc');
    app.cancelPendingSave();
  });

  testWidgets('a card typed the old way becomes a card object when you leave '
      'the box', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final nb = app.notebookId!;
    final page = app.nodes.firstWhere((n) => n.kind == NodeKind.page);
    final made = Block(
        type: BlockType.text,
        x: 60,
        y: 160,
        w: 460,
        content: {'text': 'notes', 'autoWidth': false});
    app.importPage(nb, page.id, [made], PageProps());
    app.reloadNodes();
    await app.selectPage(page.id);
    final id = app.blocks.single.id;
    app.editingBlockId = id;
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: kOnoteLocalizations,
      supportedLocales: kOnoteLocales,
      theme: onoteTheme(Brightness.light),
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 520,
            child: ListenableBuilder(
              listenable: app,
              builder: (_, __) =>
                  TextBlockView(block: app.blocks.single, app: app),
            ),
          ),
        ),
      ),
    ));
    await t.pumpAndSettle();
    await t.tap(find.byType(TextField).first);
    await t.pumpAndSettle();
    const typed = 'notes\n?[Typed question](typed answer)';
    t.testTextInput.updateEditingValue(const TextEditingValue(
        text: typed, selection: TextSelection.collapsed(offset: typed.length)));
    await t.pumpAndSettle();
    app.cancelPendingSave();
    expect(app.blocks.single.content['text'], typed,
        reason: 'while you are typing, it is left exactly as typed');

    app.select(null); // finished with the box
    await t.pumpAndSettle();
    app.cancelPendingSave();
    final done = app.blocks.single;
    expect(done.content['text'], isNot(contains('?[')));
    expect(done.content['text'], startsWith('notes\n![update Openote'));
    final atom = InlineAtom.allIn(done.content).values.single;
    expect(atom.content['front'], 'Typed question');
    expect(atom.content['back'], 'typed answer');
  });

  group('study', () {
    test('a card object is a card: found, and named by its own id', () {
      final b = cardBlock();
      final cards = cardsFromBlock(b, 'p', 'P');
      expect(cards, hasLength(1));
      expect(cards.single.front, 'What is osmosis?');
      expect(cards.single.back, 'Water moving');
      expect(cards.single.id, '${b.id}:$_atomId');
      expect(cards.single.line, 1, reason: 'it sits on the second line');
    });

    test('its id does not move when lines are added above it', () {
      final b = cardBlock();
      final before = cardsFromBlock(b, 'p', 'P').single.id;
      b.content['text'] = 'New first line.\nAnother.\n${b.content['text']}';
      final after = cardsFromBlock(b, 'p', 'P').single;
      expect(after.id, before, reason: 'the schedule follows the card');
      expect(after.line, 3);
    });

    // The owner: "If it is missing an answer it simply wont appear … It
    // should still appear there but just have a placeholder value". Only a
    // card with nothing on it at all is left out.
    test('a half-written card is still studied; a blank one is not', () {
      expect(cardsFromBlock(cardBlock(back: '   '), 'p', 'P').single.back, '');
      expect(cardsFromBlock(cardBlock(front: ''), 'p', 'P').single.front, '');
      expect(cardsFromBlock(cardBlock(front: ' ', back: ''), 'p', 'P'),
          isEmpty);
    });

    test('several cards in one box keep their order', () {
      const a = '01a1f2ee-0000-7000-8000-0000000000a1';
      const c = '01a1f2ee-0000-7000-8000-0000000000a2';
      final b = Block(type: BlockType.text, x: 0, y: 0, w: 400, content: {
        'text': '![x](onote://atom/$a)\n![x](onote://atom/$c)',
        'atoms': {
          a: {'id': a, 'type': 'card', 'content': {'front': 'one', 'back': '1'}},
          c: {'id': c, 'type': 'card', 'content': {'front': 'two', 'back': '2'}},
        }
      });
      expect([for (final k in cardsFromBlock(b, 'p', 'P')) k.front],
          ['one', 'two']);
    });

    test('a card on a CLOSED page reaches the deck', () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final nb = app.notebookId!;
      final section = app.importNode(
          nb, TreeNode(kind: NodeKind.section, title: 'S', position: 'a0'));
      final closed = app.importNode(
          nb,
          TreeNode(
              kind: NodeKind.page,
              parentId: section.id,
              title: 'Closed',
              position: 'a1'));
      final open = app.importNode(
          nb,
          TreeNode(
              kind: NodeKind.page,
              parentId: section.id,
              title: 'Open',
              position: 'a2'));
      final b = cardBlock();
      app.importPage(nb, closed.id, [b], PageProps());
      app.reloadNodes();
      await app.selectPage(open.id);
      final deck = app.study.deck();
      expect(deck.map((c) => c.id), ['${b.id}:$_atomId']);
    });
  });
}
