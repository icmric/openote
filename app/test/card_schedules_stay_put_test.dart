// A card's review history stays with the card when the lines move.
//
// v1.0.2 bug 16. A card used to be filed under `blockId:line`, so one line
// typed above two cards moved the first onto the second's id: it took the
// second's schedule, the second started over, and the first's own history was
// left for the next clean-up to delete. A string of stop-gaps carried schedules
// along with their lines (and this file used to pin every one of them).
//
// A card that is an OBJECT has an id of its own, so there is nothing to carry:
// whatever happens to the lines around it, its schedule is filed under the same
// name it always was. These are the same edits the old tests made (a line typed
// above, Enter at the top, Ctrl+Z and Ctrl+Y, an AI helper's edit, a picture
// dropped above) asserting the new, simpler promise.
//
// Cards that are DERIVED from a tagged line still have a line for an identity,
// so the line-moving checks stay, for them.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/api/mcp_tools.dart' show callMcpTool;
import 'package:openote/canvas/media_drop.dart' show insertImageIntoTextAt;
import 'package:openote/editor/live_markdown_controller.dart';
import 'package:openote/editor/text_block_view.dart';
import 'package:openote/l10n/l10n.dart';
import 'package:openote/model/card_upgrade.dart';
import 'package:openote/model/models.dart';
import 'package:openote/model/tags.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/study/flashcards.dart';
import 'package:openote/theme/onote_theme.dart';

import 'support/sqlite.dart';

const _osm = '01a1f2ee-0000-7000-8000-00000000a001';
const _dif = '01a1f2ee-0000-7000-8000-00000000a002';
const _twoCards = '![update Openote to see the card](onote://atom/$_osm)\n'
    '![update Openote to see the card](onote://atom/$_dif)';

Map<String, dynamic> get _atoms => {
      _osm: {
        'id': _osm,
        'type': 'card',
        'content': {'front': 'osmosis', 'back': 'water crossing a membrane'}
      },
      _dif: {
        'id': _dif,
        'type': 'card',
        'content': {'front': 'diffusion', 'back': 'particles spreading out'}
      },
    };

/// A real 1x1 PNG, so a drop stores real bytes.
final _png = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, //
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0D, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0xF8, 0xCF, 0xC0, 0xF0,
  0x1F, 0x00, 0x05, 0x00, 0x01, 0xFF, 0x89, 0x99, 0x3D, 0x1D, 0x00, 0x00,
  0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late Directory tmp;
  late Repository repo;
  late AppState app;
  late String boxId;

  Block box() => app.blocks.firstWhere((b) => b.type == BlockType.text);

  setUp(() async {
    if (!haveSqlite) return;
    AppState.syncLogEnabled = false;
    tmp = Directory.systemTemp.createTempSync('onote_card_stay_');
    repo = await Repository.openAt(tmp);
    final nb = await repo.createNotebook('Study');
    app = AppState(repo)
      ..notebookId = nb.id
      ..spellCheckEnabled = false;
    app.reloadNodes();
    final page = app.nodes.firstWhere((n) => n.kind == NodeKind.page);
    app.importPage(
        nb.id,
        page.id,
        [
          Block(
              type: BlockType.text,
              x: 40,
              y: 120,
              w: 520,
              content: {'text': _twoCards, 'atoms': _atoms}),
        ],
        PageProps());
    app.reloadNodes();
    await app.selectPage(page.id);
    boxId = box().id;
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

  String id(String atom) => cardIdOf(boxId, atom);

  /// Whose schedule is filed under [atom], told apart by what was done to
  /// each: osmosis is reviewed three times, diffusion failed once.
  String history(String atom) {
    final s = app.study.cardState(id(atom));
    if (s.dueAt == 0) return 'never reviewed';
    if (s.repetitions == 3 && s.lapses == 0) return 'osmosis';
    if (s.lapses == 1) return 'diffusion';
    return 'someone else';
  }

  void review() {
    for (var i = 0; i < 3; i++) {
      app.study.gradeCard(id(_osm), Grade.good);
    }
    app.study.gradeCard(id(_dif), Grade.again);
    expect(history(_osm), 'osmosis', reason: 'precondition');
    expect(history(_dif), 'diffusion', reason: 'precondition');
  }

  void expectStill() {
    expect(history(_osm), 'osmosis');
    expect(history(_dif), 'diffusion');
    // And they are still the deck's cards, under the same names.
    expect({for (final c in cardsFromBlock(box(), 'pg', 'Page')) c.id},
        {id(_osm), id(_dif)});
  }

  test('a box pasted above two cards leaves their schedules where they were',
      () {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    review();
    final c = LiveMarkdownController(text: _twoCards, dark: false);
    addTearDown(c.dispose);
    app.select(boxId, edit: true);
    app.setActiveEditor(c, box(), 'text');
    c.selection = const TextSelection.collapsed(offset: 0);

    app.insertTextAtActiveCursor('Week 3\n');
    expect(box().content['text'], 'Week 3\n$_twoCards');
    expectStill();
    expect({for (final k in cardsFromBlock(box(), 'pg', 'P')) k.line}, {1, 2},
        reason: 'the lines moved; the cards did not notice');
  });

  test("an AI helper's edit changes nothing about them", () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    review();
    await callMcpTool(app, 'update_block', {
      'pageId': app.pageId,
      'blockId': boxId,
      'content': {'text': 'Week 3\n$_twoCards'},
    });
    expect(box().content['text'], 'Week 3\n$_twoCards');
    expectStill();
  });

  test('a picture dropped above them changes nothing either, and a task keeps '
      'its deadline', () {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final b = box();
    b.content['text'] = '$_twoCards\nFinish the essay';
    NoteTag.writeInto(
        b.content, [NoteTag(kind: TagKind.todo, line: 2, due: '2026-11-03')]);
    review();

    final made = insertImageIntoTextAt(
        app, _png, 'image/png', Offset(b.x + 4, b.y + 2),
        dark: false);
    expect(made?.id, b.id, reason: 'precondition: it went into the box');
    expect((b.content['text'] as String).split('\n').first,
        startsWith('![](sha256:'));
    expectStill();
    final task = NoteTag.listFrom(b.content).single;
    expect(task.line, 3);
    expect(task.due, '2026-11-03', reason: 'the deadline survives the drop');
  });

  group('through the real editor', () {
    Future<void> pump(WidgetTester t) async {
      app.editingBlockId = boxId;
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
                builder: (_, __) => TextBlockView(block: box(), app: app),
              ),
            ),
          ),
        ),
      ));
      await t.pumpAndSettle();
      await t.tap(find.byType(TextField).first);
      await t.pumpAndSettle();
      app.cancelPendingSave();
    }

    Future<void> type(WidgetTester t, String text, int caret) async {
      t.testTextInput.updateEditingValue(TextEditingValue(
          text: text, selection: TextSelection.collapsed(offset: caret)));
      await t.pumpAndSettle();
      app.cancelPendingSave();
    }

    testWidgets('Enter at the top of the box leaves both histories alone',
        (t) async {
      if (!haveSqlite) return;
      review();
      await pump(t);
      await type(t, '\n$_twoCards', 0);
      expect(box().content['text'], '\n$_twoCards');
      expectStill();
      app.cancelPendingSave();
    });

    testWidgets('Ctrl+Z and Ctrl+Y change nothing about them', (t) async {
      if (!haveSqlite) return;
      review();
      await pump(t);
      await type(t, '\n$_twoCards', 0);
      expectStill();

      app.undo();
      await t.pumpAndSettle();
      app.cancelPendingSave();
      expect(box().content['text'], _twoCards);
      expectStill();

      app.redo();
      await t.pumpAndSettle();
      app.cancelPendingSave();
      expect(box().content['text'], '\n$_twoCards');
      expectStill();
    });
  });

  // ── Cards derived from a tagged line still have a line for an identity ──

  group('where every line went (cards derived from tagged lines)', () {
    const lines = '?[a](b)\n?[c](d)';
    test('a line typed above moves every line below it', () {
      expect(NoteTag.lineMoves(lines, 'Week 3\n$lines'), {0: 1, 1: 2});
    });

    test('a line deleted pulls the ones below it up, and is not listed', () {
      expect(NoteTag.lineMoves(lines, '?[c](d)'), {1: 0});
    });

    test('an edit inside a line moves nothing', () {
      expect(NoteTag.lineMoves(lines, '?[a](b)!\n?[c](d)'), isEmpty);
    });

    test('lines the edit rewrote are not listed — only what came through', () {
      expect(NoteTag.lineMoves('A\nB\nC\nD', 'A\nW\nX\nY\nZ\nD'), {3: 5});
    });
  });
}
