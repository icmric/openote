// A lead's notes, marks and result are kept in the member's Feedback notebook, one page for each handed-in page, and
// read back as they were written. They are never written into the member's own page.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/model/feedback_records.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';

import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  test('notes and marks are stored, read back, and a mark replaces the last',
      () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    AppState.syncLogEnabled = false;
    final tmp = Directory.systemTemp.createTempSync('onote_feedback_');
    final repo = await Repository.openAt(tmp);
    addTearDown(() {
      AppState.syncLogEnabled = true;
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    final nb = (await repo.createNotebook('Feedback')).id;
    final app = AppState(repo)
      ..notebookId = nb
      ..spellCheckEnabled = false;
    app.reloadNodes();
    addTearDown(app.cancelPendingSave);

    expect(app.feedbackOf(nb, 'p1').notes, isEmpty);
    final note = FeedbackNote(
        id: 'n1',
        kind: 'note',
        page: 'p1',
        anchor: const FeedbackAnchor('block', block: 'b1'),
        by: 'kim',
        at: 5,
        text: 'Show the unit.');
    expect(app.saveFeedback(nb, 'p1', notes: [note]), isTrue);
    expect(app.markQuestion(nb, 'p1', 1, FeedbackMark.full('b1', 4)), isTrue);
    expect(app.markQuestion(nb, 'p1', 1, FeedbackMark.half('b1', 4)), isTrue);
    expect(app.markQuestion(nb, 'p1', 1, FeedbackMark.none('b2', 2)), isTrue);

    final got = app.feedbackOf(nb, 'p1');
    expect(got.notes.single.text, 'Show the unit.');
    expect(got.notes.single.anchor.block, 'b1');
    expect(got.results.single.total, (got: 2.0, of: 6.0));
    // Another page has its own feedback.
    expect(app.feedbackOf(nb, 'p2').notes, isEmpty);
    // A note can be taken out again.
    app.saveFeedback(nb, 'p1', removeNotes: ['n1']);
    expect(app.feedbackOf(nb, 'p1').notes, isEmpty);
    expect(app.feedbackOf(nb, 'p1').results, hasLength(1));
  });

  test('marks wait in the drafts until Send, and a new mark is a new draft',
      () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    AppState.syncLogEnabled = false;
    final tmp = Directory.systemTemp.createTempSync('onote_marking_');
    final repo = await Repository.openAt(tmp);
    addTearDown(() {
      AppState.syncLogEnabled = true;
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    final work = (await repo.createNotebook('Work')).id;
    final drafts = (await repo.createNotebook('Drafts')).id;
    final feedback = (await repo.createNotebook('Feedback')).id;
    final app = AppState(repo)
      ..notebookId = work
      ..spellCheckEnabled = false;
    app.reloadNodes();
    addTearDown(app.cancelPendingSave);
    app.debugPurpose(drafts, 'drafts');
    app.debugPurpose(feedback, 'feedback');
    expect(app.notebooks.map((n) => n.id), [work]);

    final section = repo.loadNodes(work).firstWhere((n) => n.kind == NodeKind.section);
    final page = app.importNode(work, TreeNode(kind: NodeKind.page, parentId: section.id, title: 'Lab', position: 'a1'));
    final q = Block(type: BlockType.text, x: 0, y: 0, w: 300, content: {'text': 'Q1'})..worth = 4;
    app.importPage(work, page.id, [q], PageProps());
    app.debugMarking(MarkingTarget(nb: work, page: page.id, handIn: 1, drafts: drafts, feedback: feedback));

    expect(app.markingQuestions().single.id, q.id);
    expect(app.markingGive(q.id, 3, 4), isTrue);
    // Nothing the member can read yet.
    expect(app.feedbackOf(feedback, page.id).results, isEmpty);
    expect(app.markingSent(), isFalse);

    expect(app.markingSend(), isTrue);
    expect(app.feedbackOf(feedback, page.id).results.single.sent, isTrue);
    expect(app.feedbackOf(feedback, page.id).results.single.total, (got: 3.0, of: 4.0));
    expect(app.markingSent(), isTrue);

    // Changing a mark makes a new draft; what the member holds stays until it is sent.
    app.markingGive(q.id, 4, 4);
    expect(app.markingSent(), isFalse);
    expect(app.feedbackOf(feedback, page.id).results.single.total.got, 3.0);
    expect(app.markingSend(), isTrue);
    expect(app.feedbackOf(feedback, page.id).results.single.total.got, 4.0);
  });

  test('notes, suggestions, a decision, and Use this', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    AppState.syncLogEnabled = false;
    final tmp = Directory.systemTemp.createTempSync('onote_notes_');
    final repo = await Repository.openAt(tmp);
    addTearDown(() {
      AppState.syncLogEnabled = true;
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    final work = (await repo.createNotebook('Work')).id;
    final drafts = (await repo.createNotebook('Drafts')).id;
    final feedback = (await repo.createNotebook('Feedback')).id;
    final app = AppState(repo)
      ..notebookId = work
      ..spellCheckEnabled = false;
    app.reloadNodes();
    addTearDown(app.cancelPendingSave);
    final section = repo.loadNodes(work).firstWhere((n) => n.kind == NodeKind.section);
    final page = app.importNode(work, TreeNode(kind: NodeKind.page, parentId: section.id, title: 'Plan', position: 'a1'));
    final box = Block(type: BlockType.text, x: 0, y: 0, w: 300, content: {'text': 'We will start in teh spring.'});
    app.importPage(work, page.id, [box], PageProps());
    await app.selectPage(page.id);
    app.debugMarking(MarkingTarget(nb: work, page: page.id, handIn: 1, drafts: drafts, feedback: feedback));

    app.selectedBlockId = box.id;
    expect(app.feedbackAddNote('Say when.'), isTrue);
    expect(app.feedbackAddNote('Spelling.', words: 'teh', instead: 'the'), isTrue);
    expect(app.markingDecide(FeedbackDecision.changesNeeded), isTrue);
    final notes = app.feedbackOf(drafts, page.id).notes;
    expect(notes.map((n) => n.kind), ['note', 'suggest']);
    // A note with no words is about the whole box; one with words is not.
    expect(app.notedWholeBox(page.id, box.id), isTrue);
    expect(app.notedWholeBox(page.id, 'nope'), isFalse);
    expect(app.notedWholeBox(null, box.id), isFalse);
    expect(app.markingDraft()!.decision, FeedbackDecision.changesNeeded);

    // Nothing reaches the member until Send, and Send carries notes and the decision.
    expect(app.feedbackOf(feedback, page.id).notes, isEmpty);
    expect(app.markingSend(), isTrue);
    expect(app.feedbackOf(feedback, page.id).notes, hasLength(2));
    expect(app.feedbackOf(feedback, page.id).latest!.decision, FeedbackDecision.changesNeeded);

    // The member takes the suggestion as their own edit; the lead then reads Used.
    final suggest = notes.last;
    expect(app.suggestionUsed(work, suggest), isFalse);
    expect(app.feedbackUse(suggest), isTrue);
    app.cancelPendingSave();
    await app.flushSave();
    expect(app.suggestionUsed(work, suggest), isTrue);
    expect(app.blocks.single.content['text'], 'We will start in the spring.');
  });
}
