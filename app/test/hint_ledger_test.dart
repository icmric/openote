// When a hint may be shown: the first time, once more after ten in a row, then
// never, and never again once its button was used.
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/state/hint_ledger.dart';

void main() {
  late Map<String, Object?> store;
  HintLedger make() => HintLedger(
      read: (k) => store[k], write: (k, v) => store[k] = v);

  setUp(() => store = {});

  /// One automatic capital, taken back.
  bool undoOne(HintLedger l, [String h = 'h']) {
    l.chance(h);
    return l.taken(h);
  }

  test('shown the first time', () {
    final l = make();
    expect(undoOne(l), isTrue);
    expect(l.shown('h'), 1);
  });

  test('then once more after ten undos in a row, and then never', () {
    final l = make();
    expect(undoOne(l), isTrue);
    for (var i = 0; i < kRepeatAfter - 1; i++) {
      expect(undoOne(l), isFalse, reason: 'undo ${i + 1} after the hint');
    }
    expect(undoOne(l), isTrue, reason: 'the tenth');
    for (var i = 0; i < 50; i++) {
      expect(undoOne(l), isFalse);
    }
    expect(l.shown('h'), 2);
  });

  test('a fix that is kept breaks the run', () {
    final l = make();
    undoOne(l);
    for (var i = 0; i < kRepeatAfter - 1; i++) {
      undoOne(l);
    }
    // Nine undone, then one left alone, then the run starts again.
    l.chance('h');
    l.chance('h');
    for (var i = 0; i < kRepeatAfter - 1; i++) {
      expect(undoOne(l), isFalse);
    }
    expect(undoOne(l), isTrue);
  });

  test('using the button ends it', () {
    final l = make();
    undoOne(l);
    l.answered('h');
    for (var i = 0; i < 30; i++) {
      expect(undoOne(l), isFalse);
    }
  });

  test('the count survives a restart; the run does not', () {
    var l = make();
    undoOne(l);
    for (var i = 0; i < 5; i++) {
      undoOne(l);
    }
    l = make();
    expect(l.shown('h'), 1);
    for (var i = 0; i < kRepeatAfter - 1; i++) {
      expect(undoOne(l), isFalse);
    }
    expect(undoOne(l), isTrue);
  });

  test('hints are counted apart', () {
    final l = make();
    expect(undoOne(l, 'a'), isTrue);
    expect(undoOne(l, 'b'), isTrue);
  });

  test('garbage in the settings is ignored', () {
    store['hintsShown'] = {'h': 'x', 3: 1, 'g': -2};
    final l = make();
    expect(l.shown('h'), 0);
    expect(l.shown('g'), 0);
  });
}
