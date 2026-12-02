// **Every button on a flashcard shows the hand, in the whole app.**
//
// Reported: hovering the card's Question / Answer switch, its tick and its
// pencil left the plain arrow. They were bare `InkWell`s, whose default on a
// desktop is the arrow (see `click_cursor_source_test.dart`). Checked here
// through the real shell and a real mouse, because a card lives inside a
// paragraph's editor and inside a box on the canvas, and either could put a
// pointer of its own over the top.
//
// Also pins that the pencil sits at the card's right-hand corner: it was in
// the middle, because the label beside it and a spacer split the row.
//
// Settling is a fixed number of frames: the shell never goes idle.
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/editor/card_view.dart';
import 'package:openote/model/inline_atom.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/ui/app_shell.dart';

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
  late TestGesture mouse;

  Future<void> shell(WidgetTester t) async {
    late Directory tmp;
    late Repository repo;
    AppState.syncLogEnabled = false;
    addTearDown(() => AppState.syncLogEnabled = true);
    await t.runAsync(() async {
      tmp = Directory.systemTemp.createTempSync('onote_cardcursor_');
      repo = await Repository.openAt(tmp);
      final nb = await repo.createNotebook('C');
      app = AppState(repo)
        ..notebookId = nb.id
        ..spellCheckEnabled = false
        // The first-run tour is a dialog, and its barrier would be what the
        // pointer is over.
        ..onboardingSeen = true;
      app.reloadNodes();
      final page = app.nodes.firstWhere((n) => n.kind == NodeKind.page);
      app.importPage(
          nb.id,
          page.id,
          [
            // Upgraded to a card object in the paragraph when the page opens.
            Block(
                id: 'para',
                type: BlockType.text,
                x: 40,
                y: 80,
                w: 420,
                content: {'text': '?[Question one](Answer one)'}),
            Block(
                id: 'box',
                type: BlockType.flashcard,
                x: 40,
                y: 400,
                w: 340,
                content: {'front': 'Q', 'back': 'A'}),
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
  }

  /// The pointer showing once the mouse rests on [e]'s centre.
  Future<MouseCursor?> cursorOver(WidgetTester t, Element e) async {
    final box = e.renderObject! as RenderBox;
    await mouse.moveTo(box.localToGlobal(box.size.center(Offset.zero)));
    await settle(t, frames: 2);
    // A test mouse is device 1 (see `TestPointer`).
    return RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1);
  }

  /// Rest the mouse on [card] (which brings its pencil out), then return
  /// the pencil inside it.
  Future<Finder> pencilOf(WidgetTester t, Finder card) async {
    await mouse.moveTo(t.getCenter(card));
    await settle(t, frames: 3);
    return find.descendant(
        of: card, matching: find.byKey(const ValueKey('card-pencil')));
  }

  testWidgets('the pencil shows the hand and a box, whether or not the box '
      'it sits in is open', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(t);
    // Both are cards in text boxes now: the paragraph's, converted from a
    // line, and the old card box, converted as the page opened.
    expect(app.blockById('box')!.type, BlockType.text);
    final cards = find.byType(CardFlip);
    expect(cards, findsNWidgets(2));
    for (var i = 0; i < 2; i++) {
      final pencil = await pencilOf(t, cards.at(i));
      expect(await cursorOver(t, pencil.evaluate().single),
          SystemMouseCursors.click);
      // The box under the pencil, drawn by the button itself (an InkWell's
      // hover is painted behind the card's opaque face and never seen).
      final box = t.widget<AnimatedContainer>(find.descendant(
          of: pencil, matching: find.byType(AnimatedContainer)));
      await t.pump(const Duration(milliseconds: 200));
      final deco = t
          .widget<AnimatedContainer>(find.descendant(
              of: pencil, matching: find.byType(AnimatedContainer)))
          .decoration as BoxDecoration?;
      expect(box, isNotNull);
      expect(deco?.color?.a, greaterThan(0), reason: 'a box shows on hover');
    }
  });

  testWidgets('the pencil on a card in a closed box opens the box and the '
      'card together', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(t);
    expect(app.editingBlockId, isNull);
    final pencil = await pencilOf(t, find.byType(CardFlip).first);
    await mouse.down(t.getCenter(pencil));
    await t.pump(const Duration(milliseconds: 40));
    await mouse.up();
    await settle(t, frames: 10);
    expect(app.editingBlockId, isNotNull);
    expect(find.byType(CardEditor), findsOneWidget);
    expect(app.writingInCard, isTrue);
    app.cancelPendingSave();
  });

  testWidgets("the pencil sits at the card's right-hand corner", (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(t);
    final card = find.byType(CardFlip).first;
    final pencil = await pencilOf(t, card);
    expect(t.getRect(card).right - t.getRect(pencil).right, lessThan(16));
  });

  testWidgets('writing a card: the tick and both halves of the switch show '
      'the hand', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(t);
    app.writeCard(
        'box', InlineAtom.allIn(app.blockById('box')!.content).keys.single);
    await settle(t, frames: 10);
    for (final key in const [
      'card-done',
      'card-switch-question',
      'card-switch-answer'
    ]) {
      final e = find.byKey(ValueKey(key)).evaluate().single;
      expect(await cursorOver(t, e), SystemMouseCursors.click, reason: key);
    }
    app.cancelPendingSave();
  });
}
