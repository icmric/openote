// Writing a card feels like writing anywhere else.
//
// The owner: *"i really want to make it the same experience as typing
// elsewhere (being able to use shortcuts, when editing hit insert and it just
// inserts it into the card, etc)."*
//
// The side being written is registered as the app's active editor, the way a
// text box is, so the Home buttons, the chords and Insert all act on it. These
// tests drive those same entry points and read what lands in the card.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/editor/flashcard_block_view.dart';
import 'package:openote/editor/list_editing.dart';
import 'package:openote/l10n/l10n.dart';
import 'package:openote/markdown/md_syntax.dart';
import 'package:openote/model/models.dart';
import 'package:openote/model/tags.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';

import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late Repository repo;
  late Directory tmp;
  late AppState app;

  setUp(() async {
    if (!haveSqlite) return;
    tmp = Directory.systemTemp.createTempSync('onote_cardtools_');
    repo = await Repository.openAt(tmp);
    final nb = await repo.createNotebook('Cards');
    app = AppState(repo)
      ..notebookId = nb.id
      ..spellCheckEnabled = false;
    app.reloadNodes();
  });

  tearDown(() {
    if (!haveSqlite) return;
    app.cancelPendingSave();
    repo.dispose();
    try {
      tmp.deleteSync(recursive: true);
    } catch (_) {}
  });

  const front = ValueKey('card-front-field');

  /// A card open for writing, with [frontText] on its question side.
  Future<Block> open(WidgetTester t, {String frontText = 'water'}) async {
    final b = Block(
        id: 'card-1',
        type: BlockType.flashcard,
        x: 0,
        y: 0,
        w: 340,
        content: {'front': frontText, 'back': ''});
    app.blocks = [b];
    app.editingBlockId = b.id;
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: kOnoteLocalizations,
      supportedLocales: kOnoteLocales,
      home: Scaffold(
        body: SizedBox(
          width: 340,
          height: 400,
          child: ListenableBuilder(
              listenable: app,
              builder: (_, __) => FlashcardBlockView(block: b, app: app)),
        ),
      ),
    ));
    await t.pumpAndSettle();
    return b;
  }

  /// The side's field: the text box's own editor, mounted under the side's key.
  TextEditingController field(WidgetTester t, Key k) => t
      .widget<TextField>(
          find.descendant(of: find.byKey(k), matching: find.byType(TextField)))
      .controller!;

  void select(WidgetTester t, Key k, int a, int z) {
    final c = field(t, k);
    c.selection = TextSelection(baseOffset: a, extentOffset: z);
  }

  testWidgets('the side being written is the active editor, and can be '
      'formatted', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await open(t);
    expect(app.activeEditor?.contentKey, 'front');
    expect(app.canFormatText, isTrue,
        reason: 'the Home buttons light up on a card, as on a text box');
    expect(app.inTextBox, isFalse,
        reason: 'but the things that belong to a line of a text box do not');
  });

  testWidgets('bold, from the button or Ctrl+B, goes into the card',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final b = await open(t);
    select(t, front, 0, 5);
    app.wrapSelection('**');
    await t.pumpAndSettle();
    expect(b.content['front'], '**water**');
    expect(field(t, front).text, '**water**');
    app.cancelPendingSave();
  });

  testWidgets('a list, a heading and a colour work too', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final b = await open(t);
    select(t, front, 0, 0);
    app.toggleList(ListKind.bullet);
    await t.pumpAndSettle();
    expect(b.content['front'], startsWith('- '));

    select(t, front, 2, 7);
    app.applyTextColor('C63838');
    await t.pumpAndSettle();
    expect(b.content['front'], contains('{{#C63838 water}}'));
    app.cancelPendingSave();
  });

  testWidgets('what the toolbar shows follows the caret in the card',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await open(t, frontText: 'a **bold** word');
    select(t, front, 5, 5);
    await t.pump();
    expect(app.marksAtCaret(), contains(MdInline.bold));
    select(t, front, 0, 0);
    await t.pump();
    expect(app.marksAtCaret(), isNot(contains(MdInline.bold)));
  });

  testWidgets('Insert ▸ Equation writes into the card, at the caret',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final b = await open(t, frontText: 'Area of a circle: ');
    final c = field(t, front);
    c.selection = TextSelection.collapsed(offset: c.text.length);
    expect(app.insertMathInCard(), isTrue);
    await t.pumpAndSettle();
    // The equation editor a paragraph opens, in the side, at the caret — not
    // two dollar signs to type between.
    expect(b.content['front'], 'Area of a circle: \$\$');
    expect(app.activeSession?.inlineMathFocused, isTrue,
        reason: 'the equation editor has the keyboard');
    app.cancelPendingSave();
    // The equation editor keeps timers of its own; let them finish.
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 2));
  });

  testWidgets('and with words selected, those words become the equation',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final b = await open(t, frontText: 'value x^2 here');
    select(t, front, 6, 9);
    expect(app.insertMathInCard(), isTrue);
    await t.pumpAndSettle();
    expect(b.content['front'], 'value \$x^2\$ here');
    app.cancelPendingSave();
  });

  testWidgets('Insert ▸ Code writes a fenced block on lines of its own',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final b = await open(t, frontText: 'Print it:');
    final c = field(t, front);
    c.selection = TextSelection.collapsed(offset: c.text.length);
    expect(app.insertCodeInCard(), isTrue);
    await t.pumpAndSettle();
    expect(b.content['front'], 'Print it:\n```\n\n```\n');
    expect(field(t, front).selection.baseOffset, 'Print it:\n```\n'.length,
        reason: 'the caret is inside the block');
    app.cancelPendingSave();
  });

  testWidgets('insert goes into the side showing, not always the question',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final b = await open(t);
    await t.tap(find.byKey(const ValueKey('card-switch-answer')));
    await t.pumpAndSettle();
    expect(app.activeEditor?.contentKey, 'back');
    app.insertTextAtActiveCursor('[[A page|p1]]');
    await t.pumpAndSettle();
    expect(b.content['back'], '[[A page|p1]]');
    expect(b.content['front'], 'water', reason: 'the question is untouched');
    app.cancelPendingSave();
  });

  testWidgets('one button press is ONE undo step', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await open(t);
    final before = app.undoSerial;
    select(t, front, 0, 5);
    app.wrapSelection('**');
    await t.pumpAndSettle();
    expect(app.undoSerial - before, 1,
        reason: 'the card did not record a second copy of the same step');

    app.undo();
    app.cancelPendingSave();
    await t.pumpAndSettle();
    expect(app.blocks.single.content['front'], 'water',
        reason: 'one Ctrl+Z takes the bold off');
  });

  testWidgets('typing, then a button, is two things to undo, not one',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final b = await open(t, frontText: '');
    await t.enterText(find.byKey(front), 'water');
    await t.pumpAndSettle();
    select(t, front, 0, 5);
    app.wrapSelection('**');
    await t.pumpAndSettle();
    expect(b.content['front'], '**water**');
    app.undo();
    app.cancelPendingSave();
    await t.pumpAndSettle();
    expect(app.blocks.single.content['front'], 'water');
  });

  testWidgets('the marker chords (Ctrl+* and friends) reach a card side',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final b = await open(t);
    expect(b.type, BlockType.flashcard);
    // The registered editor is a card side, which writes Markdown.
    select(t, front, 0, 5);
    app.cycleMarker('*');
    await t.pumpAndSettle();
    expect(b.content['front'], isNot('water'),
        reason: 'the chord reached the card');
    app.cancelPendingSave();
  });

  testWidgets('tags belong to a text box, so a card side takes none',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final b = await open(t);
    app.toggleTagOnSelection(TagKind.todo);
    expect(NoteTag.listFrom(b.content), isEmpty);
    expect(app.blankOutSelection(), isFalse);
  });

  testWidgets('leaving the card gives the editor back', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await open(t);
    expect(app.activeEditor, isNotNull);
    await t.tap(find.byKey(const ValueKey('card-done')));
    await t.pumpAndSettle();
    expect(app.activeEditor, isNull,
        reason: 'nothing may act on a controller that has been disposed');
    expect(app.canFormatText, isFalse);
    app.cancelPendingSave();
  });
}
