// The stored shapes of feedback: kept forgiving, so a later build can add to them without breaking this one.
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/model/feedback_records.dart';

void main() {
  test('a note round-trips, and keeps what it does not know', () {
    final json = {
      'v': 1,
      'id': 'n1',
      'kind': 'suggest',
      'page': 'p1',
      'anchor': {
        'type': 'text',
        'block': 'b1',
        'from': 12,
        'to': 16,
        'quote': '3 Hz',
        'later': {'x': 1},
      },
      'by': 'ms-okoro',
      'at': 1000,
      'replace': '30 Hz',
      'colour': 'later-build',
    };
    final note = FeedbackNote.fromJson(json)!;
    expect(note.kind, 'suggest');
    expect(note.anchor.quote, '3 Hz');
    expect(note.replace, '30 Hz');
    expect(note.toJson(), json);
  });

  test('an anchor of a kind from a later build is kept, not refused', () {
    final note = FeedbackNote.fromJson({
      'id': 'n2',
      'page': 'p1',
      'anchor': {
        'type': 'region',
        'rect': [1, 2, 3, 4],
      },
    })!;
    expect(note.anchor.type, 'region');
    expect(note.anchor.toJson()['rect'], [1, 2, 3, 4]);
    expect(FeedbackNote.fromJson({'page': 'p1'}), isNull);
    expect(FeedbackNote.fromJson('nonsense'), isNull);
  });

  test('marks: full, half and none, and a custom number', () {
    expect(FeedbackMark.full('q1', 3).got, 3);
    expect(FeedbackMark.half('q1', 3).got, 1.5);
    expect(FeedbackMark.none('q1', 3).got, 0);
    expect(
      FeedbackMark.fromJson({'block': 'q1', 'got': 2.5, 'of': 4})!.got,
      2.5,
    );
    expect(FeedbackMark.fromJson({'block': 'q1', 'got': -1, 'of': 4}), isNull);
    expect(FeedbackMark.fromJson({'got': 1, 'of': 4}), isNull);
  });

  test('the total adds up, and a question marked twice counts once', () {
    final r = FeedbackResult(
      page: 'p1',
      handIn: 1,
      marks: [
        FeedbackMark.none('q1', 3),
        FeedbackMark.full('q2', 2),
        FeedbackMark.full('q1', 3),
        const FeedbackMark('q3', 3, 4),
      ],
    );
    expect(r.total.got, 8);
    expect(r.total.of, 9);
  });

  test('a result round-trips, and a decision from a later build is kept', () {
    final json = {
      'v': 1,
      'page': 'p1',
      'handIn': 2,
      'marks': [
        {'block': 'q1', 'got': 2.0, 'of': 3.0},
      ],
      'decision': 'changes_needed',
      'sent': true,
      'extra': 5,
    };
    final r = FeedbackResult.fromJson(json)!;
    expect(r.decision, FeedbackDecision.changesNeeded);
    expect(r.sent, isTrue);
    expect(r.toJson(), json);
    final later = FeedbackResult.fromJson({
      'page': 'p1',
      'decision': 'escalated',
    })!;
    expect(later.decision, FeedbackDecision.other);
    expect(later.toJson()['decision'], 'escalated');
    expect(FeedbackResult.fromJson({'page': 'p1'})!.decision, isNull);
  });
}
