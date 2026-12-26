// What changed on a page after it was handed in: only content counts, and inside text only the words that moved.
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/model/handin_diff.dart';

Map<String, dynamic> text(
  String id,
  String t, {
  double x = 0,
  double w = 300,
}) => {
  'id': id,
  'type': 'text',
  'x': x,
  'y': 0,
  'w': w,
  'content': {'text': t},
};

void main() {
  test('nothing changed, or only a box moved or resized: no change', () {
    final a = [text('b1', 'Frequency is 3 Hz')];
    expect(
      diffHandIn(a, [text('b1', 'Frequency is 3 Hz', x: 90, w: 500)]),
      isEmpty,
    );
  });

  test('words added inside a box: only the new words', () {
    final before = 'The waves are squashed together.';
    final after = 'The waves are squashed together and the pitch rises.';
    final d = diffHandIn([text('b1', before)], [text('b1', after)]);
    expect(d.single.kind, HandInChangeKind.edited);
    expect(d.single.removedFrom, isEmpty);
    final added = d.single.addedIn.single;
    expect(after.substring(added.start, added.end), ' and the pitch rises');
  });

  test('text edited in the middle: what was taken out, and what is new', () {
    final before = 'Frequency = 12 / 0.4 = 3 Hz';
    final after = 'Frequency = 12 / 0.4 = 30 Hz';
    final d = diffHandIn([text('b1', before)], [text('b1', after)]).single;
    expect(
      before.substring(d.removedFrom.single.start, d.removedFrom.single.end),
      '3',
    );
    expect(after.substring(d.addedIn.single.start, d.addedIn.single.end), '30');
  });

  test('a new box, a box taken out, and a box with other content', () {
    final before = [
      text('b1', 'one'),
      text('b2', 'two'),
      {
        'id': 'b3',
        'type': 'ink',
        'content': {
          'strokes': ['s1'],
        },
      },
    ];
    final now = [
      text('b1', 'one'),
      text('n1', 'new'),
      {
        'id': 'b3',
        'type': 'ink',
        'content': {
          'strokes': ['s1', 's2'],
        },
      },
    ];
    final d = diffHandIn(before, now);
    expect(d.map((c) => [c.kind, c.blockId]).toList(), [
      [HandInChangeKind.added, 'n1'],
      [HandInChangeKind.edited, 'b3'],
      [HandInChangeKind.removed, 'b2'],
    ]);
    // A box that is not text has no words to point at.
    expect(d[1].addedIn, isEmpty);
  });

  test('the ranges always point at the text they came from', () {
    final before = 'a b c d e f';
    final after = 'a x c d y z f';
    final d = diffText(before, after);
    // Every piece outside the ranges is the same text, in the same order.
    String keep(String s, List<EditRange> r) {
      final out = StringBuffer();
      var at = 0;
      for (final x in r) {
        out.write(s.substring(at, x.start));
        at = x.end;
      }
      out.write(s.substring(at));
      return out.toString();
    }

    expect(keep(before, d.removed), keep(after, d.added));
  });
}
