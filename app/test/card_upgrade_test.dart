// Upgrading old one-line cards (`?[front](back)`) into card objects.
//
// The owner: *"I never want a user to lose content in their cards."* So these
// tests are written against the page of edge cases in his Testing! notebook
// ("Old flashcards: every edge case"), and every one asserts the same two
// things: what became a card is rebuilt, character for character, into the line
// it came from; and what did not become a card is the same text it was.

import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/model/card_upgrade.dart';
import 'package:openote/model/inline_atom.dart';
import 'package:openote/model/models.dart';

Block text(String t, {Map<String, dynamic> extra = const {}}) => Block(
      type: BlockType.text,
      x: 40,
      y: 120,
      w: 460,
      content: {'text': t, 'autoWidth': false, ...extra},
    );

int _n = 0;
String Function(LegacyCardLine) ids() => (_) => 'atom-${_n++}';

/// What the converted block's lines say when each card is written back out the
/// old way. Must equal the original lines (trimmed where a card was).
List<String> rebuilt(Block after) {
  final atoms = InlineAtom.allIn(after.content);
  return [
    for (final line in (after.content['text'] as String).split('\n'))
      () {
        final refs = InlineAtom.referencesIn(line);
        if (refs.length == 1 && atoms[refs.single.id]?.type == 'card') {
          final a = atoms[refs.single.id]!;
          return '?[${a.content['front']}](${a.content['back']})';
        }
        return line;
      }()
  ];
}

void expectLossless(Block before, CardUpgrade up) {
  final was = (before.content['text'] as String).split('\n');
  final now = rebuilt(up.block);
  expect(now.length, was.length, reason: 'the number of lines is unchanged');
  for (var i = 0; i < was.length; i++) {
    final isCard = findLegacyCards(before.content['text'] as String,
            taggedLines: {
              for (final t in (before.content['tags'] as List? ?? const []))
                (t as Map)['line'] as int
            })
        .cards
        .any((c) => c.line == i);
    expect(now[i], isCard ? was[i].trim() : was[i], reason: 'line $i');
  }
}

CardUpgrade? up(Block b) => upgradeLegacyCards(b, madeIn: '1.0.3', atomId: ids());

void main() {
  group('A: one-line cards that become cards', () {
    final cases = <String, List<String>>{
      'A1 simple': ['?[What is osmosis?](Diffusion of water across a membrane)'],
      'A2 every inline style': [
        '?[**Bold** and *italic* and ++underline++ and ~~strike~~](==highlighted== and `code`)'
      ],
      'A3 a colour span': ['?[{{#E53935 A red question}}](a {{#1E88E5 blue}} answer)'],
      'A4 emoji, CJK, accents, Greek': ['?[日本語 のテスト 🙂 « café » naïve](Ελληνικά 🎉 señor 你好)'],
      'A5 very long': [
        '?[${List.generate(8, (i) => 'Why does clause $i follow from the one before it?').join(' ')}]'
            '(${List.generate(8, (i) => 'Because step $i assumes the previous result.').join(' ')})'
      ],
      'A6 percent and ampersand': ['?[What is 100% of 8 & 4?](12)', '?[2 + 2 = ?](4)'],
      'A7 maths': [r'?[Derivative of $x^2$?]($2x$)', r'?[Integral of $x$?]($\frac{x^2}{2} + C$)'],
      'A8 indented, trailing spaces': ['    ?[Indented question](indented answer)    '],
      'A9 adjacent': ['?[First?](one)', '?[Second?](two)'],
      'A10 blank lines between': ['?[Alpha?](a)', '', '?[Beta?](b)', '', '', '?[Gamma?](c)'],
      'A11 between paragraphs': ['A sentence before.', '?[In the middle?](yes)', 'A sentence after.'],
      'A12 last line': ['Some text first.', '?[Last line?](the end)'],
      'A13 a URL': ['?[Where are the docs?](https://example.org/a_b?x=1&y=2#top)'],
      'A14 pipes, angle brackets, quotes': [
        '?[a | b < c > d "e" \'f\'](x \\| y <b>not bold</b>)'
      ],
      'A15 single characters and padding': ['?[a](b)', '?[   spaced out   ](   spaced answer   )'],
      'A16 backslashes, a literal \\n, tabs': [
        r'?[C:\Users\Eric\notes?](back\slash and a literal \n here)',
        '?[Tab\there](tab\tthere)'
      ],
      'A17 asterisks and underscores': ['?[What is 2 * 3 * 4?](24)', '?[Name snake_case_name](it is _private_)'],
      'A18 hash, equals, plus': ['?[What does #include do?](It pulls in a file == a+b)'],
      'A19 identical twice': ['?[Same?](same)', '?[Same?](same)'],
      'A20 3,000 characters': ['?[${'long ' * 300}](${'answer ' * 300})'],
    };
    cases.forEach((name, lines) {
      test(name, () {
        final b = text(lines.join('\n'));
        final r = up(b);
        expect(r, isNotNull, reason: name);
        final expected = lines.where((l) => l.trim().startsWith('?[')).length;
        expect(r!.converted, expected);
        expectLossless(b, r);
        // The old schedule is addressed by line, the new one by atom.
        expect(r.moves.length, expected);
        for (final m in r.moves) {
          expect(m.oldId, startsWith('${b.id}:'));
          expect(m.newId, startsWith('${b.id}:atom-'));
        }
      });
    });
  });

  group('B: look-alikes are left exactly as they are', () {
    final cases = <String, List<String>>{
      'B1 a ) in the answer': ['?[Derivative of x squared](f(x) = 2x)'],
      'B2 a ] in the front': ['?[What does array[0] return?](the first item)'],
      'B3 empty sides': ['?[](no front)', '?[no back]()', '?[]()', '?[   ](   )'],
      'B4 text after': ['?[Question?](answer) and then more words'],
      'B5 text before': ['Remember this: ?[Question?](answer)'],
      'B6 bullet, number, quote, heading, task': [
        '- ?[bullet](card)', '1. ?[numbered](card)', '> ?[quoted](card)',
        '# ?[heading](card)', '- [ ] ?[task](card)'
      ],
      'B7 wrong shapes': ['?(question)[answer]', '? [spaced](card)', '!?[bang](card)', r'\?[escaped](card)'],
      'B8 a picture and a link': [
        '![a picture](sha256:0000000000000000000000000000000000000000000000000000000000000000)',
        '[a link](https://example.org)'
      ],
      'B9 a wiki link in the front': ['?[See [[Another page]]](the answer)'],
    };
    cases.forEach((name, lines) {
      test(name, () {
        final b = text(lines.join('\n'));
        expect(up(b), isNull, reason: 'nothing converted, block untouched');
        expect(findLegacyCards(lines.join('\n')).cards, isEmpty);
      });
    });

    test('B10 inside a fenced code block: left as code', () {
      final t = '```\n?[inside a fence](this is code, not a card)\n```';
      final b = text(t);
      expect(up(b), isNull);
      final found = findLegacyCards(t);
      expect(found.cards, isEmpty);
      expect(found.skipped.single.$2, LegacyCardSkip.inFence);
    });

    test('a card either side of a fence converts; the fence does not', () {
      const t = '?[before](one)\n```\n?[inside](code)\n```\n?[after](two)';
      final b = text(t);
      final r = up(b)!;
      expect(r.converted, 2);
      final lines = (r.block.content['text'] as String).split('\n');
      expect(lines[1], '```');
      expect(lines[2], '?[inside](code)');
      expect(lines[3], '```');
      expectLossless(b, r);
    });

    test('a shorter fence line inside a longer fence stays code (#100)', () {
      const t = '````md\n```\n?[inside](code)\n```\n````\n?[after](two)';
      final b = text(t);
      final r = up(b)!;
      expect(r.converted, 1, reason: 'only the line after the fence');
      final lines = (r.block.content['text'] as String).split('\n');
      expect(lines.sublist(0, 5), t.split('\n').sublist(0, 5));
      expect(findLegacyCards(t).skipped.single.$2, LegacyCardSkip.inFence);
    });

    test('a tilde fence is closed by tildes, not by backticks (#100)', () {
      const t = '~~~\n```\n?[inside](code)\n~~~\n?[after](two)';
      final found = findLegacyCards(t);
      expect(found.cards.map((c) => c.front), ['after']);
      expect(found.skipped.single.$2, LegacyCardSkip.inFence);
    });

    test('an unclosed fence protects everything after it', () {
      const t = '?[above](one)\n```\n?[below](two)';
      final r = up(text(t))!;
      expect(r.converted, 1);
      expect((r.block.content['text'] as String).split('\n').last,
          '?[below](two)');
    });
  });

  group('D: tagged lines', () {
    test('a tagged line is left, the card next to it converts, tags hold', () {
      const t = 'Define osmosis — water moving through a membrane\n'
          '?[Define diffusion?](particles spreading out)';
      final b = text(t, extra: {
        'tags': [
          {'kind': 'definition', 'line': 0}
        ]
      });
      final r = up(b)!;
      expect(r.converted, 1);
      expect((r.block.content['text'] as String).split('\n').first,
          'Define osmosis — water moving through a membrane');
      expect(r.block.content['tags'], b.content['tags']);
      expectLossless(b, r);
    });

    test('a card on a TAGGED line is not converted: the tag would be broken',
        () {
      const t = '?[Tagged card?](answer)';
      final b = text(t, extra: {
        'tags': [
          {'kind': 'question', 'line': 0}
        ]
      });
      expect(up(b), isNull);
    });

    test('D5: a card above a tagged line leaves the tag on the same line', () {
      const t = '?[Card above?](yes)\nWho wrote Hamlet? — Shakespeare';
      final b = text(t, extra: {
        'tags': [
          {'kind': 'definition', 'line': 1}
        ]
      });
      final r = up(b)!;
      expect(r.block.content['tags'], b.content['tags'],
          reason: 'one line replaced by one line: nothing below it moves');
      expect((r.block.content['text'] as String).split('\n')[1],
          'Who wrote Hamlet? — Shakespeare');
    });
  });

  group('E: mixed content keeps everything else', () {
    test('a table atom, a heading, a list and a fence survive untouched', () {
      const tid = '01a1f2ee-0000-7000-8000-000000000001';
      const t = '## Revision notes\n'
          '![update Openote to see the table](onote://atom/$tid)\n'
          '?[What is the capital of France?](Paris)\n'
          '```\nprint("?[not a card](code)")\n```\n'
          '- item one\n- item two';
      final b = text(t, extra: {
        'fontSize': 18,
        'someFutureKey': {'a': [1, 2, 3]},
        'atoms': {
          tid: {
            'id': tid,
            'type': 'table',
            'content': {
              'cells': [
                ['Country', 'Capital'],
                ['France', 'Paris']
              ]
            }
          }
        },
      });
      final r = up(b)!;
      expect(r.converted, 1);
      expect(r.block.content['fontSize'], 18);
      expect(r.block.content['someFutureKey'], {'a': [1, 2, 3]});
      expect(InlineAtom.allIn(r.block.content)[tid]!.content,
          InlineAtom.allIn(b.content)[tid]!.content);
      expect(InlineAtom.allIn(r.block.content).length, 2);
      expectLossless(b, r);
    });

    test('the box is the same box: id, place, size, order', () {
      final b = text('?[a](b)')
        ..z = 7
        ..x = 123.5
        ..y = 456.25
        ..w = 333;
      final r = up(b)!;
      expect(r.block.id, b.id);
      expect([r.block.x, r.block.y, r.block.w, r.block.z],
          [b.x, b.y, b.w, b.z]);
    });

    test('Windows line endings: the card converts and the CR stays', () {
      const t = 'one\r\n?[Q](A)\r\ntwo';
      final b = text(t);
      final r = up(b)!;
      final lines = (r.block.content['text'] as String).split('\n');
      expect(lines[0], 'one\r');
      expect(lines[1].endsWith('\r'), isTrue);
      expect(lines[2], 'two');
    });
  });

  group('the proof', () {
    test('a block that is not text, or has no cards, returns null', () {
      expect(up(Block(type: BlockType.code, x: 0, y: 0, w: 100, content: {
        'source': '?[a](b)'
      })), isNull);
      expect(up(text('nothing here')), isNull);
      expect(up(Block(type: BlockType.text, x: 0, y: 0, w: 100, content: {})),
          isNull);
      expect(
          up(Block(type: BlockType.text, x: 0, y: 0, w: 100, content: {
            'text': 42
          })),
          isNull);
    });

    test('an id that is already in use is refused, not overwritten', () {
      const taken = 'taken-id';
      final b = text('?[a](b)\n![x](onote://atom/$taken)', extra: {
        'atoms': {
          taken: {'id': taken, 'type': 'table', 'content': {'cells': [[]]}}
        }
      });
      expect(upgradeLegacyCards(b, madeIn: '1', atomId: (_) => taken), isNull);
      // the same id handed out twice is refused too
      final two = text('?[a](b)\n?[c](d)');
      expect(upgradeLegacyCards(two, madeIn: '1', atomId: (_) => 'same'), isNull);
    });

    test('it does not change the block it was given', () {
      final b = text('?[a](b)\n?[c](d)');
      final before = jsonEncode(b.toJson());
      up(b);
      expect(jsonEncode(b.toJson()), before);
    });

    test('running it again on the result does nothing', () {
      final r = up(text('?[a](b)'))!;
      expect(up(r.block), isNull);
    });
  });

  group('finds exactly the lines that were cards', () {
    test('how many cards each shape holds', () {
      // What the old reader used to count for these, written down: the
      // reader is gone, the shapes are not.
      final cases = <String, int>{
        '?[What is osmosis?](Diffusion)': 1,
        '?[a](b)\n?[c](d)': 2,
        'x\n?[**bold**](==hl==)\ny': 1,
        '    ?[indented](yes)  ': 1,
        '?[Tab\there](tab\tthere)': 1,
        '?[](no)\n?[no]()\n?[ok](fine)': 1,
        '?[f(x)](a)': 1,
      };
      for (final e in cases.entries) {
        expect(findLegacyCards(e.key).cards.length, e.value, reason: e.key);
      }
    });
  });

  group('ids worked out from the card', () {
    test('two devices upgrading the same block make the very same cards', () {
      const t = 'one\n?[Q1](A1)\ntwo\n?[Q2](A2)';
      Block make() => Block(
          id: 'block-1', type: BlockType.text, x: 0, y: 0, w: 400,
          content: {'text': t});
      final a = upgradeLegacyCards(make(), madeIn: '1.0.3')!;
      final b = upgradeLegacyCards(make(), madeIn: '1.0.3')!;
      expect(a.block.content['text'], b.block.content['text']);
      expect(jsonEncode(InlineAtom.allIn(a.block.content).keys.toList()),
          jsonEncode(InlineAtom.allIn(b.block.content).keys.toList()));
      expect([for (final m in a.moves) m.newId],
          [for (final m in b.moves) m.newId]);
    });

    test('a different card on the same line is a different id', () {
      Block of(String q) => Block(
          id: 'block-1', type: BlockType.text, x: 0, y: 0, w: 400,
          content: {'text': '?[$q](answer)'});
      final x = upgradeLegacyCards(of('first'), madeIn: '1')!;
      final y = upgradeLegacyCards(of('second'), madeIn: '1')!;
      expect(x.moves.single.newId, isNot(y.moves.single.newId),
          reason: 'it cannot inherit a deleted card\'s schedule');
    });

    test('the same text on two lines is two ids', () {
      final r = upgradeLegacyCards(
          Block(id: 'b', type: BlockType.text, x: 0, y: 0, w: 400, content: {
            'text': '?[same](same)\n?[same](same)'
          }),
          madeIn: '1')!;
      expect({for (final m in r.moves) m.newId}.length, 2);
    });

    test('an id is a legal atom id', () {
      final r = upgradeLegacyCards(text('?[a](b)'), madeIn: '1')!;
      final id = InlineAtom.allIn(r.block.content).keys.single;
      expect(RegExp(r'^[A-Za-z0-9_.\-]{1,64}$').hasMatch(id), isTrue, reason: id);
    });
  });

  group('stress', () {
    test('200 cards in one box: all converted, all distinct, all lossless', () {
      final lines = [
        for (var i = 1; i <= 200; i++)
          '?[Stress question number $i?](Stress answer number $i)'
      ];
      final b = text(lines.join('\n'));
      final r = up(b)!;
      expect(r.converted, 200);
      expect({for (final m in r.moves) m.newId}.length, 200);
      expectLossless(b, r);
    });

    test('three thousand random cards, built from awkward characters', () {
      final rnd = Random(20261119);
      const pool = 'abc XYZ 019 _*~=+#\$%&|<>"\'\t\\/:;,.!?{}'
          '日本語éñΩ🙂🎉';
      String word(int max, {String drop = ''}) {
        final n = 1 + rnd.nextInt(max);
        final sb = StringBuffer();
        for (var i = 0; i < n; i++) {
          final runes = pool.runes.toList();
          var c = String.fromCharCode(runes[rnd.nextInt(runes.length)]);
          if (drop.contains(c)) c = 'x';
          sb.write(c);
        }
        return sb.toString();
      }

      var made = 0;
      for (var k = 0; k < 300; k++) {
        final lines = <String>[];
        for (var i = 0; i < 10; i++) {
          // a front may not hold ] and a back may not hold ) — those never
          // were cards, and the next test covers them.
          final f = word(40, drop: '[]');
          final bk = word(60, drop: ')');
          lines.add('?[x$f](y$bk)');
        }
        final b = text(lines.join('\n'));
        final r = up(b);
        expect(r, isNotNull);
        made += r!.converted;
        expectLossless(b, r);
      }
      expect(made, 3000);
    });
  });
}
