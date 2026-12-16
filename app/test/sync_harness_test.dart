// The multi-device harness over many seeds (sync-core-rework.md §5, S0).
// See test/sync_harness/harness.dart for the devices, the network and the
// invariants. Every failure prints its seed; rerun one with
//   ONOTE_SIM_SEED=<seed> flutter test test/sync_harness_test.dart
//
// Before the rework, 456 of 1,000 seeds broke an invariant: lost edits and
// phantom removals from the save, and divergence from the replay. S1 fixed the
// divergence and S2 the lost and phantom writes.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/sync/sync_recorder.dart';

import 'sync_harness/harness.dart';

void main() {
  final one = int.tryParse(Platform.environment['ONOTE_SIM_SEED'] ?? '');
  final seeds = one != null ? [one] : List.generate(1000, (i) => i);

  test('three devices, 1,000 seeds: they converge, and no save loses an edit '
      'or writes one the user did not make', () async {
    final failures = await runSeeds(seeds);
    expect(failures, isEmpty,
        reason: '${failures.length} of ${seeds.length} seeds broke an '
            'invariant:\n${failures.take(10).join('\n')}');
  }, timeout: const Timeout(Duration(minutes: 20)));

  test('through an Openote Server: 1,000 seeds, and 300 with cold starts '
      'and two people in one box (docs/server/13 §11)', () async {
    var failures = await runSeeds(seeds, server: true);
    failures += await runSeeds(one != null ? seeds : seeds.take(300),
        devices: 2, coldStarts: true, steps: 60, tokens: true, server: true);
    expect(failures, isEmpty,
        reason: '${failures.length} seeds broke an '
            'invariant:\n${failures.take(10).join('\n')}');
  }, timeout: const Timeout(Duration(minutes: 20)));

  test('500 longer runs with frequent cold starts, which reach the three-way '
      'merge', () async {
    final mergesBefore = SyncRecorder.debugMerges;
    final failures = await runSeeds(one != null ? seeds : seeds.take(500),
        coldStarts: true, steps: 120);
    expect(failures, isEmpty,
        reason: '${failures.length} seeds broke an '
            'invariant:\n${failures.take(10).join('\n')}');
    // Both devices changed one block: without this the invariants above say
    // nothing about the merge.
    if (one == null) {
      expect(SyncRecorder.debugMerges - mergesBefore, greaterThan(100));
    }
  }, timeout: const Timeout(Duration(minutes: 20)));

  test('two people typing in one box before either saw the other: 1,000 '
      'seeds, and every word typed is on the page at the end (S9)', () async {
    final repairsBefore = SyncRecorder.debugRepairs;
    final failures = await runSeeds(seeds,
        devices: 2, coldStarts: true, steps: 60, tokens: true);
    expect(failures, isEmpty,
        reason: '${failures.length} of ${seeds.length} seeds broke an '
            'invariant:\n${failures.take(10).join('\n')}');
    // The case happened, or the check above says nothing.
    if (one == null) {
      expect(SyncRecorder.debugRepairs - repairsBefore, greaterThan(100));
    }
  }, timeout: const Timeout(Duration(minutes: 20)));

  test('500 runs with conflict copies: a fifth device written by two installs '
      'and stale copies of every log, received in every order', () async {
    final failures = await runSeeds(one != null ? seeds : seeds.take(500),
        coldStarts: true, steps: 80, copies: true);
    expect(failures, isEmpty,
        reason: '${failures.length} seeds broke an '
            'invariant:\n${failures.take(10).join('\n')}');
  }, timeout: const Timeout(Duration(minutes: 20)));
}
