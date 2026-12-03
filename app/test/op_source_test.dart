// The transport rules of sync-core-rework.md D4 (S3): seq is the contract,
// gaps are reported, resume offsets are checked, and the own log is
// compare-and-append. Conflict copies and second versions of a seq are
// merged (owner, 3 December): see also conflict_copies_test.dart.
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:openote/model/models.dart';
import 'package:openote/sync/device_identity.dart';
import 'package:openote/sync/op.dart';
import 'package:openote/sync/op_log.dart';
import 'package:openote/sync/op_source.dart';
import 'package:openote/sync/sync_recorder.dart';

Op textOp(String device, int seq, String pageId, String text,
        {int? lamport}) =>
    Op(
        device: device,
        seq: seq,
        lamport: lamport ?? seq,
        timestamp: 1,
        kind: OpKind.blockSet,
        data: {
          'pageId': pageId,
          'block': {
            'id': '$device-$seq',
            'type': 'text',
            'x': 0,
            'y': 0,
            'content': {'text': text}
          }
        });

Block text(String id, String t) =>
    Block(id: id, type: BlockType.text, x: 0, y: 0, content: {'text': t});

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('onote_source_'));
  tearDown(() => dir.deleteSync(recursive: true));

  String nbPath() => p.join(dir.path, 'nb.onote');
  OpLogStore store() => OpLogStore.forNotebook(nbPath());

  SyncRecorder open(Map<String, Object?> settings) => SyncRecorder.open(
        notebookId: 'nb',
        notebookPath: nbPath(),
        title: 'Source',
        readSetting: (k) => settings[k],
        writeSetting: (k, v) => settings[k] = v,
        seqOf: () => (settings['seq'] as int?),
        rememberSeq: (s) => settings['seq'] = s,
        materialiseBlobs: false,
      );

  group('contiguousRun', () {
    Map<int, Op> ops(List<int> seqs) =>
        {for (final s in seqs) s: textOp('d', s, 'pg', '$s')};

    test('stops at a missing seq and reports it', () {
      final r = contiguousRun('d', ops([3, 4, 6, 7]), 2,
          holesArePermanent: false);
      expect(r.ops.map((o) => o.seq), [3, 4]);
      expect(r.through, 4);
      expect(r.gaps.single.expected, 5);
      expect(r.gaps.single.found, 6);
    });

    test('in a source where a hole can never fill, reports it and goes on', () {
      final r =
          contiguousRun('d', ops([3, 4, 6, 7]), 2, holesArePermanent: true);
      expect(r.ops.map((o) => o.seq), [3, 4, 6, 7]);
      expect(r.gaps.single.expected, 5);
    });

    // The harness's random-gap run, as a relay would deliver: lines dropped
    // and sent again later. The watermark never passes a seq it has not had.
    test('random gaps over 1,000 seeds never advance past one', () {
      for (var seed = 0; seed < 1000; seed++) {
        final rng = Random(seed);
        final total = 20 + rng.nextInt(40);
        final delivered = <int, Op>{};
        var watermark = 0;
        final folded = <int>[];
        while (watermark < total) {
          // A burst arrives with holes in it.
          for (var k = 0; k < 1 + rng.nextInt(6); k++) {
            final s = watermark + 1 + rng.nextInt(8);
            if (s <= total) delivered[s] = textOp('d', s, 'pg', '$s');
          }
          final r = contiguousRun(
              'd',
              {
                for (final e in delivered.entries)
                  if (e.key > watermark) e.key: e.value
              },
              watermark,
              holesArePermanent: false);
          for (final o in r.ops) {
            expect(delivered.containsKey(o.seq), isTrue);
            folded.add(o.seq);
          }
          watermark = r.through ?? watermark;
          for (var q = 1; q <= watermark; q++) {
            expect(delivered.containsKey(q), isTrue,
                reason: 'seed $seed: watermark $watermark passed missing $q');
          }
        }
        expect(folded, [for (var q = 1; q <= total; q++) q],
            reason: 'seed $seed: every op once, in order');
      }
    });
  });

  group('LogDirOpSource', () {
    test('a conflict copy X (1).oplog is merged, and named', () async {
      final s = store();
      s.append('other', [textOp('other', 1, 'pg', 'one')]);
      File(p.join(s.opsDir.path, 'other (1).oplog')).writeAsStringSync(
          '${textOp('other', 1, 'pg', 'one').encode()}\n'
          '${textOp('other', 2, 'pg', 'copy only').encode()}\n');
      final batch = await LogDirOpSource(s, self: 'me').opsAfter({});
      expect(batch.ops.map((o) => o.seq), [1, 2],
          reason: 'seq 1 twice is one op; seq 2 exists only in the copy');
      expect(batch.strays, ['other (1)']);
      expect(batch.through['other'], 2);
    });

    test('the recorder does not re-apply a conflict copy on every pull',
        () async {
      final settings = <String, Object?>{'deviceId': 'me'};
      final rec = open(settings);
      final s = rec.store;
      s.append('other', [textOp('other', 1, 'pg', 'one')]);
      File(p.join(s.opsDir.path, 'other (1).oplog')).writeAsStringSync(
          '${textOp('other', 1, 'pg', 'one').encode()}\n');
      final first = await rec.pendingForeignOps((k) => settings[k]);
      expect(first, hasLength(1));
      rec.applyForeign(first);
      rec.commitPulled((k, v) => settings[k] = v);
      expect(await rec.pendingForeignOps((k) => settings[k]), isEmpty,
          reason: 'before S3 the copy was read under its file name, whose '
              'watermark never moved, so it came back on every pull');
      expect(rec.lastBatch!.strays, ['other (1)']);
    });

    test('a replaced, longer log is noticed and read from the start',
        () async {
      final settings = <String, Object?>{'deviceId': 'me'};
      final rec = open(settings);
      final s = rec.store;
      s.append('other', [
        textOp('other', 1, 'pg', 'one'),
        textOp('other', 2, 'pg', 'two'),
      ]);
      final first = await rec.pendingForeignOps((k) => settings[k]);
      rec.applyForeign(first);
      rec.commitPulled((k, v) => settings[k] = v);
      // A different log of the same device id, longer than the old one: the
      // saved offset now lands inside one of its lines.
      s.logFor('other').writeAsStringSync([
        for (var i = 1; i <= 5; i++)
          textOp('other', i, 'pg', 'a different and longer line number $i',
                  lamport: 100 + i)
              .encode()
      ].join('\n'));
      s.logFor('other').writeAsStringSync('\n', mode: FileMode.append);
      final again = await rec.pendingForeignOps((k) => settings[k]);
      expect(rec.lastBatch!.forks, ['other']);
      // Read from the start, so seq 3 is not lost mid-line. Its 1 and 2 are
      // different ops from the 1 and 2 already folded: both are history.
      expect(again.map((o) => o.seq), [1, 2, 3, 4, 5]);
      rec.applyForeign(again);
      expect(rec.state.divergent, {('other', 1), ('other', 2)});
    });

    test('a seq written twice with different content is folded and reported',
        () async {
      final s = store();
      s.append('other', [
        textOp('other', 1, 'pg', 'one'),
        textOp('other', 2, 'pg', 'two'),
        textOp('other', 2, 'pg', 'two, from a second writer'),
      ]);
      final batch = await LogDirOpSource(s, self: 'me').opsAfter({});
      expect(batch.duplicates.single.seq, 2);
      expect(batch.ops.map((o) => o.seq), [1, 2, 2],
          reason: 'both versions are history, in the total order');
    });

    test('a hole in a log is reported and read past', () async {
      final s = store();
      s.append('other', [
        textOp('other', 1, 'pg', 'one'),
        textOp('other', 3, 'pg', 'three'),
      ]);
      final batch = await LogDirOpSource(s, self: 'me').opsAfter({});
      expect(batch.ops.map((o) => o.seq), [1, 3]);
      expect(batch.gaps.single.expected, 2);
      expect(batch.through['other'], 3);
    });
  });

  group('the own log', () {
    test('an append that throws leaves no seq gap', () {
      final settings = <String, Object?>{'deviceId': 'me'};
      final rec = open(settings);
      rec.page('pg', [text('a', 'one')], PageProps());
      rec.debugBeforeAppend = () => throw const FileSystemException('full');
      expect(() => rec.page('pg', [text('a', 'two')], PageProps()),
          throwsA(isA<FileSystemException>()));
      rec.debugBeforeAppend = null;
      rec.page('pg', [text('a', 'three')], PageProps());
      final seqs = rec.store.readDevice('me').map((o) => o.seq).toList();
      expect(seqs, [for (var i = 1; i <= seqs.length; i++) i]);
    });

    test('edits that measure a patch and keep the whole block leave no hole',
        () {
      // `_diffText` builds a patch and a whole-block op to compare sizes;
      // before S3 each discarded candidate used up a seq.
      final rec = open(<String, Object?>{'deviceId': 'me'});
      Block at(String t) => Block(
          id: 'a',
          type: BlockType.text,
          x: 0,
          y: 0,
          createdAt: 1,
          content: {'text': t});
      rec.page('pg', [at('short')], PageProps());
      rec.page('pg', [at('entirely rewritten, nothing kept')], PageProps());
      rec.page('pg', [at('entirely rewritten, nothing kept!')], PageProps());
      final seqs = rec.store.readDevice('me').map((o) => o.seq).toList();
      expect(seqs, [for (var i = 1; i <= seqs.length; i++) i]);
    });

    test('two recorders on one log: the second forks, nothing is skipped',
        () async {
      // Two installations that each believe they are device "me": a restored
      // or cloned install, with its own settings.
      final a = <String, Object?>{'deviceId': 'me'};
      final b = <String, Object?>{'deviceId': 'me'};
      final first = open(a);
      var second = open(b);
      first.page('pg', [text('x', 'from the first')], PageProps());
      var forked = false;
      second.onTakenOver = () {
        DeviceIdentity.forkNow(
            writeSetting: (k, v) => b[k] = v,
            rememberSeq: (s) => b['seq'] = s);
        forked = true;
      };
      expect(() => second.page('pg', [text('y', 'from the second')], PageProps()),
          throwsA(isA<OpLogTakenOver>()));
      expect(forked, isTrue);
      expect(first.store.readDevice('me'), hasLength(first.opsWritten),
          reason: 'nothing of the second writer went into the first\'s log');
      second = open(b);
      expect(second.device.id, isNot('me'));
      second.page('pg', [text('y', 'from the second')], PageProps());

      // A third device reads both writers, contiguous, with nothing skipped.
      final batch = await LogDirOpSource(store(), self: 'third').opsAfter({});
      expect(batch.hasProblems, isFalse);
      expect(batch.ops.map((o) => o.device).toSet(), {'me', second.device.id});
    });
  });
}
