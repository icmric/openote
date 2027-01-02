import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openote/markdown/md_render.dart';
import 'package:openote/markdown/md_syntax.dart';

/// Anyone who can write in a shared notebook can put a paragraph in it made of
/// nothing but openers. Each opener used to be read on to the end of the line
/// looking for its closer, so forty thousand characters kept the app busy for
/// minutes every time the page was drawn, counted or searched.
void main() {
  const crowds = {
    'colour': '{{#112233 ',
    'highlight': '{{=112233 ',
    'wiki link': '[[',
    'italic': '*a ',
    'bold': '**a ',
    'bold italic': '***a ',
    'underscore': ' __a',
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

  test('runs of the usual length are still read', () {
    String only(String t) {
      final m = mdInlineRe.allMatches(t).toList();
      expect(m, hasLength(1), reason: t.length.toString());
      expect(m.single.group(0), t);
      return classifyInline(m.single).kind.name;
    }

    expect(only('**${'a' * 1900}**'), 'bold');
    expect(only('*${'a' * 1900}*'), 'italic');
    expect(only('{{#112233 ${'a' * 390}}}'), 'colour');
    expect(only('[[${'a' * 250}|${'b' * 40}]]'), 'wikiLink');
    expect(only('{{=FFEE00 {{#112233 ${'a' * 90}}} tail}}'), 'highlightColour');
  });
}
