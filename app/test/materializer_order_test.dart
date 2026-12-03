// The property the sync design rests on (sync-core-rework.md §2 rule 3, D2, S1):
// the merge result is a function of the sorted op list and nothing else.
//
// For random op sets from several devices (sets, removes, text patches against
// right and wrong bases, ink stroke edits, props, tree upserts, deletes,
// restores, purges, meta, blobs, unknown kinds), every delivery order that
// keeps each device's ops in seq order must give the same state as a sorted
// replay, in both of the materialiser's modes:
//
//  * self-contained (every key keeps its ops), and
//  * with a history and capped tails, where tiny caps force the rewind and
//    the slow path (a key rebuilt from the log) on almost every op.
//
// Every failure names its seed:
//   ONOTE_ORDER_SEED=<seed> flutter test test/materializer_order_test.dart
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:openote/model/models.dart';

import 'package:openote/sync/materializer.dart';
import 'package:openote/sync/op.dart';
import 'package:openote/sync/sync_recorder.dart';

import 'sync_harness/digest.dart';

/// A random op set from [devices] devices. Each device's Lamport rises with
/// its seq, and devices see each other's clocks only sometimes, so many ops
/// are concurrent, as on real devices.
List<Op> randomOps(Random rng, {int devices = 3, int count = 80}) {
  final ids = [for (var i = 0; i < devices; i++) 'd$i'];
  final seq = {for (final d in ids) d: 0};
  final clock = {for (final d in ids) d: 0};
  final pages = ['p0', 'p1', 'p2'];
  final blocks = ['b0', 'b1', 'b2', 'ink'];
  final texts = <String, String>{};
  final strokes = <String, List<String>>{};
  final ops = <Op>[];
  String word() => String.fromCharCodes(
      [for (var j = 0; j < 1 + rng.nextInt(5); j++) 97 + rng.nextInt(26)]);
  Map<String, dynamic> stroke(String id) => {
        'id': id,
        'pts': [rng.nextInt(9), rng.nextInt(9)]
      };

  for (var n = 0; n < count; n++) {
    final dev = ids[rng.nextInt(ids.length)];
    // Sometimes this device has just heard from another.
    if (rng.nextInt(3) == 0) {
      final other = ids[rng.nextInt(ids.length)];
      clock[dev] = max(clock[dev]!, clock[other]!);
    }
    final lc = clock[dev] = clock[dev]! + 1;
    final s = seq[dev] = seq[dev]! + 1;
    final pg = pages[rng.nextInt(pages.length)];
    final bid = blocks[rng.nextInt(blocks.length)];
    final key = '$pg/$bid';
    OpKind kind;
    Object? data;
    var version = 1;
    String? raw;
    final roll = rng.nextInt(100);
    if (bid == 'ink' && roll < 45) {
      final have = strokes[key] ?? [];
      if (have.isEmpty || roll < 12) {
        final list = [for (var i = 0; i < 1 + rng.nextInt(3); i++) 's${rng.nextInt(6)}'];
        strokes[key] = list.toSet().toList();
        kind = OpKind.blockSet;
        data = {
          'pageId': pg,
          'block': {
            'id': 'ink',
            'type': 'ink',
            'x': 0,
            'y': 0,
            'w': 100,
            'content': {'strokes': [for (final id in strokes[key]!) stroke(id)]}
          }
        };
      } else {
        final del = [if (rng.nextBool()) have[rng.nextInt(have.length)]];
        final put = [
          for (var i = 0; i < rng.nextInt(3); i++)
            {'i': rng.nextInt(have.length + 1), 's': stroke('s${rng.nextInt(8)}')}
        ];
        kind = OpKind.inkStrokes;
        data = {
          'pageId': pg,
          'blockId': 'ink',
          'del': del,
          'put': put,
          if (rng.nextBool()) 'rect': {'x': rng.nextInt(50), 'y': 0, 'w': 100, 'h': 40},
          'updatedAt': n,
        };
      }
    } else if (roll < 30) {
      final t = word();
      texts[key] = t;
      kind = OpKind.blockSet;
      data = {
        'pageId': pg,
        'block': {
          'id': bid,
          'type': 'text',
          'x': 0,
          'y': rng.nextInt(5) * 20,
          'w': 320,
          'content': {'text': t}
        }
      };
    } else if (roll < 50) {
      // A patch against what this generator last wrote: right on its own
      // device's view, often stale against another's.
      final old = texts[key] ?? 'seed';
      final at = rng.nextInt(old.length + 1);
      final del = rng.nextInt(old.length - at + 1);
      final ins = word();
      texts[key] = old.substring(0, at) + ins + old.substring(at + del);
      kind = OpKind.blockPatch;
      version = 2;
      data = {
        'pageId': pg,
        'blockId': bid,
        'k': 'text',
        'base': textFingerprint(old),
        'at': at,
        'del': del,
        'ins': ins,
        if (rng.nextInt(4) == 0) 'rect': {'x': rng.nextInt(9)},
        'updatedAt': n,
      };
    } else if (roll < 58) {
      kind = OpKind.blockRemove;
      data = {'pageId': pg, 'blockId': bid};
    } else if (roll < 64) {
      kind = OpKind.pageProps;
      data = {
        'pageId': pg,
        'props': {'background': ['grid', 'ruled', 'blank'][rng.nextInt(3)]}
      };
    } else if (roll < 74) {
      kind = OpKind.nodeUpsert;
      data = {
        'id': pg,
        if (rng.nextBool()) 'kind': 'page',
        if (rng.nextBool()) 'title': word(),
        if (rng.nextBool()) 'parentId': rng.nextBool() ? 'sec' : null,
        if (rng.nextBool()) 'position': 'a${rng.nextInt(9)}',
        'updatedAt': n,
      };
    } else if (roll < 80) {
      kind = OpKind.nodeDelete;
      data = {'id': pg, if (rng.nextBool()) 'deletedAt': n};
    } else if (roll < 85) {
      kind = OpKind.nodeRestore;
      data = {'id': pg};
    } else if (roll < 88) {
      kind = OpKind.nodePurge;
      data = {'id': pg};
    } else if (roll < 93) {
      kind = OpKind.notebookMeta;
      data = {['title', 'colour'][rng.nextInt(2)]: word()};
    } else if (roll < 97) {
      kind = OpKind.blobPut;
      data = {'hash': 'sha256:${rng.nextInt(4)}'};
    } else {
      kind = OpKind.unknown;
      raw = 'future.thing';
      data = {'x': n};
    }
    ops.add(Op(
        device: dev,
        seq: s,
        lamport: lc,
        timestamp: n,
        kind: kind,
        data: data,
        version: version,
        rawTag: raw));
  }
  return ops;
}

/// [ops] delivered device by device: each device's ops in seq order, the
/// devices interleaved at random.
List<Op> arrivalOrder(List<Op> ops, Random rng) {
  final queues = <String, List<Op>>{};
  for (final o in ops) {
    (queues[o.device] ??= []).add(o);
  }
  for (final q in queues.values) {
    q.sort((a, b) => a.seq.compareTo(b.seq));
  }
  final lists = queues.values.toList();
  final at = List<int>.filled(lists.length, 0);
  final out = <Op>[];
  while (out.length < ops.length) {
    final i = rng.nextInt(lists.length);
    // Bursts, like a transport delivering a batch from one device.
    for (var k = 0; k < 1 + rng.nextInt(4) && at[i] < lists[i].length; k++) {
      out.add(lists[i][at[i]++]);
    }
  }
  return out;
}

KeyHistory historyOf(List<Op> all) =>
    (key) => all.where((o) => keysOf(o).contains(key));

/// Everything [m] holds, including the order-sensitive lists.
Map<String, String> fullDigest(Materializer m) => {
      ...stateDigest(m),
      'skipped': canonicalJson([for (final o in m.skipped) o.toJson()]),
      'unsupported': canonicalJson([for (final o in m.unsupported) o.toJson()]),
    };

/// The failures for one seed, empty when the property holds.
List<String> checkSeed(int seed) {
  final rng = Random(seed);
  final ops = randomOps(rng,
      devices: 2 + rng.nextInt(3), count: 20 + rng.nextInt(100));
  final want = fullDigest(replaySorted(ops));
  final out = <String>[];

  for (var trial = 0; trial < 3; trial++) {
    final order = arrivalOrder(ops, rng);

    // Self-contained.
    final a = Materializer()..applyAll(order);
    final da = digestDiff(fullDigest(a), want);
    if (da.isNotEmpty) out.add('self-contained, trial $trial: $da');

    // Capped, with tiny caps: rewinds and slow rebuilds on most ops. The
    // first part is replayed in order, as an open does, before the history
    // is attached; the rest arrives in transport order.
    final b = Materializer();
    final split = rng.nextInt(ops.length + 1);
    final sorted = [...ops]..sort(Op.compare);
    final opened = sorted.take(split).toSet();
    b.applyAll(sorted.take(split));
    b
      ..tailCap = 1 + rng.nextInt(3)
      ..tailBytes = rng.nextBool() ? 1 : 1 << 20
      ..attachHistory(historyOf(ops));
    b.applyAll(order.where((o) => !opened.contains(o)));
    final db = digestDiff(fullDigest(b), want);
    if (db.isNotEmpty) out.add('capped, split $split, trial $trial: $db');
    if (b.staleKeys.isNotEmpty) out.add('capped left stale keys');

    // Opened (sorted replay, tails dropped), then the pull hands back ops the
    // replay already folded, plus the rest in transport order: the repeats
    // change nothing and send no key to the log.
    final d = Materializer()
      ..applyAll(sorted.take(split))
      ..dropTails();
    final again = [
      for (final o in order)
        if (!opened.contains(o) || rng.nextBool()) o
    ];
    d.applyAll(again.where(opened.contains));
    if (d.staleKeys.isNotEmpty) out.add('a repeat of an applied op went to the log');
    d.applyAll(again);
    final dd = digestDiff(stateDigest(d), stateDigest(replaySorted(ops)));
    if (dd.isNotEmpty) out.add('reopened and re-pulled, trial $trial: $dd');

    // Every op delivered twice (a pull that failed and ran again).
    final c = Materializer()..applyAll([...order, ...order]);
    final dc = digestDiff(stateDigest(c), stateDigest(replaySorted(ops)));
    if (dc.isNotEmpty) out.add('delivered twice, trial $trial: $dc');
  }
  return out;
}

void main() {
  final one = int.tryParse(Platform.environment['ONOTE_ORDER_SEED'] ?? '');
  final count =
      int.tryParse(Platform.environment['ONOTE_ORDER_SEEDS'] ?? '') ?? 10000;

  test('any delivery order gives the sorted replay\'s state ($count seeds)', () {
    final seeds = one != null ? [one] : List.generate(count, (i) => i);
    final failures = <String>[];
    for (final seed in seeds) {
      final f = checkSeed(seed);
      if (f.isNotEmpty) failures.add('seed $seed: ${f.take(3).join('; ')}');
    }
    expect(failures, isEmpty,
        reason: '${failures.length} seeds failed:\n${failures.take(10).join('\n')}');
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('in the recorder, the slow path reads the log off the UI thread',
      () async {
    final dir = Directory.systemTemp.createTempSync('onote_slow_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final settings = <String, Object?>{'deviceId': 'me'};
    final rec = SyncRecorder.open(
      notebookId: 'nb',
      notebookPath: p.join(dir.path, 'nb.onote'),
      title: 'Slow',
      readSetting: (k) => settings[k],
      writeSetting: (k, v) => settings[k] = v,
      materialiseBlobs: false,
    );
    rec.state.tailCap = 1;
    Block text(String t) =>
        Block(id: 'x', type: BlockType.text, x: 0, y: 0, content: {'text': t});
    rec.page('pg', [text('one')], PageProps());
    rec.page('pg', [text('one, then a longer second version of it')], PageProps());
    // Written long ago by a device that was offline: sorts before both.
    final old = Op(
        device: 'away',
        seq: 1,
        lamport: 1,
        timestamp: 0,
        kind: OpKind.blockSet,
        data: {
          'pageId': 'pg',
          'block': {
            'id': 'y',
            'type': 'text',
            'x': 0,
            'y': 40,
            'content': {'text': 'from before'}
          }
        });
    rec.store.append('away', [old]);
    SyncRecorder.debugSlowPathIsolate = null;
    await rec.applyForeignAsync([old]);
    expect(rec.state.slowRebuilds, 1);
    expect(SyncRecorder.debugSlowPathIsolate, isNot('main'));
    expect(SyncRecorder.debugSlowPathIsolate, isNotNull);
    expect(digestDiff(stateDigest(rec.state), stateDigest(replaySorted(rec.store.readAll()))),
        isEmpty);
  });

  test('the slow path rebuilds a key from the log, and only from ops this '
      'state has seen', () {
    // A key with a tail cap of one: the second out-of-order op is older than
    // the tail and must come from the history.
    Op set(String dev, int seq, int lc, String text) => Op(
        device: dev,
        seq: seq,
        lamport: lc,
        timestamp: 0,
        kind: OpKind.blockSet,
        data: {
          'pageId': 'p',
          'block': {
            'id': 'x',
            'type': 'text',
            'x': 0,
            'y': 0,
            'content': {'text': text}
          }
        });
    final a1 = set('a', 1, 5, 'a5');
    final a2 = set('a', 2, 6, 'a6');
    final b1 = set('b', 1, 1, 'b1');
    final b2 = set('b', 2, 7, 'b7');
    final notYet = set('c', 1, 9, 'c9 is on disk but not delivered');
    final log = [a1, a2, b1, b2, notYet];
    var asked = 0;
    final m = Materializer()
      ..tailCap = 1
      ..attachHistory((k) {
        asked++;
        return log.where((o) => keysOf(o).contains(k));
      });
    m.applyAll([a1, a2]);
    m.apply(b1); // older than everything the one-op tail holds
    expect(asked, 1);
    expect(m.slowRebuilds, 1);
    expect(m.pages['p']!.blocks['x']!['content'], {'text': 'a6'},
        reason: 'c9 is in the log but was never applied here');
    m.apply(b2);
    expect(m.pages['p']!.blocks['x']!['content'], {'text': 'b7'});
  });
}
