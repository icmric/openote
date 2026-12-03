// S9 (ADR-0009 §3, Option B): the device whose edit another device's op hid
// puts it back, with ordinary ops.
//
// Two people edit one box before either has seen the other. The replay shows
// one version (the later op wins the box, or a patch whose base moved is
// dropped), so the other person's words vanished from every screen. Each op
// on a box now names the last op it had seen on it (`b`), so the author of
// the hidden edit can tell, and merges its edit back in.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:openote/model/models.dart';
import 'package:openote/sync/materializer.dart';
import 'package:openote/sync/op.dart';
import 'package:openote/sync/page_snapshot.dart';
import 'package:openote/sync/sync_recorder.dart';

Map<String, dynamic> box(String text,
        {String id = 'x', Map<String, dynamic> more = const {}}) =>
    Block(
      id: id,
      type: BlockType.text,
      x: 0,
      y: 0,
      content: {'text': text, ...more},
    ).toJson()
      ..['createdAt'] = 1
      ..['updatedAt'] = 1;

void main() {
  late Directory dir;
  late SyncRecorder rec;
  late Map<String, Object?> settings;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('onote_repair_');
    settings = {'deviceId': 'me'};
    rec = SyncRecorder.open(
      notebookId: 'nb',
      notebookPath: p.join(dir.path, 'nb.onote'),
      title: 'Repair',
      readSetting: (k) => settings[k],
      writeSetting: (k, v) => settings[k] = v,
      materialiseBlobs: false,
    );
  });
  tearDown(() => dir.deleteSync(recursive: true));

  PageSnapshot snap(List<Map<String, dynamic>> blocks) =>
      PageSnapshot.ofJson('pg', {for (final b in blocks) b['id'] as String: b},
          PageProps().toJson());

  /// Write [boxes] as this device's next version of the page.
  PageSnapshot save(PageSnapshot before, List<Map<String, dynamic>> boxes) {
    final after = snap(boxes);
    rec.recordEdit(before: before, after: after);
    return after;
  }

  /// My ops on box [id], last first.
  List<Op> mineOn(String id) => [
        for (final o in rec.store.readDevice('me').reversed)
          if (boxOf(o)?.blockId == id) o
      ];

  List<Object> stampOf(Op o) => [o.lamport, o.device, o.seq];

  /// Another device's op arriving: written to its log and folded.
  var theirSeq = 0;
  Future<Set<String>> arrive(OpKind kind, Map<String, dynamic> data,
      {required int lamport, Object? b = const _NoBase()}) async {
    final op = Op(
        device: 'other',
        seq: ++theirSeq,
        lamport: lamport,
        timestamp: 0,
        kind: kind,
        data: {
          'pageId': 'pg',
          ...data,
          if (b is! _NoBase) 'b': b,
        });
    rec.store.append('other', [op]);
    await rec.applyForeignAsync([op]);
    return rec.repairHidden();
  }

  Map<String, dynamic>? shown([String id = 'x']) =>
      rec.state.pages['pg']?.blocks[id];
  String textShown([String id = 'x']) =>
      (shown(id)!['content'] as Map)['text'] as String;

  test('each op on a box names the op it was made on', () {
    final v1 = save(PageSnapshot.empty('pg'), [box('hello')]);
    final first = mineOn('x').single;
    expect(first.map.containsKey('b'), isTrue);
    expect(first.map['b'], isNull, reason: 'a new box had no op before');
    save(v1, [box('hello world')]);
    expect(mineOn('x').first.map['b'], stampOf(first));
  });

  test('text typed here that another device\'s edit hid is merged back',
      () async {
    final v1 = save(PageSnapshot.empty('pg'), [box('hello world')]);
    final base = mineOn('x').single;
    save(v1, [box('hello world!')]);
    // The other device changed the start of the same box, having seen only
    // the first version; its op sorts last.
    final repaired = await arrive(
        OpKind.blockSet, {'block': box('Oh, hello world')},
        lamport: 500, b: stampOf(base));
    expect(repaired, {'pg'});
    expect(textShown(), 'Oh, hello world!', reason: 'both edits');
    // The repair names their op as what it was made on, so it settles.
    expect(mineOn('x').first.map['b'], [500, 'other', 1]);
  });

  test('both are kept where both typed at the same place', () async {
    final v1 = save(PageSnapshot.empty('pg'), [box('note: ')]);
    final base = mineOn('x').single;
    save(v1, [box('note: mine')]);
    await arrive(OpKind.blockSet, {'block': box('note: theirs')},
        lamport: 500, b: stampOf(base));
    expect(textShown(), allOf(contains('mine'), contains('theirs')));
  });

  test('a later op from the same device that still had not seen mine keeps '
      'it hidden until repaired', () async {
    final v1 = save(PageSnapshot.empty('pg'), [box('a b')]);
    final base = mineOn('x').single;
    save(v1, [box('a b MINE')]);
    final o1 = Op(
        device: 'other',
        seq: 1,
        lamport: 500,
        timestamp: 0,
        kind: OpKind.blockSet,
        data: {'pageId': 'pg', 'block': box('THEIRS a b'), 'b': stampOf(base)});
    final o2 = Op(
        device: 'other',
        seq: 2,
        lamport: 501,
        timestamp: 0,
        kind: OpKind.blockSet,
        data: {
          'pageId': 'pg',
          'block': box('THEIRS a b too'),
          'b': [500, 'other', 1]
        });
    rec.store.append('other', [o1, o2]);
    await rec.applyForeignAsync([o1, o2]);
    await rec.repairHidden();
    expect(textShown(), allOf(contains('THEIRS'), contains('MINE')));
    expect(textShown(), contains('too'));
  });

  test('a box removed elsewhere while I typed in it comes back with my text',
      () async {
    final v1 = save(PageSnapshot.empty('pg'), [box('keep me')]);
    final base = mineOn('x').single;
    save(v1, [box('keep me, edited')]);
    await arrive(OpKind.blockRemove, {'blockId': 'x'},
        lamport: 500, b: stampOf(base));
    expect(shown(), isNotNull);
    expect(textShown(), 'keep me, edited');
  });

  test('a box I removed while another device edited it stays theirs',
      () async {
    final v1 = save(PageSnapshot.empty('pg'), [box('one')]);
    final base = mineOn('x').single;
    save(v1, const []);
    final before = SyncRecorder.debugRepairs;
    await arrive(OpKind.blockSet, {'block': box('one, more')},
        lamport: 500, b: stampOf(base));
    expect(textShown(), 'one, more');
    expect(SyncRecorder.debugRepairs, before);
  });

  test('a field both changed that cannot be merged keeps theirs, with mine '
      'beside it', () async {
    final v1 = save(PageSnapshot.empty('pg'), [
      box('t', more: {'level': 1})
    ]);
    final base = mineOn('x').single;
    save(v1, [
      box('t', more: {'level': 2})
    ]);
    await arrive(
        OpKind.blockSet,
        {
          'block': box('t', more: {'level': 3})
        },
        lamport: 500,
        b: stampOf(base));
    final boxes = rec.state.pages['pg']!.blocks;
    expect((boxes['x']!['content'] as Map)['level'], 3);
    final copies = boxes.values.where((b) => b['id'] != 'x').toList();
    expect(copies, hasLength(1));
    expect((copies.single['content'] as Map)['level'], 2);
  });

  test('a patch refused because an earlier op arrived late is merged back',
      () async {
    // Long enough that the edit is recorded as a patch, not the whole box.
    final long = ' beta gamma' * 40;
    final v1 = save(PageSnapshot.empty('pg'), [box('alpha$long')]);
    final base = mineOn('x').single;
    save(v1, [box('alpha$long delta')]);
    final mine = mineOn('x').first;
    expect(mine.kind, OpKind.blockPatch);
    // Their edit sorts before mine but reaches me only now: my patch's base
    // no longer matches and the replay drops it.
    await arrive(OpKind.blockSet, {'block': box('ALPHA$long')},
        lamport: mine.lamport - 1, b: stampOf(base));
    expect(textShown(), 'ALPHA$long delta');
  });

  test('an op from a build before the base stamp is taken as having seen '
      'everything, as today', () async {
    final v1 = save(PageSnapshot.empty('pg'), [box('hello')]);
    save(v1, [box('hello there')]);
    final before = SyncRecorder.debugRepairs;
    await arrive(OpKind.blockSet, {'block': box('HELLO')}, lamport: 500);
    expect(textShown(), 'HELLO');
    expect(SyncRecorder.debugRepairs, before);
  });

  test('another device\'s op that had seen mine is not a clash', () async {
    final v1 = save(PageSnapshot.empty('pg'), [box('hello')]);
    save(v1, [box('hello there')]);
    final latest = mineOn('x').first;
    final before = SyncRecorder.debugRepairs;
    await arrive(OpKind.blockSet, {'block': box('hi')},
        lamport: 500, b: stampOf(latest));
    expect(textShown(), 'hi', reason: 'they changed it after seeing mine');
    expect(SyncRecorder.debugRepairs, before);
  });

  test('the same ops with and without the base stamp give the same page', () {
    // What a 1.0.x device shows: the stamp changes nothing in the replay.
    final v1 = save(PageSnapshot.empty('pg'), [box('one')]);
    save(v1, [box('one two')]);
    final ops = rec.store.readDevice('me');
    final plain = [
      for (final o in ops)
        Op(
            device: o.device,
            seq: o.seq,
            lamport: o.lamport,
            timestamp: o.timestamp,
            kind: o.kind,
            data: {...o.map}..remove('b'))
    ];
    String page(List<Op> l) {
      final m = Materializer()..applyAll(l);
      return jsonEncode(m.pages['pg']?.blocks);
    }

    expect(page(ops), page(plain));
  });
}

class _NoBase {
  const _NoBase();
}
