// A page that holds cards but no tags is still part of the deck.
//
// The deck is built from closed pages by a SQL prefilter, and that prefilter
// used to ask only for pages with a `"tags"` key, so a page whose only cards
// were a `?[front](back)` line or an Insert ▸ Flashcard block was invisible to
// study the moment it was closed.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/model/card_upgrade.dart' show cardReferenceAlt;
import 'package:openote/model/inline_atom.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';

import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late Directory tmp;
  late Repository repo;
  late AppState app;

  setUp(() async {
    if (!haveSqlite) return;
    AppState.syncLogEnabled = false;
    tmp = Directory.systemTemp.createTempSync('onote_deck_untagged_');
    repo = await Repository.openAt(tmp);
    final nb = await repo.createNotebook('Study');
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

  test('cards on a closed page with no tags are in the deck', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final nb = app.notebookId!;
    final section =
        app.importNode(nb, TreeNode(kind: NodeKind.section, title: 'S', position: 'a0'));
    TreeNode page(String title, String pos) => app.importNode(
        nb,
        TreeNode(
            kind: NodeKind.page,
            parentId: section.id,
            title: title,
            position: pos));
    final withLine = page('Line', 'a1');
    final withBlock = page('Block', 'a2');
    final empty = page('Open', 'a3');
    const card = InlineAtom(id: 'c1', type: 'card', content: {
      'front': 'What is osmosis?',
      'back': 'Water moving through a membrane',
    });
    final lineContent = <String, dynamic>{
      'text': card.reference(cardReferenceAlt),
    };
    InlineAtom.putIn(lineContent, card);
    app.importPage(
        nb,
        withLine.id,
        [Block(type: BlockType.text, x: 40, y: 100, w: 400, content: lineContent)],
        PageProps());
    app.importPage(
        nb,
        withBlock.id,
        [
          Block(type: BlockType.flashcard, x: 40, y: 100, w: 400, content: {
            'front': 'Define diffusion',
            'back': 'Particles spreading out',
          })
        ],
        PageProps());
    app.reloadNodes();
    await app.selectPage(empty.id); // both cards are on CLOSED pages

    final deck = app.study.deck();
    expect({for (final c in deck) c.front}, {
      'What is osmosis?',
      'Define diffusion',
    });
  });
}
