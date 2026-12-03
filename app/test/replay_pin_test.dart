// The replay pin (sync-core-rework.md §5, S0): proof that the sync rework
// leaves every existing notebook meaning exactly what it means today.
//
// Point ONOTE_REPLAY_LOGS at a folder holding COPIES of real notebooks'
// `.onotebook` folders (never the real ones, and never a folder a cloud client
// syncs). Every folder under it that has an `ops/` folder is replayed, and a
// sha256 of each page, node, the blob set and the meta is written to
// ONOTE_REPLAY_GOLDEN (default: `replay-pin.json` beside the logs folder, so
// outside the repository). The first run writes it; every later run compares.
//
//   ONOTE_REPLAY_LOGS=/path/to/copies flutter test test/replay_pin_test.dart
//
// Run once before S1 and again after each step. The logs are only read.
// Without the variable the test is skipped; the committed synthetic half runs
// in CI as `sync_conformance_test.dart`.
//
// The replay is the one the app does at open (`SyncRecorder.open`: read every
// log, sort, apply), plus, from S1, the same ops delivered device by device in
// an interleaved arrival order, which must give the same digest.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:openote/sync/materializer.dart';
import 'package:openote/sync/op.dart';
import 'package:openote/sync/op_log.dart';

import 'sync_harness/digest.dart';

/// Every directory under [root] (itself included) that holds an `ops/`.
List<Directory> notebookLogDirs(Directory root) {
  final out = <Directory>[];
  if (Directory(p.join(root.path, 'ops')).existsSync()) out.add(root);
  for (final e in root.listSync(recursive: true, followLinks: false)) {
    if (e is Directory &&
        p.basename(e.path) != 'ops' &&
        Directory(p.join(e.path, 'ops')).existsSync()) {
      out.add(e);
    }
  }
  out.sort((a, b) => a.path.compareTo(b.path));
  return out;
}

/// [ops] in an arrival order a transport could produce: each device's ops in
/// seq order, devices interleaved at random.
List<Op> interleaved(List<Op> ops, Random rng) {
  final byDevice = <String, List<Op>>{};
  for (final o in ops) {
    (byDevice[o.device] ??= []).add(o);
  }
  for (final l in byDevice.values) {
    l.sort((a, b) => a.seq.compareTo(b.seq));
  }
  final queues = byDevice.values.where((l) => l.isNotEmpty).toList();
  final at = List<int>.filled(queues.length, 0);
  final out = <Op>[];
  while (out.length < ops.length) {
    final i = rng.nextInt(queues.length);
    if (at[i] >= queues[i].length) continue;
    out.add(queues[i][at[i]++]);
  }
  return out;
}

void main() {
  final logs = Platform.environment['ONOTE_REPLAY_LOGS'];

  test('replay pin over copies of real notebooks', () {
    final root = Directory(logs!);
    expect(root.existsSync(), isTrue, reason: '$logs does not exist');
    final golden = File(Platform.environment['ONOTE_REPLAY_GOLDEN'] ??
        p.join(p.dirname(root.absolute.path), 'replay-pin.json'));

    final now = <String, Map<String, String>>{};
    for (final dir in notebookLogDirs(root)) {
      final store = OpLogStore(dir);
      final all = store.readAll(); // sorted, as SyncRecorder.open replays it
      final m = Materializer()..applyAll(all);
      final key = p.relative(dir.path, from: root.path);
      now[key] = hashedDigest(m);
      // ignore: avoid_print
      print('$key: ${all.length} ops, ${m.pages.length} pages, '
          '${m.nodes.length} nodes');
    }
    expect(now, isNotEmpty, reason: 'no folder with an ops/ under $logs');

    if (!golden.existsSync()) {
      golden.writeAsStringSync(
          const JsonEncoder.withIndent('  ').convert(now));
      // ignore: avoid_print
      print('wrote the pin: ${golden.path}');
      return;
    }
    final want = (jsonDecode(golden.readAsStringSync()) as Map)
        .map((k, v) => MapEntry(k as String, (v as Map).cast<String, String>()));
    for (final k in {...want.keys, ...now.keys}) {
      expect(now[k], isNotNull, reason: '$k is in the pin but not in the logs');
      expect(want[k], isNotNull, reason: '$k is new since the pin was written');
      expect(digestDiff(now[k]!, want[k]!), isEmpty,
          reason: '$k replays differently from when the pin was written');
    }
  }, skip: logs == null ? 'set ONOTE_REPLAY_LOGS to a folder of copies' : false);
}
