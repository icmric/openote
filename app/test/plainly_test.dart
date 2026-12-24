import 'package:flutter_test/flutter_test.dart';
import 'package:openote/diagram/loose.dart';
import 'package:openote/model/page_stats.dart';

void main() {
  test('words from another app say what they said there', () {
    for (final s in [
      'a*b*c', '(w*d)/(h*l)', '**not bold**', '*args and **kwargs', '2 * 3 * 4', //
      'snake_case_name', '_private_ and __init__', 'x == y and y == z', 'a==b==c',
      'i++ and j++', '++i; ++j;', '~5 to ~10', '~~gone~~', 'x^2 + y^2', '^top^',
      r'$5 and $6', r'$x$ and $y$', r'$$x$$', '[[link]]', '{{#ff0000 red}}', '# not a heading',
      '- not a list', '1. not one either', '> said', '***', '====', '~/Documents ~/Downloads',
      'a**', '* and *', 'C++ and D++',
    ]) {
      final p = plainly(s);
      expect(unplain(plainTextOf(p)).trimRight(), s, reason: 'shown');
      expect(unplain(p), s, reason: 'kept');
    }
  });
}
