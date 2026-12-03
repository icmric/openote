// Batch 6, cluster 7: maths work that must not grow without bound on the UI
// thread (#75, #97).
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/math/evaluate.dart';
import 'package:openote/math/math_linear_projection.dart';
import 'package:openote/math/math_parse.dart';

void main() {
  group('nCr and nPr are closed-form (#75)', () {
    test('small values are exact', () {
      expect(evaluateLinear('nCr(5,2)').display, '10');
      expect(evaluateLinear('nPr(5,2)').display, '20');
      expect(evaluateLinear('nCr(10,0)').display, '1');
      expect(evaluateLinear('nCr(52,5)').display, '2598960');
    });

    test('a huge r returns at once, not after a trillion steps', () {
      final sw = Stopwatch()..start();
      final c = evaluateLinear('nCr(1000000000000,100000000000)');
      final p = evaluateLinear('nPr(1000000000000,100000000000)');
      final sym = evaluateLinear('nCr(1000000000000,999999999999)');
      sw.stop();
      expect(sw.elapsedMilliseconds, lessThan(500));
      // Too big for a double is infinity (as 171! already is), never a hang.
      expect(c.display, '∞');
      expect(p.display, '∞');
      // n choose n-1 is n, through the smaller side.
      expect(sym.value, 1e12);
    });
  });

  group('exponent projection visits each node once (#97)', () {
    test('a 12-deep tower projects in a number of steps linear in depth', () {
      var tex = 'x';
      for (var i = 0; i < 12; i++) {
        tex = 'x^{$tex}';
      }
      final parsed = parseLatex(tex);
      expect(parsed.supported, isTrue);
      linearProjectionNodeVisits = 0;
      rowToLinear(parsed.root!);
      // Linear: a small constant per level. Before the fix this was 3^12.
      expect(linearProjectionNodeVisits, lessThan(12 * 12));
      expect(
          rowToLinear(parsed.root!).replaceAll(' ', ''),
          startsWith('(x)^('));
    });
  });
}
