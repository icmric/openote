// The rules an undo step follows when another device changes the open page
// (lib/sync/undo_rebase.dart; sync-core-rework.md D6, S5, #61).
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/sync/undo_rebase.dart';

typedef B = ({String id, Map<String, dynamic> json});

B blk(String id, String text) => (
      id: id,
      json: {
        'id': id,
        'type': 'text',
        'content': {'text': text}
      }
    );

List<({String id, String json})> texts(List<B> bs) =>
    [for (final b in bs) (id: b.id, json: jsonEncode(b.json))];

const props = {'background': 'blank'};

PageStep step(List<B> bs, [Map<String, dynamic> page = props]) =>
    PageStep.of(page, bs);

RemoteChange change(List<B> before, List<B> after,
        {Map<String, dynamic> pageBefore = props,
        Map<String, dynamic> pageAfter = props}) =>
    RemoteChange.between(
      pageBefore: jsonEncode(pageBefore),
      before: texts(before),
      pageAfter: jsonEncode(pageAfter),
      after: texts(after),
    );

Map<String, String> textsOf(PageStep s) => {
      for (final j in s.blockJson)
        j['id'] as String: (j['content'] as Map)['text'] as String
    };

void main() {
  test('a block I did not change since the step takes their copy', () {
    final s = step([blk('a', 'x'), blk('b', 'y')]);
    // Since the step I changed a; they changed b.
    s.rebase(change([blk('a', 'x!'), blk('b', 'y')],
        [blk('a', 'x!'), blk('b', 'y, theirs')]));
    expect(textsOf(s), {'a': 'x', 'b': 'y, theirs'});
  });

  test('a block I changed and they changed is merged', () {
    final s = step([blk('a', 'one')]);
    s.rebase(change([blk('a', 'one two')], [blk('a', 'Hey one two')]));
    expect(textsOf(s), {'a': 'Hey one'});
  });

  test('a block they added joins the step after the block it follows', () {
    final s = step([blk('a', '1'), blk('c', '3')]);
    s.rebase(change([blk('a', '1'), blk('c', '3')],
        [blk('a', '1'), blk('b', 'theirs'), blk('c', '3')]));
    expect(s.ids, ['a', 'b', 'c']);
  });

  test('a block they added joins a step whose order I changed', () {
    // The step has c before a; I swapped them since.
    final s = step([blk('c', '3'), blk('a', '1')]);
    s.rebase(change([blk('a', '1'), blk('c', '3')],
        [blk('a', '1'), blk('b', 'theirs'), blk('c', '3')]));
    expect(s.ids, ['c', 'a', 'b'],
        reason: 'my order is what undo puts back; theirs goes after a');
  });

  test('their reorder is kept when I did not reorder since the step', () {
    final s = step([blk('a', '1'), blk('b', '2')]);
    s.rebase(
        change([blk('a', '1'), blk('b', '2')], [blk('b', '2'), blk('a', '1')]));
    expect(s.ids, ['b', 'a']);
  });

  test('a block they removed leaves the step, even one I changed', () {
    final s = step([blk('a', '1'), blk('b', '2')]);
    s.rebase(change([blk('a', '1'), blk('b', '2, mine')], [blk('a', '1')]));
    expect(s.ids, ['a']);
  });

  test('a block I added since the step stays out of it', () {
    final s = step([blk('a', '1')]);
    s.rebase(change([blk('a', '1'), blk('mine', 'new')],
        [blk('a', '1'), blk('mine', 'new, theirs')]));
    expect(s.ids, ['a']);
  });

  test('a block I removed since the step comes back where it was', () {
    final s = step([blk('a', '1'), blk('gone', 'x'), blk('c', '3')]);
    s.rebase(change([blk('a', '1'), blk('c', '3')],
        [blk('a', '1'), blk('c', '3'), blk('t', 'theirs')]));
    expect(s.ids, ['a', 'gone', 'c', 't']);
  });

  test('page props merge field by field', () {
    final s = step([], {'background': 'blank', 'gridSize': 24});
    s.rebase(change([], [],
        pageBefore: {'background': 'lined', 'gridSize': 24},
        pageAfter: {'background': 'lined', 'gridSize': 32}));
    expect(s.pageJson, {'background': 'blank', 'gridSize': 32});
  });

  test('no change is empty', () {
    expect(change([blk('a', '1')], [blk('a', '1')]).isEmpty, isTrue);
  });

  test('encode keeps the old snapshot shape', () {
    final s = step([blk('a', '1')]);
    final j = jsonDecode(s.encode()) as Map;
    expect(j['page'], props);
    expect((j['blocks'] as List).single['id'], 'a');
  });

  test('consecutive steps share an unchanged block\'s text', () {
    final first = step([blk('a', '1'), blk('b', '2')]);
    final next =
        PageStep.of(props, [blk('a', '1'), blk('b', '2!')], previous: first);
    expect(identical(first.blockText('a'), next.blockText('a')), isTrue);
  });
}
