// A card, on its way into and out of Markdown.
//
// Markdown has no card, so one travels as a `<details>` block: the question is
// the summary, the answer is what is inside. The failure these tests hold off is
// the quiet one — a page of cards exported as a page with no cards, because a
// card block or a card inside a paragraph fell through a switch with no case.
//
// And the way back must never turn somebody else's collapsible section into a
// card, or lose a character of one of ours.
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/export/markdown_export.dart';
import 'package:openote/export/md_common.dart';
import 'package:openote/export/open_export.dart';
import 'package:openote/markdown/md_blocks.dart';
import 'package:openote/markdown/md_cards.dart';
import 'package:openote/model/card_upgrade.dart';
import 'package:openote/model/inline_atom.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';

class _NoopRepo implements Repository {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  group('writing one', () {
    test('a one-line question is the summary, the answer is the body', () {
      final md = cardToMarkdown('Capital of France?', 'Paris');
      expect(md, '''
<details class="onote-card">
<summary>Capital of France?</summary>

Paris

</details>''');
    });

    test('a question of several lines sits between blank lines', () {
      final md = cardToMarkdown('Simplify:\n\n\$x^2 \\cdot x^3\$', '\$x^5\$');
      expect(md, contains('<summary>\n\nSimplify:\n\n\$x^2 \\cdot x^3\$\n\n</summary>'));
    });

    test('an empty side is written, not dropped', () {
      expect(cardToMarkdown('', 'Only an answer'), contains('<summary></summary>'));
      expect(cardToMarkdown('Only a question', ''), contains('Only a question'));
    });

    test('a closing tag typed into a side cannot end the card early', () {
      final md = cardToMarkdown('What closes </summary>?', 'This: </details>');
      expect(md.split('</details>').length, 2, reason: 'one real closing tag');
      expect(md.split('</summary>').length, 2);
    });
  });

  group('reading one back', () {
    ({String text, List<InlineAtom> atoms}) read(String s) =>
        atomizeDetailsCards(s, madeIn: 'test', atomId: () => 'c1');

    test('what it wrote it reads, side for side', () {
      const f = 'Simplify:\n\n- one\n- two';
      const b = 'The answer\n\nover **two** lines\n\n```py\nprint(1)\n```';
      final r = read('before\n\n${cardToMarkdown(f, b)}\n\nafter');
      expect(r.atoms, hasLength(1));
      expect(r.atoms.single.content['front'], f);
      expect(r.atoms.single.content['back'], b);
      expect(r.text, contains('before'));
      expect(r.text, contains('after'));
      expect(r.text, contains('onote://atom/c1'));
      expect(r.text, isNot(contains('<details')));
    });

    test('a closing tag that was escaped on the way out comes back as itself',
        () {
      final r = read(cardToMarkdown('a </summary> b', 'c </details> d'));
      expect(r.atoms.single.content['front'], 'a </summary> b');
      expect(r.atoms.single.content['back'], 'c </details> d');
    });

    test('writing that already holds an escaped tag survives the round trip (#94)',
        () {
      for (final s in [
        r'a &lt;/details> b',
        r'&lt;/summary>',
        r'&amp;lt;/details>',
        r'&amp;amp;lt;/summary> and </details> and &lt;/details>',
      ]) {
        final r = read(cardToMarkdown(s, s));
        expect(r.atoms, hasLength(1), reason: s);
        expect(r.atoms.single.content['front'], s, reason: s);
        expect(r.atoms.single.content['back'], s, reason: s);
      }
    });

    test('a card exported before the escaping changed reads as it always did',
        () {
      const old = '<details class="onote-card">\n<summary>a &lt;/summary> b'
          '</summary>\n\nc &lt;/details> d\n\n</details>';
      final r = read(old);
      expect(r.atoms.single.content['front'], 'a </summary> b');
      expect(r.atoms.single.content['back'], 'c </details> d');
    });

    test('a card whose answer holds a code fence is ONE card (#93)', () {
      const back = 'Use a loop:\n\n```py\nfor i in x:\n    print(i)\n```\n\nDone.';
      final doc = 'Intro\n\n${cardToMarkdown('How do I loop?', back)}\n\nOutro';
      final blocks = markdownToBlocks(doc, madeIn: 'test');
      expect(blocks.where((b) => b.type == BlockType.code), isEmpty,
          reason: 'the fence belongs to the card, not the page');
      final withCard = [
        for (final b in blocks)
          for (final a in InlineAtom.allIn(b.content).values)
            if (a.type == 'card') a
      ];
      expect(withCard, hasLength(1));
      expect(withCard.single.content['front'], 'How do I loop?');
      expect(withCard.single.content['back'], back);
      final text = blocks.map((b) => b.content['text']).join('\n');
      expect(text, contains('Intro'));
      expect(text, contains('Outro'));
    });

    test('a fence outside a card still becomes a code block next to it (#93)',
        () {
      final doc = '${cardToMarkdown('Q', 'A')}\n\n```js\nx\n```\n\nafter';
      final blocks = markdownToBlocks(doc, madeIn: 'test');
      expect(blocks.map((b) => b.type),
          [BlockType.text, BlockType.code, BlockType.text]);
      expect(blocks[1].content['source'], 'x');
      expect(InlineAtom.allIn(blocks[0].content).values.single.type, 'card');
    });

    test('somebody else\'s collapsible section is left alone', () {
      const faq = '<details>\n<summary>How do I log in?</summary>\n\n'
          'Click the button.\n\n</details>';
      final r = read(faq);
      expect(r.atoms, isEmpty);
      expect(r.text, faq, reason: 'no marker, so no card');
    });

    test('one that never closes is left exactly as it is', () {
      const broken =
          '<details class="onote-card">\n<summary>Q</summary>\n\nno end';
      final r = read(broken);
      expect(r.atoms, isEmpty);
      expect(r.text, broken);
    });

    test('inside a code fence it is just code', () {
      final fenced = '```html\n${cardToMarkdown('Q', 'A')}\n```';
      final r = read(fenced);
      expect(r.atoms, isEmpty);
      expect(r.text, fenced);
    });

    test('two in a row are two cards', () {
      final r = atomizeDetailsCards(
        '${cardToMarkdown('A?', '1')}\n\n${cardToMarkdown('B?', '2')}',
        madeIn: 't',
      );
      expect(r.atoms.map((a) => a.content['front']), ['A?', 'B?']);
      expect(r.atoms.map((a) => a.id).toSet(), hasLength(2));
    });
  });

  group('on the way out of a page', () {
    AppState app() => AppState(_NoopRepo())
      ..notebookId = 'nb'
      ..pageId = 'pg';

    test('a card box is in the Markdown', () {
      final b = Block(
          type: BlockType.flashcard,
          x: 0,
          y: 0,
          content: {'front': 'Q?', 'back': 'The answer'});
      final md = pageMarkdownOf(app(), 'Cards', [b]);
      expect(md, contains('<summary>Q?</summary>'));
      expect(md, contains('The answer'));
    });

    test('and so is a card inside a paragraph, which is what an AI reads', () {
      const atom = InlineAtom(
          id: 'c9',
          type: 'card',
          content: {'front': 'What is 2+2?', 'back': '\$4\$'});
      final c = <String, dynamic>{
        'text': 'Revise:\n${atom.reference(cardReferenceAlt)}\nthen sleep'
      };
      InlineAtom.putIn(c, atom);
      final b = Block(type: BlockType.text, x: 0, y: 0, content: c);
      final md = pageMarkdownOf(app(), 'Cards', [b]);
      expect(md, contains('<summary>What is 2+2?</summary>'));
      expect(md, contains('\$4\$'));
      expect(md, contains('Revise:'));
      expect(md, contains('then sleep'));
      expect(md, isNot(contains('onote://atom/')));
      expect(md, isNot(contains('update Openote')),
          reason: 'the placeholder for old builds is machinery');
    });

    test('the open-format export carries it too', () {
      final b = Block(
          type: BlockType.flashcard,
          x: 0,
          y: 0,
          content: {'front': 'Q?', 'back': 'A'});
      final canvas = openJsonCanvasOf([b]);
      expect(canvas.toString(), contains('onote-card'));
    });

    test('export then import is the same card', () {
      const atom = InlineAtom(
          id: 'c1', type: 'card', content: {'front': 'Why?', 'back': 'Because\n\n- a\n- b'});
      final c = <String, dynamic>{'text': atom.reference(cardReferenceAlt)};
      InlineAtom.putIn(c, atom);
      final md = expandAtoms(c['text'] as String, c);
      final back = markdownToBlocks(md, madeIn: 't');
      expect(back, hasLength(1));
      final atoms = InlineAtom.allIn(back.single.content).values.toList();
      expect(atoms, hasLength(1));
      expect(atoms.single.type, 'card');
      expect(atoms.single.content['front'], 'Why?');
      expect(atoms.single.content['back'], 'Because\n\n- a\n- b');
    });
  });

  group('a card written the old way, arriving', () {
    test('is converted as it comes in, so the old form is never stored', () {
      final blocks = markdownToBlocks(
          'Notes\n?[Q one?](A one)\nmore notes\n?[Q two?](A two)',
          madeIn: 't');
      expect(blocks, hasLength(1));
      final b = blocks.single;
      expect(b.content['text'] as String, isNot(contains('?[')));
      final atoms = InlineAtom.allIn(b.content).values.toList();
      expect(atoms.map((a) => a.content['front']), ['Q one?', 'Q two?']);
      expect(b.content['text'], contains('Notes'));
      expect(b.content['text'], contains('more notes'));
    });
  });
}
