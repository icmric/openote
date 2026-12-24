/// **A copy of a server kept in a folder on this device** (docs/server/05 §8b).
/// An admin picks a folder; while the app is open, a locked archive of the
/// server is saved there about once a day and the oldest are dropped. Put the
/// folder inside Google Drive, OneDrive or SharePoint's synced folder and the
/// copy leaves the device too, with no sign-in code on the server: the files
/// are locked with a key the server never sees, so the folder's host reads
/// nothing.
library;

import 'dart:convert';
import 'dart:io'
    hide
        Directory,
        File,
        FileMode,
        FileStat,
        FileSystemEntity,
        FileSystemEntityType,
        FileSystemException,
        OSError,
        RandomAccessFile;

import 'package:crypto/crypto.dart';

import 'package:path/path.dart' as p;

import '../store/fs.dart';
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
  const ArchiveAuto(
      {required this.folder, required this.key, this.lastAt, this.problem});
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

/// Which setting a file belongs to: a few letters from its key's fingerprint,
/// from which the key cannot be worked out. Two servers with the same name, or
/// two devices saving into one synced folder, never drop each other's copies.
String archiveTag(String key) => sha256
    .convert(utf8.encode('openote-archive-tag:$key'))
    .toString()
    .substring(0, 8);

String _named(String orgName) {
  final safe = orgName
      .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  // stays-english: a file name
  return safe.isEmpty ? 'server' : safe;
}

/// `openote-archive-<server>-2026-12-23-0215-<tag>.jsonl`, with only safe
/// letters from the server's name.
String archiveFileName(String orgName, DateTime now, String tag) {
  String two(int n) => n.toString().padLeft(2, '0');
  final day = '${now.year}-${two(now.month)}-${two(now.day)}';
  // stays-english: a file name
  return 'openote-archive-${_named(orgName)}-$day-${two(now.hour)}${two(now.minute)}-$tag.jsonl';
}

/// Saves one copy into the folder and drops the oldest beyond [keep]. Only
/// ever deletes files this very setting made (the whole name fits and ends in
/// its [archiveTag]), never anything else in the folder. Returns the file saved.
Future<File> saveArchiveCopy({
  required ArchiveCall call,
  required ArchiveAuto setting,
  required String orgName,
  required DateTime now,
  int keep = archiveKeep,
}) async {
  final dir = Directory(setting.folder);
  if (!await dir.exists()) {
    throw const FileSystemException(
        'folder is gone'); // stays-english: not shown
  }
  final tag = archiveTag(setting.key);
  final out = File(
      '${dir.path}${Platform.pathSeparator}${archiveFileName(orgName, now, tag)}');
  await saveArchive(call: call, key: setting.key, out: out);
  // The server may have been renamed since: the date and the tag say it is ours.
  final ours = RegExp(
      '^openote-archive-[A-Za-z0-9-]+-(\\d{4}-\\d\\d-\\d\\d-\\d{4})-$tag\\.jsonl\$');
  final mine = <(String, File)>[];
  await for (final e in dir.list()) {
    final when =
        e is File ? ours.firstMatch(p.basename(e.path))?.group(1) : null;
    if (when != null) mine.add((when, e as File));
  }
  mine.sort((a, b) => a.$1.compareTo(b.$1));
  for (final (_, old)
      in mine.take(mine.length > keep ? mine.length - keep : 0)) {
    if (p.basename(old.path) == p.basename(out.path)) continue;
    try {
      await old.delete();
    } on FileSystemException {
      // Held by the sync program: the next copy drops it.
    }
  }
  return out;
}
