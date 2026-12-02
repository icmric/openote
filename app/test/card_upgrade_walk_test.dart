// Upgrading a whole notebook's old one-line cards, end to end.
//
// What matters to the owner, in his words: never lose content, never lose a
// review schedule, say nothing, and do the page somebody is on first. So this
// builds a notebook of several pages of old cards (the same shapes as the page
// of edge cases in his Testing! notebook), gives some of them review history,
// runs the real upgrade, and checks that the deck is the same deck, that every
// schedule came with its card, and that what was never a card is untouched.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/study/flashcards.dart';

import 'support/sqlite.dart';

Block text(String t, {Map<String, dynamic> extra = const {}}) => Block(
    type: BlockType.text,
    x: 40,
    y: 100,
    w: 460,
    content: {'text': t, 'autoWidth': false, ...extra});

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late Directory tmp;
  late Repository repo;
  late AppState app;
  late String nb;
  late TreeNode sectionA, sectionB;
  late TreeNode open, near1, near2, far1, lookalikes;

  setUp(() async {
    if (!haveSqlite) return;
    AppState.syncLogEnabled = false;
    tmp = Directory.systemTemp.createTempSync('onote_cardwalk_');
    repo = await Repository.openAt(tmp);
    nb = (await repo.createNotebook('Study')).id;
    app = AppState(repo)
      ..notebookId = nb
      ..spellCheckEnabled = false;
    app.reloadNodes();
    sectionA = app.importNode(
        nb, TreeNode(kind: NodeKind.section, title: 'A', position: 'a0'));
    sectionB = app.importNode(
        nb, TreeNode(kind: NodeKind.section, title: 'B', position: 'b0'));
    TreeNode page(TreeNode s, String t, String pos) => app.importNode(
        nb,
        TreeNode(
            kind: NodeKind.page, parentId: s.id, title: t, position: pos));
    open = page(sectionA, 'Open', 'a1');
    near1 = page(sectionA, 'Near 1', 'a2');
    near2 = page(sectionA, 'Near 2', 'a3');
    far1 = page(sectionB, 'Far 1', 'b1');
    lookalikes = page(sectionB, 'Lookalikes', 'b2');
    app.importPage(
        nb,
        open.id,
        [text('Intro.\n?[Open Q1?](Open A1)\n?[Open Q2?](Open A2)')],
        PageProps());
    app.importPage(
        nb,
        near1.id,
        [text('?[Near1 Q?](two x)\n?[Near1 Q2?](Near1 A2)'),
         text('?[Near1 box 2?](yes)')],
        PageProps());
    app.importPage(nb, near2.id, [text('?[Near2 Q?](Near2 A)')], PageProps());
    app.importPage(
        nb,
        far1.id,
        [text('?[日本語?](🙂 émoji)\n?[Far Q2?](Far A2)')],
        PageProps());
    app.importPage(
        nb,
        lookalikes.id,
        [
          text('?[Derivative of x squared](f(x) = 2x)'),
          text('Remember: ?[inline](not a card)'),
          text('```\n?[in a fence](code)\n```'),
          text('?[](nothing)'),
        ],
        PageProps());
    app.reloadNodes();
  });

  tearDown(() async {
    AppState.syncLogEnabled = true;
    if (!haveSqlite) return;
    await app.settleBackgroundWork();
    app.cancelPendingSave();
    repo.dispose();
    try {
      tmp.deleteSync(recursive: true);
    } catch (_) {}
  });

  String textsOf(String pageId) => [
        for (final b in repo.readPage(nb, pageId).blocks)
          if (b.type == BlockType.text) b.content['text']
      ].join('\n---\n');

  /// Every card the deck has, as "front | back" — so before and after can be
  /// compared as sets, whatever ids they have.
  Set<String> faces() =>
      {for (final c in app.study.deck()) '${c.front} | ${c.back}'};

  test('the deck is the same deck, every schedule comes with its card, and '
      'look-alikes are untouched', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await app.selectPage(open.id);
    // `selectPage` has upgraded the open page in memory already, so build the
    // "before" picture from the old forms directly.
    final before = <String>{
      'Open Q1? | Open A1',
      'Open Q2? | Open A2',
      'Near1 Q? | two x',
      'Near1 Q2? | Near1 A2',
      'Near1 box 2? | yes',
      'Near2 Q? | Near2 A',
      '日本語? | 🙂 émoji',
      'Far Q2? | Far A2',
    };
    // "Derivative of x squared](f(x) = 2x)" never was a card; the fence one is
    // a card today only by accident and is deliberately not carried.
    expect(faces(), {'Open Q1? | Open A1', 'Open Q2? | Open A2'},
        reason: 'the open page, upgraded in memory, is in the deck at once; '
            'a line of the old form on a page not yet reached is text, not a '
            'card, until it is converted');

    // Give some cards a review history, under their OLD ids. (As on a real
    // first run: the upgrade is pending, so history under ids that are not in
    // the deck yet is kept, not tidied away.)
    app.debugSetCardUpgradePending(true);
    final nearBlocks = repo.readPage(nb, near1.id).blocks;
    final oldId = '${nearBlocks.first.id}:0'; // "Near1 Q?"
    app.study.gradeCard(oldId, Grade.good);
    final farBlock = repo.readPage(nb, far1.id).blocks.first;
    app.study.gradeCard('${farBlock.id}:1', Grade.easy); // "Far Q2?"
    final dueNear = app.study.cardState(oldId).dueAt;
    final dueFar = app.study.cardState('${farBlock.id}:1').dueAt;
    expect(dueNear, greaterThan(0));

    final untouched = textsOf(lookalikes.id);

    final r = await app.upgradeCardsInNotebook(nb);
    expect(r.deferred, isFalse);
    expect(r.pages, 3, reason: 'near 1, near 2 and far 1 (open is skipped)');
    expect(r.cards, 6);

    // The same cards, nothing lost and nothing made twice. (The line inside a
    // code fence is code and is left as code.)
    expect(faces(), before);
    expect(app.study.deck().length, before.length);

    // No legacy card lines left on the pages that were upgraded.
    for (final id in [near1.id, near2.id, far1.id]) {
      expect(textsOf(id), isNot(contains('?[')), reason: id);
    }

    // The schedules came with the cards.
    final nearNow =
        app.study.deck().firstWhere((c) => c.front == 'Near1 Q?');
    expect(nearNow.atomId, isNotNull);
    expect(app.study.cardState(nearNow.id).dueAt, dueNear);
    final farNow = app.study.deck().firstWhere((c) => c.front == 'Far Q2?');
    expect(app.study.cardState(farNow.id).dueAt, dueFar);

    // And what was never a card is exactly what it was.
    expect(textsOf(lookalikes.id), untouched);
  });

  test('the page you are on is upgraded the moment you open it', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await app.selectPage(open.id);
    final t = app.blocks.single.content['text'] as String;
    expect(t, isNot(contains('?[')));
    expect(t, startsWith('Intro.\n!['));
    expect(app.study.deck().where((c) => c.pageId == open.id).length, 2);
  });

  test('running it again does nothing, and a second device would agree', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final first = await app.upgradeCardsInNotebook(nb);
    expect(first.cards, greaterThan(0));
    final snapshot = {for (final p in [near1, near2, far1]) p.id: textsOf(p.id)};
    final second = await app.upgradeCardsInNotebook(nb);
    expect(second.cards, 0);
    expect({for (final p in [near1, near2, far1]) p.id: textsOf(p.id)},
        snapshot);
  });

  test('the section you are in is done before the others', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    // Far 1 (section B) is listed FIRST; with section A open, Near 1 and Near 2
    // must still come ahead of it.
    await app.selectPage(open.id); // section A
    final order = app.debugConversionOrder([far1.id, near2.id, near1.id]);
    expect(order, [near1.id, near2.id, far1.id]);

    // And with section B open, the other way round.
    await app.selectPage(far1.id);
    expect(app.debugConversionOrder([near1.id, far1.id, near2.id]),
        [far1.id, near1.id, near2.id]);
  });

  test('every page is reported as it is done', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final seen = <int>[];
    await app.upgradeCardsInNotebook(nb, onProgress: (d, t) => seen.add(d));
    expect(seen, isNotEmpty);
    expect(seen.last, seen.length);
  });

  test('a notebook that can only be read is left alone', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    app.debugMarkReadOnly(nb);
    final before = textsOf(near1.id);
    final r = await app.upgradeCardsInNotebook(nb);
    expect(r.cards, 0);
    expect(textsOf(near1.id), before);
  });

  test('review schedules are not tidied away while cards are mid-upgrade',
      () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await app.selectPage(open.id);
    app.study.deck(); // sees the whole notebook once
    final block = repo.readPage(nb, near1.id).blocks.first;
    final ghost = '${block.id}:99'; // a card that is not in the deck
    // Grading re-tidies; pending means the ghost must survive it.
    app.debugSetCardUpgradePending(true);
    app.study.gradeCard(ghost, Grade.good);
    app.study.gradeCard('${block.id}:0', Grade.good);
    expect(app.study.cardState(ghost).dueAt, greaterThan(0),
        reason: 'not removed while the upgrade is unfinished');
    app.debugSetCardUpgradePending(false);
    app.study.gradeCard('${block.id}:0', Grade.hard);
    expect(app.study.cardState(ghost).dueAt, 0,
        reason: 'and tidied as before once it is finished');
  });
}
