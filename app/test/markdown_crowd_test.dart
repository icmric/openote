import 'dart:math';

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openote/markdown/md_render.dart';
import 'package:openote/markdown/md_syntax.dart';

/// Anyone who can write in a shared notebook can put a line in it made of
/// nothing but openers. Each opener used to be read on to the end of the line
/// looking for its closer, so forty thousand characters kept the app busy for
/// minutes every time the page was drawn, counted or searched. A line past
/// [kLongLine] is now read with a pattern that looks only so far for a closer;
/// every other line is read by the same pattern as before.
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
      final text = e.value * (40000 ~/ e.value.length);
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
      // A coloured run is looked for up to 1,000 characters, the rest to 3,000.
      final t = text(kind == 9 || kind == 10 ? min(len, 900) : len);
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

    for (var round = 0; round < 60; round++) {
      final b = StringBuffer();
      while (b.length < 3500 + rnd.nextInt(3000)) {
        b.write(text(20 + rnd.nextInt(300)));
        b.write(' ');
        // Mostly short runs, now and then one of a paragraph's length that is
        // still inside what the long-line pattern looks for.
        b.write(run(rnd.nextInt(8) == 0 ? 400 + rnd.nextInt(1000) : 5 + rnd.nextInt(150)));
        b.write(' ');
      }
      final line = b.toString();
      final usual = [for (final m in usualInlineRe.allMatches(line)) (m.start, m.end)];
      final bounded = [for (final m in boundedInlineRe.allMatches(line)) (m.start, m.end)];
      expect(bounded, usual, reason: 'round $round');
      expect(usual.length, greaterThan(2));
    }
  });
}
