// Decimal commas (owner, Dec 2026): *"We could probably just accept both
// f(2.5,3) and f(2,5;3) … Would need to then reject f(2,5;) then too since its
// not correct."*
//
// No language setting decides it. A comma between digits is a decimal, and a
// list of values is parted by `,`, or by `;` when its decimals have commas.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/l10n/l10n.dart';
import 'package:openote/math/evaluate.dart';
import 'package:openote/math/math_editor.dart';
import 'package:openote/math/math_linear_projection.dart';
import 'package:openote/math/math_problem.dart';
import 'package:openote/math/math_tree.dart';

String answerOf(String linear) => evaluateLinear(linear).display;

MathEditor typed(String chars, [MathEditor? into]) {
  final e = into ?? MathEditor.empty();
  for (final ch in chars.split('')) {
    e.insertChar(ch);
  }
  return e;
}

void main() {
  group('a decimal comma is a decimal', () {
    test('on its own, in sums and in a function', () {
      expect(answerOf('2,5'), '2.5');
      expect(answerOf('2,5+1'), '3.5');
      expect(answerOf('2,5*2'), '5');
      expect(answerOf('sqrt(6,25)'), '2.5');
      expect(answerOf('0,125*8'), '1');
      expect(answerOf('1,5e3'), '1500');
    });

    test('and the result says the working used one', () {
      expect(evaluateLinear('2,5+1').decimalComma, isTrue);
      expect(evaluateLinear('2.5+1').decimalComma, isFalse);
    });

    test('a graph reads it too', () {
      expect(compileFunction('2,5x').at!(2), 5);
    });

    test('a space after the comma is not a decimal', () {
      expect(evaluateLinear('2, 5').isOk, isFalse);
      expect(evaluateLinear('2,').isOk, isFalse);
    });

    test('one mark per number: thousands groups are not read', () {
      expect(evaluateLinear('1,000,000').isOk, isFalse);
      expect(evaluateLinear('1.000,5').isOk, isFalse);
      expect(evaluateLinear('1,2.5').isOk, isFalse);
    });
  });

  group('1,000 is not guessed at', () {
    test('it could be a thousand or one, so it asks', () {
      final r = evaluateLinear('1,000+1');
      expect(r.isOk, isFalse);
      expect(r.error, MathProblem.commaGroup.code(['1,000', '1000', '1.000']));
      final en = lookupL(const Locale('en'));
      expect(mathProblemIn(en, r.error!),
          'Is 1,000 1000 or 1.000? Write the one you mean.');
      for (final code in ['de', 'es', 'fr', 'it', 'pt', 'zh']) {
        final said = mathProblemIn(lookupL(Locale(code)), r.error!);
        expect(said, contains('1,000'), reason: code);
        expect(said, contains('1.000'), reason: code);
      }
    });

    test('but not when nothing else could be meant', () {
      expect(answerOf('0,125'), '0.125', reason: 'no thousands start with 0');
      expect(answerOf('2,50'), '2.5', reason: 'two digits is not a group');
      expect(answerOf('1,0005'), '1.0005', reason: 'four digits is not either');
      expect(answerOf('max(1,000; 2)'), '2', reason: 'the ; has said so');
    });
  });

  group('a list of values: , or ;', () {
    test('with points, commas part the values, as before', () {
      expect(answerOf('max(2.5,3)'), '3');
      expect(answerOf('max(2,5)'), '5', reason: 'no ;, so two values');
      expect(answerOf('max(2,5,3)'), '5', reason: 'and three here');
      expect(answerOf('gcd(12,18)'), '6');
    });

    test('with decimal commas, a ; parts them', () {
      expect(answerOf('max(2,5;3)'), '3');
      expect(answerOf('max(2,5; 3)'), '3');
      expect(answerOf('max(3,5;2;1,25)'), '3.5');
      expect(answerOf('min(2,5;3)'), '2.5');
      expect(answerOf('nCr(5;2)'), '10');
      expect(evaluateLinear('max(2,5;3)').decimalComma, isTrue);
    });

    test('and a ; list that is not finished is not an answer', () {
      expect(evaluateLinear('max(2,5;)').isOk, isFalse);
      expect(evaluateLinear('max(;3)').isOk, isFalse);
      expect(evaluateLinear('max(2.5,3;4)').isOk, isFalse,
          reason: 'one list, two ways of parting it');
    });

    test('a ; inside a call inside the list belongs to that call', () {
      expect(answerOf('max(min(1,5;2), 1)'), '1.5');
    });

    test('a ; anywhere else is not maths', () {
      expect(evaluateLinear('2;3').isOk, isFalse);
      expect(evaluateLinear('sin(2;3)').isOk, isFalse);
    });
  });

  group('in the equation editor', () {
    test('a decimal comma in a box keeps the box count over a save', () {
      final e = MathEditor.open(r'\mathrm{max}\left( 2,5;3\right) ')!;
      expect(e.root.children.single, isA<MCall>());
      final call = e.root.children.single as MCall;
      expect(call.args, hasLength(2));
      expect(call.separator, ';');
      expect(e.latex, r'\mathrm{max}\left( 2{,}5;3\right) ',
          reason: 'the decimal comma is braced so it draws tight');
      expect(MathEditor.open(e.latex)!.latex, e.latex, reason: 'stable');
      expect(rowToLinear(e.root), 'max(2,5;3)');
      expect(evaluateLinear(rowToLinear(e.root)).display, '3');
    });

    test('without one, it is written with a comma, as before', () {
      final e = MathEditor.open(r'\mathrm{max}\left( 2,3\right) ')!;
      expect((e.root.children.single as MCall).separator, ',');
      expect(e.latex, r'\mathrm{max}\left( 2,3\right) ');
    });

    test('the answer is written the way the working was', () {
      final e = typed('2,5+1= ');
      final answer = e.root.children.whereType<MAnswer>().single;
      expect(rowToTex(answer.content, kStoreCtx), '3{,}5');
      expect(e.answerPlainText(answer), '3,5', reason: 'copied as shown');

      final p = typed('2.5+1= ');
      final point = p.root.children.whereType<MAnswer>().single;
      expect(rowToTex(point.content, kStoreCtx), '3.5');
    });

    test('a comma answer survives a reopen and the re-work after an edit', () {
      final e = typed('2,5+1= ');
      final reopened = MathEditor.open(e.latex)!;
      reopened.recoverAnswerPrecision();
      expect(reopened.refreshAnswers(), isFalse,
          reason: 'already right, so nothing is rewritten');
      final answer = reopened.root.children.whereType<MAnswer>().single;
      expect(rowToTex(answer.content, kStoreCtx), '3{,}5');
    });

    test('a comma that is not between digits is spaced as before', () {
      expect(MathEditor.open('a,b')!.latex, 'a,b');
      expect(MathEditor.open('2,5')!.latex, '2{,}5');
      expect(rowToLinear(MathEditor.open('2{,}5')!.root), '2,5');
    });
  });

  // Owner: a Chinese input method in Chinese mode types full-width marks.
  group('Chinese punctuation in an equation', () {
    test('each full-width mark is the mark on the key', () {
      expect(MathEditor.halfWidth('（'), '(');
      expect(MathEditor.halfWidth('）'), ')');
      expect(MathEditor.halfWidth('＋'), '+');
      expect(MathEditor.halfWidth('＝'), '=');
      expect(MathEditor.halfWidth('，'), ',');
      expect(MathEditor.halfWidth('；'), ';');
      expect(MathEditor.halfWidth('３'), '3');
      expect(MathEditor.halfWidth('。'), '.');
      expect(MathEditor.halfWidth('、'), String.fromCharCode(92));
      expect(MathEditor.halfWidth('　'), ' ');
      expect(MathEditor.halfWidth('x'), 'x');
      expect(MathEditor.halfWidth('数'), '数', reason: 'a word is a word');
    });

    test('typed in full width, it still works out', () {
      final e = typed('３＋４＝　');
      final answer = e.root.children.whereType<MAnswer>().single;
      expect(rowToTex(answer.content, kStoreCtx), '7');
      final m = typed('max（２，５；３）＝　');
      expect(rowToTex(m.root.children.whereType<MAnswer>().single.content,
              kStoreCtx),
          '3');
    });
  });

  group('typing a call straight through', () {
    String typedLatex(String s) => typed(s).latex;

    test('a comma moves on to the next box, and ) leaves it', () {
      expect(typedLatex('gcd(12,18)= '),
          r'\mathrm{gcd}\left( 12,18\right) =\boxed{6}');
      expect(typedLatex('max(2.5,3)= '),
          r'\mathrm{max}\left( 2.5,3\right) =\boxed{3}');
    });

    test('a ; after it says that comma was a decimal comma', () {
      expect(typedLatex('max(2,5;3)= '),
          r'\mathrm{max}\left( 2{,}5;3\right) =\boxed{3}');
      expect(typedLatex('max(1,5;2,5)= '),
          r'\mathrm{max}\left( 1{,}5;2{,}5\right) =\boxed{2{,}5}');
      expect(typedLatex('max(2,5;3)+1= '),
          r'\mathrm{max}\left( 2{,}5;3\right) +1=\boxed{4}');
    });

    test('a ; on its own moves on too', () {
      expect(typedLatex('max(2;3)= '),
          r'\mathrm{max}\left( 2,3\right) =\boxed{3}');
    });

    test('without a ;, two values', () {
      expect(typedLatex('max(2,5)= '),
          r'\mathrm{max}\left( 2,5\right) =\boxed{5}');
    });
  });
}
