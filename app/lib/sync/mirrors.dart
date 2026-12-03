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
/// writes dated copies and keeps them spread out (`backups.dart`, which this
/// file exports). Same one-way property.
///
/// The LOGS are deliberately dumb file copies: append-only files plus
/// content-addressed blobs, so copying them is correct by construction. The
/// `.onote` container is not — it is an open WAL database, and a backup asks
/// SQLite itself for a consistent copy rather than copying the file behind its
/// back.
library;

import 'dart:io';

import 'package:path/path.dart' as p;

import 'backups.dart' show backUp;

export 'backups.dart';

/// A configured destination for one notebook.
class MirrorTarget {
  const MirrorTarget({
    required this.path,
    required this.keepVersions,
    this.label,
    this.every = defaultBackupEvery,
  });

  /// How often a backup takes a new copy unless asked to, and how many it
  /// keeps. Owner, 1 Dec 2026: "on, 5 copies, daily", replacing every two
  /// days and ten copies (27 Nov), which a default backup nobody chose was
  /// too heavy for on a small laptop.
  static const defaultBackupEvery = Duration(days: 1);
  static const defaultBackupKeep = 5;

  /// What the default was before 1 Dec 2026. A default backup still set to
  /// exactly this was never changed by anyone, so it moves to the new one.
  static const oldDefaultEvery = Duration(days: 2);
  static const oldDefaultKeep = 10;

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

  /// [label] of the backup every notebook gets on this device without anyone
  /// setting it up (restore plan, step C).
  static const defaultLabel = 'default';

  /// The default backup on this device, rather than one the person added.
  bool get isDefault => label == defaultLabel;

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

/// The default backup, still exactly as the old default set it up (ten
/// copies, every two days, or saved before backups had a schedule) in [json],
/// the form it was saved in. Nobody chose these numbers, so it takes the new
/// default; one someone changed is left as they set it.
bool isUntouchedOldDefault(MirrorTarget m, Object? json) {
  if (!m.isDefault || m.keepVersions != MirrorTarget.oldDefaultKeep) {
    return false;
  }
  final minutes = json is Map ? json['everyMinutes'] : null;
  return minutes == null || minutes == MirrorTarget.oldDefaultEvery.inMinutes;
}

/// Copy [sourceDir] (a `.onotebook`) into [target].
///
/// A **backup** target takes a dated copy ([backUp], in `backups.dart`). A
/// **mirror** keeps one copy up to date, and returns where it is.
///
/// Returns the directory written, or null if nothing was: the source is
/// missing, the target overlaps it, or (for a backup) no copy is due yet and
/// [force] is false.
///
/// A mirror copies **newer-or-missing files only**. A notebook's logs are
/// append-only and its blobs are content-addressed and immutable, so an
/// unchanged file is byte-identical and re-copying it is pure waste — on a
/// notebook with 372 images that is the difference between a mirror that runs
/// in milliseconds and one that stalls the app.
///
/// [containerPath] is the `.onote` beside (or, once a device joins a shared
/// folder, far from) the log directory. A backup copies it in; a mirror does
/// not. [snapshot] is how to obtain a *consistent* copy of it (SQLite's own
/// `VACUUM INTO`). If it is given and fails, the backup fails: a plain file
/// copy is only for a caller that supplies no snapshot at all.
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

  if (target.isBackup) {
    return backUp(sourceDir, backupsDir, target, at,
        force: force, containerPath: containerPath, snapshot: snapshot);
  }

  final destPath = p.join(target.path, name);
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
    if (outFile.existsSync()) {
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
  // A MIRROR skips the container, on purpose: it is rebuildable, it is the
  // largest file, and it is rewritten on every single save.
  return destPath;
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
