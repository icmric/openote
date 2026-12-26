// A lead's notes, marks and result are kept in the member's Feedback notebook, one page for each handed-in page, and
// read back as they were written. They are never written into the member's own page.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/model/feedback_records.dart';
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
}
