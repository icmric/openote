// A cloud client's conflict copy (`X (1).oplog`) is merged into the history,
// in the pull as at open (owner, 3 December; sync-core-progress.md "Conflict
// copies are merged, not ignored").
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:openote/sync/materializer.dart';
import 'package:openote/sync/op.dart';
import 'package:openote/sync/op_log.dart';
import 'package:openote/sync/sync_recorder.dart';

Op setText(String device, int seq, String blockId, String text,
        {int? lamport, String page = 'pg'}) =>
    Op(
        device: device,
        seq: seq,
        lamport: lamport ?? seq,
        timestamp: 1,
        kind: OpKind.blockSet,
        data: {
          'pageId': page,
          'block': {
            'id': blockId,
            'type': 'text',
            'x': 0,
            'y': 0,
            'content': {'text': text}
          }
        });

String? textOf(Materializer m, String blockId, {String page = 'pg'}) =>
    (m.pages[page]?.blocks[blockId]?['content'] as Map?)?['text'] as String?;

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('onote_copies_'));
  tearDown(() => dir.deleteSync(recursive: true));

  String nbPath() => p.join(dir.path, 'nb.onote');

  SyncRecorder open(Map<String, Object?> settings) => SyncRecorder.open(
        notebookId: 'nb',
        notebookPath: nbPath(),
        title: 'Copies',
        readSetting: (k) => settings[k],
        writeSetting: (k, v) => settings[k] = v,
        seqOf: () => (settings['seq'] as int?),
        rememberSeq: (s) => settings['seq'] = s,
        materialiseBlobs: false,
      );

  void writeCopy(OpLogStore s, String name, List<Op> ops) =>
      File(p.join(s.opsDir.path, '$name.oplog'))
          .writeAsStringSync(ops.map((o) => '${o.encode()}\n').join());

  /// A pull as the app runs it: read, fold, write through, move the marks.
  Future<List<Op>> pull(SyncRecorder r, Map<String, Object?> settings) async {
    final ops = await r.pendingForeignOps((k) => settings[k]);
    r.applyForeign(ops);
    r.wroteThrough(r.containerBehind.toList());
    r.commitPulled((k, v) => settings[k] = v);
    return ops;
  }

  group('the pull', () {
    test('folds an op that exists only in a conflict copy', () async {
      final settings = <String, Object?>{'deviceId': 'me'};
      final r = open(settings);
      r.store.append('other', [setText('other', 1, 'a', 'one')]);
      await pull(r, settings);
      writeCopy(r.store, 'other (1)', [
        setText('other', 1, 'a', 'one'),
        setText('other', 2, 'b', 'only in the copy'),
      ]);
      await pull(r, settings);
      expect(textOf(r.state, 'b'), 'only in the copy');
      expect(settings[SyncRecorder.foreignSeqKey('nb', 'other')], 2);
    });

    test('a copy that repeats its log folds nothing and rewrites no page',
        () async {
      final settings = <String, Object?>{'deviceId': 'me'};
      final r = open(settings);
      r.store.append('other', [
        setText('other', 1, 'a', 'one'),
        setText('other', 2, 'a', 'two'),
      ]);
      await pull(r, settings);
      writeCopy(r.store, 'other (1)', [setText('other', 1, 'a', 'one')]);
      final again = await r.pendingForeignOps((k) => settings[k]);
      expect(again, isEmpty);
      expect(r.containerBehind, isEmpty);
      expect(textOf(r.state, 'a'), 'two');
    });

    test('a copy fills a hole the watermark had already passed', () async {
      final settings = <String, Object?>{'deviceId': 'me'};
      final r = open(settings);
      r.store.append('other', [
        setText('other', 1, 'a', 'one'),
        setText('other', 3, 'c', 'three'),
      ]);
      await pull(r, settings);
      expect(settings[SyncRecorder.foreignSeqKey('nb', 'other')], 3);
      writeCopy(r.store, 'other (1)', [setText('other', 2, 'b', 'two')]);
      await pull(r, settings);
      expect(textOf(r.state, 'b'), 'two');
    });

    test('a copy read again from the start after a reopen adds nothing',
        () async {
      final settings = <String, Object?>{'deviceId': 'me'};
      var r = open(settings);
      r.store.append('other', [setText('other', 1, 'a', 'one')]);
      writeCopy(r.store, 'other (1)', [setText('other', 2, 'b', 'copy')]);
      await pull(r, settings);
      r = open(settings);
      expect(r.containerBehind, isEmpty,
          reason: 'the copy reached the container in the last pull');
      expect(await r.pendingForeignOps((k) => settings[k]), isEmpty);
    });

    test('a copy opened before its ops reached the container is behind',
        () async {
      final settings = <String, Object?>{'deviceId': 'me'};
      var r = open(settings);
      r.store.append('other', [
        setText('other', 1, 'a', 'one'),
        setText('other', 2, 'a', 'two'),
      ]);
      await pull(r, settings);
      // A hole-filling op that arrives while the app is closed: its seq is
      // under the watermark, so only the copy's own mark says it is new.
      writeCopy(r.store, 'other (1)', [
        setText('other', 1, 'a', 'one'),
        setText('other', 2, 'b', 'a second version', lamport: 7),
      ]);
      r = open(settings);
      expect(r.containerBehind, contains('pg'));
    });

    test('an op under this device\'s id that it never wrote forks it',
        () async {
      final settings = <String, Object?>{'deviceId': 'me'};
      final r = open(settings);
      var forked = false;
      r.onTakenOver = () => forked = true;
      writeCopy(r.store, 'me (1)', [setText('me', 1, 'x', 'not mine')]);
      final ops = await r.pendingForeignOps((k) => settings[k]);
      expect(ops.single.seq, 1);
      expect(forked, isTrue);
      expect(r.takenOver, isTrue);
    });
  });

  group('two versions under one stamp', () {
    final first = setText('other', 2, 'a', 'from one install');
    final second = setText('other', 2, 'a', 'from another install');
    final base = setText('other', 1, 'a', 'base');

    test('every arrival order gives the same page', () {
      final m1 = Materializer()..applyAll([base, first, second]);
      final m2 = Materializer()..applyAll([base, second, first]);
      final m3 = Materializer()
        ..applyAll([base, second])
        ..dropTails()
        ..apply(first);
      final sorted = [base, first, second]..sort(Op.compare);
      final m4 = Materializer()..applyAll(sorted);
      expect(textOf(m1, 'a'), textOf(m4, 'a'));
      expect(textOf(m2, 'a'), textOf(m4, 'a'));
      expect(textOf(m3, 'a'), textOf(m4, 'a'));
    });

    test('the same op twice is one op', () {
      final m = Materializer()..applyAll([base, first, first]);
      expect(m.divergent, isEmpty);
    });
  });

  group('choosing a version', () {
    Future<SyncRecorder> twoVersions(Map<String, Object?> settings) async {
      final r = open(settings);
      r.store.append('other', [
        setText('other', 1, 'a', 'base'),
        setText('other', 2, 'a', 'from one install'),
      ]);
      writeCopy(r.store, 'other (1)', [
        setText('other', 1, 'a', 'base'),
        setText('other', 2, 'a', 'from another install', lamport: 5),
      ]);
      await pull(r, settings);
      return r;
    }

    test('a box with two versions that cannot merge is listed', () async {
      final r = await twoVersions(<String, Object?>{'deviceId': 'me'});
      final found = await r.versionChoices();
      expect(found, hasLength(1));
      final c = found.single;
      expect(c.pageId, 'pg');
      expect(c.blockId, 'a');
      final texts = {
        for (final v in [c.current, ...c.others])
          (v!['content'] as Map)['text']
      };
      expect(texts, {'from one install', 'from another install'});
    });

    test('versions that touch different boxes are not listed', () async {
      final r = open(<String, Object?>{'deviceId': 'me'});
      r.store.append('other', [setText('other', 1, 'a', 'one box')]);
      writeCopy(r.store, 'other (1)',
          [setText('other', 1, 'b', 'another box', lamport: 4)]);
      final settings = <String, Object?>{'deviceId': 'me'};
      final again = open(settings);
      expect(textOf(again.state, 'a'), 'one box');
      expect(textOf(again.state, 'b'), 'another box');
      expect(await again.versionChoices(), isEmpty);
    });

    test('keeping one version settles it on every device', () async {
      final settings = <String, Object?>{'deviceId': 'me'};
      final r = await twoVersions(settings);
      final c = (await r.versionChoices()).single;
      r.keepVersion(c, c.others.single);
      expect(textOf(r.state, 'a'), (c.others.single!['content'] as Map)['text']);
      expect(await r.versionChoices(), isEmpty);
      // Another device opening the same folder sees it settled too.
      final elsewhere = open(<String, Object?>{'deviceId': 'third'});
      expect(await elsewhere.versionChoices(), isEmpty);
      expect(textOf(elsewhere.state, 'a'), textOf(r.state, 'a'));
    });

    test('keeping both puts the other version beside it', () async {
      final settings = <String, Object?>{'deviceId': 'me'};
      final r = await twoVersions(settings);
      final c = (await r.versionChoices()).single;
      final kept = textOf(r.state, 'a');
      r.keepBoth(c);
      final texts = [
        for (final b in r.state.pages['pg']!.blocks.values)
          (b['content'] as Map)['text']
      ];
      expect(texts, containsAll(['from one install', 'from another install']));
      expect(textOf(r.state, 'a'), kept);
      expect(await r.versionChoices(), isEmpty);
    });
  });

  test('a notebook with no copies opens exactly as before', () {
    // The conformance corpus and the replay pin cover this in full; here, the
    // one rule that changed: distinct stamps keep the order they had.
    final a = setText('x', 1, 'a', 'one', lamport: 3);
    final b = setText('y', 1, 'a', 'two', lamport: 3);
    expect(Op.compare(a, b), lessThan(0));
    expect(Op.compare(a, a), 0);
  });

}
