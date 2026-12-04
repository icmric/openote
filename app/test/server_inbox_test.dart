// Receiving a server notebook into its log folder (step 7c of
// docs/server/13-app-sync-plan.md): never a hole, never this device's own
// log, every line checked, `have` only after the lines are on disk. Temp
// folders only.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/sync/op_log.dart';
import 'package:openote/sync/op_source.dart';
import 'package:openote/sync/server_inbox.dart';
import 'package:openote/sync/server_wire.dart';

const _me = '0198f3c2-0000-7000-8000-00000000d001';
const _ann = '0198f3c2-0000-7000-8000-00000000d002';
const _bob = '0198f3c2-0000-7000-8000-00000000d003';

String _line(String dev, int seq, [String text = 'x']) => jsonEncode({
      'v': 1,
      'dev': dev,
      'seq': seq,
      'lc': seq,
      'ts': 1796083200000,
      'enc': 'none',
      'op': 'text.set',
      'd': {'text': '$text $seq', 'z': 'unknown fields kept'},
    });

Frame _batch(int pos, String dev, int first, int last,
    {String? log, bool deflate = true, List<String>? lines}) {
  final b = encodeBatch(
      lines ?? [for (var s = first; s <= last; s++) _line(dev, s)],
      deflate: deflate);
  return Frame({
    't': 'batch',
    'pos': pos,
    'log': log ?? dev,
    'device': dev,
    'firstSeq': first,
    'lastSeq': last,
    'size': b.body.length,
    'codec': b.codec,
  }, b.body);
}

Map<String, dynamic> _welcome(
        {String epoch = 'e1',
        int lastPos = 10,
        List<Map<String, dynamic>> logs = const []}) =>
    {
      't': 'welcome',
      'epoch': epoch,
      'level': 'write',
      'state': 'active',
      'lastPos': lastPos,
      'logs': logs,
      'people': [
        {'device': _ann, 'name': 'Ms Patel', 'role': 'lead'}
      ],
    };

void main() {
  late Directory dir;
  late ServerInbox inbox;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('onote_inbox_');
    inbox = ServerInbox(dir.path, self: _me);
  });
  tearDown(() => dir.deleteSync(recursive: true));

  List<int> seqs(String log) =>
      [for (final o in OpLogStore(dir).readDevice(log)) o.seq];

  test('batches in order are appended byte for byte, and have follows', () {
    inbox.welcome(_welcome());
    expect(inbox.batch(_batch(1, _ann, 1, 3)), isTrue);
    expect(inbox.batch(_batch(2, _bob, 1, 1, deflate: false)), isTrue);
    expect(inbox.batch(_batch(3, _ann, 4, 5)), isTrue);
    inbox.caughtUp();
    expect(seqs(_ann), [1, 2, 3, 4, 5]);
    expect(seqs(_bob), [1]);
    // Exactly the lines the device wrote, unknown fields and all.
    expect(File('${dir.path}/ops/$_ann.oplog').readAsStringSync(),
        '${[for (var s = 1; s <= 5; s++) _line(_ann, s)].join('\n')}\n');
    expect(ServerNotebookState.load(dir.path).have, 3);
    expect(ServerNotebookState.load(dir.path).people[_ann], 'Ms Patel');
  });

  test('a repeat or an overlap writes nothing twice', () {
    inbox.welcome(_welcome());
    inbox.batch(_batch(1, _ann, 1, 3));
    // The same batch again at a later position (a resend stored twice would
    // never happen, but a reconnect can repeat): nothing written.
    expect(inbox.batch(_batch(2, _ann, 1, 3)), isFalse);
    // Overlapping: only the new seqs.
    expect(inbox.batch(_batch(3, _ann, 2, 5)), isTrue);
    expect(seqs(_ann), [1, 2, 3, 4, 5]);
  });

  test('a gap is held, not written, and have stops before it', () {
    inbox.welcome(_welcome());
    inbox.batch(_batch(1, _ann, 1, 2));
    expect(inbox.batch(_batch(2, _ann, 5, 6)), isFalse);
    // Others still come in, but have may not move past the hole.
    expect(inbox.batch(_batch(3, _bob, 1, 1)), isTrue);
    inbox.caughtUp();
    expect(seqs(_ann), [1, 2]);
    expect(inbox.held, isTrue);
    expect(ServerNotebookState.load(dir.path).have, 1);
    expect(inbox.problems.single.log, _ann);

    // The next connection reads again from have: the batch already written is
    // skipped, and once the missing seqs come, all of it lands in order.
    final again = ServerInbox(dir.path, self: _me)..welcome(_welcome());
    expect(again.batch(_batch(2, _ann, 3, 4)), isTrue);
    expect(again.batch(_batch(3, _ann, 5, 6)), isTrue);
    expect(again.batch(_batch(4, _bob, 1, 1)), isFalse);
    again.caughtUp();
    expect(seqs(_ann), [1, 2, 3, 4, 5, 6]);
    expect(seqs(_bob), [1]);
    expect(ServerNotebookState.load(dir.path).have, 4);
  });

  test("this device's own log is never written", () {
    final r = inbox.welcome(_welcome(logs: [
      {'log': _me, 'device': _me, 'lastSeq': 7, 'retired': false}
    ]));
    expect(r.serverSeq, 7);
    expect(inbox.batch(_batch(1, _me, 1, 7)), isFalse);
    expect(File('${dir.path}/ops/$_me.oplog').existsSync(), isFalse);
    // ...but the position is had.
    inbox.caughtUp();
    expect(ServerNotebookState.load(dir.path).have, 1);
  });

  test('a line from another device, a seq out of place, a short batch or a '
      'bad body is held and nothing of it is written', () {
    inbox.welcome(_welcome());
    expect(inbox.batch(_batch(1, _ann, 1, 2, lines: [_line(_ann, 1), _line(_bob, 2)])),
        isFalse);
    expect(inbox.batch(_batch(2, _ann, 1, 2, lines: [_line(_ann, 1), _line(_ann, 3)])),
        isFalse);
    expect(inbox.batch(_batch(3, _ann, 1, 3, lines: [_line(_ann, 1), _line(_ann, 2)])),
        isFalse);
    expect(inbox.batch(_batch(4, _ann, 1, 1, lines: ['not json'])), isFalse);
    final bad = Frame({..._batch(5, _ann, 1, 1).header, 'codec': 'jsonl+zstd'},
        _batch(5, _ann, 1, 1).body);
    expect(inbox.batch(bad), isFalse);
    expect(inbox.batch(_batch(6, _ann, 1, 1, log: '../../evil')), isFalse);
    expect(File('${dir.path}/ops/$_ann.oplog').existsSync(), isFalse);
    expect(inbox.problems, hasLength(6));
  });

  test('an imported log keeps its permanent holes', () {
    const copy = '$_ann (1)';
    inbox.welcome(_welcome(logs: [
      {'log': _ann, 'device': _ann, 'lastSeq': 12, 'retired': true, 'imported': true},
      {'log': copy, 'device': _ann, 'lastSeq': 1, 'retired': true, 'imported': true},
    ]));
    expect(inbox.batch(_batch(1, _ann, 5, 7)), isTrue);
    expect(inbox.batch(_batch(2, _ann, 12, 12)), isTrue);
    expect(
        inbox.batch(_batch(3, _ann, 1, 1, log: copy)), isTrue);
    expect(seqs(_ann), [5, 6, 7, 12]);
    // The copy is a file of its own, read like any conflict copy.
    expect(File('${dir.path}/ops/$copy.oplog').existsSync(), isTrue);
    expect(OpLogStore(dir).logNames().strays, [copy]);
  });

  test('device documents land beside the logs; our own is left alone', () {
    inbox.welcome(_welcome());
    expect(inbox.device({'device': _ann, 'doc': {'name': 'Laptop', 'formats': 3}, 'pos': 1}),
        isTrue);
    expect(inbox.device({'device': _me, 'doc': {'name': 'not mine'}, 'pos': 2}), isFalse);
    expect(OpLogStore(dir).readDeviceFiles().keys, [_ann]);
  });

  test('a new epoch, or the server behind us, starts again from 0 and '
      'writes nothing twice', () {
    inbox.welcome(_welcome());
    inbox.batch(_batch(1, _ann, 1, 3));
    inbox.caughtUp();
    final restored = ServerInbox(dir.path, self: _me);
    final r = restored.welcome(_welcome(epoch: 'e2', lastPos: 1));
    expect(r.reset, isTrue);
    expect(restored.state.have, 0);
    expect(restored.batch(_batch(1, _ann, 1, 3)), isFalse);
    expect(restored.batch(_batch(2, _ann, 4, 4)), isTrue);
    expect(seqs(_ann), [1, 2, 3, 4]);

    final behind = ServerInbox(dir.path, self: _me);
    behind.state.have = 9;
    expect(behind.welcome(_welcome(epoch: 'e2', lastPos: 5)).reset, isTrue);
  });

  test('what the inbox writes is what the app reads: LogDirOpSource folds '
      'it with no gaps', () async {
    inbox.welcome(_welcome());
    inbox.batch(_batch(1, _ann, 1, 3));
    inbox.batch(_batch(2, _bob, 1, 2));
    final b = await LogDirOpSource(OpLogStore(dir), self: _me).opsAfter({});
    expect(b.ops, hasLength(5));
    expect(b.through, {_ann: 3, _bob: 2});
    expect(b.hasProblems, isFalse);
  });
}
