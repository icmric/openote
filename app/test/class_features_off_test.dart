// Class features are parked for launch (Eric, 27 Dec 2026), so releases ship with `Features.classes` off. Off, nothing of
// them is offered and nothing starts, but nothing already on the device is changed or hidden: the data is still
// there, and turning the switch back on shows it again.
import 'dart:io';
import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/features.dart';
import 'package:openote/l10n/l10n.dart';
import 'package:openote/model/feedback_records.dart';
import 'package:openote/onenote/class_notebook.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/ui/new_notebook_dialog.dart';

import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());
  setUp(() => Features.classes = false);
  tearDown(() => Features.classes = true);

  test('the Class layout is not offered, the others are', () {
    final l = lookupL(const Locale('en'));
    expect(builtInLayouts(l).map((x) => x.id), ['blank', 'project']);
    Features.classes = true;
    expect(builtInLayouts(l).map((x) => x.id), ['blank', 'class', 'project']);
  });

  test('nothing starts and nothing is shown, and the stored feedback is still there', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    AppState.syncLogEnabled = false;
    final tmp = Directory.systemTemp.createTempSync('onote_classes_off_');
    final repo = await Repository.openAt(tmp);
    addTearDown(() {
      AppState.syncLogEnabled = true;
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    final fb = (await repo.createNotebook('Feedback')).id;
    final app = AppState(repo)
      ..notebookId = fb
      ..spellCheckEnabled = false;
    app.reloadNodes();
    addTearDown(app.cancelPendingSave);
    app.debugPurpose(fb, 'feedback');
    expect(
        app.saveFeedback(fb, 'p1', notes: [
          FeedbackNote(
              id: 'n1',
              kind: 'note',
              page: 'p1',
              anchor: const FeedbackAnchor('block', block: 'b1'),
              by: 'kim',
              at: 5,
              text: 'Show the unit.')
        ]),
        isTrue,
        reason: 'stored while it was on');

    // Off: the page shows no feedback, a hand-in is not offered, nothing is collected, marking does not open.
    expect(app.feedbackShown('p1').notes, isEmpty);
    expect(app.handoutOfPage('p1'), isNull);
    expect(await app.collectHandouts(), 0);
    expect(app.classShapeOf(fb), isNull);
    // And the records are exactly as they were.
    expect(app.feedbackOf(fb, 'p1').notes.single.text, 'Show the unit.');

    // On again: it is all back.
    Features.classes = true;
    expect(app.feedbackShown('p1').notes.single.text, 'Show the unit.');
  });

  test('a OneNote class notebook is still recognised by shape; only the offer is parked', () {
    expect(detectClassNotebook(['Teacher Only', 'Content Library', 'Collaboration Space']), isNotNull);
  });
}
