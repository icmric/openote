// The multi-device harness over many seeds (sync-core-rework.md §5, S0).
// See test/sync_harness/harness.dart for the devices, the network and the
// invariants. Every failure prints its seed; rerun one with
//   ONOTE_SIM_SEED=<seed> flutter test test/sync_harness_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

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
  },
      timeout: const Timeout(Duration(minutes: 3)),
      // Before the rework: 456 of 1,000 seeds broke an invariant (lost edits
      // and phantom removals from the save, divergence from the replay).
      skip: 'S2: lost and phantom writes (D1); S1: convergence (D2)');
}
