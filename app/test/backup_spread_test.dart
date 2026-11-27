// Backups spread out by age, scaled by how often they are taken (restore plan,
// step A). The rule is `backupsToRemove`; the file side is `mirrorNotebook`.
//
// Everything here runs on a folder this test makes. No notebook is opened.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:openote/sync/mirrors.dart';
import 'package:path/path.dart' as p;

const hour = Duration(hours: 1);
const day = Duration(days: 1);

/// A year (or more) of use: copies taken from 9 to 6 on the days [used] says,
/// no closer than [every], each followed by the prune. Returns the ages kept at
/// the end, newest first, and checks the rules after every single copy.
List<Duration> simulate(
    {required Duration every,
    required int keep,
    required bool Function(int day) used,
    int days = 365}) {
  final start = DateTime(2026, 1, 1);
  var copies = <DateTime>[];
  DateTime? last;
  for (var d = 0; d < days; d++) {
    if (!used(d)) continue;
    for (var h = 9; h < 18; h++) {
      final now = start.add(Duration(days: d, hours: h));
      if (last != null && now.difference(last) < every) continue;
      last = now;
      final before = [...copies, now];
      final gone = backupsToRemove(before, now, every, keep);
      copies = before.where((c) => !gone.contains(c)).toList();
      expect(copies, contains(now), reason: 'the newest is never removed');
      expect(copies.length, lessThanOrEqualTo(keep));
      // Only surplus goes: nothing is removed while there is room.
      if (before.length <= keep) expect(gone, isEmpty);
    }
  }
  final now = copies.reduce((a, b) => a.isAfter(b) ? a : b);
  return [for (final c in copies.reversed) now.difference(c)];
}

void main() {
  group('how far back copies reach', () {
    test('scales with how often, capped at a month', () {
      expect(backupWindow(hour, 10), const Duration(hours: 40));
      expect(backupWindow(const Duration(hours: 6), 10), const Duration(days: 10));
      expect(backupWindow(day, 10), const Duration(days: 30));
      expect(backupWindow(const Duration(days: 2), 10), const Duration(days: 30));
      expect(backupWindow(const Duration(days: 2), 3), const Duration(days: 24));
    });

    test('but never shorter than the copies end to end', () {
      // Fortnightly copies cannot all fit inside a month.
      expect(backupWindow(const Duration(days: 14), 5), const Duration(days: 70));
    });
  });

  group('a simulated year', () {
    test('every 6 hours, keep 10: all within 10 days, most of them recent', () {
      final ages = simulate(
          every: const Duration(hours: 6), keep: 10, used: (_) => true);
      expect(ages, hasLength(10));
      expect(ages.last, lessThanOrEqualTo(const Duration(days: 10)));
      // More of them recent: at least half are under three days old.
      expect(ages.where((a) => a < const Duration(days: 3)).length,
          greaterThanOrEqualTo(5));
    });

    test('every day, keep 10: nothing much over a month', () {
      final ages = simulate(every: day, keep: 10, used: (_) => true);
      expect(ages, hasLength(10));
      expect(ages.last, lessThanOrEqualTo(const Duration(days: 30)));
      expect(ages.where((a) => a <= const Duration(days: 7)).length,
          greaterThanOrEqualTo(5));
    });

    test('gaps widen with age', () {
      final ages = simulate(every: day, keep: 10, used: (_) => true);
      final gaps = [for (var i = 1; i < ages.length; i++) ages[i] - ages[i - 1]];
      // The oldest gap is several times the newest.
      expect(gaps.last, greaterThanOrEqualTo(gaps.first * 3));
    });

    test('keep 3 for size: three copies, the newest among them', () {
      final ages = simulate(
          every: const Duration(days: 2), keep: 3, used: (_) => true);
      expect(ages, hasLength(3));
      expect(ages.first, Duration.zero);
    });

    test('keep 1: only the newest', () {
      final ages = simulate(
          every: const Duration(days: 2), keep: 1, used: (_) => true);
      expect(ages, [Duration.zero]);
    });

    test('weekdays only', () {
      final ages = simulate(
          every: const Duration(hours: 6), keep: 10, used: (d) => d % 7 < 5);
      expect(ages, hasLength(10));
      expect(ages.last, lessThanOrEqualTo(const Duration(days: 10)));
    });

    test('a long break keeps the copies from before it', () {
      final ages = simulate(
          every: const Duration(hours: 6),
          keep: 10,
          days: 486,
          used: (d) => d < 365 || d == 485);
      expect(ages, hasLength(10));
      expect(ages.where((a) => a > const Duration(days: 100)).length,
          greaterThanOrEqualTo(7),
          reason: 'nothing old goes until newer copies replace it');
    });
  });

  group('the backup folder', () {
    late Directory root, src, dest;
    late String copies;

    setUp(() {
      root = Directory.systemTemp.createTempSync('onote_backup_spread_');
      src = Directory(p.join(root.path, 'Notes.onotebook'))..createSync();
      File(p.join(src.path, 'a.oplog')).writeAsStringSync('{}\n');
      dest = Directory(p.join(root.path, 'backups'))..createSync();
      copies = p.join(dest.path, 'Notes.onotebook');
    });
    tearDown(() {
      try {
        root.deleteSync(recursive: true);
      } catch (_) {}
    });

    List<String> names() => Directory(copies)
        .listSync()
        .whereType<Directory>()
        .map((d) => p.basename(d.path))
        .toList()
      ..sort();

    test('no copy until one is due, read from the folder', () async {
      final t = MirrorTarget(path: dest.path, keepVersions: 10);
      final first = DateTime(2026, 11, 1, 9);
      expect(await mirrorNotebook(src.path, t, now: first), isNotNull);
      // A restart remembers nothing; the folder does.
      expect(
          await mirrorNotebook(src.path, t,
              now: first.add(const Duration(hours: 47))),
          isNull);
      expect(
          await mirrorNotebook(src.path, t,
              now: first.add(const Duration(hours: 48))),
          isNotNull);
      expect(names(), hasLength(2));
    });

    test('"Copy now" takes one whether due or not', () async {
      final t = MirrorTarget(path: dest.path, keepVersions: 10);
      final first = DateTime(2026, 11, 1, 9);
      await mirrorNotebook(src.path, t, now: first);
      expect(
          await mirrorNotebook(src.path, t,
              now: first.add(const Duration(minutes: 5)), force: true),
          isNotNull);
      expect(names(), hasLength(2));
    });

    test('the same second twice keeps one whole copy', () async {
      final t = MirrorTarget(path: dest.path, keepVersions: 10);
      final at = DateTime(2026, 11, 1, 9);
      await mirrorNotebook(src.path, t, now: at);
      await mirrorNotebook(src.path, t, now: at, force: true);
      expect(names(), ['2026-11-01_090000']);
    });

    test('folders it did not write, or dated later, are never removed',
        () async {
      for (final n in [
        'my notes',
        '2026-13-40_250000', // not a real date
        '2027-01-01_090000', // after now: the clock was changed
      ]) {
        Directory(p.join(copies, n)).createSync(recursive: true);
      }
      final t = MirrorTarget(
          path: dest.path, keepVersions: 1, every: const Duration(minutes: 1));
      for (var i = 0; i < 3; i++) {
        await mirrorNotebook(src.path, t,
            now: DateTime(2026, 11, 1, 9, i));
      }
      expect(names(), [
        '2026-11-01_090200',
        '2026-13-40_250000',
        '2027-01-01_090000',
        'my notes',
      ]);
    });

    test('a half-written copy is not counted, and goes after a day', () async {
      final stale = Directory(p.join(copies, '2026-10-01_090000.partial'))
        ..createSync(recursive: true);
      final t = MirrorTarget(path: dest.path, keepVersions: 10);
      // Not counted: the first real copy is still due.
      expect(
          await mirrorNotebook(src.path, t,
              now: DateTime.now().add(const Duration(days: 2))),
          isNotNull);
      expect(stale.existsSync(), isFalse,
          reason: 'its folder was last changed more than a day before');
      expect(names().where((n) => n.endsWith('.partial')), isEmpty);
    });

    test('the schedule is saved with the backup', () {
      const t = MirrorTarget(
          path: 'x', keepVersions: 3, every: Duration(hours: 6));
      final back = MirrorTarget.fromJson(t.toJson())!;
      expect(back.every, const Duration(hours: 6));
      expect(back.keepVersions, 3);
      // Saved before backups had a schedule.
      expect(MirrorTarget.fromJson({'path': 'x', 'keep': 10})!.every,
          MirrorTarget.defaultBackupEvery);
    });
  });
}
