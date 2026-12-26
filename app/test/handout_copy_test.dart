// A hand-out lands in the member's own notebook as an ordinary page, with new block ids, under a named section;
// a second copy for an unchanged hand-out replaces that page and makes nothing new.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/model/handin_diff.dart';
import 'package:openote/model/handin_view.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';

import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  test('a page is copied across notebooks, then replaced in place', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    AppState.syncLogEnabled = false;
    final tmp = Directory.systemTemp.createTempSync('onote_handout_');
    final repo = await Repository.openAt(tmp);
    addTearDown(() {
      AppState.syncLogEnabled = true;
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    final from = (await repo.createNotebook('Team material')).id;
    final to = (await repo.createNotebook('My work')).id;
    final app = AppState(repo)
      ..notebookId = to
      ..spellCheckEnabled = false;
    app.reloadNodes();
    addTearDown(app.cancelPendingSave);
    final fromSection =
        repo.loadNodes(from).firstWhere((n) => n.kind == NodeKind.section);
    final src = app.importNode(
        from,
        TreeNode(
            kind: NodeKind.page,
            parentId: fromSection.id,
            title: 'Lab 1',
            position: 'b0'));
    final block = Block(
        type: BlockType.text,
        x: 60,
        y: 100,
        w: 400,
        content: {'text': 'Measure.'})
      ..worth = 3;
    app.importPage(from, src.id, [block], PageProps(background: 'grid'));

    final id = await app.copyPageAcross(
        from: from, pageId: src.id, to: to, sectionTitle: 'Handouts');
    expect(id, isNotNull);
    final nodes = repo.loadNodes(to);
    final section = nodes
        .firstWhere((n) => n.kind == NodeKind.section && n.title == 'Handouts');
    final copy = nodes.firstWhere((n) => n.id == id);
    expect(copy.parentId, section.id);
    expect(copy.title, 'Lab 1');
    final data = repo.readPage(to, id!);
    expect(data.blocks.single.content['text'], 'Measure.');
    // The copy remembers which block of the handout it came from, and what a question is worth travels with it.
    expect(data.blocks.single.origin, {'p': src.id, 'b': block.id});
    expect(data.blocks.single.worth, 3);
    // What is kept at hand-in is the whole page, readable later, with what each block remembers.
    final kept = jsonDecode(utf8.decode(handedInPageBytes(id, data))) as Map;
    expect(kept['v'], 1);
    final keptBlock = (kept['blocks'] as List).single as Map;
    expect((keptBlock['content'] as Map)['text'], 'Measure.');
    expect(keptBlock['origin'], {'p': src.id, 'b': block.id});
    expect(keptBlock['worth'], 3);
    // Set against the page after the member adds words and a new box: the handed-in text is still there to show.
    final handed = handedInPageBytes(id, data);
    final changed = [
      Block.fromJson({
        ...data.blocks.single.toJson(),
        'content': {'text': 'Measure. Twice.'}
      }),
      Block(type: BlockType.text, x: 0, y: 300, content: {'text': 'extra'}),
    ];
    final view = readHandInView(handed, changed)!;
    expect(view.submitted.single.content['text'], 'Measure.');
    expect(view.changes.map((c) => c.kind),
        [HandInChangeKind.edited, HandInChangeKind.added]);
    expect(view.changeOf(data.blocks.single.id)!.addedIn.length, 1);
    // A copy from a later format, or damaged, is not guessed at.
    expect(readHandInView(Uint8List.fromList([1, 2, 3]), changed), isNull);
    expect(data.blocks.single.id, isNot(block.id));

    // Again, replacing: still one page, no second section.
    final again = await app.copyPageAcross(
        from: from,
        pageId: src.id,
        to: to,
        sectionTitle: 'Handouts',
        replace: id);
    expect(again, id);
    final after = repo.loadNodes(to);
    expect(after.where((n) => n.title == 'Lab 1'), hasLength(1));
    expect(after.where((n) => n.title == 'Handouts'), hasLength(1));

    // Late work: a page that held nothing at hand-in shows its blocks as added; a page not here gives null.
    final late = app.lateWork(to, id, {});
    expect(late, hasLength(1));
    expect(late!.single.added, isTrue);
    expect(late.single.preview, 'Measure.');
    expect(app.lateWork(to, 'nope', {}), isNull);

    // A page that is not on this device makes nothing.
    expect(
        await app.copyPageAcross(
            from: from, pageId: 'nope', to: to, sectionTitle: 'Handouts'),
        isNull);
  });
}
