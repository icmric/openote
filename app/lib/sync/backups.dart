/// **Backups**: dated copies of a notebook, kept spread out, sharing their
/// pictures and files, and checked as they are written (restore plan, steps
/// A, C and E).
///
/// [backUp] takes one copy into a backup folder; [backupsToRemove] decides
/// which to keep; [unpackBackup] makes one ready to open as a new notebook;
/// [deleteBackupsOf] removes a notebook's copies when it is deleted
/// permanently. A *mirror* (one plain copy, overwritten) is `mirrors.dart`,
/// which also exports this file.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import '../store/media_store.dart' show MediaStore;
import 'mirrors.dart' show MirrorTarget;

// ── Backups (restore plan, steps A and C) ─────────────────────────────────
//
// A backup folder holds, for each notebook:
//
//     <Name>.onotebook/
//       store/blobs/<name>     every picture and file, ONCE, shared by every
//       store/media/<name>     dated copy that lists it (owner: "each picture
//                              and file stored once")
//       2026-11-28_101500/     one dated copy:
//         manifest.json        as the notebook has it (small, kept readable)
//         ops/<device>.oplog.gz
//         <Name>.onote.gz      the notebook file, from SQLite's own snapshot
//         files.json           which store files this copy needs
//
// The rest is compressed. A copy made before this (a whole folder, pictures
// and all) still opens, is still pruned, and is still deleted with its
// notebook.

const _partial = '.partial';
const _store = 'store';
const _list = 'files.json';
const _gitDir = '.git';

/// **Remove the Git history from the dated copies in [holder]**, which
/// backups took until 1 Dec 2026 (see [_writeCopy]). Returns the bytes freed.
///
/// Only a folder named `.git` directly inside a folder whose name is a date
/// Openote wrote; nothing else is touched. Never throws: a folder that can't
/// be read or removed is left as it was, and [failed] is set so the caller can
/// try again next time.
Future<({int freed, bool failed})> dropGitFromBackups(String holder) async {
  var freed = 0;
  var failed = false;
  for (final c in datedCopiesIn(holder)) {
    final git = Directory(p.join(c.path, _gitDir));
    try {
      if (!git.existsSync()) continue;
      var bytes = 0;
      await for (final f in git.list(recursive: true, followLinks: false)) {
        if (f is File) bytes += await f.length();
      }
      await git.delete(recursive: true);
      freed += bytes;
    } catch (_) {
      failed = true;
    }
  }
  return (freed: freed, failed: failed);
}

/// **Take one dated backup**, when one is due and something changed, or
/// whenever [force] ("Copy now").
Future<String?> backUp(
    String sourceDir, String holder, MirrorTarget target, DateTime at,
    {required bool force,
    String? containerPath,
    bool Function(String destPath)? snapshot}) async {
  // **Not due yet, or nothing changed.** Read from the folder, not
  // remembered, so restarting the app does not take another copy at once, and
  // a notebook nobody touched gets no copy at all.
  if (!force &&
      !_backupDue(sourceDir, target, at, containerPath: containerPath)) {
    return null;
  }

  // Written under a `.partial` name and renamed when complete, so a copy cut
  // off halfway (app closed, disk full) is never counted as a backup, and
  // never makes an older, whole one look surplus.
  //
  // **Per notebook.** Two notebooks whose folders share a name share this
  // holder (#109), so everything below that counts or removes copies looks at
  // this notebook's own, told apart by the id in each copy's manifest.
  final nbId = _notebookIdOf(sourceDir);
  // A copy by ANOTHER notebook in the very same second is not "the same
  // notebook" (see below): take the next free second rather than delete it.
  while (true) {
    final taken = Directory(p.join(holder, _stamp(at)));
    final owner = taken.existsSync() ? _notebookIdOf(taken.path) : null;
    if (!taken.existsSync() || nbId == null || owner == null || owner == nbId) {
      break;
    }
    at = at.add(const Duration(seconds: 1));
  }
  final finalPath = p.join(holder, _stamp(at));
  final dest = Directory('$finalPath$_partial');
  if (dest.existsSync()) await dest.delete(recursive: true);
  await dest.create(recursive: true);
  try {
    await _writeCopy(sourceDir, holder, dest.path,
        containerPath: containerPath, snapshot: snapshot);
  } catch (_) {
    // Checked and found wanting, or the disk filled: what was written goes,
    // and the error is the caller's to show. Older copies are untouched.
    try {
      await dest.delete(recursive: true);
    } catch (_) {}
    rethrow;
  }

  if (Directory(finalPath).existsSync()) {
    // Two copies in the same second ("Copy now" twice). The one already there
    // is whole; this one is the same notebook.
    await dest.delete(recursive: true);
  } else {
    await dest.rename(finalPath);
  }
  // Only once the new copy is whole is anything older removed.
  await _prune(holder, at, target.every, target.keepVersions, notebookId: nbId);
  await _collectStore(holder, at);
  return finalPath;
}

/// Is a backup to [target] due: its newest copy is at least
/// [MirrorTarget.every] old **and** the notebook has changed since? A
/// notebook with no copy yet is always due.
bool _backupDue(String sourceDir, MirrorTarget target, DateTime now,
    {String? containerPath}) {
  final holder = p.join(target.path, p.basename(sourceDir));
  final newest = _datedCopies(holder, now, notebookId: _notebookIdOf(sourceDir))
      .keys
      .fold<DateTime?>(null, (a, b) => a == null || b.isAfter(a) ? b : a);
  if (newest == null) return true;
  if (now.difference(newest) < target.every) return false;
  return _changedSince(sourceDir, containerPath, newest);
}

/// Has anything in the notebook been written since [t]: any device's history,
/// or the notebook file? A copy's time is to the second, so the check is too.
bool _changedSince(String sourceDir, String? containerPath, DateTime t) {
  final since = t.add(const Duration(seconds: 1));
  try {
    // The history (`ops/`) and anything at the top of the folder. Pictures
    // and recordings never change once written, so they are not looked at.
    for (final dir in [sourceDir, p.join(sourceDir, 'ops')]) {
      final d = Directory(dir);
      if (!d.existsSync()) continue;
      for (final f in d.listSync().whereType<File>()) {
        if (!f.statSync().modified.isBefore(since)) return true;
      }
    }
    if (containerPath != null) {
      final c = File(containerPath);
      if (c.existsSync() && !c.statSync().modified.isBefore(since)) return true;
    }
    return false;
  } catch (_) {
    // Can't tell: take the copy. A copy too many is cheap; one too few is not.
    return true;
  }
}

/// Write one copy into [dest]: pictures and files into the shared store
/// (once), everything else compressed, each file checked as it lands.
Future<void> _writeCopy(String sourceDir, String holder, String dest,
    {String? containerPath, bool Function(String destPath)? snapshot}) async {
  final stored = {'blobs': <String>[], 'media': <String>[]};
  await for (final entity
      in Directory(sourceDir).list(recursive: true, followLinks: false)) {
    if (entity is! File) continue;
    final rel = p.relative(entity.path, from: sourceDir);
    // Kept readable instead (below): it says which notebook this is.
    if (rel == 'manifest.json') continue;
    final parts = p.split(rel);
    // **Not the Git history.** A notebook that has ever had Git switched on
    // keeps a `.git` folder, already compressed, and gzipping it again saved
    // nothing: 30 MB in every dated copy of the owner's notebook, next to a
    // 2 MB notebook (1 Dec 2026). Restoring opens a NEW notebook, which never
    // wants the old one's Git link anyway.
    if (parts.first == _gitDir) continue;
    if (parts.length == 2 && stored.containsKey(parts.first)) {
      final kept = File(p.join(holder, _store, parts.first, parts[1]));
      // Named by their content (pictures) or once for good (recordings): one
      // already stored at the same size is the same file.
      if (!kept.existsSync() || kept.lengthSync() != entity.lengthSync()) {
        await _copyChecked(entity, kept);
      }
      stored[parts.first]!.add(parts[1]);
      continue;
    }
    await _gzipChecked(entity, File(p.join(dest, '$rel.gz')));
  }
  // The notebook file too. It is a sibling of the history's folder, never
  // inside it, so walking the folder alone could never pick it up — which
  // once meant a "backup" with no notebook in it, only the history it would
  // have to be rebuilt from.
  if (containerPath != null && File(containerPath).existsSync()) {
    final raw = p.join(dest, p.basename(containerPath));
    // Ask SQLite for the copy when we can. The file is open in WAL mode, so
    // recent saves live in the `-wal` beside it and a plain copy can capture
    // a notebook missing the last several — or, mid checkpoint, a torn one.
    //
    // **A snapshot that fails fails the backup (#88).** Falling back to a plain
    // copy there is exactly the torn or stale copy the snapshot exists to
    // avoid, and it would then be checked against itself, promoted to a
    // backup, and older good copies pruned behind it. A plain copy is only for
    // a caller with no snapshot function at all.
    if (snapshot == null) {
      await File(containerPath).copy(raw);
    } else if (!snapshot(raw)) {
      throw const FileSystemException(
          // stays-english: a log detail, the caller shows its own message
          'The notebook file could not be snapshotted for the backup');
    }
    await _gzipChecked(File(raw), File('$raw.gz'));
    await File(raw).delete();
  }
  // Kept readable, uncompressed: it says which notebook this is.
  final manifest = File(p.join(sourceDir, 'manifest.json'));
  if (manifest.existsSync()) {
    await manifest.copy(p.join(dest, 'manifest.json'));
  }
  // Last, so a copy that has its list was written in full.
  await File(p.join(dest, _list))
      .writeAsString(jsonEncode({'v': 1, ...stored}));
}

/// Compress [src] into [dst], then read [dst] back and check it gives exactly
/// what was read from [src]. Throws if not. One pass over [src], so a history
/// still being written to can't make the check disagree with itself.
Future<void> _gzipChecked(File src, File dst) async {
  await dst.parent.create(recursive: true);
  final read = _DigestOf();
  final hash = sha256.startChunkedConversion(read);
  final out = dst.openWrite();
  final gz = gzip.encoder.startChunkedConversion(out);
  await for (final chunk in src.openRead()) {
    gz.add(chunk);
    hash.add(chunk);
  }
  gz.close();
  hash.close();
  await out.done;
  final back = await sha256.bind(dst.openRead().transform(gzip.decoder)).first;
  if (back != read.value) {
    // stays-english: the error's own text, as every failed copy shows it
    throw FileSystemException('backup check failed', dst.path);
  }
}

/// Copy [src] to [dst] by way of a temporary name, check it, then rename.
Future<void> _copyChecked(File src, File dst) async {
  await dst.parent.create(recursive: true);
  final tmp = File('${dst.path}$_partial');
  final read = _DigestOf();
  final hash = sha256.startChunkedConversion(read);
  final out = tmp.openWrite();
  await for (final chunk in src.openRead()) {
    out.add(chunk);
    hash.add(chunk);
  }
  hash.close();
  await out.close();
  final back = await sha256.bind(tmp.openRead()).first;
  if (back != read.value) {
    await tmp.delete();
    // stays-english: the error's own text, as every failed copy shows it
    throw FileSystemException('backup check failed', dst.path);
  }
  await tmp.rename(dst.path);
}

class _DigestOf implements Sink<Digest> {
  Digest? value;
  @override
  void add(Digest data) => value = data;
  @override
  void close() {}
}

/// **Remove store files no copy needs.** Only when every copy's list can be
/// read: a copy with no list (half written, or damaged) means nothing goes.
/// A file stored in the last day is kept whatever the lists say, in case a
/// copy being written right now — on this device or another one writing to
/// the same folder — needs it.
Future<void> _collectStore(String holder, DateTime now,
    {bool everything = false}) async {
  final store = Directory(p.join(holder, _store));
  if (!store.existsSync()) return;
  final keep = {'blobs': <String>{}, 'media': <String>{}};
  for (final d in Directory(holder).listSync().whereType<Directory>()) {
    // Only copies Openote wrote: dated ones, and half-written ones (which may
    // be a copy being written right now). A folder a person put here needs
    // nothing from the store and says nothing about it.
    final name = p.basename(d.path);
    if (!isDatedCopy(d.path) && !name.endsWith(_partial)) continue;
    final list = File(p.join(d.path, _list));
    if (!list.existsSync()) {
      // A whole-folder copy from before backups shared their pictures needs
      // nothing from the store. Anything else without a list: stop.
      if (_isWholeCopy(d.path)) continue;
      return;
    }
    try {
      final j = jsonDecode(list.readAsStringSync()) as Map;
      for (final k in keep.keys) {
        keep[k]!.addAll(((j[k] as List?) ?? const []).cast<String>());
      }
    } catch (_) {
      return;
    }
  }
  for (final kind in keep.keys) {
    final dir = Directory(p.join(store.path, kind));
    if (!dir.existsSync()) continue;
    for (final f in dir.listSync().whereType<File>()) {
      final name = p.basename(f.path);
      if (keep[kind]!.contains(name)) continue;
      if (!everything &&
          now.difference(f.statSync().modified) < const Duration(days: 1)) {
        continue;
      }
      try {
        await f.delete();
      } catch (_) {}
    }
  }
}

/// A copy made before backups shared their pictures: the whole folder, its
/// history uncompressed.
bool _isWholeCopy(String dir) {
  try {
    final ops = Directory(p.join(dir, 'ops'));
    return ops.existsSync() &&
        ops.listSync().any((f) => f.path.endsWith('.oplog'));
  } catch (_) {
    return false;
  }
}

/// **A dated copy made ready to open as a new notebook**: the notebook file
/// and a folder holding its pictures and recordings, in [scratch] when they
/// have to be unpacked. Null, with nothing guessed, when the copy has no
/// notebook file or a file it lists is missing.
///
/// The copy itself is only read.
Future<({String container, String logDir})?> unpackBackup(
    String copyDir, String scratch) async {
  if (_isWholeCopy(copyDir) || !File(p.join(copyDir, _list)).existsSync()) {
    // From before: the copy is already the shape a notebook is.
    final c = _fileWith(copyDir, '.onote');
    return c == null ? null : (container: c, logDir: copyDir);
  }
  final gz = _fileWith(copyDir, '.onote.gz');
  if (gz == null) return null;
  final Map list;
  try {
    list = jsonDecode(File(p.join(copyDir, _list)).readAsStringSync()) as Map;
  } catch (_) {
    return null;
  }
  // **Every name is checked before anything is written.** `files.json` is
  // read from a folder that may have come from anywhere, and its names are
  // joined into both the source and the destination path: a `..` or an
  // absolute name would read and write outside the backup and the scratch
  // folder (#70). A name that is not a plain leaf name, or a list that is not
  // a list of strings, means the copy is not one of ours: say so, don't guess.
  final names = <String, List<String>>{};
  for (final kind in const ['blobs', 'media']) {
    final raw = list[kind];
    if (raw == null) {
      names[kind] = const [];
      continue;
    }
    if (raw is! List) return null;
    final ok = <String>[];
    for (final n in raw) {
      if (n is! String || !MediaStore.isValidName(n)) return null;
      ok.add(n);
    }
    names[kind] = ok;
  }
  await Directory(scratch).create(recursive: true);
  final container =
      p.join(scratch, p.basename(gz).replaceFirst(RegExp(r'\.gz$'), ''));
  await File(gz)
      .openRead()
      .transform(gzip.decoder)
      .pipe(File(container).openWrite());
  final holder = p.dirname(copyDir);
  for (final kind in const ['blobs', 'media']) {
    for (final name in names[kind]!) {
      final from = File(p.join(holder, _store, kind, name));
      if (!from.existsSync()) return null; // damaged: say so, don't guess
      await Directory(p.join(scratch, kind)).create(recursive: true);
      await from.copy(p.join(scratch, kind, name));
    }
  }
  return (container: container, logDir: scratch);
}

String? _fileWith(String dir, String ending) {
  try {
    for (final f in Directory(dir).listSync().whereType<File>()) {
      if (f.path.toLowerCase().endsWith(ending)) return f.path;
    }
  } catch (_) {}
  return null;
}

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

final _stampPattern =
    RegExp(r'^(\d{4})-(\d{2})-(\d{2})_(\d{2})(\d{2})(\d{2})$');

/// The time in a folder name Openote wrote for a dated copy, or null for any
/// other name.
DateTime? _stampOf(String name) {
  final m = _stampPattern.firstMatch(name);
  if (m == null) return null;
  final n = [for (var i = 1; i <= 6; i++) int.parse(m.group(i)!)];
  final t = DateTime(n[0], n[1], n[2], n[3], n[4], n[5]);
  // `DateTime` rolls an impossible date over (month 13 → next year); a name
  // that does not survive the round trip is not one Openote wrote.
  return _stamp(t) == name ? t : null;
}

/// The dated copies under [dir], by the time in their names.
///
/// A folder whose name is not a date Openote wrote, or whose date is after
/// [now] (the clock was changed), is left out: never counted and never
/// removed.
///
/// With [notebookId], only that notebook's copies: those whose manifest names
/// it. A copy whose manifest can't be read is not attributed to anyone, so it
/// is neither counted nor removed (fail safe). Without an id, every copy.
Map<DateTime, String> _datedCopies(String dir, DateTime now,
        {String? notebookId}) =>
    {
      for (final c in datedCopiesIn(dir))
        if (!c.at.isAfter(now) &&
            (notebookId == null || _notebookIdOf(c.path) == notebookId))
          c.at: c.path
    };

/// Every dated copy in [holder] (a backup folder's `<Name>.onotebook`), newest
/// first. Only folders with names Openote wrote; a `.partial` copy is not one.
List<({DateTime at, String path})> datedCopiesIn(String holder) {
  final root = Directory(holder);
  final out = <({DateTime at, String path})>[];
  try {
    if (!root.existsSync()) return out;
    for (final d in root.listSync().whereType<Directory>()) {
      final t = _stampOf(p.basename(d.path));
      if (t != null) out.add((at: t, path: d.path));
    }
  } catch (_) {
    // Unplugged, or no permission: no copies to offer.
  }
  out.sort((a, b) => b.at.compareTo(a.at));
  return out;
}

/// Where the backups in [targetPath] of the notebook folder [notebookDir] are
/// kept: the same `<target>/<Name>.onotebook` that [mirrorNotebook] writes.
String backupHolderOf(String targetPath, String notebookDir) =>
    p.join(targetPath, p.basename(notebookDir));

/// Is [dir] one dated copy, inside a folder of them?
bool isDatedCopy(String dir) => _stampOf(p.basename(dir)) != null;

/// The notebook a dated copy (or any notebook folder) belongs to, from its
/// manifest, or null when that can't be read.
String? _notebookIdOf(String copyDir) {
  try {
    final j =
        jsonDecode(File(p.join(copyDir, 'manifest.json')).readAsStringSync());
    final id = j is Map ? j['notebookId'] : null;
    return id is String && id.isNotEmpty ? id : null;
  } catch (_) {
    return null;
  }
}

/// How many dated copies of notebook [notebookId] are in [targetPath]: what
/// deleting it permanently would delete there.
int backupCountOf(String targetPath, String notebookDir,
        {required String notebookId}) =>
    datedCopiesIn(backupHolderOf(targetPath, notebookDir))
        .where((c) => _notebookIdOf(c.path) == notebookId)
        .length;

/// **Delete every dated copy of one notebook in one backup folder**, as part
/// of deleting that notebook permanently (owner, 27 November 2026: "once
/// something has been deleted permanently it is gone, that includes the
/// backups").
///
/// Only what Openote wrote goes: folders named as dated copies, and
/// half-written `.partial` ones. Anything else a person put there stays, and
/// so does the holder unless it is left empty. Returns how many were deleted.
///
/// [notebookId] guards against two notebooks whose folders share a name and
/// back up to the same place: a copy whose manifest names another notebook is
/// left alone. One whose manifest can't be read is left too.
Future<int> deleteBackupsOf(String targetPath, String notebookDir,
    {required String notebookId}) async {
  final holder = backupHolderOf(targetPath, notebookDir);
  var gone = 0;
  final doomed = [
    for (final c in datedCopiesIn(holder))
      if (_notebookIdOf(c.path) == notebookId) c.path,
    if (Directory(holder).existsSync())
      for (final d in Directory(holder).listSync().whereType<Directory>())
        if (d.path.endsWith(_partial) && _notebookIdOf(d.path) == notebookId)
          d.path,
  ];
  for (final d in doomed) {
    try {
      await Directory(d).delete(recursive: true);
      gone++;
    } catch (_) {
      // Open in another program: it stays, and the rest still go.
    }
  }
  // The shared pictures and files go with the last copy that needed them,
  // straight away: the notebook is gone, so nothing new is coming.
  await _collectStore(holder, DateTime.now(), everything: true);
  try {
    final store = Directory(p.join(holder, _store));
    if (store.existsSync() &&
        !store.listSync(recursive: true).any((e) => e is File)) {
      await store.delete(recursive: true);
    }
    final h = Directory(holder);
    if (h.existsSync() && h.listSync().isEmpty) await h.delete();
  } catch (_) {}
  return gone;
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
Future<void> _prune(String dir, DateTime now, Duration every, int keep,
    {String? notebookId}) async {
  final copies = _datedCopies(dir, now, notebookId: notebookId);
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
