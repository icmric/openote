/// **A copy of a server kept in a folder on this device** (docs/server/05 §8b).
/// An admin picks a folder; while the app is open, a locked archive of the
/// server is saved there about once a day and the oldest are dropped. Put the
/// folder inside Google Drive, OneDrive or SharePoint's synced folder and the
/// copy leaves the device too, with no sign-in code on the server: the files
/// are locked with a key the server never sees, so the folder's host reads
/// nothing.
library;

import 'dart:io';

import 'server_archive.dart';

/// How long between copies. A little under a day, so an app opened at the
/// same time each day does not skip one.
const archiveEvery = Duration(hours: 22);

/// How many copies stay in the folder.
const archiveKeep = 7;

/// What is kept for one server: the folder, the key the files are locked with
/// (made here, shown once, also kept on this device so the next copy can be
/// made), and when the last copy was saved.
class ArchiveAuto {
  const ArchiveAuto({required this.folder, required this.key, this.lastAt, this.problem});
  final String folder;
  final String key;
  final int? lastAt;

  /// The last try's problem code, or null when it worked.
  final String? problem;

  ArchiveAuto copy({int? lastAt, String? problem, bool clearProblem = false}) =>
      ArchiveAuto(
          folder: folder,
          key: key,
          lastAt: lastAt ?? this.lastAt,
          problem: clearProblem ? null : (problem ?? this.problem));

  Map<String, dynamic> toJson() => {
        'folder': folder,
        'key': key,
        if (lastAt != null) 'lastAt': lastAt,
        if (problem != null) 'problem': problem,
      };

  static ArchiveAuto? fromJson(Object? j) {
    if (j is! Map || j['folder'] is! String || j['key'] is! String) return null;
    return ArchiveAuto(
        folder: j['folder'] as String,
        key: j['key'] as String,
        lastAt: j['lastAt'] as int?,
        problem: j['problem'] as String?);
  }
}

/// Whether a new copy is due.
bool archiveDue(ArchiveAuto a, DateTime now) =>
    a.lastAt == null ||
    now.millisecondsSinceEpoch - a.lastAt! >= archiveEvery.inMilliseconds;

/// `openote-archive-<server>-2026-12-23-0215.jsonl`, with only safe letters
/// from the server's name.
String archiveFileName(String orgName, DateTime now) {
  final safe = orgName
      .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  String two(int n) => n.toString().padLeft(2, '0');
  final day = '${now.year}-${two(now.month)}-${two(now.day)}';
  // stays-english: a file name
  return 'openote-archive-${safe.isEmpty ? 'server' : safe}-$day-${two(now.hour)}${two(now.minute)}.jsonl';
}

/// Saves one copy into the folder and drops the oldest beyond [keep]. Only
/// ever deletes files this made (their name starts the same way and ends in
/// `.jsonl`), never anything else in the folder. Returns the file saved.
Future<File> saveArchiveCopy({
  required ArchiveCall call,
  required ArchiveAuto setting,
  required String orgName,
  required DateTime now,
  int keep = archiveKeep,
}) async {
  final dir = Directory(setting.folder);
  if (!await dir.exists()) throw const FileSystemException('folder is gone'); // stays-english: not shown
  final out = File('${dir.path}${Platform.pathSeparator}${archiveFileName(orgName, now)}');
  await saveArchive(call: call, key: setting.key, out: out);
  final prefix = archiveFileName(orgName, now).split(RegExp(r'-\d{4}-\d\d-\d\d-')).first;
  final mine = [
    for (final e in await dir.list().toList())
      if (e is File &&
          e.uri.pathSegments.last.startsWith('$prefix-') &&
          e.path.endsWith('.jsonl'))
        e
  ]..sort((a, b) => a.path.compareTo(b.path));
  // The name carries the time, so the oldest sort first.
  for (final old in mine.take(mine.length > keep ? mine.length - keep : 0)) {
    if (old.path != out.path) await old.delete();
  }
  return out;
}
