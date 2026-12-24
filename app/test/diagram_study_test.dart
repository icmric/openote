// A diagram's words as flashcards: which shapes, what is asked, and what is
// shown while it is.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:openote/model/flowchart.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/state/flowchart_ops.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/study/flashcards.dart';
import 'package:openote/ui/diagram_card.dart';

import 'support/sqlite.dart';

Block _shape(String id, String text, double y, {String kind = 'step'}) => Block(
    id: id, type: BlockType.shape, x: 40, y: y, w: 140, h: 50,
    content: {'shape': kind, 'text': text});
Block _arrow(String a, String b) => Block(
    id: '$a$b', type: BlockType.connector, x: 0, y: 0,
    content: {'from': {'id': a}, 'to': {'id': b}});

List<Block> _page() => [
      _shape('f', 'Water', 0, kind: 'frame')
        ..x = 20
        ..w = 200
        ..h = 330,
      _shape('a', 'Sea', 40),
      _shape('b', '**Rain**', 140),
      _shape('c', '', 240),
      _shape('z', 'Elsewhere', 600),
      _arrow('a', 'b'),
      _arrow('b', 'c'),
    ];

void main() {
  test('a shape is a card only when it is one and says something', () {
    final page = _page();
    List<Flashcard> cards() =>
        [for (final b in page) ...cardsFromBlock(b, 'p', 'Page', page: page)];
    expect(cards(), isEmpty);
    for (final b in page) {
      b.content = {...b.content, 'card': true};
    }
    // Not the frame, the empty one or an arrow.
    expect([for (final c in cards()) (c.id, c.front, c.back)], [
      ('a:0', '**?** → Rain', 'Sea'),
      ('b:0', 'Sea → **?**', 'Rain'),
      ('z:0', '**?**', 'Elsewhere'),
    ]);
    expect(cards().every((c) => c.isShape), isTrue);
  });

  test('its diagram comes with it, and only the words asked for are left out', () {
    final page = _page();
    expect({for (final b in diagramRound(page, 'b')) b.id},
        {'f', 'a', 'b', 'c', 'ab', 'bc'});
    expect(withoutWords(page[2]).content['text'], '**?**');
    expect(page[2].content['text'], '**Rain**');
    final pictured = _shape('p', '![](sha256:${'a' * 64} =40x40)\nServer', 0);
    final asked = '${withoutWords(pictured).content['text']}';
    expect(flowPictureIn(Block(type: BlockType.shape, x: 0, y: 0, content: {'text': asked}))!.words, '**?**');
    expect(asked, isNot(contains('Server')));
    final bare = _shape('q', '![](sha256:${'a' * 64} =40x40)', 0);
    expect(shapeAnswer(bare), '');
  });

  final sqlite = initSqliteForTests();
  group('in a notebook', () {
    late AppState app;
    late Repository repo;
    setUp(() async {
      if (!sqlite) return;
      AppState.syncLogEnabled = false;
      repo = await Repository.openAt(Directory.systemTemp.createTempSync('onote_diagram_study_'));
      final nb = await repo.createNotebook('Study');
      app = AppState(repo)
        ..notebookId = nb.id
        ..spellCheckEnabled = false;
      app.reloadNodes();
      await app.selectPage(
          app.nodes.firstWhere((n) => n.kind == NodeKind.page).id);
      app.blocks = _page();
    });
    tearDown(() {
      AppState.syncLogEnabled = true;
      if (!sqlite) return;
      app.cancelPendingSave();
      repo.dispose();
    });

    test('one chosen is its whole diagram, several are only those', () {
      Block of(String id) => app.blockById(id)!;
      expect([for (final b in app.cardShapes([of('b')])) b.id], ['a', 'b']);
      expect([for (final b in app.cardShapes([of('b'), of('z')])) b.id], ['b', 'z']);
      expect(app.cardShapes([]), isEmpty);
    }, skip: !sqlite);

    test('made, undone, and studied from a page that is not open', () async {
      final was = app.pageId!;
      app.setShapeCards(app.cardShapes([app.blockById('a')!]), true);
      expect([for (final c in app.study.deck()) c.back], ['Sea', 'Rain']);
      app.undo();
      expect(app.study.deck(), isEmpty);
      app.redo();
      await app.flushSave();
      final other = repo.upsertNode(
          app.notebookId!,
          TreeNode(
              kind: NodeKind.page,
              title: 'Other',
              parentId: app.nodes.firstWhere((n) => n.id == was).parentId));
      app.reloadNodes();
      await app.selectPage(other.id);
      expect(app.pageId, isNot(was));
      expect([for (final c in app.study.deck()) (c.front, c.back)],
          [('**?** → Rain', 'Sea'), ('Sea → **?**', 'Rain')]);
    }, skip: !sqlite);
  });
}
