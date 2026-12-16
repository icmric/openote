// The multi-device harness through an Openote Server (docs/server/13 §11).
// See test/sync_harness/harness.dart for the devices, the network and the
// invariants. Every failure prints its seed; rerun one with
//   ONOTE_SIM_SEED=<seed> flutter test test/sync_harness_server_test.dart
//
// A file of its own, apart from sync_harness_test.dart, so that CI's
// file-by-file sharing puts it on a different machine from the other
// harness runs. Every delivery through the server saves the inbox's state
// with a flushed write, about twice the flushed writes of a run without the
// server, and a flushed write is slow on a Windows runner: the 1,000 seeds
// and the 300 with cold starts together did not finish in 20 minutes there
// (16 December), while on Linux they take under two. So each half is its
// own test, with time of its own.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'sync_harness/harness.dart';

void main() {
  final one = int.tryParse(Platform.environment['ONOTE_SIM_SEED'] ?? '');
  final seeds = one != null ? [one] : List.generate(1000, (i) => i);

  test('through an Openote Server: 1,000 seeds, three devices', () async {
    final failures = await runSeeds(seeds, server: true);
    expect(failures, isEmpty,
        reason: '${failures.length} seeds broke an '
            'invariant:\n${failures.take(10).join('\n')}');
  }, timeout: const Timeout(Duration(minutes: 30)));

  test('through an Openote Server: 300 seeds with cold starts and two '
      'people in one box', () async {
    final failures = await runSeeds(one != null ? seeds : seeds.take(300),
        devices: 2, coldStarts: true, steps: 60, tokens: true, server: true);
    expect(failures, isEmpty,
        reason: '${failures.length} seeds broke an '
            'invariant:\n${failures.take(10).join('\n')}');
  }, timeout: const Timeout(Duration(minutes: 30)));
}
