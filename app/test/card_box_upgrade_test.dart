// **A card box becomes a text box holding its card, and nothing is lost.**
//
// The owner: *"We are now starting to have different types of objects again,
// i want one that is inserted to be just inserting a box then inserting it
// into that, so people can type next to it."* So a card box
// (`BlockType.flashcard`) is upgraded to the one kind of card: an object in a
// text box. These pin the promise every card upgrade makes: proved before it
// is written, every character kept, the schedule carried, and a box it cannot
// vouch for left exactly as it was.
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/model/card_upgrade.dart';
import 'package:openote/model/inline_atom.dart';
import 'package:openote/model/models.dart';

Block box({Object? front = 'What is f(x) = [x]?', Object? back = 'A rule\n(see p. 3)'}) =>
    Block(
      id: 'box-1',
      type: BlockType.flashcard,
      x: 12,
      y: 34,
      w: 380,
      h: 150,
      z: 3,
      content: {'front': front, 'back': back, 'colour': 'C63838'},
      unknownFields: {'fromTheFuture': true},
    );

void main() {
  test('the box becomes a text box holding exactly its card', () {
    final r = upgradeCardBox(box(), madeIn: '1.0.3')!;
    final b = r.block;
    expect(b.id, 'box-1', reason: 'same box');
    expect(b.type, BlockType.text);
    expect((b.x, b.y, b.w, b.z), (12.0, 34.0, 380.0, 3));
    expect(b.h, isNull, reason: 'a text box is as tall as what it holds');
    expect(b.content['autoWidth'], false, reason: 'keeps its width');
    final atoms = InlineAtom.allIn(b.content);
    expect(atoms, hasLength(1));
    final card = atoms.values.single;
    expect(card.type, 'card');
    expect(card.content['front'], 'What is f(x) = [x]?');
    expect(card.content['back'], 'A rule\n(see p. 3)');
    expect(b.content['text'], card.reference(cardReferenceAlt),
        reason: 'the card is all the box holds');
    expect(b.content.containsKey('front'), isFalse);
    expect(b.content['colour'], 'C63838', reason: 'other keys are kept');
    expect(b.unknownFields['fromTheFuture'], true,
        reason: 'and so is what a newer build wrote');
  });

  test('its review schedule goes with it', () {
    final r = upgradeCardBox(box(), madeIn: '1.0.3')!;
    final atomId = InlineAtom.allIn(r.block.content).keys.single;
    expect(r.moves, [(oldId: 'box-1:0', newId: cardIdOf('box-1', atomId))]);
  });

  test('two devices upgrading the same box make the same card', () {
    final a = upgradeCardBox(box(), madeIn: '1.0.3')!;
    final b = upgradeCardBox(box(), madeIn: '1.0.3')!;
    expect(InlineAtom.allIn(a.block.content).keys,
        InlineAtom.allIn(b.block.content).keys);
  });

  test('a half-written card is kept as it is', () {
    final r = upgradeCardBox(box(front: 'Only a question', back: ''),
        madeIn: '1.0.3')!;
    final card = InlineAtom.allIn(r.block.content).values.single;
    expect(card.content['front'], 'Only a question');
    expect(card.content['back'], '');
  });

  test('a box this build did not write is left alone', () {
    expect(upgradeCardBox(box(front: 42), madeIn: '1.0.3'), isNull);
    final odd = box()..content['text'] = 'something';
    expect(upgradeCardBox(odd, madeIn: '1.0.3'), isNull);
  });

  test('the line-card upgrade hands a card box to this', () {
    final r = upgradeLegacyCards(box(), madeIn: '1.0.3')!;
    expect(r.block.type, BlockType.text);
    expect(r.converted, 1);
  });
}
