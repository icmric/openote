import 'package:flutter_test/flutter_test.dart';
import 'package:openote/editor/case_toggle.dart';

String? run(String t, [int? s, int? e]) =>
    changeCase(t, s ?? 0, e ?? t.length)?.text;

void main() {
  group('changeCase', () {
    test('mixed text goes up, then down, then up', () {
      var t = 'Hello World';
      t = run(t)!;
      expect(t, 'HELLO WORLD');
      t = run(t)!;
      expect(t, 'hello world');
      t = run(t)!;
      expect(t, 'HELLO WORLD');
    });

    test('only the range changes', () {
      expect(run('one two three', 4, 7), 'one TWO three');
    });

    test('digits and symbols alone change nothing', () {
      expect(changeCase('123 !?', 0, 6), isNull);
    });

    test('other alphabets', () {
      expect(run('élève ñandú'), 'ÉLÈVE ÑANDÚ');
      expect(run('привет'), 'ПРИВЕТ');
      expect(run('ΑΒΓ'), 'αβγ');
      expect(changeCase('你好', 0, 2), isNull);
    });

    test('a letter that would become two is left alone, length is kept', () {
      final r = run('straße')!;
      expect(r, 'STRAßE');
      expect(r.length, 'straße'.length);
    });

    test('bold, italic and strike markers stay; their words change', () {
      expect(run('a **bold** and *it* ~~x~~'), 'A **BOLD** AND *IT* ~~X~~');
    });

    test('colour codes are not words', () {
      expect(run('{{#e53935 red}} text'), '{{#e53935 RED}} TEXT');
      expect(run('{{=f7e27a mark}}'), '{{=f7e27a MARK}}');
    });

    test('a nested colour inside bold keeps its code', () {
      expect(run('**{{#abcdef word}}**'), '**{{#abcdef WORD}}**');
    });

    test('link addresses, wiki titles, urls, code and maths stay', () {
      expect(run('see [the page](https://Example.com/Path) now'),
          'SEE [THE PAGE](https://Example.com/Path) NOW');
      expect(run('go [[My Page]] now'), 'GO [[My Page]] NOW');
      expect(run('at https://Example.com/Ab ok'), 'AT https://Example.com/Ab OK');
      expect(run('use `someCode` here'), 'USE `someCode` HERE');
      expect(run(r'with $x_{ab}$ eq'), r'WITH $x_{ab}$ EQ');
    });

    test('a table reference keeps its id', () {
      expect(run('x ![table](onote://atom/AbC123) y'),
          'X ![table](onote://atom/AbC123) Y');
    });

    test('the tick of a task line keeps its case', () {
      expect(run('- [x] done'), '- [x] DONE');
    });

    test('lines are handled one by one', () {
      expect(run('ab\ncd'), 'AB\nCD');
      expect(run('a **b**\n[[Pg]] c'), 'A **B**\n[[Pg]] C');
    });

    test('a range that starts inside a run still protects it', () {
      const t = 'x [lnk](https://a.com/Bb) y';
      expect(changeCase(t, 10, 20), isNull); // inside the address
    });
  });

  group('wordAt', () {
    test('finds the word the caret is in or against', () {
      expect(wordAt('one two', 5), (4, 7));
      expect(wordAt('one two', 3), (0, 3));
      expect(wordAt('one  two', 4), isNull);
      expect(wordAt('', 0), isNull);
    });
  });
}
