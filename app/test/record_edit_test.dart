// SyncRecorder.recordEdit and the three-way merge beside spliceBetween
// (sync-core-rework.md D1, S2).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:openote/model/models.dart';
import 'package:openote/sync/op.dart';
import 'package:openote/sync/page_snapshot.dart';
import 'package:openote/sync/sync_recorder.dart';

Block text(String id, String t, {double y = 0}) =>
    Block(id: id, type: BlockType.text, x: 0, y: y, content: {'text': t});

Map<String, dynamic> stroke(String id, int x) => {
      'id': id,
      'points': [
        [x, 0],
        [x + 1, 1]
      ]
    };

Block ink(String id, List<Map<String, dynamic>> strokes) => Block(
    id: id,
    type: BlockType.ink,
    x: 0,
    y: 0,
    content: {'strokes': strokes});

void main() {
  group('mergeText', () {
    test('edits in different places both apply', () {
      expect(mergeText('the cat sat', 'the big cat sat', 'the cat sat down'),
          'the big cat sat down');
      expect(mergeText('one two', 'one', 'zero one two'), 'zero one');
    });

    test('one side unchanged takes the other', () {
      expect(mergeText('a', 'a', 'b'), 'b');
      expect(mergeText('a', 'b', 'a'), 'b');
      expect(mergeText('a', 'b', 'b'), 'b');
    });

    test('overlapping edits keep both, theirs first then mine', () {
      expect(mergeText('the cat', 'the dog', 'the cow'), 'the cowdog');
      // Typing at the same point.
      expect(mergeText('ab', 'aXb', 'aYb'), 'aYXb');
    });

    test('an insertion beside the other side\'s deletion is not doubled', () {
      // Mine inserts at 4, theirs deletes from 4: apart.
      expect(mergeText('abcdefg', 'abcdXefg', 'abcdg'), 'abcdXg');
    });

    test('never cuts a character in half', () {
      final r = mergeText('a😀b', 'a😀Xb', 'a😀Yb');
      expect(r, 'a😀YXb');
    });
  });

  group('mergeJson', () {
    test('fields only one side changed take that side', () {
      expect(
          mergeJson({'a': 1, 'b': 1}, {'a': 2, 'b': 1}, {'a': 1, 'b': 3}),
          {'a': 2, 'b': 3});
    });

    test('two pictures\' hashes are not spliced together as text', () {
      final a = 'sha256:${'a' * 64}', b = 'b' * 64, c = 'c' * 64;
      expect(
          mergeJson({
            'content': {'blob': a}
          }, {
            'content': {'blob': b}
          }, {
            'content': {'blob': c}
          }),
          {
            'content': {'blob': b}
          });
    });

    test('a field removed on one side stays removed', () {
      expect(mergeJson({'a': 1, 'b': 1}, {'a': 1}, {'a': 1, 'b': 1, 'c': 4}),
          {'a': 1, 'c': 4});
    });

    test('strings changed on both sides merge as text', () {
      expect(
          mergeJson({
            'content': {'text': 'hello world'}
          }, {
            'content': {'text': 'hello there world'}
          }, {
            'content': {'text': 'hello world!'}
          }),
          {
            'content': {'text': 'hello there world!'}
          });
    });

    test('ink stroke lists merge by stroke id', () {
      final base = [stroke('s1', 0), stroke('s2', 10)];
      final mine = [stroke('s1', 0), stroke('s3', 20)]; // erased s2, drew s3
      final theirs = [stroke('s1', 0), stroke('s2', 10), stroke('s4', 30)];
      expect(mergeJson(base, mine, theirs),
          [stroke('s1', 0), stroke('s3', 20), stroke('s4', 30)]);
    });
  });

  group('recordEdit', () {
    late Directory dir;
    late SyncRecorder rec;
    late Map<String, Object?> settings;
    setUp(() {
      dir = Directory.systemTemp.createTempSync('onote_record_edit_');
      settings = {'deviceId': 'me'};
      rec = SyncRecorder.open(
        notebookId: 'nb',
        notebookPath: p.join(dir.path, 'nb.onote'),
        title: 'Edit',
        readSetting: (k) => settings[k],
        writeSetting: (k, v) => settings[k] = v,
        materialiseBlobs: false,
      );
    });
    tearDown(() => dir.deleteSync(recursive: true));

    PageSnapshot snap(List<Block> blocks) =>
        PageSnapshot.of('pg', blocks, PageProps());

    /// Another device's op, folded into the replay (not the container).
    void theirs(OpKind kind, Map<String, dynamic> data, {int seq = 1}) =>
        rec.applyForeign([
          Op(
              device: 'other',
              seq: seq,
              lamport: 1000 + seq,
              timestamp: 0,
              kind: kind,
              data: data)
        ]);

    List<Op> mine() => rec.store.readDevice('me');

    test('a block the editor never had is neither removed nor rewritten', () {
      final shown = [text('a', 'mine')];
      rec.recordEdit(before: PageSnapshot.empty('pg'), after: snap(shown));
      theirs(OpKind.blockSet, {'pageId': 'pg', 'block': text('t', 'theirs').toJson()});
      final n = mine().length;
      rec.recordEdit(before: snap(shown), after: snap([text('a', 'mine!')]));
      final written = mine().skip(n).toList();
      expect(written, hasLength(1));
      expect(written.single.kind, isNot(OpKind.blockRemove));
      expect(rec.state.pages['pg']!.blocks.keys, containsAll(['a', 't']));
      expect(rec.containerBehind, contains('pg'),
          reason: 'the container has mine and not theirs until the pull');
    });

    test('an unchanged block writes nothing, whatever the replay holds', () {
      final shown = [text('a', 'one')];
      rec.recordEdit(before: PageSnapshot.empty('pg'), after: snap(shown));
      theirs(OpKind.blockSet, {'pageId': 'pg', 'block': text('a', 'two').toJson()});
      final n = mine().length;
      rec.recordEdit(before: snap(shown), after: snap(shown));
      expect(mine().length, n, reason: 'their newer text must not be reverted');
      expect(rec.state.pages['pg']!.blocks['a']!['content'], {'text': 'two'});
    });

    test('a block both sides changed is merged and recorded whole', () {
      final shown = [text('a', 'the cat sat')];
      rec.recordEdit(before: PageSnapshot.empty('pg'), after: snap(shown));
      theirs(OpKind.blockSet,
          {'pageId': 'pg', 'block': text('a', 'the cat sat down').toJson()});
      final merges = SyncRecorder.debugMerges;
      rec.recordEdit(
          before: snap(shown), after: snap([text('a', 'the big cat sat')]));
      expect(SyncRecorder.debugMerges, merges + 1);
      expect(mine().last.kind, OpKind.blockSet);
      expect(rec.state.pages['pg']!.blocks['a']!['content'],
          {'text': 'the big cat sat down'});
    });

    test('a removal keeps a block another device has changed since', () {
      final shown = [text('a', 'one'), text('b', 'keep')];
      rec.recordEdit(before: PageSnapshot.empty('pg'), after: snap(shown));
      theirs(OpKind.blockSet, {'pageId': 'pg', 'block': text('a', 'one, more').toJson()});
      rec.recordEdit(before: snap(shown), after: snap([text('b', 'keep')]));
      expect(mine().where((o) => o.kind == OpKind.blockRemove), isEmpty);
      expect(rec.state.pages['pg']!.blocks.keys, contains('a'));
    });

    test('a removal of an unchanged block is recorded', () {
      final shown = [text('a', 'one'), text('b', 'keep')];
      rec.recordEdit(before: PageSnapshot.empty('pg'), after: snap(shown));
      rec.recordEdit(before: snap(shown), after: snap([text('b', 'keep')]));
      expect(mine().last.kind, OpKind.blockRemove);
      expect(rec.state.pages['pg']!.blocks.keys, ['b']);
      expect(rec.containerBehind, isNot(contains('pg')));
    });

    test('ink erased here and drawn there keeps both', () {
      final shown = [ink('i', [stroke('s1', 0), stroke('s2', 10)])];
      rec.recordEdit(before: PageSnapshot.empty('pg'), after: snap(shown));
      theirs(OpKind.blockSet, {
        'pageId': 'pg',
        'block':
            ink('i', [stroke('s1', 0), stroke('s2', 10), stroke('s9', 90)])
                .toJson()
      });
      rec.recordEdit(before: snap(shown), after: snap([ink('i', [stroke('s1', 0)])]));
      final strokes = (rec.state.pages['pg']!.blocks['i']!['content']
          as Map)['strokes'] as List;
      expect([for (final s in strokes) (s as Map)['id']], ['s1', 's9']);
    });

    test('props changed on both sides merge field by field', () {
      final base = PageProps();
      rec.recordEdit(
          before: PageSnapshot.empty('pg'),
          after: PageSnapshot.of('pg', const [], base));
      theirs(OpKind.pageProps, {
        'pageId': 'pg',
        'props': {...base.toJson(), 'background': 'grid'}
      });
      rec.recordEdit(
          before: PageSnapshot.of('pg', const [], base),
          after: PageSnapshot.of('pg', const [],
              PageProps.fromJson({...base.toJson(), 'gridSize': 32})));
      final props = rec.state.pages['pg']!.props;
      expect(props['gridSize'], 32);
      expect(props['background'], 'grid');
    });

    test('at open, pages with ops above the watermark are behind', () {
      rec.recordEdit(
          before: PageSnapshot.empty('pg'), after: snap([text('a', 'mine')]));
      rec.store.append('other', [
        Op(
            device: 'other',
            seq: 1,
            lamport: 5,
            timestamp: 0,
            kind: OpKind.blockSet,
            data: {'pageId': 'p1', 'block': text('x', 'folded').toJson()}),
        Op(
            device: 'other',
            seq: 2,
            lamport: 6,
            timestamp: 0,
            kind: OpKind.blockSet,
            data: {'pageId': 'p2', 'block': text('y', 'not yet').toJson()}),
      ]);
      settings[SyncRecorder.foreignSeqKey('nb', 'other')] = 1;
      final again = SyncRecorder.open(
        notebookId: 'nb',
        notebookPath: p.join(dir.path, 'nb.onote'),
        title: 'Edit',
        readSetting: (k) => settings[k],
        writeSetting: (k, v) => settings[k] = v,
        materialiseBlobs: false,
      );
      expect(again.containerBehind, {'p2'},
          reason: 'p1 is under the watermark; this device\'s own page never is');
    });
  });
}
