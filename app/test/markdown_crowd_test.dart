import 'dart:math';

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openote/markdown/md_render.dart';
import 'package:openote/markdown/md_syntax.dart';

/// Anyone who can write in a shared notebook can put a line in it made of
/// nothing but openers. Each opener used to be read on to the end of the line
/// looking for its closer, so forty thousand characters kept the app busy for
/// minutes every time the page was drawn, counted or searched. A line past
/// [kLongLine] is now read by a quick pattern and a second look that together
/// give what the ordinary pattern gives for any run however long, with the
/// work on one hostile line counted; every other line is read by the same
/// pattern as before.
void main() {
  const crowds = {
    'colour': '{{#112233 ',
    'highlight': '{{=112233 ',
    'wiki link': '[[',
    'italic': '*a ',
    'bold': '**a ',
    'bold italic': '***a ',
    'underscore': ' __a',
    'bold then italic': '*a **b ',
    'mixed': '[[**{{#112233 ~~*',
  };
  for (final e in crowds.entries) {
    test('${e.key} openers without closers are read in a moment', () {
      final text = e.value * (80000 ~/ e.value.length);
      final sw = Stopwatch()..start();
      inlineSpans(text, const TextStyle(), false);
      expect(sw.elapsedMilliseconds, lessThan(8000));
    });
  }

  test('a line up to the limit is read by the very same pattern as ever', () {
    final line = '**${'a' * 2900}**';
    expect(mdInlineRe.allMatches(line).single.group(0), line);
    expect(mdInlineRe.allMatches('$line\n$line').length, 2);
  });

  // The long-line pattern and the ordinary one must give the same answer for
  // everything a person writes: runs that are closed, of any kind, nested,
  // long, in a paragraph of thousands of characters.
  test('long lines made of closed runs are read as they always were', () {
    final rnd = Random(7);
    const words = ['alpha', 'beta', 'gamma', 'delta', 'epsilon', 'the', 'of', 'and', 'note', 'x2', 'Über', '日本語'];
    String text(int n) {
      final b = StringBuffer();
      while (b.length < n) {
        b.write('${words[rnd.nextInt(words.length)]} ');
      }
      return b.toString().trimRight();
    }

    String run(int len) {
      final kind = rnd.nextInt(14);
      final t = text(len);
      return switch (kind) {
        0 => '**$t**',
        1 => '*$t*',
        2 => '***$t***',
        3 => '__${t}__',
        4 => '_${t}_',
        5 => '~~$t~~',
        6 => '==$t==',
        7 => '++$t++',
        8 => '`$t`',
        9 => '{{#C63838 $t}}',
        10 => '{{=F7E27A $t}}',
        11 => '**$t *${text(20)}*${text(10)}**',
        12 => '{{=F7E27A ${text(30)} {{#C63838 ${text(40)}}} ${text(10)}}}',
        _ => '[[${text(30)}|id${rnd.nextInt(99)}]]',
      };
    }

    var total = 0;
    for (var round = 0; round < 60; round++) {
      final b = StringBuffer();
      while (b.length < 3500 + rnd.nextInt(9000)) {
        b.write(text(20 + rnd.nextInt(300)));
        b.write(' ');
        // Mostly short runs, now and then one of a paragraph's length and
        // beyond what the quick pattern looks as far as.
        b.write(run(rnd.nextInt(6) == 0 ? 300 + rnd.nextInt(5000) : 5 + rnd.nextInt(150)));
        b.write(' ');
      }
      final line = b.toString();
      final usual = [for (final m in usualInlineRe.allMatches(line)) (m.start, m.end)];
      final read = [for (final m in mdInlineRe.allMatches(line)) (m.start, m.end)];
      expect(read, usual, reason: 'round $round');
      total += usual.length;
    }
    expect(total, greaterThan(100));
  });

  // A paragraph (or a whole page pasted or imported as one line) that is one
  // run from end to end is shown as that run, whatever its length.
  for (final n in [5000, 20000, 100000]) {
    for (final open in const {
      'colour': ['{{#C63838 ', '}}'],
      'highlight': ['{{=F7E27A ', '}}'],
      'bold': ['**', '**'],
      'italic': ['*', '*'],
      'strike': ['~~', '~~'],
    }.entries) {
      test('a line of $n characters that is all ${open.key} is one run', () {
        final body = ('word ' * (n ~/ 5)).trimRight();
        final line = '${open.value[0]}$body${open.value[1]}';
        final sw = Stopwatch()..start();
        final read = [for (final m in mdInlineRe.allMatches(line)) (m.start, m.end)];
        final usual = [for (final m in usualInlineRe.allMatches(line)) (m.start, m.end)];
        expect(read, usual);
        expect(read, [(0, line.length)]);
        expect(sw.elapsedMilliseconds, lessThan(8000));
      });
    }
  }

  test('a long paragraph with a few stray markers keeps its closed runs', () {
    final para = '${'plain text here ' * 400}a * b ${'more plain ' * 300}**bold ${'inside ' * 400}** and a_b_c ${'tail ' * 200}{{#112233 ${'coloured ' * 300}end}}';
    final usual = [for (final m in usualInlineRe.allMatches(para)) (m.start, m.end)];
    expect([for (final m in mdInlineRe.allMatches(para)) (m.start, m.end)], usual);
    expect(usual, isNotEmpty);
  });
}
