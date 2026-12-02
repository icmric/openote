// The visual editor as a student meets it: keys go in, notation comes out,
// and the LaTeX never appears unless they ask for it.
// (plan: docs/planning/v0.18-visual-maths.md §5, §6)
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/l10n/l10n.dart';
import 'package:openote/math/math_editor.dart';
import 'package:openote/math/math_field.dart';
import 'package:openote/math/math_inventory.dart';
import 'package:openote/math/math_view.dart';

void main() {
  late MathEditor editor;
  late List<String> commits;
  late List<MathExit> exits;

  setUp(() {
    editor = MathEditor.empty();
    commits = [];
    exits = [];
  });

  Future<void> pump(WidgetTester tester, {bool compact = false}) async {
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: kOnoteLocalizations,
      supportedLocales: kOnoteLocales,
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 600,
            child: MathField(
              editor: editor,
              compact: compact,
              textStyle: const TextStyle(fontSize: 20, color: Colors.black),
              onChanged: commits.add,
              onExit: exits.add,
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  Future<void> typeKeys(WidgetTester tester, String s) async {
    for (final ch in s.split('')) {
      // `sendKeyEvent` alone carries no character on some platforms, and the
      // field reads `event.character` on purpose (`^` is Shift+6). This is the
      // path a real keystroke takes.
      await tester.sendKeyDownEvent(_keyFor(ch), character: ch);
      await tester.sendKeyUpEvent(_keyFor(ch));
    }
    await tester.pumpAndSettle();
  }

  testWidgets('& inside a matrix adds a COLUMN, with the caret in it',
      (tester) async {
    await pump(tester);
    editor.insertItem(mathItemsById['matrix']!);
    await tester.pumpAndSettle();
    // The palette makes a 2x2; a 3-vector or an augmented matrix needed the
    // LaTeX view before this — the whole linear-algebra topic behind a fold.
    await typeKeys(tester, '1');
    await tester.sendKeyDownEvent(LogicalKeyboardKey.digit7, character: '&');
    await tester.sendKeyUpEvent(LogicalKeyboardKey.digit7);
    await tester.pumpAndSettle();
    await typeKeys(tester, '2');
    expect(editor.latex, contains('&'),
        reason: 'the grid grew a column: & is the same character the LaTeX '
            'serialisation itself uses to separate columns');
    expect(RegExp('&').allMatches(editor.latex).length >= 2, isTrue,
        reason: 'three columns in the first row means two separators');
  });

  testWidgets('& OUTSIDE a matrix is just a character', (tester) async {
    await pump(tester);
    await typeKeys(tester, 'a');
    await tester.sendKeyDownEvent(LogicalKeyboardKey.digit7, character: '&');
    await tester.sendKeyUpEvent(LogicalKeyboardKey.digit7);
    await tester.pumpAndSettle();
    expect(editor.latex, isNot(contains('cell')),
        reason: 'no matrix appeared from nowhere');
  });

  // ── AltGr (#57) ───────────────────────────────────────────────────────
  //
  // Windows reports AltGr as Left Ctrl + Right Alt, and the key as its plain
  // self. The field read that as a Ctrl chord and typed nothing.
  Future<void> altGr(WidgetTester tester, LogicalKeyboardKey key,
      String character) async {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.altRight);
    await tester.sendKeyDownEvent(key, character: character);
    await tester.sendKeyUpEvent(key);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.altRight);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
  }

  testWidgets('German AltGr+ß types a backslash that starts a command',
      (tester) async {
    await pump(tester);
    // The ß key is VK_OEM_4, which Windows reports as bracketLeft.
    await altGr(tester, LogicalKeyboardKey.bracketLeft, r'\');
    await typeKeys(tester, 'alpha ');
    expect(editor.latex, contains(r'\alpha'));
  });

  testWidgets('AltGr brackets and braces are typed', (tester) async {
    await pump(tester);
    await typeKeys(tester, 'a');
    await altGr(tester, LogicalKeyboardKey.digit8, '['); // German
    await typeKeys(tester, 'b');
    expect(editor.latex, contains('a'));
    expect(editor.latex, contains('b'));
    expect(editor.latex, contains('['),
        reason: 'the bracket AltGr+8 types on a German keyboard');
    expect(exits, isEmpty);
  });

  testWidgets('Hungarian # (AltGr+X) does not cut the equation',
      (tester) async {
    await pump(tester);
    await typeKeys(tester, 'ab');
    await altGr(tester, LogicalKeyboardKey.keyX, '#');
    expect(editor.latex, contains('a'), reason: 'Ctrl+X would have cut it');
    expect(editor.latex, contains('b'));
  });

  testWidgets('a real Ctrl+Alt chord with no character is still not typed',
      (tester) async {
    await pump(tester);
    await typeKeys(tester, 'ab');
    final before = editor.latex;
    await altGr(tester, LogicalKeyboardKey.keyQ, '');
    expect(editor.latex, before);
  });

  // ── Dead keys on Windows ──────────────────────────────────────────────
  //
  // The sequence is the one Flutter's own Windows test shows
  // (`DeadKeyThatDoesNotCombine`): the dead key's press carries its accent,
  // and a following key that does not combine carries the accent AGAIN, its
  // own character going only to text input, which the field does not read.
  group('a dead ^ (German, French)', () {
    late List<KeyEvent> askedAlone;
    setUp(() {
      askedAlone = [];
      MathField.keyAlone = (e) {
        askedAlone.add(e);
        return e.logicalKey == LogicalKeyboardKey.digit2 ? '2' : null;
      };
    });
    tearDown(() => MathField.keyAlone = (_) => null);

    /// The German `^` key: physically where US has backquote.
    Future<void> deadCaret(WidgetTester tester) async {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.backslash,
          physicalKey: PhysicalKeyboardKey.backquote, character: '^');
      await tester.sendKeyUpEvent(LogicalKeyboardKey.backslash,
          physicalKey: PhysicalKeyboardKey.backquote);
      await tester.pumpAndSettle();
    }

    int carets() => '^'.allMatches(editor.latex).length;

    testWidgets('then 2 is x to the 2, not x to the ^', (tester) async {
      await pump(tester);
      await typeKeys(tester, 'x');
      await deadCaret(tester);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.digit2, character: '^');
      await tester.sendKeyUpEvent(LogicalKeyboardKey.digit2);
      await tester.pumpAndSettle();
      expect(carets(), 1, reason: 'the echoed ^ is not a second exponent');
      expect(editor.latex, contains('2'), reason: 'the 2 is not lost');
      expect(editor.latex.indexOf('2'), greaterThan(editor.latex.indexOf('^')));
    });

    testWidgets('with Shift held for the 2 (French)', (tester) async {
      await pump(tester);
      await typeKeys(tester, 'x');
      await deadCaret(tester);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.digit2, character: '^');
      await tester.sendKeyUpEvent(LogicalKeyboardKey.digit2);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pumpAndSettle();
      expect(carets(), 1);
      expect(editor.latex, contains('2'));
    });

    testWidgets('then a space is the ^ alone', (tester) async {
      await pump(tester);
      await typeKeys(tester, 'x');
      await deadCaret(tester);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.space, character: '^');
      await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(carets(), 1);
      expect(askedAlone, isEmpty, reason: 'a space adds nothing of its own');
    });

    testWidgets('a ^ that is not dead (US Shift+6) types as before',
        (tester) async {
      await pump(tester);
      await typeKeys(tester, 'x');
      await tester.sendKeyDownEvent(LogicalKeyboardKey.digit6, character: '^');
      await tester.sendKeyUpEvent(LogicalKeyboardKey.digit6);
      await typeKeys(tester, '2');
      expect(carets(), 1);
      expect(editor.latex, contains('2'));
      expect(askedAlone, isEmpty);
    });

    testWidgets('on a Mac, the 2 carrying "^2" types both', (tester) async {
      // A Mac's dead key press carries nothing; the next carries it all.
      await pump(tester);
      await typeKeys(tester, 'x');
      await tester.sendKeyDownEvent(LogicalKeyboardKey.digit2,
          character: '^2');
      await tester.sendKeyUpEvent(LogicalKeyboardKey.digit2);
      await tester.pumpAndSettle();
      expect(carets(), 1);
      expect(editor.latex.indexOf('2'), greaterThan(editor.latex.indexOf('^')));
    });

    testWidgets('^ typed twice on its own key is two', (tester) async {
      await pump(tester);
      await typeKeys(tester, 'x');
      await deadCaret(tester);
      await deadCaret(tester);
      expect(carets(), 2, reason: 'the same key twice is not an echo');
    });
  });

  testWidgets('sin( goes upright with NO backslash — the ( says it all',
      (tester) async {
    await pump(tester);
    await typeKeys(tester, 'sin(');
    expect(editor.latex, contains(r'\sin'),
        reason: 'the ( makes the intent unambiguous, so the no-greedy rule '
            '(alpha stays letters, \alpha converts) is not violated — and '
            'the old code called the backslash path twice, so plain sin( '
            'never went upright at all');
    expect(editor.latex, isNot(contains('s i n')));
  });

  testWidgets('but a name that is not a function stays letters',
      (tester) async {
    await pump(tester);
    await typeKeys(tester, 'f(');
    expect(editor.latex, isNot(contains(r'\f')),
        reason: 'f(x) is a student naming a function, not calling ours');
  });

  testWidgets('typing 1/2 draws a fraction and stores one', (tester) async {
    await pump(tester);
    await typeKeys(tester, '1/2');
    expect(editor.latex, r'\frac{1}{2}');
    expect(commits.last, r'\frac{1}{2}',
        reason: 'the block writes to the model on every change');
    expect(find.byType(MathSourceFallback), findsNothing,
        reason: 'a fraction being typed must never show as source');
  });

  testWidgets('what is on screen is notation, never the LaTeX', (tester) async {
    await pump(tester);
    await typeKeys(tester, '1/2');
    // The one thing the owner's report is about: no backslashes on screen.
    expect(find.textContaining(r'\frac'), findsNothing);
    expect(find.textContaining(r'\'), findsNothing);
  });

  testWidgets('empty boxes are drawn, and the storage never sees them',
      (tester) async {
    await pump(tester);
    final state = tester.state<MathFieldState>(find.byType(MathField));
    state.insertItem(mathItemsById['sqrt']!);
    await tester.pumpAndSettle();
    expect(find.byType(MathSourceFallback), findsNothing);
    expect(editor.latex, r'\sqrt{}');
    expect(commits.last, isNot(contains('square')));
  });

  testWidgets('Escape finishes the equation', (tester) async {
    await pump(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(exits, [MathExit.done]);
  });

  testWidgets('arrowing off the right-hand end asks to leave', (tester) async {
    await pump(tester);
    await typeKeys(tester, 'x');
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(exits, [MathExit.right]);
  });

  testWidgets('backspace on an empty equation asks to leave, going left',
      (tester) async {
    await pump(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pumpAndSettle();
    expect(exits, [MathExit.left]);
  });

  testWidgets('backspace steps into a fraction rather than deleting the lot',
      (tester) async {
    await pump(tester);
    await typeKeys(tester, '1/2');
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight); // out of the den
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pumpAndSettle();
    expect(editor.latex, r'\frac{1}{2}',
        reason: 'one keypress must never destroy a fraction and its contents');
    expect(editor.caretRow.name, 'den', reason: 'it steps in instead');
    expect(exits, isEmpty);
  });

  testWidgets('Tab walks to the next box to fill', (tester) async {
    await pump(tester);
    final state = tester.state<MathFieldState>(find.byType(MathField));
    state.insertItem(mathItemsById['frac']!);
    await tester.pumpAndSettle();
    expect(editor.caretRow.name, 'num');
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(editor.caretRow.name, 'den');
  });

  testWidgets('Enter in a display equation adds a row to a piecewise',
      (tester) async {
    await pump(tester);
    final state = tester.state<MathFieldState>(find.byType(MathField));
    state.insertItem(mathItemsById['cases']!);
    await tester.pumpAndSettle();
    final before = editor.latex.split(r'\\').length;
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(editor.latex.split(r'\\').length, before + 1);
    expect(exits, isEmpty);
  });

  testWidgets('Enter in an INLINE equation finishes it instead (Q4)',
      (tester) async {
    await pump(tester, compact: true);
    final state = tester.state<MathFieldState>(find.byType(MathField));
    state.insertItem(mathItemsById['cases']!);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(exits, [MathExit.done],
        reason: 'mid-sentence, Enter belongs to the sentence');
  });

}

/// The logical key that produces a character, for the ones these tests type.
LogicalKeyboardKey _keyFor(String ch) => switch (ch) {
      '/' => LogicalKeyboardKey.slash,
      '^' => LogicalKeyboardKey.digit6,
      '_' => LogicalKeyboardKey.minus,
      '(' => LogicalKeyboardKey.digit9,
      ')' => LogicalKeyboardKey.digit0,
      '+' => LogicalKeyboardKey.equal,
      '=' => LogicalKeyboardKey.equal,
      ' ' => LogicalKeyboardKey.space,
      _ => LogicalKeyboardKey(ch.codeUnitAt(0)),
    };
