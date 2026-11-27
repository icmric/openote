/// Mirrors and backups: keeping a second copy of a notebook somewhere else.
///
/// **Mirror vs sync — the distinction that matters.** A *sync* folder is where
/// the notebook lives; other devices write their own logs into it and the
/// merge is two-way. A *mirror* is one-way and passive: after every save we
/// copy the notebook out to another location, and nothing is ever read back.
/// That makes a mirror safe to point anywhere — a second cloud provider, a
/// USB stick, a NAS — without any risk of two writers, because the mirror is
/// never a source.
///
/// A **backup** is a mirror with history: instead of overwriting one copy it
/// writes a timestamped snapshot and prunes old ones. Same one-way property.
///
/// The LOGS are deliberately dumb file copies: append-only files plus
/// content-addressed blobs, so copying them is correct by construction. The
/// `.onote` container is not — it is an open WAL database, and a backup asks
/// SQLite itself for a consistent copy rather than copying the file behind its
/// back.
library;

import 'dart:io';
import 'dart:math' as math;

import 'package:path/path.dart' as p;

/// A configured destination for one notebook.
class MirrorTarget {
  const MirrorTarget({
    required this.path,
    required this.keepVersions,
    this.label,
    this.every = defaultBackupEvery,
  });

  /// How often a backup takes a new copy unless asked to (owner, 27 November
  /// 2026: "every two days by default, from hourly to fortnightly").
  static const defaultBackupEvery = Duration(days: 2);
  static const defaultBackupKeep = 10;

  /// What the sync dialog offers. A value saved from elsewhere that is not in
  /// these lists is still honoured, and shown alongside them.
  static const backupEveryChoices = [
    Duration(hours: 1),
    Duration(hours: 6),
    Duration(days: 1),
    Duration(days: 2),
    Duration(days: 7),
    Duration(days: 14),
  ];
  static const backupKeepChoices = [1, 2, 3, 5, 10, 20];

  /// Directory to copy into. The notebook lands in a subdirectory named after
  /// itself, so one target can hold several notebooks.
  final String path;

  /// 0 = plain mirror (one copy, overwritten).
  /// >0 = backup: keep at most this many dated copies, spread out by
  /// [backupsToRemove].
  final int keepVersions;

  final String? label;

  /// A backup takes a new copy only when its newest is at least this old.
  /// Ignored by a mirror, which copies on every run.
  final Duration every;

  bool get isBackup => keepVersions > 0;

  MirrorTarget copyWith({int? keepVersions, Duration? every}) => MirrorTarget(
        path: path,
        keepVersions: keepVersions ?? this.keepVersions,
        label: label,
        every: every ?? this.every,
      );

  Map<String, dynamic> toJson() => {
        'path': path,
        'keep': keepVersions,
        if (isBackup) 'everyMinutes': every.inMinutes,
        if (label != null) 'label': label,
      };

  static MirrorTarget? fromJson(Object? j) {
    if (j is! Map) return null;
    final path = j['path'];
    if (path is! String || path.isEmpty) return null;
    final minutes = (j['everyMinutes'] as num?)?.toInt();
    return MirrorTarget(
      path: path,
      keepVersions: (j['keep'] as num?)?.toInt() ?? 0,
      label: j['label'] as String?,
      // Saved before backups had a schedule, or nonsense: the default.
      every: minutes != null && minutes > 0
          ? Duration(minutes: minutes)
          : defaultBackupEvery,
    );
  }
}

/// Copy [sourceDir] (a `.onotebook`) into [target].
///
/// Returns the directory written, or null if nothing was: the source is
/// missing, the target overlaps it, or (for a backup) the newest copy is
/// younger than [MirrorTarget.every] and [force] is false.
///
/// Copies **newer-or-missing files only**. A notebook's logs are append-only
/// and its blobs are content-addressed and immutable, so an unchanged file is
/// byte-identical and re-copying it is pure waste — on a notebook with 372
/// images that is the difference between a mirror that runs in milliseconds
/// and one that stalls the app.
/// [containerPath] is the `.onote` beside (or, once a device joins a shared
/// folder, far from) the log directory. A **backup** copies it in; a mirror
/// does not — see below. [snapshot] is how to obtain a *consistent* copy of
/// it (SQLite's own `VACUUM INTO`); a plain file copy is the fallback.
Future<String?> mirrorNotebook(String sourceDir, MirrorTarget target,
    {String? containerPath,
    bool Function(String destPath)? snapshot,
    DateTime? now,
    bool force = false}) async {
  final src = Directory(sourceDir);
  if (!src.existsSync()) return null;
  final at = now ?? DateTime.now();

  // **Refuse a destination that overlaps the source.** Copying a directory
  // into itself, or into one of its own children, means each run copies the
  // last run's output — and the walk below is recursive, so it compounds.
  //
  // Observed on the owner's own machine, 2026-10-05, three generations deep:
  //
  //     assets/demo/demo.onotebook/2026-10-05_133141/demo.onotebook/…
  //     assets/demo/demo.onotebook/…
  //     assets/demo/…
  //
  // Reported as *"the backup copy also has a copy of all its backups … lots
  // of extra space being taken up for no reason"*. See v1.0.2 §18b.
  //
  // Checked here and not only when the target is chosen, because a notebook
  // can be moved after the fact — `moveNotebookTo` and `adoptLogDirectory`
  // both rewrite where the source lives, and neither knows what targets exist.
  if (_overlaps(sourceDir, target.path)) return null;

  final name = p.basename(sourceDir);
  final backupsDir = p.join(target.path, name);

  // **Not due yet.** Read from the folder, not remembered, so restarting the
  // app does not take another copy at once.
  if (target.isBackup && !force) {
    final newest = _datedCopies(backupsDir, at).keys.fold<DateTime?>(
        null, (a, b) => a == null || b.isAfter(a) ? b : a);
    if (newest != null && at.difference(newest) < target.every) return null;
  }

  // A backup is written under a `.partial` name and renamed when complete, so
  // a copy cut off halfway (app closed, disk full) is never counted as a
  // backup, and never makes an older, whole one look surplus.
  final finalPath = target.isBackup
      ? p.join(backupsDir, _stamp(at))
      : p.join(target.path, name);
  final destPath = target.isBackup ? '$finalPath$_partial' : finalPath;
  final dest = Directory(destPath);
  await dest.create(recursive: true);

  await for (final entity in src.list(recursive: true, followLinks: false)) {
    final rel = p.relative(entity.path, from: sourceDir);
    final outPath = p.join(destPath, rel);
    if (entity is Directory) {
      await Directory(outPath).create(recursive: true);
      continue;
    }
    if (entity is! File) continue;
    final outFile = File(outPath);
    if (!target.isBackup && outFile.existsSync()) {
      final srcStat = entity.statSync();
      final dstStat = outFile.statSync();
      if (dstStat.modified.isAfter(srcStat.modified) &&
          dstStat.size == srcStat.size) {
        continue;
      }
    }
    await Directory(p.dirname(outPath)).create(recursive: true);
    await entity.copy(outPath);
  }

  // A BACKUP takes the container too. The `.onote` is a sibling of the log
  // directory, never inside it, so walking the source alone could never pick
  // it up — which meant a "backup" contained no notebook at all, only the logs
  // it would have to be rebuilt from. A snapshot you have to reconstruct
  // before you can read it is not what anyone wants in an emergency.
  //
  // A MIRROR still skips it, on purpose: it is rebuildable, it is the largest
  // file, and it is rewritten on every single save.
  if (target.isBackup && containerPath != null) {
    final container = File(containerPath);
    if (container.existsSync()) {
      final dest = p.join(destPath, p.basename(containerPath));
      // Ask SQLite for the copy when we can. The container is open in WAL
      // mode, so recent commits live in the `-wal` sidecar and a plain file
      // copy can capture a database missing the last several saves — or, mid
      // checkpoint, a torn one. A backup that silently loses a week is worse
      // than no backup, because it is trusted.
      if (snapshot == null || !snapshot(dest)) {
        await container.copy(dest);
      }
    }
  }

  if (!target.isBackup) return destPath;

  final done = Directory(finalPath);
  if (done.existsSync()) {
    // Two copies in the same second ("Copy now" twice). The one already there
    // is whole; this one is the same notebook.
    await dest.delete(recursive: true);
  } else {
    await dest.rename(finalPath);
  }
  // Only once the new copy is whole is anything older removed.
  await _prune(backupsDir, at, target.every, target.keepVersions);
  return finalPath;
}

const _partial = '.partial';

/// The longest span copies are normally kept across. Older copies are rarely
/// what anyone wants back (owner, 27 November 2026: "anything over a month is
/// generally fairly useless").
const _backupWindowCap = Duration(days: 30);

/// How far back a backup's copies reach: four times what [keep] copies taken
/// [every] apart would cover, up to a month, but never less than [keep] copies
/// end to end (fortnightly copies cannot all fit inside a month).
Duration backupWindow(Duration every, int keep) {
  final wide = every * (4 * keep);
  final capped = wide < _backupWindowCap ? wide : _backupWindowCap;
  final least = every * keep;
  return capped > least ? capped : least;
}

/// Which of [copies] to remove so that at most [keep] remain, spread out with
/// more of them recent.
///
/// 1. Copies older than [backupWindow] go first, oldest first, but only while
///    there are more than [keep]. A notebook left alone for months keeps the
///    copies from before the break until new ones replace them.
/// 2. Then, one at a time, the copy whose removal leaves the smallest gap,
///    measured as the ratio of its neighbours' ages, so gaps grow evenly with
///    age. Neither the newest nor the oldest is chosen here: the newest is the
///    latest state, and the oldest sets how far back the copies reach.
///
/// Each run removes only what is surplus, so a copy kept today is removed
/// later only because a newer one has taken its place.
Set<DateTime> backupsToRemove(
    Iterable<DateTime> copies, DateTime now, Duration every, int keep) {
  final left = copies.toSet().toList()..sort(); // oldest first
  final gone = <DateTime>{};
  final limit = keep < 1 ? 1 : keep;
  final window = backupWindow(every, limit);
  while (left.length > limit && now.difference(left.first) > window) {
    gone.add(left.removeAt(0));
  }
  // Ages below one interval are treated as one interval, so the two newest
  // copies are not held apart by a ratio against an age of nearly nothing.
  final floor = every.inSeconds < 1 ? 1 : every.inSeconds;
  double age(DateTime t) {
    final s = now.difference(t).inSeconds;
    return (s < floor ? floor : s).toDouble();
  }

  while (left.length > limit) {
    if (left.length < 3) {
      gone.add(left.removeAt(0)); // keep == 1: only the newest stays
      continue;
    }
    var best = 1;
    var bestGap = double.infinity;
    for (var i = 1; i < left.length - 1; i++) {
      final gap = math.log(age(left[i - 1]) / age(left[i + 1]));
      if (gap < bestGap) {
        best = i;
        bestGap = gap;
      }
    }
    gone.add(left.removeAt(best));
  }
  return gone;
}

final _stampPattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})_(\d{2})(\d{2})(\d{2})$');

/// The dated copies under [dir], by the time in their names.
///
/// A folder whose name is not a date Openote wrote, or whose date is after
/// [now] (the clock was changed), is left out: never counted and never
/// removed.
Map<DateTime, String> _datedCopies(String dir, DateTime now) {
  final root = Directory(dir);
  if (!root.existsSync()) return const {};
  final out = <DateTime, String>{};
  for (final d in root.listSync().whereType<Directory>()) {
    final m = _stampPattern.firstMatch(p.basename(d.path));
    if (m == null) continue;
    final n = [for (var i = 1; i <= 6; i++) int.parse(m.group(i)!)];
    final t = DateTime(n[0], n[1], n[2], n[3], n[4], n[5]);
    // `DateTime` rolls an impossible date over (month 13 → next year); a name
    // that does not survive the round trip is not one Openote wrote.
    if (_stamp(t) != p.basename(d.path)) continue;
    if (t.isAfter(now)) continue;
    out[t] = d.path;
  }
  return out;
}

/// Does one of these paths contain the other, or are they the same place?
///
/// Both directions matter. A target **inside** the source is the compounding
/// copy above; a source inside the target is the same walk seen from the other
/// end, and would copy the notebook into a folder that already holds it.
///
/// Compared as absolute, normalised paths so that `.`, `..` and a trailing
/// separator cannot defeat it. Case is left to `package:path`, which already
/// knows that Windows does not care and POSIX does.
bool _overlaps(String a, String b) {
  final x = p.canonicalize(a);
  final y = p.canonicalize(b);
  return p.equals(x, y) || p.isWithin(x, y) || p.isWithin(y, x);
}

/// `2026-08-03_141530`, in local time. Sorts lexicographically.
String _stamp(DateTime t) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${t.year}-${two(t.month)}-${two(t.day)}_'
      '${two(t.hour)}${two(t.minute)}${two(t.second)}';
}

/// Remove the copies under [dir] that [backupsToRemove] chooses, and any
/// `.partial` copy over a day old: one Openote abandoned partway, which was
/// never a backup.
Future<void> _prune(String dir, DateTime now, Duration every, int keep) async {
  final copies = _datedCopies(dir, now);
  final doomed = [
    for (final t in backupsToRemove(copies.keys, now, every, keep)) copies[t]!,
    for (final d in Directory(dir).listSync().whereType<Directory>())
      if (d.path.endsWith(_partial) &&
          now.difference(d.statSync().modified) > const Duration(days: 1))
        d.path,
  ];
  for (final old in doomed) {
    try {
      await Directory(old).delete(recursive: true);
    } catch (_) {
      // A copy we can't delete (open in Explorer, permission) must not
      // fail the backup that just succeeded.
    }
  }
}
