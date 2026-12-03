/// The one way Openote replaces a file that must never be left half-written.
///
/// Write the new bytes under a temporary name beside the target, flush them,
/// then rename over the target. A rename within a directory is atomic on NTFS,
/// APFS and ext4, so a crash, a full disk or a second writer leaves either the
/// old file or the new one, never a truncated one.
///
/// Before this there were six hand-written copies (the op log, its manifest and
/// device files, the folder bridge, the workspace file, the reclaim marker, the
/// single-instance request), each with its own small differences, and several
/// places that wrote in place (another tool's config, the device sequence file,
/// export destinations). A change to how we replace a file now has one home.
///
/// The temporary name is `<target>.<random>.tmp`. It ends in `.tmp` because the
/// op log and the folder watcher already ignore that ending, and the random
/// part means two writers (two launchers, two isolates) never share a temp file
/// and so never rename each other's half-written one into place.
library;

import 'dart:convert';
import 'dart:math';

import 'fs.dart';

final Random _random = Random.secure();

/// A temporary sibling of [target] no other writer will pick.
File atomicTempFor(String target) {
  final suffix = _random.nextInt(0x7fffffff).toRadixString(36);
  return File('$target.$suffix.tmp');
}

/// Replace [path] with [bytes]. On any failure the original is untouched and
/// the temporary file is removed; the error is rethrown.
///
/// [keepBackup] first copies the existing file to `<path>.bak` (best effort: a
/// missing backup never blocks the real write). On the async form,
/// [beforeRename] runs after the bytes are on disk and returns false to abandon
/// the write (the temp file is removed and nothing is replaced), for a caller
/// whose owner may have gone away while it waited.
void atomicWriteBytesSync(String path, List<int> bytes,
    {bool keepBackup = false,
    bool createParent = false,
    void Function(String tempPath)? onTemp}) {
  final target = File(path);
  if (createParent) target.parent.createSync(recursive: true);
  final tmp = atomicTempFor(path);
  try {
    tmp.writeAsBytesSync(bytes, flush: true);
    // For a caller that must carry something over from the old file (its
    // permissions) before the new one takes its name.
    onTemp?.call(tmp.path);
    if (keepBackup && target.existsSync()) {
      try {
        target.copySync('$path.bak');
      } catch (_) {/* a missing backup must never block the real write */}
    }
    tmp.renameSync(path);
  } catch (_) {
    _dropQuietly(tmp);
    rethrow;
  }
}

void atomicWriteStringSync(String path, String contents,
        {bool keepBackup = false,
        bool createParent = false,
        void Function(String tempPath)? onTemp}) =>
    atomicWriteBytesSync(path, utf8.encode(contents),
        keepBackup: keepBackup, createParent: createParent, onTemp: onTemp);

/// As [atomicWriteBytesSync], without blocking the caller's isolate.
Future<void> atomicWriteBytes(String path, List<int> bytes,
    {bool keepBackup = false,
    bool createParent = false,
    bool Function()? beforeRename}) async {
  final target = File(path);
  if (createParent) await target.parent.create(recursive: true);
  final tmp = atomicTempFor(path);
  try {
    await tmp.writeAsBytes(bytes, flush: true);
    if (keepBackup && await target.exists()) {
      try {
        await target.copy('$path.bak');
      } catch (_) {/* a missing backup must never block the real write */}
    }
    if (beforeRename != null && !beforeRename()) {
      _dropQuietly(tmp);
      return;
    }
    await tmp.rename(path);
  } catch (_) {
    _dropQuietly(tmp);
    rethrow;
  }
}

Future<void> atomicWriteString(String path, String contents,
        {bool keepBackup = false,
        bool createParent = false,
        bool Function()? beforeRename}) =>
    atomicWriteBytes(path, utf8.encode(contents),
        keepBackup: keepBackup,
        createParent: createParent,
        beforeRename: beforeRename);

/// Move an already-written file into place by [target]'s name, removing it on
/// failure. For callers that stream into [tmp] themselves (a copy that checks
/// a hash first).
Future<void> atomicPromote(File tmp, String target) async {
  try {
    await tmp.rename(target);
  } catch (_) {
    _dropQuietly(tmp);
    rethrow;
  }
}

void _dropQuietly(File f) {
  try {
    if (f.existsSync()) f.deleteSync();
  } catch (_) {/* best effort */}
}
