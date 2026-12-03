// One lexer decides where code starts and ends, and every reader agrees with it.
//
// The same corpus of fenced-code shapes is run through each place that reads
// Markdown. A line `inN` in a case is code; `outN` is prose. A reader passes
// when it treats exactly those lines as code. Before md_lex.dart each reader
// had its own idea (backticks only, any fence line toggling, a closer with
// text after it) and no two agreed on the awkward shapes.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/markdown/md_blocks.dart';
import 'package:openote/markdown/md_cards.dart';
import 'package:openote/markdown/md_lex.dart';
import 'package:openote/markdown/md_to_html.dart';
import 'package:openote/editor/wrap_selection.dart';
import 'package:openote/model/block_metrics.dart';
import 'package:openote/model/card_upgrade.dart';
import 'package:openote/model/models.dart';
import 'package:openote/update/app_update.dart';

class _Case {
  const _Case(this.name, this.lines, this.code);
  final String name;
  final List<String> lines;

  /// The sentinel lines that are code.
  final Set<String> code;
}

const _corpus = <_Case>[
  _Case('plain backtick fence', ['out1', '```js', 'in1', '```', 'out2'], {'in1'}),
  _Case('tilde fence', ['out1', '~~~', 'in1', '~~~', 'out2'], {'in1'}),
  _Case('longer outer fence holds a shorter one',
      ['````', 'in1', '```', 'in2', '````', 'out1'], {'in1', 'in2'}),
  _Case('backticks inside a tilde fence',
      ['~~~', 'in1', '```', 'in2', '~~~', 'out1'], {'in1', 'in2'}),
  _Case('tildes inside a backtick fence',
      ['```', 'in1', '~~~', 'in2', '```', 'out1'], {'in1', 'in2'}),
  _Case('an unclosed fence runs to the end',
      ['out1', '```', 'in1', 'in2'], {'in1', 'in2'}),
  _Case('a backtick in the info string is not a fence',
      ['``` a`b', 'out1', '```', 'in1'], {'in1'}),
  _Case('a closer with text after it is not a closer',
      ['```', 'in1', '``` not a closer', 'in2', '```', 'out1'], {'in1', 'in2'}),
  _Case('a shorter closer does not close',
      ['````', 'in1', '```', 'in2', '````', 'out1'], {'in1', 'in2'}),
  _Case('a fence indented up to three spaces',
      ['  ```', 'in1', '  ```', 'out1'], {'in1'}),
  _Case('four spaces is indented code, not a fence',
      ['    ```', 'out1', 'out2'], <String>{}),
  _Case('two fences in a row',
      ['```', 'in1', '```', 'out1', '~~~', 'in2', '~~~'], {'in1', 'in2'}),
  _Case('a longer closer closes', ['```', 'in1', '`````', 'out1'], {'in1'}),
  _Case('a different character does not close',
      ['```', 'in1', '~~~', 'in2', '```', 'out1'], {'in1', 'in2'}),
];

// Each reader, as a function from a case's lines to the sentinels it treated
// as code. Sentinels are made distinct by the case, so a reader may drop or
// move lines and still be compared.
final _readers = <String, Set<String> Function(_Case)>{
  'the lexer itself': (c) {
    final mask = fencedLines(c.lines);
    return {
      for (var i = 0; i < c.lines.length; i++)
        if (mask[i] && _isSentinel(c.lines[i])) c.lines[i]
    };
  },
  'markdownToBlocks (import)': (c) {
    final blocks = markdownToBlocks(c.lines.join('\n'), madeIn: 't');
    return {
      for (final b in blocks)
        if (b.type == BlockType.code)
          for (final l in (b.content['source'] as String).split('\n'))
            if (_isSentinel(l)) l
    };
  },
  'atomizeDetailsCards (a card in code is a sample)': (c) {
    final text = [
      for (final l in c.lines)
        _isSentinel(l) ? cardToMarkdown(l, 'answer') : l
    ].join('\n');
    var n = 0;
    final r = atomizeDetailsCards(text, madeIn: 't', atomId: () => 'a${n++}');
    final asCards = {for (final a in r.atoms) a.content['front'] as String};
    return {
      for (final l in c.lines)
        if (_isSentinel(l) && !asCards.contains(l)) l
    };
  },
  'findLegacyCards (#100)': (c) {
    final text = [
      for (final l in c.lines) _isSentinel(l) ? '?[$l](answer)' : l
    ].join('\n');
    final found = findLegacyCards(text).cards.map((x) => x.front).toSet();
    return {
      for (final l in c.lines)
        if (_isSentinel(l) && !found.contains(l)) l
    };
  },
  'markdownToHtml (clipboard)': (c) {
    final html = markdownToHtml(c.lines.join('\n\n'));
    final inPre = RegExp(r'<pre><code>(.*?)</code></pre>', dotAll: true)
        .allMatches(html)
        .map((m) => m.group(1)!)
        .join('\n');
    return {
      for (final l in c.lines)
        if (_isSentinel(l) && inPre.contains(l)) l
    };
  },
};

bool _isSentinel(String l) => RegExp(r'^(in|out)\d$').hasMatch(l);

void main() {
  for (final entry in _readers.entries) {
    group(entry.key, () {
      for (final c in _corpus) {
        test(c.name, () {
          expect(entry.value(c), c.code);
        });
      }
    });
  }

  group('openFence and closesFence', () {
    test('what a fence line says', () {
      final f = openFence('  ```python title="x"')!;
      expect((f.char, f.length, f.info), ('`', 3, 'python title="x"'));
      expect(openFence('~~~~')!.length, 4);
      expect(openFence('``'), isNull);
      expect(openFence('    ```'), isNull);
      expect(openFence('``` a`b'), isNull);
      expect(openFence('~~~ a`b'), isNotNull,
          reason: 'only a backtick fence bans backticks in its info');
    });

    test('a closer is the same character, long enough, nothing after', () {
      final f = openFence('````')!;
      expect(closesFence('````', f), isTrue);
      expect(closesFence('`````  ', f), isTrue);
      expect(closesFence('```', f), isFalse);
      expect(closesFence('~~~~', f), isFalse);
      expect(closesFence('```` x', f), isFalse);
      expect(closesFence('    ````', f), isFalse);
    });

    test('splitFences covers every line, in order', () {
      final lines = ['a', '```', 'b', '```', 'c', '~~~', 'd'];
      final spans = splitFences(lines);
      expect([for (final s in spans) (s.start, s.end, s.fenced, s.closed)], [
        (0, 1, false, false),
        (1, 4, true, true),
        (4, 5, false, false),
        (5, 7, true, false),
      ]);
    });
  });

  group('startsNewBlock', () {
    test('the lines that end a paragraph or a table', () {
      for (final l in [
        '# h', '## h', '###### h', '> q', '---', '* * *', '- x', '+ x',
        '1. x', '2) x', '```', '~~~js',
      ]) {
        expect(startsNewBlock(l), isTrue, reason: l);
      }
      for (final l in ['text', 'a | b', '#nospace', '-x', '1.x', '']) {
        expect(startsNewBlock(l), isFalse, reason: l);
      }
    });
  });

  group('the other readers, which cannot be probed by sentinel', () {
    test('Enter on a bare fence opens one, unless a longer one is still open',
        () {
      const f = WrapSelectionFormatter();
      TextEditingValue enter(String before) {
        final old = TextEditingValue(
            text: before, selection: TextSelection.collapsed(offset: before.length));
        final typed = TextEditingValue(
            text: '$before\n', selection: TextSelection.collapsed(offset: before.length + 1));
        return f.formatEditUpdate(old, typed);
      }

      expect(enter('```').text, '```\n\n```', reason: 'a plain opener closes');
      expect(enter('a\n```js').text, 'a\n```js\n\n```');
      // Inside a `~~~` fence a bare ``` line is just code.
      expect(enter('~~~\n```').text, '~~~\n```\n');
      // Inside a longer fence the same.
      expect(enter('````\n```').text, '````\n```\n');
      // After a closed fence a new one opens again.
      expect(enter('```\nx\n```\n```').text, '```\nx\n```\n```\n\n```');
    });

    test('release notes keep a code block\'s line breaks, whatever the fence',
        () {
      const raw = 'Some prose that\ncontinues here.\n\n'
          '~~~\nline one\nline two\n```\nline three\n~~~\n\nAfter\nthe code.';
      final out = tidyReleaseNotes(raw).split('\n');
      expect(out, containsAll(['line one', 'line two', '```', 'line three']));
      expect(out, contains('Some prose that continues here.'));
      expect(out, contains('After the code.'));
    });

    test('the height estimate counts a longer fence as one code panel', () {
      Block b(String text) => Block(
          type: BlockType.text,
          x: 0,
          y: 0,
          w: 400,
          content: {'text': text, 'autoWidth': false});
      final nested = estimateBlockHeight(b('````\na\n```\nb\n````'));
      final plain = estimateBlockHeight(b('```\na\nb\nc\n```'));
      expect(nested, plain,
          reason: 'three code lines and two fence lines either way');
    });
  });
}
