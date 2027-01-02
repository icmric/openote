/// Reading and writing a notebook's `.onotebook` directory.
///
/// ```
/// MyNotebook.onotebook/        what a sync client replicates
///   manifest.json              notebook id, format version, sync scope, devices
///   ops/<device>.oplog         append-only, JSON Lines, ONE writer ever
///   blobs/<sha256>.blob        content-addressed, immutable
///   media/<uuid>.<ext>         video and audio
/// ```
///
/// **One writer per file is the load-bearing property**, and the reason every
/// write path here appends to this device's own log and no other. Two devices can
/// then never produce competing versions of one file, so a sync client has
/// nothing to disambiguate.
///
/// **The working copy is never inside this directory.** For a shared notebook
/// this *is* the cloud folder, and a live WAL SQLite database inside a folder
/// that something else replicates file by file is the torn-database hazard the
/// whole design exists to avoid. A demoted container lives at
/// `<workspace>/.cache/<notebook-id>/cache.onote`; an un-demoted one is a sibling
/// of this directory. Neither is in here, and nothing should put one here.
///
/// Full format in `docs/specs/10-file-format-spec.md` §3.
library;

import 'dart:convert';

import '../store/fs.dart';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:path/path.dart' as p;

// The content-addressing primitive, vendored in the store layer. Imported
// rather than re-implemented: a second SHA-256 would be a second chance to
// disagree with the one that MINTED these names, and the whole point of
// [blobBytesMatch] is that the two must be the same function.
import '../core/open_target.dart' show ensureNotebookPointer;
import '../l10n/l10n.dart' show L;
import '../core/bytes.dart' show sha256Hex, sha256HexOfStream;
import '../core/off_thread.dart' show offThreadUnlessTesting;
import 'op.dart';
import '../store/atomic_write.dart';

/// A device id as it may appear in a file name (`ops/<id>.oplog`,
/// `devices/<id>.json`). Ids are made by `newId()`; anything else in those
/// folders is not a device.
final RegExp deviceIdPattern = RegExp(r'^[A-Za-z0-9][A-Za-z0-9_-]{0,127}$');

/// A bare blob hash: 64 lowercase hex characters. The one pattern for it.
final RegExp blobHashPattern = RegExp(r'^[0-9a-f]{64}$');

/// **The bare hash a blob reference names, or null when it names none.**
///
/// Strips a leading `sha256:`, lowercases, and requires exactly 64 hex
/// characters. Anything else (`sha256:../../x`, an absolute path, an empty
/// string) is not a blob, and every function in [OpLogStore] that touches a
/// blob file treats it as "no such blob". That is the choke point for #78:
/// blob references come from other devices' ops and from page content, and
/// one unchecked join read any file on the machine and could carry it out in
/// an export.
String? validBlobHash(String ref) {
  final bare =
      (ref.startsWith('sha256:') ? ref.substring(7) : ref).toLowerCase();
  return blobHashPattern.hasMatch(bare) ? bare : null;
}

class OpLogStore {
  OpLogStore(this.dir);

  /// The `.onotebook` directory.
  final Directory dir;

  /// `<workspace>/Foo.onote` → `<workspace>/Foo.onotebook`.
  ///
  /// Deliberately a sibling, not a replacement: migration is non-destructive
  /// (ADR-0006 §6a.5) and there is a real 324-page imported notebook that must
  /// not be risked to a half-built feature.
  /// The log directory for a notebook.
  ///
  /// [logDir] overrides the default sibling-of-the-container location. That
  /// override is what lets a second device keep its own local container while
  /// sharing the logs — see [NotebookRef.logDir].
  factory OpLogStore.forNotebook(String onotePath, {String? logDir}) {
    if (logDir != null && logDir.isNotEmpty) {
      return OpLogStore(Directory(logDir));
    }
    final base = p.withoutExtension(onotePath);
    return OpLogStore(Directory('$base.onotebook'));
  }

  Directory get opsDir => Directory(p.join(dir.path, 'ops'));
  Directory get blobsDir => Directory(p.join(dir.path, 'blobs'));
  File get manifestFile => File(p.join(dir.path, 'manifest.json'));
  File logFor(String device) => File(p.join(opsDir.path, '$device.oplog'));

  /// **The suffix exists to stop Google Drive renaming the file.**
  ///
  /// A blob was named by its hash and nothing else, which is what lets two
  /// devices store the same image and produce the same file. Drive treats a
  /// file with no extension as one whose extension it should work out, and
  /// renames it — so every launch found the canonical name missing, salvaged
  /// the bytes from the renamed copy (see [renamedBlobCandidates]), wrote the
  /// canonical name back, and Drive renamed it again. Measured in a real
  /// notebook: copies numbered up to `(8)` of identical bytes, and a repair
  /// line in the log on every single start.
  ///
  /// Verified by hand on 2026-10-01: with the suffix, Drive uploads the file,
  /// identifies the content as an image, and leaves the name alone.
  ///
  /// The hash is still the whole of the identity — the suffix is fixed, so two
  /// devices still agree on the filename without any merge logic, and blob
  /// REFERENCES are untouched (`sha256:<hash>`, as the op log has always said).
  static const String blobSuffix = '.blob';

  /// Where a blob is written today, or null when [hash] is not a blob hash.
  ///
  /// **Null is "no such blob", and every blob function here goes through it.**
  /// A hash arrives from other devices' ops and from page content, so it is an
  /// untrusted string; joined into a path unchecked, `sha256:../../x` read any
  /// file on the machine (#78). See [validBlobHash].
  File? blobFileCanonical(String hash) {
    final bare = validBlobHash(hash);
    return bare == null
        ? null
        : File(p.join(blobsDir.path, '$bare$blobSuffix'));
  }

  /// Where blobs were written before the suffix, and still are read from.
  ///
  /// **Nothing migrates these.** To a cloud client a rename is a delete plus a
  /// create, so renaming every blob in a notebook would re-upload all of it —
  /// and a bare file that Drive has not touched is not a problem. Only the
  /// files Drive actually breaks get the new name, as a side effect of the
  /// repair that was already running for them.
  File? blobFileLegacy(String hash) {
    final bare = validBlobHash(hash);
    return bare == null ? null : File(p.join(blobsDir.path, bare));
  }

  /// The file holding [hash], whichever spelling it is under; the canonical
  /// path when there is none yet, which is where a write would put it. Null
  /// when [hash] is not a blob hash.
  File? blobFile(String hash) {
    final canonical = blobFileCanonical(hash);
    if (canonical == null) return null;
    if (canonical.existsSync()) return canonical;
    final legacy = blobFileLegacy(hash)!;
    if (legacy.existsSync()) return legacy;
    return canonical;
  }

  /// **Delete one file's bytes, on purpose** (*Largest files* ▸ *Delete*).
  ///
  /// Every spelling of it goes: the canonical name, the old bare name, and the
  /// numbered copies a cloud client makes. A hash that is not a blob hash
  /// deletes nothing. Returns the bytes freed; a file that cannot be removed
  /// (a cloud client holding it) is left and counted as not freed, and the
  /// caller says so.
  int deleteBlob(String hash) {
    final bare = validBlobHash(hash);
    if (bare == null) return 0;
    var freed = 0;
    void drop(File? f) {
      if (f == null || !f.existsSync()) return;
      try {
        final n = f.lengthSync();
        f.deleteSync();
        freed += n;
      } catch (_) {/* held by something: left, not counted */}
    }

    drop(blobFileCanonical(bare));
    drop(blobFileLegacy(bare));
    for (final f in renamedBlobCopies()[bare] ?? const <File>[]) {
      drop(f);
    }
    return freed;
  }

  bool hasBlob(String hash) =>
      (blobFileCanonical(hash)?.existsSync() ?? false) ||
      (blobFileLegacy(hash)?.existsSync() ?? false);

  /// Bytes of [hash]'s file, or null when there is no file **or it cannot be
  /// read right now** — a cloud client holding a lock, a dehydrated
  /// files-on-demand placeholder, a permission error.
  ///
  /// The try/catch is not tidiness: this is called from `Repository.getBlob`
  /// on the paint path, and `image_block_view` chains every image read behind
  /// the last through one shared queue — so a single unreadable file used to
  /// throw into render and blank every image loaded after it, page after
  /// page. "Could not read" behaves as "absent", which sends the caller to
  /// the container fallback exactly as a not-yet-synced file does.
  Uint8List? readBlob(String hash) {
    final f = blobFile(hash);
    if (f == null) return null;
    try {
      if (!f.existsSync() || !_staysInside(f)) return null;
      return f.readAsBytesSync();
    } catch (_) {
      return null;
    }
  }

  /// Whether [f] is an ordinary file that lives in this notebook's `blobs/`.
  ///
  /// A synced folder can hold a link that points anywhere: a picture named
  /// like a blob that is really `/etc/passwd`, or a device such as `/dev/zero`
  /// that never ends. Reading one would show a stranger's file as a picture
  /// or hang the app. A link that leads to another file in the same folder is
  /// fine and still read; anything else counts as absent, as an unreadable
  /// file does.
  bool _staysInside(File f) {
    if (FileSystemEntity.typeSync(f.path) != FileSystemEntityType.file) {
      return false;
    }
    if (!FileSystemEntity.isLinkSync(f.path)) return true;
    final real = f.resolveSymbolicLinksSync();
    return p.isWithin(blobsDir.resolveSymbolicLinksSync(), real);
  }

  /// Store blob bytes. Idempotent and immutable — content-addressed data can
  /// never legitimately change, so an existing file is always already correct
  /// and re-importing the same notebook rewrites nothing.
  ///
  /// Written via temp + rename because, unlike the append-only logs, a torn
  /// blob is not a recoverable tail — it is a corrupt image that would look
  /// like a decoding bug forever after.
  /// **"Always already correct" is an assumption, and [blobBytesMatch] is what
  /// checks it.** Temp+rename means nothing this code writes is ever torn, but
  /// it says nothing about a file a cloud client copied in half, a disk that
  /// went bad, or a hand-edited folder. Because the skip below is unconditional
  /// on existence, such a file is never repaired by any amount of re-running:
  /// `hasBlob` says yes, `missingBlobs()` says the notebook is complete, and
  /// the picture is broken for ever. See [SyncRecorder.proveBlobs].
  void writeBlob(String hash, Uint8List bytes) {
    // Canonical, explicitly: `blobFile` would answer with the legacy name if
    // one happened to exist, and a new blob is never written under it. A name
    // that is not a blob hash is never written at all.
    final target = blobFileCanonical(hash);
    if (target == null || hasBlob(hash)) return;
    atomicWriteBytesSync(target.path, bytes, createParent: true);
  }

  /// Where a blob that is being downloaded is written first, or null when it
  /// is not a blob hash or is already here. Next to its final place and named
  /// so that nothing reads it as a blob until [takeDownloadedBlob] has checked it.
  File? downloadTarget(String hash) {
    final target = blobFileCanonical(hash);
    if (target == null || hasBlob(hash)) return null;
    target.parent.createSync(recursive: true);
    return atomicTempFor(target.path);
  }

  /// Gives [part] the name of blob [hash] when its bytes hash to [hash]. The
  /// bytes are read in pieces, so a large file is never whole in memory. A file
  /// that does not match is deleted and the answer is false.
  Future<bool> takeDownloadedBlob(String hash, File part) async {
    final target = blobFileCanonical(hash);
    try {
      if (target == null) return false;
      if (await sha256HexOfStream(part.openRead()) != validBlobHash(hash)) {
        return false;
      }
      if (!hasBlob(hash)) part.renameSync(target.path);
      return true;
    } finally {
      try {
        if (part.existsSync()) part.deleteSync();
      } catch (_) {}
    }
  }

  /// Files in `blobs/` whose name BEGINS with a blob hash but is not exactly
  /// it — keyed by that hash.
  ///
  /// **What a cloud client leaves behind when it renames one of these.** A
  /// blob is named by its hash and nothing else, because the hash IS the
  /// name; that is what makes two devices agree on a file without any merge
  /// logic. Google Drive treats a file with no extension as a file whose
  /// extension it should work out, and renames it: a real 861 KB PDF in a
  /// real notebook became `<hash>.pdf`, with `<hash> (1).pdf` beside it.
  /// Openote then looked for `<hash>`, found nothing, and told its owner that
  /// a picture could not be found anywhere on the computer — while the bytes
  /// sat in the same folder, perfect, one filename away.
  ///
  /// ONE directory listing, handed back whole, because the caller is
  /// repairing a whole notebook and a scan per missing hash would be a scan
  /// per not-yet-synced blob on every open. Candidates are only that:
  /// [SyncRecorder.proveBlobs] hashes the bytes before believing any of them,
  /// so a half-downloaded file, a `.tmp` from an interrupted write, or a file
  /// somebody named to look like a blob is rejected on its contents.
  Map<String, File> renamedBlobCandidates() => {
        // First one wins. `<hash>.pdf` and `<hash> (1).pdf` hold the same bytes
        // by construction — they are copies of one file — so there is nothing
        // to choose between them.
        for (final e in renamedBlobCopies().entries) e.key: e.value.first
      };

  /// [renamedBlobCandidates], but ALL of them per hash rather than the first.
  ///
  /// What [tidyRenamedCopies] needs: the point of it is that `(1)` through
  /// `(8)` all go, and the first-one-wins map cannot say there were eight.
  Map<String, List<File>> renamedBlobCopies() {
    final out = <String, List<File>>{};
    if (!blobsDir.existsSync()) return out;
    try {
      for (final e in blobsDir.listSync(followLinks: false)) {
        if (e is! File) continue;
        final name = p.basename(e.path);
        if (name.length <= 64) continue; // exactly-the-hash, or not one
        final head = name.substring(0, 64);
        if (!_hex64.hasMatch(head)) continue;
        // **Not the canonical name.** `<hash>.blob` is where blobs live now,
        // so it is the file being repaired TO, never a stray copy to salvage
        // from or delete.
        if (name == '$head$blobSuffix') continue;
        (out[head] ??= <File>[]).add(e);
      }
    } catch (_) {
      // A folder we cannot list is a folder with no candidates in it. The
      // caller's answer is already "this blob is missing"; saying it louder
      // by throwing from a repair would take the notebook down.
    }
    return out;
  }

  static final RegExp _hex64 = blobHashPattern;

  /// Whether [hash]'s file exists **and its bytes really are [hash]**.
  ///
  /// [hasBlob] is an `existsSync` and nothing more. Counting files, or checking
  /// their lengths, passes against a file whose bytes were replaced with the
  /// same number of different ones — which is exactly what a half-completed
  /// cloud download or a bad sector leaves behind. Only re-hashing can tell
  /// the difference, and Step 7 of the v0.17 plan deletes the container's copy
  /// on the strength of this answer, so a false "yes" here is data loss later.
  bool blobBytesMatch(String hash) {
    final f = blobFile(hash);
    if (f == null || !f.existsSync()) return false;
    try {
      return sha256Hex(f.readAsBytesSync()) == validBlobHash(hash);
    } catch (_) {
      // Unreadable — a permission error, a file the cloud client has locked.
      // "I could not check" must never read as "it matched".
      return false;
    }
  }

  /// Delete a blob file whose bytes are not what its name says.
  ///
  /// The one and only caller is the repair in [SyncRecorder.proveBlobs], and it
  /// exists solely because [writeBlob] refuses to overwrite: without a way to
  /// remove the wrong file first, a blob that fails [blobBytesMatch] can never
  /// be put right. Deliberately not exposed as "delete a blob" — nothing in
  /// Openote deletes content-addressed bytes, and blob GC (ADR-0007) is a
  /// separate, unbuilt thing.
  ///
  /// **Delete-and-rewrite is only safe when the caller HOLDS verified
  /// replacement bytes**, as the repair does. `blobs/` lives in the shared
  /// folder, so a cloud client replicates whatever happens here: the sync
  /// pull once called this on a bytes-mismatch with no replacement, and the
  /// deletion of one device's half-copied download replicated out and removed
  /// every other device's GOOD copy of the picture. A caller without the
  /// bytes in hand must use `Repository.holdBlobUntilVerified` instead, which
  /// has only local consequences.
  void discardBlob(String hash) {
    // Both spellings. The caller's next move is `writeBlob`, which refuses
    // when EITHER exists, so leaving one behind would make the repair a no-op
    // and the wrong bytes permanent.
    for (final f in [blobFileCanonical(hash), blobFileLegacy(hash)]) {
      if (f != null && f.existsSync()) f.deleteSync();
    }
  }

  /// **Delete copies of [hashes] that a cloud client left under other names.**
  ///
  /// **Two checks, and both are load-bearing**, because `blobs/` is in the
  /// shared folder and a deletion replicates to every other device (see
  /// [discardBlob]):
  ///
  /// 1. Good bytes must already be present under a name Openote looks for,
  ///    re-hashed and not merely counted — so the deletion and the file that
  ///    replaces it travel together.
  /// 2. **Each copy must itself hash to [hash].** A name is a claim; only the
  ///    bytes are proof. `<hash>.pdf` holding something else is not a copy of
  ///    this blob at all — it could be a half-finished download, or somebody
  ///    else's file that happens to start with those characters — and deleting
  ///    it is precisely how a repair becomes the next incident. The owner asked
  ///    for this one by name: *"worth verifying they are identical then
  ///    removing copies"*.
  ///
  /// This used to leave them, on the grounds that deleting a file nobody asked
  /// us to delete is how a repair becomes the next incident. The owner asked
  /// for the opposite once the copies were seen to accumulate without bound:
  /// *"Definitley worth verifying they are identical then removing copies,
  /// dont want users to have to go through and manually check for and remove
  /// redundant copies of blobs."* Bounded by the verification above, and by
  /// only ever touching names that are a hash plus something.
  int tidyRenamedCopies(Iterable<String> hashes) {
    final wanted = {
      for (final h in hashes)
        if (validBlobHash(h) case final bare?) bare
    };
    if (wanted.isEmpty) return 0;
    final copies = renamedBlobCopies();
    var removed = 0;
    for (final hash in wanted) {
      final also = copies[hash];
      if (also == null || also.isEmpty) continue;
      if (!blobBytesMatch(hash)) continue;
      for (final f in also) {
        try {
          if (sha256Hex(f.readAsBytesSync()) != hash) continue;
          f.deleteSync();
          removed++;
        } catch (_) {
          // Read-only folder, or the cloud client holding a lock. A copy we
          // could not remove is tidied on some later open, and meanwhile it is
          // harmless — it is a duplicate of bytes we have verified.
        }
      }
    }
    return removed;
  }

  /// Hashes present in `blobs/`, under either spelling.
  Set<String> blobHashes() {
    if (!blobsDir.existsSync()) return {};
    final out = <String>{};
    for (final f in blobsDir.listSync()) {
      if (f is! File) continue;
      final name = p.basename(f.path);
      if (name.endsWith('.tmp')) continue;
      final bare = name.endsWith(blobSuffix)
          ? name.substring(0, name.length - blobSuffix.length)
          : name;
      if (_hex64.hasMatch(bare)) out.add(bare);
    }
    return out;
  }

  bool get exists => dir.existsSync();

  /// Create the directory and manifest if absent. Idempotent.
  void ensureInitialised(
      {required String notebookId, required String title, L? words}) {
    opsDir.createSync(recursive: true);
    // The one thing a person can double-click (v0.17 plan, Step 8b). Written
    // HERE because this is the single place every `.onotebook` comes into
    // existence — created fresh, moved into Drive, adopted from a git clone —
    // and a pointer file that only some notebooks had would be worse than none
    // at all. Best-effort and never rewritten; see core/open_target.dart.
    ensureNotebookPointer(dir.path, title: title, words: words);
    if (!manifestFile.existsSync()) {
      _writeManifest({
        'format': {'major': 1, 'minor': 0},
        'notebookId': notebookId,
        'title': title,
        'createdAt': DateTime.now().millisecondsSinceEpoch,
        // Sync scope is an explicit object rather than an implied "everything
        // under this directory", so that section-level sharing can later be a
        // new scope value instead of a new file layout (ADR-0006 §6a, granularity
        // decision: per notebook now, section later).
        'scope': {'kind': 'notebook', 'id': notebookId},
        // Devices announce themselves here. Informational — a log file's
        // existence is the real registry; this is for showing the user which
        // devices touched a notebook.
        'devices': <String, dynamic>{},
      });
    }
  }

  Map<String, dynamic> readManifest() {
    if (!manifestFile.existsSync()) return {};
    try {
      final j = jsonDecode(manifestFile.readAsStringSync());
      return j is Map<String, dynamic> ? j : {};
    } catch (_) {
      // A torn manifest must not block opening a notebook: every field in it is
      // either recoverable from the logs or cosmetic.
      return {};
    }
  }

  /// Write [m] as the manifest. False when it could not be written (a
  /// read-only folder, a cloud client holding the file); the notebook is
  /// unaffected either way, so callers report it rather than fail over it.
  bool writeManifest(Map<String, dynamic> m) {
    try {
      _writeManifest(m);
      return true;
    } catch (_) {
      return false;
    }
  }

  void _writeManifest(Map<String, dynamic> m) {
    // Atomic: temp + rename. Unlike the logs this file is rewritten in place,
    // so a torn write would otherwise be unrecoverable.
    atomicWriteStringSync(
        manifestFile.path, const JsonEncoder.withIndent('  ').convert(m));
  }

  /// `devices/`: one small file per device, written only by that device.
  ///
  /// **Why not the manifest.** Devices used to announce themselves (and their
  /// name) by adding an entry to `manifest.json`'s `devices` map: a
  /// read-modify-write of one shared file. Two devices doing it at once in a
  /// git notebook gave a merge conflict in `manifest.json`, and git sync then
  /// failed on every cycle for good (reproduced; transport review P1-C). One
  /// file per device has one writer, like the logs, so there is nothing to
  /// merge. The manifest's `devices` map is still READ, because 1.0.x builds
  /// write it, but nothing here writes it any more. Which devices exist is
  /// answered by [deviceIds] (the logs), not by any announcement.
  Directory get devicesDir => Directory(p.join(dir.path, 'devices'));

  /// [device]'s own file in [devicesDir], or null for an id that is not a
  /// device id (it is joined into a path).
  File? deviceFileFor(String device) => deviceIdPattern.hasMatch(device)
      ? File(p.join(devicesDir.path, '$device.json'))
      : null;

  /// Every device file: id → its contents. A file that cannot be read or
  /// parsed is left out; it is a display name, never worth failing over.
  Map<String, Map<String, dynamic>> readDeviceFiles() {
    final out = <String, Map<String, dynamic>>{};
    if (!devicesDir.existsSync()) return out;
    try {
      for (final e in devicesDir.listSync()) {
        if (e is! File) continue;
        final name = p.basename(e.path);
        if (!name.endsWith('.json')) continue;
        final id = name.substring(0, name.length - '.json'.length);
        if (!deviceIdPattern.hasMatch(id)) continue;
        try {
          final j = jsonDecode(e.readAsStringSync());
          if (j is Map<String, dynamic>) out[id] = j;
        } catch (_) {}
      }
    } catch (_) {}
    return out;
  }

  /// Write [device]'s own file (atomic). False when it could not be written.
  bool writeDeviceFile(String device, Map<String, dynamic> m) {
    final f = deviceFileFor(device);
    if (f == null) return false;
    try {
      devicesDir.createSync(recursive: true);
      atomicWriteStringSync(
          f.path, const JsonEncoder.withIndent('  ').convert(m));
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Device ids that have a log in this notebook.
  /// How many times the ops directory has actually been listed.
  ///
  /// The same rule as [Repository.debugPageDecodes]: the status bar calls
  /// `syncDeviceCount` on every rebuild — every keystroke — and once a notebook
  /// lives in a cloud folder this is filesystem I/O against a sync-client-backed
  /// path. The cache that stops that was pinned by a wall-clock bar, which on a
  /// loaded runner measures the runner. A working cache does zero further
  /// listings; a broken one does one per call, and neither depends on the clock.
  static int debugDirectoryListings = 0;

  List<String> deviceIds() {
    if (!opsDir.existsSync()) return const [];
    debugDirectoryListings++;
    return [
      for (final f in opsDir.listSync())
        if (f is File && f.path.endsWith('.oplog'))
          p.basenameWithoutExtension(f.path)
    ]..sort();
  }

  /// The device logs in `ops/`, and every other `*.oplog` (sync-core-rework.md
  /// D4). Only `<device id>.oplog` with a strict id is a device's log; a cloud
  /// client's conflict copy (`X (1).oplog`) is a stray: reported, not read as
  /// a device, because its ops claim to be X's and would be folded again on
  /// every pull.
  ({List<String> devices, List<String> strays}) logNames() {
    if (!opsDir.existsSync()) return (devices: const [], strays: const []);
    debugDirectoryListings++;
    final devices = <String>[], strays = <String>[];
    for (final f in opsDir.listSync()) {
      if (f is! File || !f.path.endsWith('.oplog')) continue;
      final name = p.basenameWithoutExtension(f.path);
      (deviceIdPattern.hasMatch(name) ? devices : strays).add(name);
    }
    devices.sort();
    strays.sort();
    return (devices: devices, strays: strays);
  }

  /// The op on the line that ends exactly at byte [end] of [device]'s log, or
  /// null: no such line (the offset is not the end of a line), or it does not
  /// parse. How a resume offset is checked before it is trusted.
  Op? opEndingAt(String device, int end) {
    final f = logFor(device);
    RandomAccessFile? raf;
    try {
      if (end <= 0 || !f.existsSync()) return null;
      raf = f.openSync();
      if (end > raf.lengthSync()) return null;
      raf.setPositionSync(end - 1);
      if (raf.readSync(1).firstOrNull != 0x0A) return null;
      // Back to the newline before it, a growing window at a time: one op can
      // be megabytes (an ink block).
      var window = 4096;
      while (true) {
        final from = end - 1 - window < 0 ? 0 : end - 1 - window;
        raf.setPositionSync(from);
        final bytes = raf.readSync(end - 1 - from);
        var nl = -1;
        for (var i = bytes.length - 1; i >= 0; i--) {
          if (bytes[i] == 0x0A) {
            nl = i;
            break;
          }
        }
        if (nl >= 0 || from == 0) {
          final line = utf8.decode(Uint8List.sublistView(bytes, nl + 1),
              allowMalformed: true);
          return Op.decode(line);
        }
        window *= 4;
      }
    } catch (_) {
      return null;
    } finally {
      try {
        raf?.closeSync();
      } catch (_) {}
    }
  }

  /// The last complete op in [device]'s log, or null when there is none. A
  /// torn last line (an append cut short) is passed over, as every reader does.
  Op? lastOp(String device) {
    final f = logFor(device);
    RandomAccessFile? raf;
    try {
      if (!f.existsSync()) return null;
      raf = f.openSync();
      var end = raf.lengthSync();
      // Walk back over lines that do not parse, to the last op.
      while (end > 0) {
        var window = 4096;
        var nl = -1;
        while (true) {
          final from = end - window < 0 ? 0 : end - window;
          raf.setPositionSync(from);
          final bytes = raf.readSync(end - from);
          for (var i = bytes.length - 1; i >= 0; i--) {
            if (bytes[i] == 0x0A) {
              nl = from + i;
              break;
            }
          }
          if (nl >= 0 || from == 0) break;
          window *= 4;
        }
        if (nl < 0) return null;
        final op = opEndingAt(device, nl + 1);
        if (op != null) return op;
        end = nl;
      }
      return null;
    } catch (_) {
      return null;
    } finally {
      try {
        raf?.closeSync();
      } catch (_) {}
    }
  }

  /// When [device] last wrote, from the op itself — or null when that cannot be
  /// read.
  ///
  /// **The device's own clock, not the file's mtime.** A sync client copying a
  /// log sets the mtime to the moment of the copy, and a git pull rewrites the
  /// file outright, so an mtime says when this machine *received* the log
  /// rather than when that device wrote it. The last op's `ts` travels with the
  /// op and means the same thing everywhere.
  ///
  /// Reads the **tail**, because this is on the path that paints the sync chip
  /// and the biggest real log measured is 1.6 MB. A torn last line is the normal
  /// shape of an append-only file, so it walks backwards to the first line that
  /// parses. Null when none does — one op larger than the window, an unreadable
  /// file, a log with nothing in it — and a null must be read as "unknown",
  /// never as "idle".
  int? lastWriteAt(String device, {int tailBytes = 64 * 1024}) {
    final f = logFor(device);
    RandomAccessFile? raf;
    try {
      if (!f.existsSync()) return null;
      raf = f.openSync();
      final len = raf.lengthSync();
      if (len == 0) return null;
      final from = len > tailBytes ? len - tailBytes : 0;
      raf.setPositionSync(from);
      final bytes = raf.readSync(len - from);
      final text = utf8.decode(bytes, allowMalformed: true);
      final lines = text.split('\n');
      for (var i = lines.length - 1; i >= 0; i--) {
        final line = lines[i].trim();
        if (line.isEmpty) continue;
        final op = Op.decode(line);
        if (op != null && op.timestamp > 0) return op.timestamp;
      }
      return null;
    } catch (_) {
      // A locked or vanished file is not an error here; the caller treats an
      // unknown as present, which is the conservative direction.
      return null;
    } finally {
      try {
        raf?.closeSync();
      } catch (_) {}
    }
  }

  /// The devices that have written within [within], plus any whose last write
  /// cannot be read.
  ///
  /// **Why this is not [deviceIds].** That is a directory listing, and `ops/`
  /// keeps every log any device ever wrote — nothing deletes one. An identity
  /// that stops being used therefore counts for ever: a reinstall, a restored
  /// backup, or the identity fork in `device_identity.dart` each leave a log
  /// behind, and "how many devices have this notebook" climbs and never comes
  /// back down. Measured on a real notebook: three logs, two machines.
  ///
  /// Replay still needs [deviceIds] and must keep using it — an old device's
  /// ops are as valid as any other, and dropping them would lose content. This
  /// is only for telling somebody how many devices are *in use*.
  ///
  /// An unreadable last write counts as active, deliberately: being told about
  /// a device that has gone quiet is a much smaller problem than being told a
  /// device you are holding does not exist.
  /// [alsoCount] is this installation's own id, which counts whether or not it
  /// has written lately — somebody looking at the notebook is holding a device
  /// that has it, and a count that said zero while they were reading would be
  /// absurd. Measured on a real notebook: every log was five weeks old, so the
  /// age test alone answered "0 devices" for a notebook that was open.
  List<String> activeDeviceIds(
      {Duration within = const Duration(days: 30), String? alsoCount}) {
    final cutoff =
        DateTime.now().millisecondsSinceEpoch - within.inMilliseconds;
    final out = <String>{
      for (final d in deviceIds())
        if ((lastWriteAt(d) ?? cutoff) >= cutoff) d
    };
    if (alsoCount != null && alsoCount.isNotEmpty) out.add(alsoCount);
    return out.toList()..sort();
  }

  /// Every op in one device's log, in write order.
  ///
  /// Unparseable lines are skipped, not fatal — see [Op.decode]. A log whose
  /// last append was interrupted is the normal case, not an exceptional one.
  ///
  /// **Bytes, then a tolerant decode — not `readAsStringSync`.** That helper
  /// decodes UTF-8 *strictly* and throws `FileSystemException` the moment a
  /// file ends part-way through a multi-byte character, which is exactly what a
  /// torn append looks like when the last op contained a non-ASCII glyph.
  /// [readAll], [highestLamport] and [lastSeq] all route through here, so one
  /// half-written `ℝ` stopped sync outright — and after the container is demoted
  /// to a cache it would be the notebook refusing to open. Measured on the
  /// owner's real 1,523,044-byte log: of 1,487 cuts at every 1 KiB boundary,
  /// **2 made `readAll()` throw**; on a 317-byte log dense with the maths
  /// symbols these notes are full of (ℝ ∃ ∈), **6 of 316 cuts threw**.
  /// [readDeviceFrom] has always decoded the identical bytes with
  /// `allowMalformed: true` (see the `utf8.decode` below in that method); this
  /// now matches it, so the paced and unpaced readers can no longer disagree
  /// about whether a log is readable.
  List<Op> readDevice(String device) {
    final f = logFor(device);
    if (!f.existsSync()) return const [];
    final ops = <Op>[];
    final text = utf8.decode(f.readAsBytesSync(), allowMalformed: true);
    for (final line in const LineSplitter().convert(text)) {
      final op = Op.decode(line);
      if (op != null) ops.add(op);
    }
    return ops;
  }

  /// [readDevice] from byte [from], in one synchronous read: for the small
  /// unread tail of a conflict copy at open, inside the replay's isolate.
  List<Op> readDeviceFromSync(String device, int from) {
    final f = logFor(device);
    if (!f.existsSync()) return const [];
    final raf = f.openSync();
    try {
      final len = raf.lengthSync();
      if (from >= len) return const [];
      raf.setPositionSync(from < 0 ? 0 : from);
      final text = utf8.decode(raf.readSync(len - (from < 0 ? 0 : from)),
          allowMalformed: true);
      return [
        for (final line in const LineSplitter().convert(text))
          if (Op.decode(line) case final op?) op
      ];
    } finally {
      raf.closeSync();
    }
  }

  /// [readDevice] from a byte offset, for a caller that has already seen the
  /// prefix.
  ///
  /// **Why this exists.** `pendingForeignOps` ran `readDevice` for every
  /// foreign device on EVERY pull — and `readDevice` slurps and JSON-parses the
  /// whole file to then discard everything at or below a watermark. Measured on
  /// a real notebook: **1,977 ms to parse one 64.6 MB log**, paid on the UI
  /// thread, every time the sync button was pressed or the watcher fired, even
  /// when nothing had changed. That is most of the reported "app fully locks up
  /// for 10-20s".
  ///
  /// A byte offset is safe here in a way it would not be for a general file,
  /// and the reason is the transport's central rule: **a device's log is
  /// append-only and has exactly one writer.** Bytes below the offset can never
  /// change, so they never need re-reading.
  ///
  /// Returns the ops found after [from] and the offset to resume at. The
  /// resume offset is the end of the last COMPLETE line — a log being written
  /// by a cloud client routinely ends mid-line, and resuming inside that line
  /// next time would silently lose the op it belongs to.
  ///
  /// **Paced, because the offset alone did not make the first read cheap.**
  /// Once a log has never been read (a git join, a restored offset, a device
  /// that just joined the folder) `from` is 0 and this reads the whole thing.
  /// Measured on a generated 64.6 MB log, 138,657 ops: **1,008 ms in one
  /// uninterrupted block**, broken down as read 30 ms, utf8 26 ms, line split
  /// 206 ms, `Op.decode` 764 ms. That is a frozen window, on the UI thread,
  /// and it is what remained after 7851c3d paced everything downstream of it.
  ///
  /// So the bytes are decoded a window at a time with the event loop let go
  /// between windows. **The ops still come back as one list and the caller
  /// still sorts the whole batch before applying any of it** — pacing changes
  /// only when the work happens, never which ops are in the answer or what
  /// order they end up in. See `SyncRecorder.pendingForeignOps`.
  ///
  /// With [withEnds], `ends[i]` is the byte offset just after the line of
  /// `ops[i]`: where a read could resume having consumed it.
  ///
  /// With [keep] (only with [withEnds]), an op it refuses is not kept: [dropped] is told of it and where
  /// its line ends, and it is let go at once. A caller that wants only the ops past a point in a log of
  /// 50,000 does not hold all 50,000 at once (that was 900 MB for one big notebook).
  Future<({List<Op> ops, int next, List<int> ends})> readDeviceFrom(
      String device, int from,
      {bool withEnds = false,
      bool Function(Op op)? keep,
      void Function(Op op, int end)? dropped}) async {
    final f = logFor(device);
    if (!f.existsSync()) {
      return (ops: const <Op>[], next: 0, ends: const <int>[]);
    }
    final len = f.lengthSync();
    // A file that SHRANK is not the file we had an offset into — a fresh
    // clone, a restore, a compaction. Start over rather than read from a
    // meaningless position.
    final start = (from > 0 && from <= len) ? from : 0;
    // The overwhelmingly common pull: nothing new. No read, no yield, no cost.
    if (start >= len) {
      return (ops: const <Op>[], next: len, ends: const <int>[]);
    }

    final ops = <Op>[];
    final ends = <int>[];
    // Where the last COMPLETE line ended. Stays at [start] until one is found,
    // which reproduces the old "no complete line in this window yet" answer.
    var next = start;

    // ONE handle held across the whole windowed read, deliberately. The
    // offsets we hand back are only meaningful against the file we started
    // from, and the log is append-only with a single writer, so bytes at or
    // below `len` cannot change under us — appends past `len` are simply next
    // pull's business.
    final raf = f.openSync();
    try {
      var pos = start;
      // Bytes of a line that straddled a window boundary. A single op can be
      // several megabytes (an ink block.set), so this is allowed to outgrow
      // the window rather than being treated as a torn tail.
      final carry = BytesBuilder();
      while (pos < len) {
        raf.setPositionSync(pos);
        final chunk = raf.readSync(math.min(_parseWindow, len - pos));
        if (chunk.isEmpty) break; // truncated under us; take what we have
        pos += chunk.length;

        var lastNl = -1;
        for (var i = chunk.length - 1; i >= 0; i--) {
          if (chunk[i] == 0x0A) {
            lastNl = i;
            break;
          }
        }
        if (lastNl >= 0) {
          carry.add(Uint8List.sublistView(chunk, 0, lastNl + 1));
          final complete = carry.takeBytes();
          carry.add(Uint8List.sublistView(chunk, lastNl + 1));
          final base = next;
          next += complete.length;
          if (withEnds) {
            // Line by line in bytes, so each op's end offset is exact.
            var s = 0;
            for (var i = 0; i < complete.length; i++) {
              if (complete[i] != 0x0A) continue;
              final op = Op.decode(utf8.decode(
                  Uint8List.sublistView(complete, s, i),
                  allowMalformed: true));
              if (op != null) {
                if (keep == null || keep(op)) {
                  ops.add(op);
                  ends.add(base + i + 1);
                } else {
                  dropped?.call(op, base + i + 1);
                }
              }
              s = i + 1;
            }
          } else {
            final text = utf8.decode(complete, allowMalformed: true);
            for (final line in const LineSplitter().convert(text)) {
              final op = Op.decode(line);
              if (op != null) ops.add(op);
            }
          }
        } else {
          carry.add(chunk);
        }

        // A REAL delay, not `Duration.zero`. Same lesson as
        // `SyncRecorder.backfillBlobs` and `AppState._inChunks`: on Windows
        // the UI isolate lives on the Win32 message loop, where posted
        // messages outrank hardware input, so a zero-duration timer is work
        // due immediately and the queue never goes idle — the window would
        // still not answer the mouse. One millisecond lets it actually wait.
        if (pos < len) {
          await Future<void>.delayed(const Duration(milliseconds: 1));
        }
      }
    } finally {
      raf.closeSync();
    }
    return (ops: ops, next: next, ends: ends);
  }

  /// Bytes decoded per turn of the event loop by [readDeviceFrom].
  ///
  /// Measured at ~16 ms per megabyte (1,058 ms for 64.6 MB, three quarters of
  /// it `jsonDecode`), so half a megabyte is ~8 ms — inside a frame with room
  /// for the frame itself, the same budget `AppState._pullPageChunk` picked.
  static const int _parseWindow = 512 * 1024;

  /// The union of every device's log, in deterministic total order.
  /// This is the merge: there is no conflict resolution step, only a sort.
  List<Op> readAll() {
    final all = <Op>[];
    for (final d in deviceIds()) {
      all.addAll(readDevice(d));
    }
    all.sort(Op.compare);
    return all;
  }

  /// Highest Lamport value anywhere in this notebook, 0 if empty. A writer
  /// starts from `this + 1` so its ops sort after everything it has seen.
  int highestLamport() {
    var hi = 0;
    for (final d in deviceIds()) {
      for (final op in readDevice(d)) {
        if (op.lamport > hi) hi = op.lamport;
      }
    }
    return hi;
  }

  /// Highest seq in [device]'s own log, 0 if none. Used by the fork-on-conflict
  /// check in `device_identity.dart`, and by a server notebook at every
  /// reconnect.
  ///
  /// **Only what was appended since the last call is read.** A reconnect asks
  /// every time, and reading a big log whole froze the UI for a moment. The
  /// answer is kept with the log's length and the line that ended there; next
  /// time, if that same line still ends at that same place, only the bytes
  /// after it are read. Anything else (a shorter file, another line there, a
  /// torn end) reads the whole log, as before. The answer is a maximum and the
  /// log only grows, so reading a line twice never changes it.
  int lastSeq(String device) {
    final f = logFor(device);
    if (!f.existsSync()) {
      _lastSeqSeen.remove(device);
      return 0;
    }
    final len = f.lengthSync();
    final seen = _lastSeqSeen[device];
    final same = seen != null &&
        len >= seen.len &&
        opEndingAt(device, seen.len)?.encode() == seen.line;
    var hi = same ? seen.hi : 0;
    final top = _maxSeqIn(f, same ? seen.len : 0);
    if (top > hi) hi = top;
    final end = opEndingAt(device, len)?.encode();
    if (end == null) {
      _lastSeqSeen.remove(device);
    } else {
      _lastSeqSeen[device] = (len: len, line: end, hi: hi);
    }
    return hi;
  }

  /// Learns [device]'s last seq without holding the screen. The first [lastSeq] after a start reads
  /// the whole log, and for a big notebook that is a second or more with nothing drawn (a 170 MB log:
  /// 1.8 s, on every start of an app with a server). This does that read on another thread and keeps
  /// the answer as [lastSeq] keeps its own; the [lastSeq] after it reads only what was added since.
  /// A log that cannot be read leaves things as they were: [lastSeq] then reads it, as before.
  Future<void> primeLastSeq(String device) async {
    if (_lastSeqSeen.containsKey(device) || !logFor(device).existsSync()) return;
    final path = dir.path;
    try {
      final seen = await offThreadUnlessTesting(() => _scanLastSeq(path, device));
      if (seen != null) _lastSeqSeen.putIfAbsent(device, () => seen);
    } catch (_) {
      // Read on the next lastSeq, where a failure is the same as it always was.
    }
  }

  /// What [lastSeq] last found for each device.
  final _lastSeqSeen = <String, ({int len, String line, int hi})>{};

  /// Append to [device]'s log.
  ///
  /// Append-only, so no temp-and-rename dance is needed: a torn append damages
  /// only the final line, which the reader discards. `flush: true` because the
  /// whole point of the log is to survive the crash that loses the container.
  ///
  /// **The missing newline is glued back on first.** A tear one byte from the
  /// end leaves a *complete* JSON record with no terminator, and the next
  /// append used to concatenate straight onto it — welding two valid records
  /// into one unparseable line. Measured: append 3 ops, drop one byte, append 2
  /// more, and [readDevice] returned seqs **[1, 2, 5]**. Two ops lost for one
  /// lost byte, where this format's whole promise ([Op.decode]) is that a torn
  /// tail costs the last line and nothing else. With the terminator restored
  /// the same sequence returns all five: the record that lost only its newline
  /// was never damaged, just unterminated.
  void append(String device, List<Op> ops) =>
      appendLines(device, [for (final o in ops) o.encode()]);

  /// [append] for lines as another device wrote them, kept byte for byte (a
  /// server relays them exactly as written: docs/server/06 §1). Each line is
  /// one complete record without its newline.
  void appendLines(String device, List<String> lines) {
    if (lines.isEmpty) return;
    opsDir.createSync(recursive: true);
    final f = logFor(device);
    final glue = _endsMidLine(f) ? '\n' : '';
    final sink = f.openSync(mode: FileMode.append);
    try {
      sink.writeStringSync('$glue${lines.join('\n')}\n');
      sink.flushSync();
    } finally {
      sink.closeSync();
    }
  }

  /// Whether [f] ends in something other than a line terminator — i.e. whether
  /// the previous append was cut short. One byte read, only on append, so this
  /// costs nothing next to the `flushSync` it precedes.
  static bool _endsMidLine(File f) {
    if (!f.existsSync()) return false;
    final len = f.lengthSync();
    if (len == 0) return false;
    final raf = f.openSync();
    try {
      raf.setPositionSync(len - 1);
      final last = raf.readSync(1);
      return last.isNotEmpty && last[0] != 0x0A;
    } finally {
      raf.closeSync();
    }
  }
}

/// [OpLogStore.lastSeq] for one device, run from a fresh store (it holds nothing but its folder), and
/// what it remembered. Top-level so it can be sent to another thread.
({int len, String line, int hi})? _scanLastSeq(String dirPath, String device) {
  final s = OpLogStore(Directory(dirPath));
  s.lastSeq(device);
  return s._lastSeqSeen[device];
}

/// The highest seq on any usable line of [f] from byte [from], without making an [Op] of each line.
/// A big log made every start decode every op just to learn this number (a second or two, and a
/// gigabyte of short-lived objects that stalled the screen while they were cleaned up). A line the
/// app wrote begins `{"v":1,"dev":"...","seq":N,"lc":N,` and its numbers are read straight from the
/// bytes. A line that does not begin like that, or has no end of line yet (a torn or still-growing
/// tail), is decoded in full as before, so what counts is unchanged.
int _maxSeqIn(File f, int from) {
  var hi = 0;
  final raf = f.openSync();
  try {
    final len = raf.lengthSync();
    var pos = from < 0 || from > len ? 0 : from;
    final carry = BytesBuilder(copy: false);
    while (pos < len) {
      raf.setPositionSync(pos);
      final chunk = raf.readSync(math.min(4 * 1024 * 1024, len - pos));
      if (chunk.isEmpty) break;
      pos += chunk.length;
      var start = 0;
      for (var i = 0; i < chunk.length; i++) {
        if (chunk[i] != 0x0A) continue;
        Uint8List line;
        if (carry.isEmpty) {
          line = Uint8List.sublistView(chunk, start, i);
        } else {
          carry.add(Uint8List.sublistView(chunk, start, i));
          line = carry.takeBytes();
        }
        start = i + 1;
        final n = _seqOfLine(line, wholeLine: true);
        if (n > hi) hi = n;
      }
      if (start < chunk.length) carry.add(Uint8List.sublistView(chunk, start));
    }
    if (carry.isNotEmpty) {
      final n = _seqOfLine(carry.takeBytes(), wholeLine: false);
      if (n > hi) hi = n;
    }
  } finally {
    raf.closeSync();
  }
  return hi;
}

/// `{"v":1,"dev":"`
const _seqPrefix = [0x7B, 0x22, 0x76, 0x22, 0x3A, 0x31, 0x2C, 0x22, 0x64, 0x65, 0x76, 0x22, 0x3A, 0x22];

/// `","seq":`
const _seqMid = [0x22, 0x2C, 0x22, 0x73, 0x65, 0x71, 0x22, 0x3A];

/// `,"lc":`
const _seqLc = [0x2C, 0x22, 0x6C, 0x63, 0x22, 0x3A];

bool _at(Uint8List b, int i, List<int> want) {
  if (i + want.length > b.length) return false;
  for (var k = 0; k < want.length; k++) {
    if (b[i + k] != want[k]) return false;
  }
  return true;
}

/// The seq of one line, or 0 when it is not a usable op. See [_maxSeqIn].
int _seqOfLine(Uint8List b, {required bool wholeLine}) {
  if (wholeLine && _at(b, 0, _seqPrefix)) {
    // The device id: plain characters up to its closing quote.
    var i = _seqPrefix.length;
    while (i < b.length && i < 80 && b[i] != 0x22 && b[i] != 0x5C) {
      i++;
    }
    if (i < 80 && _at(b, i, _seqMid)) {
      var j = i + _seqMid.length;
      final d0 = j;
      var n = 0;
      while (j < b.length && b[j] >= 0x30 && b[j] <= 0x39 && j - d0 < 15) {
        n = n * 10 + (b[j] - 0x30);
        j++;
      }
      // `,"lc":` follows: the line has the shape the app writes.
      if (j > d0 && _at(b, j, _seqLc)) return n;
    }
  }
  final op = Op.decode(utf8.decode(b, allowMalformed: true));
  return op?.seq ?? 0;
}
