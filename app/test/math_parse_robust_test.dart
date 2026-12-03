// The maths parser reads whatever LaTeX it is handed and never throws (#77),
// and a `{…}` group only ever becomes the base of a script in the row it sits
// in (#76).
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/math/math_parse.dart';
import 'package:openote/math/math_tree.dart';

final _bs = String.fromCharCode(92);

String _tex(String src) {
  final r = parseLatex(src);
  expect(r.supported, isTrue, reason: src);
  return rowToTex(r.root!, const MathTexCtx());
}

void main() {
  group('#77 a half-typed equation never throws', () {
    final corpus = <String>[
      r'\frac{1}{2}+\sqrt[3]{8}',
      r'\left( \frac{a}{b} \right)^{2}',
      r'\begin{pmatrix}1&2\\3&4\end{pmatrix}',
      r'x_{i}^{2}\cdot\mathrm{gcd}\left( 1,2\right)',
      r'\int_{0}^{1}\sin x\,dx',
      r'\left\{ \frac{1}{2} \right\}',
      r'\frac{{123}}{a+2^3}',
    ];
    for (final src in corpus) {
      test('every prefix of $src', () {
        for (var n = 0; n <= src.length; n++) {
          final prefix = src.substring(0, n);
          expect(() => parseLatex(prefix), returnsNormally, reason: '"$prefix"');
          expect(() => parseLatex('$prefix$_bs'), returnsNormally,
              reason: '"$prefix\\"');
        }
      });
    }

    test('a backslash at the very end of a row or group', () {
      for (final src in [
        '{$_bs',
        '\\left( $_bs',
        '\\begin{matrix}1$_bs',
        '^$_bs',
        '\\frac{$_bs',
      ]) {
        expect(() => parseLatex(src), returnsNormally, reason: src);
      }
    });
  });

  group('#76 a group marker belongs to its row', () {
    test(r'\frac{{123}}{a+2^3}: the exponent is on the 2 alone', () {
      final tex = _tex(r'\frac{{123}}{a+2^3}');
      expect(tex, isNot(contains('{a+2}^')));
      expect(tex, contains('a+'));
    });

    test('a group in one cell does not leak into the next', () {
      final tex = _tex(r'\begin{pmatrix}{12}&a+2^3\end{pmatrix}');
      expect(tex, isNot(contains('{a+2}^')));
    });

    test('a group still is the base of the script right after it', () {
      expect(_tex(r'{16}^{2}'), contains('16'));
      expect(_tex(r'{16}^{2}'), isNot(contains('{1}6')));
    });
  });
}
