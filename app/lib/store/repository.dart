import 'dart:async';
import 'dart:convert';
import 'dart:io' hide Directory, File, FileMode, FileStat,
    FileSystemEntity, FileSystemEntityType, FileSystemException,
    OSError, RandomAccessFile;

import 'largest_files.dart' show SpaceNode;
import '../core/bytes.dart';
import '../core/off_thread.dart';
import 'demo_notebook.dart';
import 'atomic_write.dart';
import 'fs.dart';
import 'workspace_fs.dart';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint, visibleForTesting;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'sqlite_backend.dart';

import '../core/ids.dart';
import '../core/open_target.dart' show workingCopyFileName;
import '../ink/ink_codec.dart' show inkMimeType;
import '../ink/ink_storage.dart';
import '../l10n/formats.dart' show formatBytes;
import '../l10n/l10n.dart';
import '../model/history.dart';
import '../model/models.dart';
import '../sync/device_identity.dart';
import '../sync/materializer.dart';
import '../sync/op.dart' show Op, canonicalJson;
import '../sync/op_log.dart';
import 'database.dart';
import 'free_space.dart';
import 'history_store.dart';
import 'notebook_writer.dart';

/// The `workspace.json` layout this build writes and understands (spec §7's
/// `format.major`).
///
/// **Why this number is now read and not merely written.** [_loadWorkspace]
/// skips any registry entry whose file is not there
/// (`if (File(file).existsSync())`), and [_saveWorkspace] then rewrites the
/// whole registry from whatever survived. So a person who upgrades the laptop
/// in October and the desktop at Christmas opens the old build on a migrated
/// workspace, sees an empty sidebar, creates one notebook — and *permanently
/// prunes all the others*. Nothing on disk was corrupt; the old build simply
/// wrote down what it could see.
///
/// This is the only mechanical guard against that, and it has to be shipped
/// and baked **before** any release moves a container (v0.17 plan, Step 8),
/// which is why it lands first with nothing yet depending on it.
///
/// **2 as of Step 8's migration, and what makes it necessary is one line of the
/// OLD build.** `_saveWorkspace` writes `p.basename(n.file)` for a notebook
/// inside the workspace; a demoted notebook's file is
/// `.cache/<id>/cache.onote`, and a build that predates this one would write it
/// back as the bare `cache.onote` and then look for it at the workspace root on
/// the next start, find nothing, and prune the entry. Every migrated notebook,
/// silently, on one launch of an old build. Reading this number is what stops
/// it: the old build sees a format it does not understand, loads the registry
/// read-only, and never rewrites it.
const int workspaceFormat = 2;

/// How far deleting a notebook for good reaches.
///
/// A notebook in a shared folder (Drive, OneDrive, Dropbox…) can be "deleted"
/// in two ways that look alike and are not: taken off THIS computer while it
/// stays in the folder and on every other device, or removed from the folder
/// itself so nobody has it. Which one happens is the person's decision, never
/// the code's.
enum PurgeScope {
  /// The rule before the choice existed: remove what only this computer owns,
  /// and the logs too when nobody else's are in there.
  auto,

  /// Take it off this computer and leave the shared folder exactly as it was.
  thisComputerOnly,

  /// Remove it from the shared folder as well, so every device loses it.
  everywhere,
}

/// What a `VACUUM` did — **and whether it happened at all**.
///
/// A plain `int` could not say the second thing, which is v0.17 Step 7 item 5:
/// a compaction that failed on a full disk returned 0, the same as a notebook
/// with nothing to give back, and the button said *"Nothing to reclaim"* for
/// both.
class SpaceReclaim {
  const SpaceReclaim({required this.freed, this.problem, this.details});

  /// Bytes the container plus its write-ahead log gave back.
  final int freed;

  /// Plain words for why nothing ran, or null when it did. Never an exception.
  final String? problem;

  /// The exception, for the Advanced fold.
  final String? details;

  bool get ran => problem == null;
}

/// What emptying a container's `blobs` table did — or, far more often, the
/// reason it refused to.
///
/// Refusal is the normal outcome and is not an error: every gate exists because
/// something without it destroyed real data, so a `refusal` is the machinery
/// working. Only [details] may contain a path, a hash or an exception; the
/// [refusal] sentence itself is what a year 10 person reads.
class BlobReclaim {
  const BlobReclaim({
    this.done = false,
    this.rowsRemoved = 0,
    this.checked = 0,
    this.freed = 0,
    this.beforeBytes = 0,
    this.afterBytes = 0,
    this.refusal,
    this.details,
  });

  /// True only when the rows really are gone and the file really did shrink.
  final bool done;

  /// Rows removed from `blobs`.
  final int rowsRemoved;

  /// Blob files re-hashed by the gates. Not files seen — the number that
  /// separates this from a directory listing.
  final int checked;

  final int freed;
  final int beforeBytes;
  final int afterBytes;

  /// Why nothing was done, in plain words. Null when [done].
  final String? refusal;

  /// Hashes, counts and exceptions, for "Details (advanced)".
  final String? details;

  @override
  String toString() => done
      // stays-english: technical detail, for logs and Details
      ? 'removed $rowsRemoved row(s), checked $checked blob file(s), '
          '$beforeBytes → $afterBytes bytes'
      : 'refused: $refusal';
}

/// What putting the container's copies back achieved (Step 7's inverse).
class BlobRefill {
  const BlobRefill({required this.restored, required this.missing});

  /// Rows written back into `blobs`.
  final int restored;

  /// Hashes `blob_refs` names that `blobs/` could not supply — no file, or a
  /// file whose bytes are not what its name says. A non-empty set here means
  /// the rollback is incomplete and the user must be told, not a number to be
  /// rounded off.
  final Set<String> missing;

  bool get ok => missing.isEmpty;

  @override
  // stays-english: technical detail, for logs and Details
  String toString() => 'restored $restored, could not restore ${missing.length}';
}

/// What rebuilding a container out of its own op log did — or why it refused.
///
/// Same shape and the same reasoning as [BlobReclaim]: refusal is the normal
/// outcome, it is not an error, and only [details] may carry a path, an id or
/// an exception. [refusal] is the sentence a year 10 person reads.
class ContainerRebuild {
  const ContainerRebuild({
    this.done = false,
    this.ops = 0,
    this.nodes = 0,
    this.pages = 0,
    this.blobsChecked = 0,
    this.droppedNodes = 0,
    this.refusal,
    this.details,
  });

  /// True only when the replacement is verified and in place.
  final bool done;

  /// Ops replayed — **every device's, including this one's**, which is the
  /// whole point of this call existing.
  final int ops;

  final int nodes;
  final int pages;

  /// Blob files re-hashed before the swap. Not files seen: the number that
  /// separates this from a directory listing.
  final int blobsChecked;

  /// Nodes the log still lists under a parent that was purged. The container
  /// cascades a purge to the whole subtree and [Materializer] does not, so
  /// these are rows the container had already removed.
  final int droppedNodes;

  final String? refusal;
  final String? details;

  @override
  String toString() => done
      // stays-english: technical detail, for logs and Details
      ? 'rebuilt from $ops op(s): $nodes node(s), $pages page(s), '
          '$blobsChecked blob file(s) checked, $droppedNodes node(s) dropped'
      : 'refused: $refusal';
}

/// What changing how a notebook is stored did — or why it refused
/// (v0.17 Step 8, both directions).
///
/// Same shape and the same reasoning as [BlobReclaim] and [ContainerRebuild]:
/// refusal is a normal outcome rather than an error, [refusal] is the sentence a
/// year 10 person reads, and only [details] may carry a path or an exception.
class ContainerDemotion {
  const ContainerDemotion({
    this.done = false,
    this.from,
    this.to,
    this.snapshotsDropped = 0,
    this.blobsRestored = 0,
    this.bytes = 0,
    this.refusal,
    this.details,
  });

  /// True only when the move is complete and recorded in the registry.
  final bool done;

  final String? from;
  final String? to;

  /// `page_versions` rows destroyed. The one part of this no inverse can undo,
  /// counted so the app can say how much rather than merely that it happened.
  final int snapshotsDropped;

  /// Pictures put back into the container's own table by the inverse, so an
  /// older Openote can render them.
  final int blobsRestored;

  /// The result file's size, for the sentence that reports it.
  final int bytes;

  final String? refusal;
  final String? details;

  @override
  String toString() => done
      ? 'moved to $to ($bytes B; $snapshotsDropped snapshot(s) dropped, '
          '$blobsRestored picture(s) restored)'
      : 'refused: $refusal';
}

/// Why Openote can't save into its notebooks folder. Worded on screen by
/// `writeProblemIn` (l10n/labels.dart).
enum WriteProblemKind {
  /// Windows Security's Controlled folder access refused it.
  guarded,

  /// The system refused it some other way.
  denied,

  /// Anything else; [WriteProblem.detail] says what.
  failed,
}

/// A failed save check: what kind, and the system's own words for it (shown
/// under Details (advanced)).
typedef WriteProblem = ({WriteProblemKind kind, String detail});


/// Workspace + notebook persistence. One SQLite CommonDatabase handle per open
/// .onote (File Format Spec §2); workspace.json registry per spec §7.
class Repository {
  Repository._(this.workspaceDir);
  final Directory workspaceDir;
  final Map<String, CommonDatabase> _open = {}; // notebookId -> db
  final List<NotebookRef> notebooks = [];
  // Soft-deleted notebooks (ORG-7). Their .onote file stays on disk so a
  // restore is lossless; purge removes the file for good.
  final List<NotebookRef> trashedNotebooks = [];

  /// [seedDemo] false for the web viewer, which opens on a shared notebook and
  /// not on the demo.
  static Future<Repository> open({bool seedDemo = true}) async {
    final dir = await resolveWorkspaceDir();
    final repo = Repository._(dir);
    await repo._loadWorkspace();
    if (repo.notebooks.isEmpty) {
      // The browser demo opens on something rather than on a blank page: a
      // visitor who sees an empty rectangle learns nothing about what this is.
      // See store/demo_notebook.dart, which is content and no machinery.
      if (workspaceIsOnDisk) {
        await repo.createNotebook(repo._strings.defaultNotebookName);
      } else if (seedDemo) {
        await seedDemoNotebook(repo);
      }
    }
    return repo;
  }

  /// Open a workspace at an explicit directory, bypassing platform folder
  /// resolution. For tests/tools that need an isolated, path_provider-free
  /// workspace. Does NOT seed a default notebook.
  static Future<Repository> openAt(Directory dir) async {
    await dir.create(recursive: true);
    final repo = Repository._(dir);
    await repo._loadWorkspace();
    return repo;
  }

  /// Where the workspace lives: **app data first, and Documents only if a
  /// notebook is already there.**
  ///
  /// Public because `main()` needs the answer before it opens anything — the
  /// single-instance lock lives in this folder, and a second Openote has to find
  /// it and step aside before it paints a window.
  ///
  /// ## Why not Documents, which is where this used to go
  ///
  /// Windows Defender's **Controlled Folder Access** guards Documents, Desktop,
  /// Pictures, Videos, Music and Favourites, and refuses writes from any program
  /// not on its allow list. Openote is not on it, so every write into
  /// `Documents\Openote` was refused and the app came up unable to read the
  /// notebook.
  ///
  /// Three things about that are the opposite of what the symptom suggests, and
  /// each one cost time:
  ///
  ///  1. **Nothing was detected as malware.** SQLite merely happened to be
  ///     holding the pen when the write was refused, so it surfaced as a database
  ///     error and read as "Defender is blocking SQLite".
  ///  2. **Code signing would not help.** This is an allow list, not a reputation
  ///     check — signed and well-known applications are blocked too.
  ///  3. **The old fallback could never fire.** It fell back to app data only when
  ///     `dir.create()` threw, and creating a directory that already exists
  ///     succeeds whether writes are blocked or not. It tested creatability, and
  ///     the thing that fails is writability.
  ///
  /// App data is not guarded, so a fresh install cannot hit any of this. Notebooks
  /// stay reachable from anywhere: a sync folder, the open-folder export, and
  /// double-clicking a `.onotebook` all work on paths of the user's choosing.
  ///
  /// ## Why an existing Documents workspace is left alone
  ///
  /// Moving somebody's notes without asking is worse than the bug. A workspace
  /// already in Documents keeps being used, and [workspaceIsWritable] is what the
  /// shell asks before offering to move it — because a Documents workspace on a
  /// machine with the feature turned off works perfectly and must not be disturbed.
  ///
  /// **If it is not working, the move is a copy.** Reading out of Documents is
  /// allowed and writing into app data is allowed, but *deleting* from Documents is
  /// itself a modification and is refused, so the original stays where it is.
  static Future<Directory> resolveWorkspaceDir() async {
    // **The browser demo has one place and no decision to make.** Everything
    // below is about which of two real folders a real operating system will
    // let us write to; a tab has neither folder and no Controlled Folder
    // Access to dodge. `path_provider` has no web implementation either, so
    // the loop below would fail every candidate and throw the StateError at
    // the end — which is what the demo did before this line existed.
    if (!workspaceIsOnDisk) {
      return Directory('/openote')..createSync(recursive: true);
    }

    // Takes a function returning a PATH rather than one returning a
    // `Directory`, because `path_provider`'s are `dart:io` directories and the
    // workspace's are whichever this build uses (see store/fs.dart). A string
    // is the one thing both halves agree about.
    Future<Directory?> at(Future<String> Function() base,
        {required bool create}) async {
      try {
        final root = await base();
        final dir = Directory(p.join(root, 'Openote'));
        if (create) await dir.create(recursive: true);
        return dir;
      } catch (_) {
        return null;
      }
    }

    // Already living in app data: nothing to decide.
    final appData = await at(() async => (await getApplicationSupportDirectory()).path, create: false);
    if (appData != null && _looksLikeWorkspace(appData)) return appData;

    // Already living in Documents: stay, so nobody's notes move on their own.
    final docs = await at(() async => (await getApplicationDocumentsDirectory()).path, create: false);
    if (docs != null && _looksLikeWorkspace(docs)) return docs;

    // A fresh install, and the whole point of this method: app data, where
    // Controlled Folder Access has no say.
    final made = await at(() async => (await getApplicationSupportDirectory()).path, create: true) ??
        await at(() async => (await getApplicationDocumentsDirectory()).path, create: true);
    if (made == null) {
      throw StateError(
          'Openote could not create a workspace folder in app data or Documents.');
    }
    return made;
  }

  /// Where a blocked workspace should move to, or null if there is nowhere
  /// better — which is the case on every platform but Windows, and on Windows
  /// when the workspace is already in app data.
  static Future<Directory?> saferWorkspaceDir(Directory blocked) async {
    try {
      final root = await getApplicationSupportDirectory();
      final dir = Directory(p.join(root.path, 'Openote'));
      if (p.equals(dir.path, blocked.path)) return null;
      return dir;
    } catch (_) {
      return null;
    }
  }

  /// Copy a workspace out of a guarded folder, leaving the original untouched.
  ///
  /// **A copy, and deliberately not a move.** Deleting out of Documents is
  /// itself a modification of Documents, so Controlled Folder Access refuses
  /// it — the very feature that caused this would block the tidy-up. Leaving
  /// the original behind is also the safer half of the trade: if anything here
  /// is wrong, every byte of the person's writing is still where it was.
  ///
  /// Every file is verified byte-for-byte as it lands ([_copyDirectory]), so a
  /// half-finished copy throws rather than being adopted.
  static Future<Directory> copyWorkspaceTo(
      Directory from, Directory to) async {
    if (p.equals(from.path, to.path)) return to;
    if (_looksLikeWorkspace(to)) {
      // stays-english: shown only under Details (advanced)
      throw StateError(
          'There is already a workspace at ${to.path} — nothing was copied.');
    }
    await _copyDirectory(from, to);
    final problem = workspaceWriteProblem(to);
    if (problem != null) {
      // stays-english: shown only under Details (advanced)
      throw StateError('The copy landed but cannot be written to: '
          '${problem.kind.name}: ${problem.detail}');
    }
    return to;
  }

  /// A workspace is somewhere `workspace.json` already is.
  ///
  /// The registry file, not the folder: an empty `Openote` directory is what
  /// the old code left behind in Documents on every machine it ever ran on,
  /// and treating that as "your notebooks are here" would send every existing
  /// user to an empty app.
  static bool _looksLikeWorkspace(Directory dir) {
    try {
      return File(p.join(dir.path, 'workspace.json')).existsSync();
    } catch (_) {
      return false;
    }
  }

  /// Can Openote actually write here — not "does the folder exist".
  ///
  /// The distinction is the whole bug: under Controlled Folder Access the
  /// folder is readable, `create()` on it succeeds, and every write into it is
  /// refused. So this writes a real file and deletes it again.
  ///
  /// Returns null when all is well, or what is wrong. It is deliberately
  /// about the *folder*, not about SQLite, because the person did not choose
  /// SQLite and cannot do anything about it. The screen words it
  /// (`writeProblemIn`), in the reader's language.
  static WriteProblem? workspaceWriteProblem(Directory dir) {
    final probe = File(p.join(dir.path, '.openote-write-test'));
    try {
      probe.writeAsBytesSync(const [0], flush: true);
      probe.deleteSync();
      return null;
    } on FileSystemException catch (e) {
      return writeProblemFor(
          path: dir.path,
          errorCode: e.osError?.errorCode,
          detail: e.osError?.message ?? e.message);
    } catch (e) {
      return (kind: WriteProblemKind.failed, detail: '$e');
    }
  }

  /// Which problem a failed write is.
  ///
  /// Separated from the write itself so it can be tested: the case that
  /// matters most — Controlled Folder Access refusing a write into Documents
  /// — cannot be reproduced in a test without an antivirus product and an
  /// administrator, and the *sentence* is the part that was wrong before.
  ///
  /// errno 5 on Windows is `ERROR_ACCESS_DENIED`, and 13 is POSIX `EACCES`.
  /// Controlled Folder Access refuses the write rather than announcing itself,
  /// so a denied write into one of the folders it guards is as close to a
  /// positive identification as is available.
  @visibleForTesting
  static WriteProblem writeProblemFor({
    required String path,
    required int? errorCode,
    required String detail,
  }) {
    final denied = errorCode == 5 || errorCode == 13;
    if (denied && Platform.isWindows && _isGuardedFolder(path)) {
      return (kind: WriteProblemKind.guarded, detail: detail);
    }
    if (denied) return (kind: WriteProblemKind.denied, detail: detail);
    return (kind: WriteProblemKind.failed, detail: detail);
  }

  /// The folders Windows Defender guards out of the box.
  ///
  /// Matched on the folder NAME rather than by asking Defender, because there
  /// is no API for the question and shelling out to PowerShell on a startup
  /// path to ask would cost more than the guess is worth. Only used to choose
  /// which sentence to show, never to decide anything.
  @visibleForTesting
  static bool isGuardedFolderPath(String path) => _isGuardedFolder(path);

  static bool _isGuardedFolder(String path) {
    final lower = path.toLowerCase();
    for (final name in const [
      'documents',
      'desktop',
      'pictures',
      'videos',
      'music',
      'favorites',
    ]) {
      if (lower.contains('${Platform.pathSeparator}$name${Platform.pathSeparator}') ||
          lower.endsWith('${Platform.pathSeparator}$name')) {
        return true;
      }
    }
    return false;
  }

  File get _workspaceFile => File(p.join(workspaceDir.path, 'workspace.json'));

  /// True when the registry was unreadable and was rebuilt, from its backup
  /// or from the notebook files in the workspace. The app says so once
  /// ("Your notebook list was automatically repaired") rather than silently
  /// pretending nothing happened. How it was repaired goes to the log.
  bool workspaceRepaired = false;

  /// Non-null when `workspace.json` was written by a newer Openote than this
  /// one, in which case this build reads the registry and **never rewrites
  /// it** — see [workspaceFormat] for the notebook-pruning disaster that
  /// prevents.
  ///
  /// Two fields for the same reason `OpenNotebookResult` has two: `message` is
  /// plain sentences safe to put in front of anybody, `details` is the version
  /// numbers, which belong behind an Advanced fold and nowhere else.
  ({String details})? registryReadOnly;

  /// The registry's layout number, tolerant of every shape this file has had.
  ///
  /// Before the guard existed the field was written — and documented in spec
  /// §7 — as `{"major": 1, "minor": 0}`, and that is what every workspace on
  /// disk today still carries. A bare integer is accepted too so that a future
  /// build which flattens the field is still guarded by this one. **An
  /// unrecognised shape means "written by a build that predates the guard",
  /// which is by definition not newer than us**: guessing "newer" there would
  /// lock every existing user out of their own notebook list, which is the
  /// exact harm the guard exists to prevent.
  static int _formatOf(Map<String, dynamic> j) {
    final f = j['format'];
    if (f is num) return f.toInt();
    if (f is Map && f['major'] is num) return (f['major'] as num).toInt();
    return workspaceFormat;
  }

  Future<void> _loadWorkspace() async {
    // One call site, and it is here rather than in the two `open*` factories so
    // that the production path and the test path cannot drift: a marker cleared
    // only in `openAt` would be proved by the suite and broken in the app.
    _clearStaleReclaimMarker();
    // Try the live registry, then the `.bak` written before the last replace.
    // A registry we can't parse must never look like "you have no notebooks".
    Map<String, dynamic>? j;
    for (final candidate in [_workspaceFile, File('${_workspaceFile.path}.bak')]) {
      if (!candidate.existsSync()) continue;
      try {
        final decoded = jsonDecode(await candidate.readAsString());
        if (decoded is Map<String, dynamic>) {
          j = decoded;
          // `.path`, not the `File` objects. `_workspaceFile` is a getter that
          // returns a NEW `File` each call, and `dart:io`'s File does not
          // override `==` — so comparing the objects was always true, and the
          // "recovered from the backup" note was shown on every single launch,
          // including every successful one. A recovery notice that appears
          // when nothing was recovered is worse than none.
          if (candidate.path != _workspaceFile.path) {
            workspaceRepaired = true;
            debugPrint('[openote/store] workspace.json was unreadable; '
                'recovered from the backup');
          }
          break;
        }
      } catch (_) {
        // Try the next candidate.
      }
    }
    if (j == null) {
      // Last resort: adopt any .onote files sitting in the workspace folder, so
      // a lost registry never hides real notebooks.
      final orphans = workspaceDir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.toLowerCase().endsWith('.onote'))
          .toList();
      if (orphans.isNotEmpty) {
        for (final f in orphans) {
          notebooks.add(NotebookRef(
              id: newId(),
              file: f.path,
              title: p.basenameWithoutExtension(f.path)));
        }
        workspaceRepaired = true;
        debugPrint('[openote/store] workspace.json was missing or unreadable; '
            'recovered ${orphans.length} notebook(s) from disk');
        await _saveNow();
      }
      return;
    }
    final found = _formatOf(j);
    if (found > workspaceFormat) {
      // Load everything below as usual — the entries this build CAN see are
      // still real notebooks and the user should be able to open them. What it
      // must not do is write the list back.
      // The words are the app's (saveProblemListLocked, in the reader's
      // language); only the technical half is kept here.
      registryReadOnly = (
        details: 'workspace.json is format $found; this build writes and '
            'understands format $workspaceFormat.',
      );
    }
    _settings = (j['settings'] as Map?)?.cast<String, dynamic>() ?? {};
    for (final n in (j['notebooks'] as List? ?? const [])) {
      final m = (n as Map).cast<String, dynamic>();
      // `p.join` with a RELATIVE path, which is what `_registryPath` writes: for
      // a notebook sitting directly in the workspace that is still the bare
      // basename every registry on disk holds today, and for a migrated one it
      // is `.cache/<id>/cache.onote`. An absolute path wins outright, which is
      // how a notebook moved into a cloud folder resolves.
      final id = m['id'] as String;
      final logDir = m['logDir'] as String?;
      // BOTH settles run before the `existsSync` filter below, and that ordering
      // is the whole point of them: the filter drops an entry whose file is
      // missing and `_saveWorkspace` then rewrites the registry from what
      // survived, so a kill inside either swap window would prune the notebook
      // permanently.
      final file = _settleDemotion(
          id, p.join(workspaceDir.path, m['file'] as String), logDir);
      _settleInterruptedRebuild(file);
      if (File(file).existsSync()) {
        notebooks.add(NotebookRef(
            id: id,
            file: file,
            title: m['title'] as String? ?? _strings.defaultNotebookName,
            logDir: logDir));
      }
    }
    for (final n in (j['trashed'] as List? ?? const [])) {
      final m = (n as Map).cast<String, dynamic>();
      final id = m['id'] as String;
      final logDir = m['logDir'] as String?;
      final file = _settleDemotion(
          id, p.join(workspaceDir.path, m['file'] as String), logDir);
      _settleInterruptedRebuild(file);
      if (File(file).existsSync()) {
        trashedNotebooks.add(NotebookRef(
            id: id,
            file: file,
            title: m['title'] as String? ?? _strings.defaultNotebookName,
            logDir: logDir,
            deletedAt: (m['deletedAt'] as num?)?.toInt() ?? nowMs()));
      }
    }
  }

  // Workspace-registry write serialisation. `workspace.json` lists every
  // notebook, and it used to be written with a bare (truncate-then-write)
  // `writeAsString`, fire-and-forget, up to three times per page switch. Any
  // crash inside that window truncated the file and the app then loaded ZERO
  // notebooks. Writes are now atomic (tmp + rename), chained so they can never
  // interleave, and coalesced so routine session state doesn't hammer the disk.
  Future<void> _writeChain = Future<void>.value();
  Timer? _writeDebounce;
  bool _writePending = false;

  /// The last workspace-write failure, if there has been one.
  ///
  /// Recorded rather than thrown, because the debounced path has nobody to
  /// throw to. `AppState` already surfaces `saveError` for page saves; this is
  /// the registry's equivalent and exists so a swallowed failure is still
  /// *discoverable*.
  Object? lastWorkspaceWriteError;

  /// Put one workspace write on the shared chain.
  ///
  /// **Returns a future that reports failure; leaves behind one that cannot.**
  /// That split is the whole point, and it fixes two distinct faults:
  ///
  /// *A failed write used to poison every later one.* `_writeChain.then(...)`
  /// on an already-errored future skips the callback entirely and
  /// re-propagates the old error for ever — so a single transient failure
  /// (antivirus holding the file, a redirected folder, a full disk) meant
  /// `workspace.json` was never written again for the lifetime of the process,
  /// and every subsequent `createNotebook` / `trashNotebook` threw someone
  /// else's stale exception. `_writeChain` is now the *recovered* future, so
  /// ordering is still guaranteed but failure does not accumulate.
  ///
  /// *A failed write used to escape into nowhere.* The debounced path awaits
  /// nothing, so an error there becomes an unhandled async error — which
  /// `flutter test` charges to whichever test happens to be running when it
  /// lands. That is precisely how a 400 ms registry write racing a temp
  /// directory's teardown produced an intermittent failure in an *unrelated*
  /// test, on the slowest CI runner and only there.
  Future<void> _enqueueWorkspaceWrite() {
    final result = _writeChain.then((_) => _saveWorkspace());
    _writeChain = result.catchError((Object e) {
      lastWorkspaceWriteError = e;
    });
    return result;
  }

  /// Queue an atomic workspace write. Coalesces bursts; returns immediately.
  void _scheduleSaveWorkspace() {
    _writePending = true;
    _writeDebounce?.cancel();
    _writeDebounce = Timer(const Duration(milliseconds: 400), () {
      // `.ignore()` rather than a bare call: it marks the future handled, so a
      // failure is recorded in `lastWorkspaceWriteError` and goes no further.
      // Dropping the future on the floor instead is what made this an
      // unhandled error.
      _enqueueWorkspaceWrite().ignore();
    });
  }

  /// Drop a pending debounced workspace write without performing it.
  ///
  /// For `AppState.cancelPendingSave` — a widget test that navigates arms the
  /// 400 ms debounce inside testWidgets' fake-async zone, where the write's
  /// file I/O could never complete and the armed timer fails the framework's
  /// own no-pending-timers invariant. `_writePending` is left true, so a later
  /// [flushWorkspace] still writes everything that was owed.
  void cancelPendingWorkspaceWrite() => _writeDebounce?.cancel();

  /// Write any pending workspace state now and wait for it (called on
  /// shutdown, and by any test that is about to delete the directory it lives
  /// in).
  ///
  /// **This one throws**, unlike the debounced path — a caller that asked to
  /// wait has somewhere to put the answer.
  Future<void> flushWorkspace() async {
    _writeDebounce?.cancel();
    if (_writePending) {
      await _enqueueWorkspaceWrite();
      return;
    }
    // Nothing pending: still wait for anything already in flight, but do not
    // resurrect an old failure that `_enqueueWorkspaceWrite` already recorded.
    await _writeChain;
  }

  /// Chain a write and wait for it — for structural changes (notebook created,
  /// renamed, trashed, purged) that must be durable before we report success.
  /// Goes through the same chain as the debounced writes so the two can never
  /// interleave on the file.
  Future<void> _saveNow() {
    _writeDebounce?.cancel();
    _writePending = true;
    return _enqueueWorkspaceWrite();
  }

  /// Write the registry NOW and bring the `.bak` copy in line with it.
  ///
  /// For a caller that has just REMOVED a secret from the settings (the
  /// clear-text GitHub token scrub, task #73). The ordinary atomic write
  /// keeps the PREVIOUS file as `workspace.json.bak` — which, right after a
  /// scrub, is precisely the copy still carrying the secret. Copying the
  /// freshly written file over the backup keeps the recovery path intact and
  /// leaves the secret in no file this class writes.
  Future<void> flushSettingsScrub() async {
    await _saveNow();
    // A read-only registry (written by a newer build) is never rewritten, so
    // nothing was scrubbed and the backup must not be touched either.
    if (registryReadOnly != null || _disposed) return;
    try {
      final target = _workspaceFile;
      if (target.existsSync()) await target.copy('${target.path}.bak');
    } catch (_) {
      // The live registry is already clean; a backup that could not be
      // refreshed is replaced by the next routine write anyway.
    }
  }

  Future<void> _saveWorkspace() async {
    if (_disposed) return; // the workspace may no longer exist
    _writePending = false;
    // A registry written by a newer build is read, never rewritten. Rewriting
    // it from what THIS build managed to load is the pruning disaster
    // [workspaceFormat] documents, and it is one `createNotebook` away. Silent
    // here on purpose: the message is already on screen, via
    // `AppState.saveError`.
    if (registryReadOnly != null) return;
    await _writeAtomic(const JsonEncoder.withIndent('  ').convert({
      'format': {'major': _formatToWrite, 'minor': 0},
      'workspace_id': _workspaceId ??= newId(),
      'notebooks': [
        for (final n in notebooks)
          {
            'id': n.id,
            'file': _registryPath(n.file),
            'title': n.title,
            // Always absolute: the shared folder is by definition outside the
            // workspace, so a basename would be meaningless.
            if (n.logDir != null) 'logDir': n.logDir,
          }
      ],
      'trashed': [
        for (final n in trashedNotebooks)
          {
            'id': n.id,
            // Same rules as the live list above. `trashNotebook` moves the
            // very same NotebookRef between the two, so a notebook deleted
            // after being moved to a cloud folder kept its absolute path and
            // was then written as a bare basename — dropped at the next load,
            // unrecoverable, and its file orphaned. The 30-day retention
            // promise quietly became "until you restart".
            'file': _registryPath(n.file),
            'title': n.title,
            if (n.logDir != null) 'logDir': n.logDir,
            'deletedAt': n.deletedAt,
          }
      ],
      'settings': _settings,
    }));
  }

  /// How a notebook's container path is recorded in `workspace.json`.
  ///
  /// **Relative to the workspace, not the basename** (v0.17 Step 8). The
  /// original rule was "basename for a notebook that lives in the workspace, so
  /// the whole folder stays movable; the full path for one that doesn't" — and
  /// the full path matters, because writing a basename for a notebook that had
  /// been moved into a cloud folder resolved to a file that isn't there and the
  /// notebook silently disappeared from the list on the next start.
  ///
  /// A demoted container is `<workspace>/.cache/<id>/cache.onote`, which *is*
  /// inside the workspace and whose basename is `cache.onote` for every
  /// notebook at once. `p.relative` keeps the movable-folder property and
  /// round-trips the old shape unchanged: `_loadWorkspace` re-joins against the
  /// workspace directory, and for a file sitting directly in it `p.relative`
  /// returns exactly the basename this used to write, byte for byte.
  String _registryPath(String file) => p.isWithin(workspaceDir.path, file)
      ? p.relative(file, from: workspaceDir.path)
      : file;

  /// The `format.major` this registry is written with.
  ///
  /// **The guard is switched on by the thing it guards**, rather than by the
  /// release. [workspaceFormat] is 2 because a demoted notebook's relative path
  /// is a shape older builds mis-write, but a workspace with nothing demoted in
  /// it has no such path, and stamping it 2 anyway would put every user who
  /// installs this build and migrates nothing into a read-only registry on
  /// their other machine for no reason at all. So the number goes up on the
  /// same atomic write that first records a cache path, and comes back down on
  /// the write that `undemoteContainerFromCache` performs — which is how
  /// `undemote` restores a workspace an older build can use again.
  int get _formatToWrite =>
      [...notebooks, ...trashedNotebooks].any((n) => isDemoted(n)) ? 2 : 1;

  /// Atomic replace: write a temp file, flush it to disk, keep the previous
  /// version as `.bak`, then rename over the original. `rename` within a
  /// directory is atomic on NTFS, APFS and ext4, so a crash leaves either the
  /// old file or the new one — never a truncated one.
  Future<void> _writeAtomic(String contents) => atomicWriteString(
        _workspaceFile.path,
        contents,
        keepBackup: true,
        // Re-checked after the bytes are on disk, not only at the top of
        // `_saveWorkspace`. Every step of the write is an `await`, and the
        // workspace can be disposed — or, in a test, have its whole directory
        // deleted — during any of them. The top-of-function guard cannot see
        // that; it already ran. Bailing quietly is right because a disposed
        // repository has, by definition, nobody left who wants this file.
        beforeRename: () => !_disposed,
      );

  String? _workspaceId;

  /// Workspace settings (spec §7): session state, custom colours, templates.
  Map<String, dynamic> _settings = {};
  dynamic getSetting(String key) => _settings[key];

  /// Every settings key currently held. For callers that store a FAMILY of
  /// keys under a prefix (`protect:<notebook>:<node>`) and need to enumerate
  /// them without knowing the ids in advance.
  Iterable<String> settingKeys() => _settings.keys.toList(growable: false);

  void setSetting(String key, dynamic value) {
    // A null value REMOVES the key rather than storing a null. Without this a
    // "protected" flag could only ever be set, never taken off — the map would
    // keep the key and a prefix scan would still find it.
    if (value == null) {
      _settings.remove(key);
    } else {
      _settings[key] = value;
    }
    // Session state (view memory, last page) changes constantly — coalesce.
    _scheduleSaveWorkspace();
  }

  /// The open handle for [notebookId], opening it if this session has not yet.
  ///
  /// **[openExistingOnote], not [openOnote]** (v0.17 plan, Step 8 item 2). Every
  /// notebook reaching this line is one the registry already lists, so the file
  /// is *expected* to be there and a missing one is a fault to report, never a
  /// notebook to invent. Before this, a registered container whose path had gone
  /// — an unmounted drive, a cloud client that evicted the file, a user who
  /// moved it in Explorer — was silently re-seeded as an empty 73,728-byte
  /// notebook that `notebookFileProblem` then called *"looks like a notebook"*.
  /// The three callers that really do mean "make me one" ([createNotebook],
  /// [adoptLogDirectory], [adoptWorkspaceNotebook]) call [openOnote] directly
  /// and put the handle in `_open` themselves, so none of them comes through
  /// here.
  /// The error [notebookId]'s container raises on open, or null when it opens.
  ///
  /// A probe, so a caller can decide what to do instead of discovering it by
  /// being thrown out of. Cheap when the handle is already cached, which is
  /// the usual case, and cheap when it is not: opening is what the next line
  /// was going to do anyway.
  ///
  /// Returns the raw error and nothing else on purpose. Turning a
  /// `SqliteException` into a sentence a person can act on is a job for the
  /// layer that talks to people — see `AppState.notebookOpenProblem` — and
  /// `store` does not depend on `state`.
  Object? notebookOpenError(String notebookId) {
    if (_open.containsKey(notebookId)) return null;
    if (!notebooks.any((n) => n.id == notebookId)) {
      return StateError('No notebook $notebookId in this workspace.');
    }
    try {
      _db(notebookId);
      return null;
    } catch (e) {
      // Deliberately every error, not a list of the ones seen so far. This
      // runs on the launch path; a cause nobody predicted must still end in a
      // sentence and a working app rather than in a stack trace and a dead
      // window.
      return e;
    }
  }

  /// The open notebooks whose file is mostly air: at least [minBytes] of it
  /// empty, and at least [minShare] of the whole. SQLite keeps a file at its
  /// largest until a VACUUM ([reclaimFreeSpace]); the app runs one for these
  /// on the way out (owner, 1 Dec 2026: "definitely worth running the regular
  /// compaction more often"). Only notebooks this run opened, so closing the
  /// app never opens anything.
  List<String> notebooksWorthCompacting(
      {int minBytes = 2 << 20, double minShare = .25}) {
    final out = <String>[];
    for (final e in _open.entries) {
      try {
        int one(String pragma) =>
            (e.value.select('PRAGMA $pragma;').first.values.first as num)
                .toInt();
        final size = one('page_size');
        final free = one('freelist_count') * size;
        final whole = one('page_count') * size;
        if (free >= minBytes && free >= whole * minShare) out.add(e.key);
      } catch (_) {
        // Can't tell: leave it alone.
      }
    }
    return out;
  }

  static const _walNotFolded =
      // stays-english: a log detail for a failed move, not shown as a message
      'the notebook file could not be brought up to date (another connection '
      'is reading it) — nothing was moved or deleted';

  CommonDatabase _db(String notebookId) {
    final nb = notebooks.firstWhere((n) => n.id == notebookId);
    return _open.putIfAbsent(notebookId,
        () => openExistingOnote(nb.file, notebookId: nb.id, title: nb.title));
  }

  /// The container-level writer for [notebookId]. Built per call rather than
  /// cached beside `_open`: [NotebookWriter] is a stateless wrapper over the
  /// handle, so a second cache to keep in step would be pure risk.
  NotebookWriter _writer(String notebookId) => NotebookWriter(_db(notebookId));

  /// Release this process's handle on a notebook's container.
  ///
  /// For handing the file to something else that will open it — today, the
  /// import writer isolate. Two connections to one WAL database is legal, but
  /// this one would sit on a stale page cache for the whole import and its
  /// decoded pages would describe a notebook that no longer exists. Closing is
  /// cheaper than reasoning about that, and the next read reopens.
  ///
  /// Safe to call for a notebook that was never opened.
  /// Lets go of the open handle on a notebook's container, after its file was changed in the registry.
  ///
  /// A move, a demotion and its undoing each `await` between choosing a new file and recording it, and
  /// anything that touched the notebook meanwhile (a save, a scan, the folder watcher) opened a handle on
  /// the OLD file and left it in [_open]. Kept, it went on being used after the switch: a later write went to
  /// the file the registry no longer names, and a rejected one's file could not be deleted on Windows.
  /// The next use opens the file the registry names now.
  void _dropHandle(String notebookId) {
    _open.remove(notebookId)?.dispose();
    _decodedPages.remove(notebookId);
  }

  void closeNotebook(String notebookId) {
    _open.remove(notebookId)?.dispose();
    _decodedPages.remove(notebookId);
  }

  /// Write a **consistent** copy of a notebook's container to [destPath].
  ///
  /// Not `File.copy`. The container is open in WAL mode, so recent commits
  /// live in the `-wal` sidecar rather than the main file: copying the file
  /// alone can produce a database missing the last however-many saves, or —
  /// mid-checkpoint — a torn one. `VACUUM INTO` asks SQLite itself to
  /// serialise a complete, self-contained database at a consistent point,
  /// which is exactly what a backup has to be.
  ///
  /// Returns false if it couldn't (locked, out of disk); a backup that failed
  /// must never look like one that worked.
  bool snapshotContainer(String notebookId, String destPath) {
    try {
      final out = File(destPath);
      if (out.existsSync()) out.deleteSync();
      _db(notebookId).execute('VACUUM INTO ?', [destPath]);
      return out.existsSync() && out.lengthSync() > 0;
    } catch (_) {
      return false;
    }
  }

  // ── Notebooks ──────────────────────────────────────────────────────────

  /// Move a notebook's `.onotebook` log directory into [targetDir] — a folder
  /// Drive, OneDrive, Dropbox, iCloud or Syncthing replicates — and point the
  /// registry at the new location.
  ///
  /// Copy-then-verify-then-delete, never a bare rename: the destination is
  /// usually a *different volume*, where rename isn't atomic and can't be, and
  /// a half-moved notebook is the worst possible outcome. The original is
  /// removed only after every byte is confirmed at the destination — by hash,
  /// see [_copyDirectory].
  ///
  /// **The container does NOT go.** It used to, for a notebook this device
  /// created, and that put a live WAL SQLite database into a directory four
  /// consumer sync clients copy file by file with no per-file ignore between
  /// them: 31,954,368 bytes of `.onote` + `-wal` + `-shm` were being replicated
  /// out of the owner's own Drive, measured. That is ADR-0006 §2's torn-database
  /// hazard happening rather than threatened, and it is the same shape as the
  /// two-devices-one-container corruption the joined branch below has always
  /// refused to create. Half the fix was present and correct; this is the other
  /// half (v0.17 plan, Step 4).
  ///
  /// What travels is the append-only half — one log file per device, plus
  /// content-addressed blobs — which is the only part of a notebook that is
  /// safe for a dumb file-copying service to replicate.
  ///
  /// Returns the new log directory path.
  ///
  /// [exactDir] names the new log directory itself rather than a folder to
  /// put it in, and [keepSource] leaves the original where it was: "Move to
  /// my server" takes a notebook out of a cloud folder on this device only,
  /// and the copy other people and devices use there is theirs (owner,
  /// 18 December 2026: "they will need to manually share access again").
  Future<String> moveNotebookTo(String notebookId, String targetDir,
      {String? exactDir, bool keepSource = false}) async {
    final ref = notebooks.firstWhere((n) => n.id == notebookId);
    final src = File(ref.file);
    if (!src.existsSync()) throw StateError('notebook file is missing');
    if (exactDir != null) targetDir = p.dirname(exactDir);

    final dir = Directory(targetDir);
    if (!dir.existsSync()) dir.createSync(recursive: true);

    // A notebook whose log directory is named explicitly — one this device
    // JOINED, or one v0.17 Step 8 has migrated — already keeps its container
    // locally and shares only the logs, so "move it somewhere else" means moving
    // the log directory. Moving the container would drag a private cache into a
    // shared folder and undo the very thing that keeps two devices apart.
    //
    // A migrated notebook always takes this branch, which is what stops the
    // branch below naming the destination folder after `p.basename(ref.file)` —
    // it would create `cache.onotebook` in the user's Drive, once per notebook,
    // all colliding.
    if (ref.logDir != null) {
      final from = Directory(ref.logDirPath);
      if (!from.existsSync()) throw StateError('the shared folder is missing');
      final name = p.basename(from.path);
      final to = Directory(exactDir ?? p.join(targetDir, name));
      if (p.equals(from.path, to.path)) return to.path;
      if (to.existsSync()) throw StateError('$name is already in that folder');
      await _copyDirectory(from, to);
      // Registry BEFORE the delete, durably — same commit order as
      // [demoteContainerToCache], for the same reason. Deleting first and
      // recording second (on a 400 ms debounce, at that) left a window in
      // which the only `.onotebook` this registry could find was the one just
      // deleted: a crash there re-derived the old location on the next start
      // and the recorder re-initialised an EMPTY log directory under the same
      // device id at seq 1 — a fork against the real log at the destination.
      final oldLogDir = ref.logDir;
      ref.logDir = to.path;
      try {
        await _saveNow();
      } catch (_) {
        // The registry could not record the move, so the move did not happen:
        // the entry goes back the way it was, the copy goes, the original is
        // untouched. Deleting the original on the strength of a registry
        // write that FAILED is the pruning window again, one step removed.
        ref.logDir = oldLogDir;
        try {
          to.deleteSync(recursive: true);
        } catch (_) {/* a stray copy; the original is still authoritative */}
        rethrow;
      }
      if (keepSource) return to.path;
      try {
        from.deleteSync(recursive: true);
      } catch (_) {
        // Best-effort, and last: the data has landed and the registry already
        // says so, so a stale original is far better than failing after the
        // fact. Same reasoning as the created branch below.
      }
      return to.path;
    }

    // A notebook this device CREATED. Same move as the joined branch above —
    // the logs go, the container stays — the only differences being that this
    // one may not have a log directory yet, and that its [NotebookRef.logDir]
    // has to start being set, because the container is about to stop being the
    // `.onotebook`'s neighbour.
    final srcLog = Directory(ref.logDirPath);
    // A notebook whose recorder has never run (sync log switched off, a
    // notebook created seconds ago) has nothing on disk to move. Create it
    // rather than refuse: the user has just said this notebook is shared, and
    // an empty `.onotebook` in the folder is exactly what the second device
    // joins — the ops arrive on the first save.
    if (!srcLog.existsSync()) srcLog.createSync(recursive: true);

    final base = p.basenameWithoutExtension(ref.file);
    var destLog = p.join(targetDir, '$base.onotebook');
    // Never overwrite something already there. Only the directory matters now:
    // a stray `.onote` left in the folder by an older build is somebody else's
    // leftover, not a name this notebook has to dodge.
    var n = 2;
    if (exactDir != null) {
      if (Directory(exactDir).existsSync()) {
        throw StateError('${p.basename(exactDir)} is already there');
      }
      destLog = exactDir;
    }
    while (exactDir == null && Directory(destLog).existsSync()) {
      destLog = p.join(targetDir, '$base ($n).onotebook');
      n++;
      if (n > 500) throw StateError('cannot find a free name in that folder');
    }

    await _copyDirectory(srcLog, Directory(destLog));
    // Registry BEFORE the delete, durably — not on the 400 ms debounce. The
    // reverse order had a window (seconds wide, thanks to the debounce) in
    // which the source `.onotebook` was gone while the registry on disk still
    // had no `logDir`. A crash there meant `logDirPath` derived the deleted
    // sibling, and the next recorder re-initialised an EMPTY `.onotebook`
    // there under the same device id starting at seq 1 — a fork against the
    // real log sitting in the sync folder, with every blob byte unreachable.
    // Same commit order as [demoteContainerToCache]: copy, verify (inside
    // [_copyDirectory], by hash), registry, delete.
    ref.logDir = destLog;
    try {
      await _saveNow();
    } catch (_) {
      // See the joined branch above: an unrecorded move did not happen.
      ref.logDir = null;
      try {
        Directory(destLog).deleteSync(recursive: true);
      } catch (_) {/* a stray copy; the original is still authoritative */}
      rethrow;
    }
    if (keepSource) return destLog;
    try {
      srcLog.deleteSync(recursive: true);
    } catch (_) {
      // Best-effort, and last: the copy is verified, complete and recorded; a
      // lock or a permission on the original must not fail the move after the
      // data has already landed.
    }
    return destLog;
  }

  /// Whether two files hold exactly the same bytes.
  ///
  /// **A length check is not a copy check, and this used to be one.**
  /// [moveNotebookTo] compared `lengthSync()` on the container and deleted the
  /// original when the numbers agreed. A copy torn in the middle — a crash, a
  /// full disk, a cloud client that grabbed the file — has exactly the right
  /// length and passes; a copy that stopped early because the destination
  /// filled up does not, but a copy of a file whose tail was never flushed
  /// does. That function's own comment already records a previous version of
  /// its check passing *while destroying the notebook*. Hashing is the only
  /// check that can tell a complete copy from a plausible one, and the
  /// primitive is already here for blobs (v0.17 plan, Step 4).
  ///
  /// Both files are read whole. That is a transient allocation the size of the
  /// largest blob (a video), paid once per move, and it buys the one guarantee
  /// that matters: nothing is deleted on the strength of a number a broken copy
  /// also produces.
  ///
  /// **Off the UI isolate.** Both files are a whole notebook container, often
  /// tens of megabytes; reading and hashing them on the frame froze the app
  /// during every move and copy (cluster 7 of the issue sweep). A file that
  /// cannot be read is not the same: that throws, as before.
  @visibleForTesting
  static Future<bool> sameBytes(String a, String b) async {
    final done = await offThread(() => (
          same: sha256Hex(File(a).readAsBytesSync()) ==
              sha256Hex(File(b).readAsBytesSync()),
          where: offThreadName,
        ));
    debugSameBytesIsolate = done.where;
    return done.same;
  }

  /// Copies a notebook's container [src] to [dest] and proves the copy whole, such that **nothing wrote to
  /// [src] after the copy was taken**.
  ///
  /// The copy and its check wait on the disk, and anything that touched the notebook meanwhile (a save, a
  /// scan, the folder watcher) opened a handle on [src], through [_open], and may have written to it. Such a
  /// write lands in `src`'s `-wal`, which the byte comparison does not read, and the copy never has it: once
  /// the registry names the copy and the original is dropped it would be gone. So a handle found open when
  /// the copy is checked means the copy may be stale: it is folded in, closed and the copy made again (three
  /// tries; then the move stops with nothing changed). When this returns, no handle is open, and the caller
  /// reaches its switch with no `await` in between, so nothing can open one first.
  ///
  /// [fold] closes the handle and folds the `-wal` into the main file; false means it could not.
  Future<void> _copyUntouched(String notebookId, String src, String dest,
      {required bool Function() fold, required String failure}) async {
    for (var attempt = 0;; attempt++) {
      if (!fold()) throw StateError(_walNotFolded);
      _decodedPages.remove(notebookId);
      await File(src).copy(dest);
      // By hash, not by length: a copy torn in the middle by a crash or a cloud client has exactly the right
      // length and passes a length check, and this copy decides whether the original may be deleted.
      if (!await sameBytes(src, dest)) {
        try {
          File(dest).deleteSync();
        } catch (_) {/* best effort; the original is untouched either way */}
        throw StateError(failure);
      }
      if (!_open.containsKey(notebookId)) return;
      try {
        File(dest).deleteSync();
      } catch (_) {/* the next copy replaces it */}
      if (attempt >= 3) {
        // stays-english: a log line, never shown
        throw StateError(
            'the notebook kept changing while it was copied — nothing was moved or deleted');
      }
    }
  }

  /// Where the last [sameBytes] ran, for a test: `main` would mean the frame.
  @visibleForTesting
  static String? debugSameBytesIsolate;

  /// Copy [from] to [to], and prove every file arrived byte for byte before
  /// the caller deletes anything.
  ///
  /// Throws on the first file that does not match, before any deletion, so a
  /// failed move leaves the original where it was.
  static Future<void> _copyDirectory(Directory from, Directory to) async {
    // Every caller copies into a place that did not exist; a copy that fails
    // part way is removed again, so a retry does not meet a half-made folder
    // (and a name search does not skip past it).
    final existed = to.existsSync();
    try {
      to.createSync(recursive: true);
      for (final entity in from.listSync(recursive: true)) {
        final rel = p.relative(entity.path, from: from.path);
        final target = p.join(to.path, rel);
        if (entity is Directory) {
          Directory(target).createSync(recursive: true);
        } else if (entity is File) {
          Directory(p.dirname(target)).createSync(recursive: true);
          await entity.copy(target);
          if (!await sameBytes(entity.path, target)) {
            throw StateError(
                '$rel did not copy completely — nothing has been deleted');
          }
        }
      }
      // **Every file arrived** (owner, 25 Nov: check before the old copy is
      // removed). Each file above was compared byte for byte; this compares
      // the two lists, so a file that appeared at the source during the copy,
      // or one the copy never reached, stops the move with the original
      // still in place.
      Set<String> files(Directory d) => {
            for (final e in d.listSync(recursive: true))
              if (e is File) p.relative(e.path, from: d.path)
          };
      final want = files(from), got = files(to);
      if (want.length != got.length || !got.containsAll(want)) {
        throw StateError('${want.difference(got).length} file(s) did not '
            'arrive — nothing has been deleted');
      }
    } catch (_) {
      if (!existed) {
        try {
          to.deleteSync(recursive: true);
        } catch (_) {/* a stray copy; the original is still authoritative */}
      }
      rethrow;
    }
  }

  /// Bring a notebook's container back out of a folder something else
  /// replicates, leaving its `.onotebook` exactly where it is.
  ///
  /// **For notebooks an older build already moved.** Until the fix in
  /// [moveNotebookTo], "share this notebook" copied the `.onote` into Drive
  /// alongside the logs, and it is still sitting there — a WAL SQLite database
  /// being replicated file by file, which ADR-0006 §2 calls a live risk and
  /// which measurably is one. Nothing calls this automatically: the file is in
  /// the user's own cloud folder, and moving or deleting anything there without
  /// being asked is not a thing this app gets to do. It is one button, and the
  /// user presses it.
  ///
  /// The notebook keeps syncing afterwards, unchanged: the logs never moved,
  /// and [NotebookRef.logDir] now names them explicitly instead of implying
  /// them from a container that is no longer their neighbour.
  ///
  /// Returns the container's new path.
  Future<String> moveContainerOutOfSyncFolder(String notebookId) async {
    final ref = notebooks.firstWhere((n) => n.id == notebookId);
    final src = File(ref.file);
    if (!src.existsSync()) throw StateError('notebook file is missing');
    // Captured BEFORE `ref.file` changes: with `logDir` unset, `logDirPath` is
    // derived from the container's path, so reading it afterwards would name a
    // directory in the workspace that has never existed.
    final logs = ref.logDirPath;
    // Already home. Idempotent on purpose: the button that calls this is driven
    // by a folder scan, and pressing it twice must not manufacture a second
    // container beside the first.
    if (p.isWithin(workspaceDir.path, ref.file)) return ref.file;
    final dest = _freeNotebookPath(ref.title);

    // **CHECKPOINTED, and opened in order to be checkpointed if it was
    // closed.** In WAL mode the `.onote` is not the notebook — the `-wal`
    // beside it is, until something folds it back in. Measured on the owner's
    // own notebooks: My Notebook's 4,128,272-byte `-wal` held 2 whole pages,
    // newer revisions of 6 more, and 1 of 5 blobs; the
    // Drive notebook's 247 KB `-wal` held newer revisions of 4 pages. Copying
    // the main file and deleting the sidecars without this throws all of that
    // away, and the result passes `PRAGMA integrity_check`. `_open` only holds
    // notebooks this session actually opened, so the notebook you had not
    // looked at yet is the one that gets destroyed.
    // Not folded in (another connection is mid-read, say): the main file is
    // not the whole notebook, and copying it then deleting the original would
    // lose what the `-wal` holds. Stop with nothing moved.
    await _copyUntouched(notebookId, src.path, dest,
        fold: () => checkpointAndClose(_open.remove(notebookId) ??
            openOnote(ref.file, notebookId: notebookId, title: ref.title)),
        // stays-english: a log line, never shown
        failure: 'the copy did not complete — nothing was moved or deleted');

    // ── Commit: the registry first, the deletion second. ─────────────────
    //
    // Same order as [demoteContainerToCache], and it used to be the reverse:
    // delete the container in Drive, THEN point the registry at the copy. A
    // kill between the two left `workspace.json` naming a file that was no
    // longer there — [_loadWorkspace]'s `existsSync` filter then pruned the
    // notebook from the list permanently, and the fresh copy sitting in the
    // workspace was unregistered, so `findOrphanFiles` offered it up as safe
    // to delete. Registry first, and a kill in any window costs at worst a
    // stale original in Drive — a leftover, not a lost notebook.
    final oldFile = ref.file;
    final oldLogDir = ref.logDir;
    ref.logDir = logs;
    ref.file = dest;
    _dropHandle(notebookId);
    try {
      await _saveNow();
    } catch (_) {
      // The registry could not record the move, so the move did not happen:
      // the entry goes back the way it was and the copy goes. Deleting the
      // original on the strength of a registry write that FAILED is the same
      // pruning disaster, one step removed.
      ref.file = oldFile;
      ref.logDir = oldLogDir;
      _dropHandle(notebookId);
      try {
        File(dest).deleteSync();
      } catch (_) {/* a stray copy; the original is still authoritative */}
      rethrow;
    }

    // Best-effort, and last — the container and the two sidecars SQLite keeps
    // beside it, and only inside the cloud folder's own name. The `.onotebook`
    // is untouched. A lock or a permission must not fail a move whose result
    // is already recorded: a stale original left in Drive is a leftover the
    // "Find leftovers…" scan already knows how to report.
    try {
      _deleteContainerFiles(oldFile);
    } catch (_) {/* see above */}
    return dest;
  }

  /// The words in the app's language, for the names new things are saved
  /// with.
  L get _strings =>
      onoteStrings(onoteParseLocale(getSetting('uiLocale') as String?));

  Future<NotebookRef> createNotebook(String title) async {
    final id = newId();
    final file = _freeNotebookPath(title);
    final ref = NotebookRef(id: id, file: file, title: title);
    notebooks.add(ref);
    _open[id] = openOnote(file, notebookId: id, title: title);
    // Seed a first section + page so the notebook is immediately usable.
    final words = _strings;
    final section = upsertNode(
        id,
        TreeNode(
            kind: NodeKind.section, title: words.defaultSectionName(1)));
    upsertNode(
        id,
        TreeNode(
            kind: NodeKind.page,
            parentId: section.id,
            title: words.defaultPageName));
    await _saveNow();
    return ref;
  }

  /// Join a notebook that already exists in a shared folder.
  ///
  /// **This device takes its own copy of the container and shares only the
  /// logs**, which is the whole safety argument for folder sync. The `.onote`
  /// is a WAL SQLite database rewritten on every save; two machines writing
  /// one copy of it through a cloud client is precisely the corruption case
  /// ADR-0006 §3 designs against — *"cache.onote ← local-only SQLite; never
  /// synced"*. The op logs are the opposite: append-only, one file per device,
  /// so concurrent writers are structurally impossible.
  ///
  /// So: copy the container into the workspace as a starting point (faster and
  /// safer than replaying the whole log), and point [NotebookRef.logDir] at
  /// the shared `.onotebook`. From then on this device writes its own
  /// container locally and its own op log into the shared folder, and picks up
  /// the other device's ops through the normal pull.
  ///
  /// Joining twice is a no-op that returns the existing entry, matched on the
  /// shared log directory rather than the path, so a second click can't fork
  /// the registry into two devices for one machine.
  Future<NotebookRef> openExistingNotebook(String path, {String? title}) async {
    final file = File(path);
    if (!file.existsSync()) throw StateError('no notebook at $path');
    final sharedLog = '${p.withoutExtension(path)}.onotebook';

    bool sameNotebook(NotebookRef n) => _isNotebookAt(n, path);

    final already = notebooks.where(sameNotebook).firstOrNull;
    if (already != null) return already;

    // The recycle bin counts. Joining a notebook you had deleted used to skip
    // this check entirely and copy the container again under a fresh id —
    // which is how a workspace ends up holding five ~95MB copies of one
    // notebook, each with its own review history and favourites. Restoring
    // the entry you already have is both cheaper and what the user meant.
    final trashed = trashedNotebooks.where(sameNotebook).firstOrNull;
    if (trashed != null) {
      await restoreNotebook(trashed.id);
      return trashed;
    }

    final name = title ?? p.basenameWithoutExtension(path);
    final local = _freeNotebookPath(name);
    await file.copy(local);
    if (File(local).lengthSync() != file.lengthSync()) {
      throw StateError('could not copy the notebook into this workspace');
    }

    final id = newId();
    final ref =
        NotebookRef(id: id, file: local, title: name, logDir: sharedLog);
    notebooks.add(ref);
    _open[id] = openOnote(local, notebookId: id, title: name);
    await _saveNow();
    return ref;
  }

  /// Does registry entry [n] describe the notebook stored at [path]?
  ///
  /// The path, or the shared log directory that would sit beside it — because
  /// a device that joined a notebook through a synced folder keeps its OWN
  /// container in the workspace, so the paths differ and the log directory is
  /// the only thing the two entries have in common.
  bool _isNotebookAt(NotebookRef n, String path) =>
      p.equals(n.file, path) ||
      (n.logDir != null &&
          p.equals(n.logDir!, '${p.withoutExtension(path)}.onotebook'));

  /// The registry entry for the notebook stored at [path] — live or in the
  /// recycle bin — or null when this workspace has never seen it.
  ///
  /// Exists for the *open this file* paths (the command line, a double-click
  /// in the file manager), which have to answer "do I already have this?"
  /// **before** deciding to copy anything. [openExistingNotebook] answers the
  /// same question internally, but only after it has committed to the
  /// copy-into-the-workspace semantics that folder sync needs and a plain
  /// double-click does not.
  NotebookRef? notebookAt(String path) =>
      notebooks.where((n) => _isNotebookAt(n, path)).firstOrNull ??
      trashedNotebooks.where((n) => _isNotebookAt(n, path)).firstOrNull;

  /// Register a `.onote` that is ALREADY sitting in the workspace folder,
  /// where it is, without copying it.
  ///
  /// The case is a file the user dropped into `Documents/Openote` by hand and
  /// then double-clicked. [openExistingNotebook] would answer it by copying —
  /// and since the obvious destination name is taken (by the source file
  /// itself) the copy lands as `Physics-1.onote`, leaving the workspace
  /// holding two containers for one notebook, the second of which is the one
  /// the user's edits go to. That is the same shape of mess as the five
  /// 95 MB copies described above, reached by an easier route.
  ///
  /// No [NotebookRef.logDir] either. A notebook in the workspace logs beside
  /// itself, and pointing `logDir` at the workspace folder would quietly
  /// declare the user's own notes directory a shared sync location.
  Future<NotebookRef> adoptWorkspaceNotebook(String path, {String? title}) async {
    if (!File(path).existsSync()) throw StateError('no notebook at $path');
    if (!p.isWithin(workspaceDir.path, path)) {
      throw StateError('$path is not inside the workspace');
    }
    final already = notebookAt(path);
    if (already != null) {
      if (trashedNotebooks.any((n) => n.id == already.id)) {
        await restoreNotebook(already.id);
      }
      return already;
    }
    final id = newId();
    final name = title ?? p.basenameWithoutExtension(path);
    final ref = NotebookRef(id: id, file: path, title: name);
    notebooks.add(ref);
    _open[id] = openOnote(path, notebookId: id, title: name);
    await _saveNow();
    return ref;
  }

  /// Register a notebook whose only copy is an op-log directory.
  ///
  /// This is what a notebook cloned from a git URL looks like: `ops/`,
  /// `blobs/` and a `manifest.json`, and no `.onote` at all, because the
  /// container is gitignored on purpose (ADR-0006 §3 — it is a local WAL cache
  /// and two machines sharing one is the corruption the logs exist to avoid).
  ///
  /// [openExistingNotebook] cannot serve this case: it takes the path of a
  /// container and byte-copies it, which is right for folder sync — where the
  /// first device physically moved its `.onote` into Drive — and impossible
  /// here.
  ///
  /// So the container is created EMPTY and the first pull fills it in. Empty
  /// really means empty: unlike [createNotebook] this seeds no section and no
  /// page. Those two rows have no ops behind them, so on a joined notebook
  /// they would be permanent ghosts — content the log has never heard of,
  /// which therefore never syncs anywhere and never goes away.
  Future<NotebookRef> adoptLogDirectory(String logDir,
      {required String title, String? notebookId}) async {
    final dir = Directory(logDir);
    if (!dir.existsSync()) throw StateError('nothing at $logDir');

    // Matched on the LOG directory, the one thing two entries for the same
    // notebook always share. The container path never matches — each device
    // makes its own.
    bool same(NotebookRef n) => n.logDir != null && p.equals(n.logDir!, logDir);
    final already = notebooks.where(same).firstOrNull;
    if (already != null) return already;
    // The recycle bin counts, for the same reason it counts in
    // [openExistingNotebook]: re-joining a notebook you had deleted must
    // restore the entry you already have rather than clone a second copy of
    // it beside the first.
    final trashed = trashedNotebooks.where(same).firstOrNull;
    if (trashed != null) {
      await restoreNotebook(trashed.id);
      return trashed;
    }

    // The workspace id, not the notebook's own id from the manifest. They are
    // different things: the manifest id identifies the NOTEBOOK across
    // devices, and this identifies the row in this workspace's registry, which
    // must stay unique even if the same notebook is somehow joined twice.
    final id = notebookId ?? newId();
    final local = _freeNotebookPath(title);
    final ref = NotebookRef(id: id, file: local, title: title, logDir: logDir);
    notebooks.add(ref);
    _open[id] = openOnote(local, notebookId: id, title: title);
    _settings['$ownLogUnreadKey$id'] = true;
    await _saveNow();
    return ref;
  }

  /// Set by [adoptLogDirectory]: the new container is empty, and the log
  /// directory may already hold a log this device wrote. Cleared once a pull
  /// has written everything in.
  static const ownLogUnreadKey = 'ownLogUnread:';

  /// The page mirror's raw JSON, for tests that assert on what is actually
  /// stored rather than on what is read back.
  ///
  /// [readPage] deliberately inflates ink on the way out, so a test that only
  /// went through it could never tell whether the geometry was still in this
  /// column — which is the entire claim.
  @visibleForTesting
  String? rawPageJsonForTest(String notebookId, String pageId) =>
      _db(notebookId)
          .select('SELECT json FROM page_mirror WHERE page_id=?', [pageId])
          .firstOrNull?['json'] as String?;

  /// How many bytes of JSON the page mirror holds for [pageId].
  ///
  /// Measured in SQLite rather than in Dart: `LENGTH(json)` on a 3 MB row is
  /// free, and pulling the string out to call `.length` on it is not.
  int pageJsonBytes(String notebookId, String pageId) =>
      (_db(notebookId)
              .select('SELECT LENGTH(json) AS n FROM page_mirror WHERE page_id=?',
                  [pageId])
              .firstOrNull?['n'] as num?)
          ?.toInt() ??
      0;

  /// Write page JSON straight into the mirror, bypassing every projection.
  ///
  /// For tests that need to construct a page the way an OLDER build wrote it —
  /// inline ink strokes, for instance. Going through [writePage] would run it
  /// through today's code and produce today's shape, which is precisely what a
  /// migration test must not do.
  @visibleForTesting
  void writePageRawForTest(
          String notebookId, String pageId, Map<String, dynamic> json) =>
      _db(notebookId).execute(
          'INSERT INTO page_mirror(page_id,json,mirror_rev,updated_at) '
          'VALUES(?,?,1,?) ON CONFLICT(page_id) DO UPDATE SET '
          'json=excluded.json, mirror_rev=mirror_rev+1, '
          'updated_at=excluded.updated_at',
          [pageId, jsonEncode(json), nowMs()]);

  /// The blob hashes a page declares, for the garbage-collection reachability
  /// test.
  @visibleForTesting
  List<String> blobRefsForTest(String notebookId, String pageId) => [
        for (final r in _db(notebookId).select(
            'SELECT hash FROM blob_refs WHERE page_id=?', [pageId]))
          r['hash'] as String
      ];

  /// Hand back the space a notebook is holding but no longer using.
  ///
  /// Two distinct kinds of waste, and they need different instruments:
  ///
  /// * **Free pages inside the container.** Deleting a 60-slide deck frees
  ///   SQLite pages, but the FILE keeps its high-water mark and reuses them
  ///   internally. `VACUUM` rewrites the database without them. The real
  ///   workspace's 97 MB container was holding 742 free pages ≈ 3 MB.
  /// * **The write-ahead log.** See [checkpointAndClose] — measured at 4–8 MB
  ///   per notebook, and on one of them larger than the database itself.
  ///
  /// `VACUUM` and not `PRAGMA incremental_vacuum`: the incremental form only
  /// releases pages the auto-vacuum bookkeeping knows about, and every
  /// notebook that exists today was created before that pragma was set. A full
  /// VACUUM works on both, and this runs from an explicit user action rather
  /// than on a timer, so its cost is one the user asked for.
  ///
  /// Returns the bytes reclaimed, and — separately — whether it ran at all.
  ///
  /// **"Could not run" used to be spelled `0`** (v0.17 plan, Step 7 item 5).
  /// The bare `catch` below returned zero, so a `VACUUM` that died of a full
  /// disk, a read-only volume or a second process holding the file was
  /// indistinguishable from a tidy notebook with nothing to give back — and the
  /// button said *"Nothing to reclaim"* either way. That is the same failure
  /// this whole step is written against, one layer up: an operation that could
  /// not be performed reported to the user as a successful no-op.
  SpaceReclaim reclaimFreeSpace(String notebookId) {
    final ref = notebooks.where((n) => n.id == notebookId).firstOrNull ??
        trashedNotebooks.where((n) => n.id == notebookId).firstOrNull;
    if (ref == null) return const SpaceReclaim(freed: 0);
    final file = File(ref.file);
    final before = file.existsSync() ? file.lengthSync() : 0;
    final wal = File('${ref.file}-wal');
    final walBefore = wal.existsSync() ? wal.lengthSync() : 0;
    try {
      final db = _db(notebookId);
      // Checkpoint FIRST. VACUUM on a database with a large WAL rewrites the
      // pages it is about to fold in, so doing it the other way round does the
      // work twice and leaves the WAL behind anyway.
      db.execute('PRAGMA wal_checkpoint(TRUNCATE);');
      db.execute('VACUUM;');
      db.execute('PRAGMA wal_checkpoint(TRUNCATE);');
    } catch (e) {
      // Still not a data-loss path — VACUUM either completes or leaves the
      // original — but the user asked for something and did not get it, so
      // they are told, rather than being shown a cheerful zero.
      debugPrint('[openote/store] could not compact $notebookId: $e');
      return SpaceReclaim(
          freed: 0,
          problem: _strings.storageFreeUpFailed,
          details: '$e');
    }
    final after = file.existsSync() ? file.lengthSync() : 0;
    final walAfter = wal.existsSync() ? wal.lengthSync() : 0;
    final freed = (before - after) + (walBefore - walAfter);
    return SpaceReclaim(freed: freed > 0 ? freed : 0);
  }

  @visibleForTesting
  void debugExecute(String notebookId, String sql) => _db(notebookId).execute(sql);

  /// What Tidy up could give back for [notebookId], before anyone presses it:
  /// the empty space inside the file, and the older second copies of pictures
  /// and drawings. Reads only. Zero when it cannot tell.
  ({int empty, int copies}) tidyEstimate(String notebookId) {
    try {
      final db = _db(notebookId);
      int one(String sql) => (db.select(sql).first.values.first as num? ?? 0).toInt();
      final size = one('PRAGMA page_size;');
      return (
        empty: one('PRAGMA freelist_count;') * size,
        copies: one('SELECT COALESCE(SUM(size), 0) FROM blobs'),
      );
    } catch (_) {
      return (empty: 0, copies: 0);
    }
  }

  /// [reclaimFreeSpace] without holding up the window: the compaction runs on a
  /// connection of its own in another isolate. The open connection is idle (the
  /// caller checks), SQLite lets the other one wait for it, and if it cannot
  /// get the file in a few seconds it gives up and nothing changes.
  Future<SpaceReclaim> reclaimFreeSpaceInBackground(String notebookId) async {
    final ref = notebooks.where((n) => n.id == notebookId).firstOrNull;
    if (ref == null) return const SpaceReclaim(freed: 0);
    if (reclaimInProgress) return const SpaceReclaim(freed: 0);
    final path = ref.file;
    final file = File(path);
    final wal = File('$path-wal');
    int total() =>
        (file.existsSync() ? file.lengthSync() : 0) +
        (wal.existsSync() ? wal.lengthSync() : 0);
    final before = total();
    try {
      await offThreadUnlessTesting(() {
        final db = openSqliteFile(path);
        try {
          db.execute('PRAGMA busy_timeout=5000;');
          db.execute('PRAGMA wal_checkpoint(TRUNCATE);');
          db.execute('VACUUM;');
          db.execute('PRAGMA wal_checkpoint(TRUNCATE);');
        } finally {
          db.dispose();
        }
      });
    } catch (e) {
      debugPrint('[openote/store] background compaction of $notebookId '
          'stopped: $e');
      return SpaceReclaim(
          freed: 0, problem: _strings.storageFreeUpFailed, details: '$e');
    }
    final freed = before - total();
    return SpaceReclaim(freed: freed > 0 ? freed : 0);
  }

  // ── v0.17 Step 7: reclaim the container's copy of the blob bytes ──────

  /// The one file that says a reclaim is running, for the whole workspace.
  ///
  /// **Not inside the `.onotebook`**, which is the directory Drive/OneDrive/
  /// Syncthing replicate: a marker that syncs would tell every other device
  /// that *it* had a migration in flight. It sits beside `workspace.json`,
  /// where nothing replicates it and where [AppState.findOrphanFiles] — which
  /// already lists this directory — can see it for free.
  File get _reclaimMarkerFile =>
      File(p.join(workspaceDir.path, 'reclaim-in-progress.json'));

  /// True while a reclaim holds the workspace.
  ///
  /// Two jobs. It is the concurrency gate (a second window, a second reclaim),
  /// and it is what makes the leftovers scan go quiet: `findOrphanFiles` marks
  /// an unclaimed workspace `.onote` `safeToDelete: true` and treats a
  /// `-wal`/`-shm` without its `.onote` as an orphan — **which is a state a
  /// migration creates for its own duration**. A person pressing "Find
  /// leftovers" at the wrong second would be offered their own notebook to
  /// delete.
  bool get reclaimInProgress => _reclaimMarkerFile.existsSync();

  /// What the marker says, for a message or a log line. Empty when there is
  /// none, or when it cannot be read.
  Map<String, dynamic> readReclaimMarker() {
    try {
      final f = _reclaimMarkerFile;
      if (!f.existsSync()) return const {};
      final j = jsonDecode(f.readAsStringSync());
      return j is Map<String, dynamic> ? j : const {};
    } catch (_) {
      return const {};
    }
  }

  void _writeReclaimMarker(String notebookId, String step) {
    atomicWriteStringSync(
        _reclaimMarkerFile.path,
        jsonEncode({
          'step': step,
          'notebookId': notebookId,
          'startedAt': nowMs(),
          'pid': pid,
        }));
  }

  void _clearReclaimMarker() {
    try {
      final f = _reclaimMarkerFile;
      if (f.existsSync()) f.deleteSync();
    } catch (_) {
      // Leaving it is survivable — the next process start clears it — where
      // throwing here would turn a completed reclaim into a reported failure.
    }
  }

  /// Drop a marker left behind by a process that was killed.
  ///
  /// **Deliberately unconditional, and this is the judgement call in the
  /// design.** A marker that outlives its process must not become a permanent
  /// refusal: it would disable the leftovers scan for ever and refuse every
  /// future reclaim, on a notebook that is *fine*. And it is safe to drop
  /// precisely because of what Step 7 does — the `DELETE` is one transaction
  /// that rolls back, and `VACUUM` either completes or leaves the original
  /// untouched, so both crash outcomes are states a normal open settles. The
  /// marker is a record and a lock, never a repair instruction.
  ///
  /// A `Repository` is constructed once per process, so anything here now was
  /// written by an earlier run.
  void _clearStaleReclaimMarker() {
    if (!_reclaimMarkerFile.existsSync()) return;
    debugPrint('[openote/store] clearing a reclaim marker left by an earlier '
        'run: ${readReclaimMarker()}');
    _clearReclaimMarker();
  }

  /// Empty this notebook's `blobs` table, having first proved that nothing in
  /// it is the only copy of anything (v0.17 Step 7).
  ///
  /// **This is the one operation in the storage plan that destroys bytes.**
  /// Everything before it can be undone by reverting a commit. So it is written
  /// as a wall of refusals with a small action at the end, and the refusals are
  /// the feature: a spike skipped them, printed `MIGRATION COMPLETE`, left a
  /// container whose `integrity_check` said `ok`, and had permanently broken
  /// 193 image blocks across 40 pages.
  ///
  /// The caller supplies the log-side half of the proof — see
  /// `AppState.reclaimContainerBlobs`, which runs `SyncRecorder.proveBlobs`
  /// first because that proof *repairs from the container*, and the container
  /// is what this deletes.
  ///
  /// Its inverse is [refillContainerBlobs], in this same file, because a
  /// rollback that ships a release later is not a rollback.
  Future<BlobReclaim> reclaimContainerBlobs(String notebookId,
      {bool vacuum = true}) async {
    BlobReclaim refuse(String why, [String? details]) =>
        BlobReclaim(refusal: why, details: details);

    final ref = notebooks.where((n) => n.id == notebookId).firstOrNull;
    if (ref == null) {
      return refuse(_strings.storageNotOpen);
    }

    // ── Gate 5, first half: nothing else is doing this right now. ──────
    if (reclaimInProgress) {
      return refuse(
          _strings.storageBusy,
          // stays-english: technical detail, under Details
          'marker: ${readReclaimMarker()}');
    }

    final db = _db(notebookId);
    final store = _blobStore(notebookId);

    // Everything this container knows a blob by. The `blobs` rows are the bytes
    // about to be deleted; the `blob_refs` rows are ADR-0007's reachability
    // root set — the hashes a page actually shows. Neither set contains the
    // other: a row with no ref is an orphan (measured: 18 on Honours-2, 3 on
    // Honours-4, 2 on My Notebook), and every blob written since Step 6 has a
    // ref and no row.
    final tableHashes = <String>{
      for (final r in db.select('SELECT hash FROM blobs'))
        (r['hash'] as String).replaceFirst('sha256:', '')
    };
    final refHashes = <String>{
      for (final r in db.select('SELECT DISTINCT hash FROM blob_refs'))
        (r['hash'] as String).replaceFirst('sha256:', '')
    };

    // ── Gates 2 and 3: every one of them has a byte-identical file. ────
    //
    // Re-hashed, not counted and not `existsSync`'d. `hasBlob` passes against a
    // file whose bytes were replaced by the same number of different ones,
    // which is what a half-finished cloud download leaves behind, and Step 5
    // found 378 of the owner's 488 blobs with no file at all. This is the last
    // moment either can be told from a healthy notebook.
    final all = <String>{...tableHashes, ...refHashes}.toList()..sort();
    final absent = <String>[];
    final wrong = <String>[];
    var checked = 0;
    for (var i = 0; i < all.length; i += _hashBatch) {
      final slice = all.sublist(i, math.min(i + _hashBatch, all.length));
      final actual =
          await _hashFiles([for (final h in slice) store.blobFile(h)?.path ?? '']);
      for (var j = 0; j < slice.length; j++) {
        checked++;
        if (!store.hasBlob(slice[j])) {
          absent.add(slice[j]);
        } else if (actual[j] != slice[j]) {
          wrong.add(slice[j]);
        }
      }
      // A real millisecond, never `Duration.zero`: on Windows a zero timer is
      // posted work due immediately, so the message loop never goes idle and
      // input starves for the whole run (same reasoning as `proveBlobs`).
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
    if (absent.isNotEmpty || wrong.isNotEmpty) {
      return refuse(
          _strings.storagePicturesNotSafe(absent.length + wrong.length),
          // stays-english: technical detail, under Details
          'no file: ${_fewHashes(absent)}\n'
          'wrong bytes: ${_fewHashes(wrong)}\n'
          'blobs rows ${tableHashes.length}, blob_refs hashes '
          '${refHashes.length}, checked $checked');
    }

    // ── Gate 4: nothing was read out of the container this session. ────
    //
    // Step 6's registers, and the only gate that can see the pictures the
    // *running app* has actually been serving from the table. A hash here is a
    // picture that would go blank the moment the rows are deleted.
    final served = blobsServedFromContainer(notebookId);
    final nowhere = blobsWithNoBytes(notebookId);
    if (served.isNotEmpty || nowhere.isNotEmpty) {
      return refuse(
          _strings.storageReopen,
          // stays-english: technical detail, under Details
          'served from the container: ${_fewHashes(served.toList())}\n'
          'no bytes anywhere: ${_fewHashes(nowhere.toList())}');
    }

    // ── The 2.0× precheck, before anything is touched. ─────────────────
    final file = File(ref.file);
    final wal = File('${ref.file}-wal');
    final before = file.existsSync() ? file.lengthSync() : 0;
    final walBefore = wal.existsSync() ? wal.lengthSync() : 0;
    final need = (before + walBefore) * 2;
    final free = FreeSpace.bytesFor(ref.file);
    if (free == null) {
      return refuse(
          _strings.storageNoSpaceCheck,
          // stays-english: technical detail, under Details
          'FreeSpace.bytesFor returned null for ${p.dirname(ref.file)}; '
          'needed ${formatBytes(_strings, need)}');
    }
    if (free < need) {
      return refuse(
          _strings.storageNeedsSpace(formatBytes(_strings, need, up: true), formatBytes(_strings, free)),
          'need ${need}B (2.0 × (${before}B container + ${walBefore}B '
          'write-ahead log)), free ${free}B');
    }

    // Past here we are going to write. The marker goes down first, so the
    // leftovers scan is silent for the duration and a second reclaim refuses.
    _writeReclaimMarker(notebookId, 'empty-blobs-table');
    try {
      // ── Gate 5, second half: the file is settled and ready. ──────────
      //
      // Checkpoint before touching a row: the container must never be emptied
      // while a `-wal` still holds pages. On the owner's My Notebook that
      // `-wal` was 2 whole pages plus newer revisions of 6 more, and the
      // damaged result still passed `PRAGMA integrity_check`.
      final cp = db.select('PRAGMA wal_checkpoint(TRUNCATE);').first;
      // Exactly 1 means "another connection is holding pages". A database that
      // is not in WAL mode answers -1, which is not a refusal.
      if ((cp['busy'] as int? ?? 0) == 1) {
        return refuse(
            _strings.storageInUse,
            // stays-english: technical detail, under Details
            'wal_checkpoint(TRUNCATE) busy=${cp['busy']}');
      }
      // Step 6 rewrote `blob_refs` to drop `REFERENCES blobs(hash)`, and this
      // asserts it rather than assuming it. The plan's own item 4 proposed
      // adding `ON DELETE CASCADE` here instead — which would silently empty
      // `blob_refs`, ADR-0007's garbage-collection root set, after which a
      // collector classifies every blob file as unreferenced and deletes the
      // lot. If the constraint is somehow still there, stop.
      final ddl = db.select("SELECT sql FROM sqlite_master WHERE type='table' "
          "AND name='blob_refs'").first['sql'] as String;
      if (ddl.contains('REFERENCES blobs')) {
        return refuse(
            _strings.storageReopen,
            // stays-english: technical detail, under Details
            'blob_refs still declares REFERENCES blobs(hash); '
            '_dropBlobRefsBlobsFk has not run');
      }

      final refsBefore = _count(db, 'blob_refs');
      db.execute('BEGIN IMMEDIATE;');
      db.execute('DELETE FROM blobs;');
      db.execute('COMMIT;');

      // The root set is byte-identical, asserted. This is the half of the
      // plan's item 4 that survives Step 6.
      final refsAfter = _count(db, 'blob_refs');
      if (refsAfter != refsBefore) {
        throw StateError('blob_refs went from $refsBefore to $refsAfter rows; '
            'the garbage-collection root set must not move');
      }

      // In the foreground unless the caller compacts in the background
      // afterwards (the automatic tidy up does).
      if (vacuum) {
        db.execute('VACUUM;');
        db.execute('PRAGMA wal_checkpoint(TRUNCATE);');
      }

      // **A VACUUM that did not happen must not report success.** The plan's
      // own hazard list is headed by exactly this, and `VACUUM` on a full disk
      // raises SQLITE_FULL — caught below, never smoothed into a zero.
      final left = _count(db, 'blobs');
      if (left != 0) {
        throw StateError('$left blob row(s) survived the delete');
      }
      final after = file.existsSync() ? file.lengthSync() : 0;
      final walAfter = wal.existsSync() ? wal.lengthSync() : 0;
      final freed = (before - after) + (walBefore - walAfter);
      debugPrint('[openote/store] $notebookId: removed ${tableHashes.length} '
          'blob row(s), $before → $after bytes');
      return BlobReclaim(
        done: true,
        rowsRemoved: tableHashes.length,
        checked: checked,
        freed: freed > 0 ? freed : 0,
        beforeBytes: before + walBefore,
        afterBytes: after + walAfter,
      );
    } catch (e) {
      return refuse(
          _strings.storageFreeUpFailed,
          '$e');
    } finally {
      _clearReclaimMarker();
    }
  }

  /// Put the container's copy of every reachable blob back (v0.17 Step 7's
  /// inverse).
  ///
  /// **The rollback, shipped in the same change as the thing it rolls back**,
  /// because an inverse that has never been executed is a paragraph rather than
  /// a rollback. It is only *possible* because Step 5 proved coverage: the
  /// bytes come from `blobs/`, and every one is re-hashed on the way in so a
  /// damaged file cannot be laundered into the container and then trusted.
  ///
  /// Driven by `blob_refs`, which is the plan's own definition and the right
  /// one: an old build reads pictures by following `blob_refs` into `blobs`, so
  /// restoring that set is exactly what makes it work again. Rows with no
  /// `blob_refs` entry — orphans, measured at 18 / 3 / 2 on the owner's
  /// notebooks — are **not** restored, and that asymmetry is deliberate rather
  /// than an oversight: nothing can reach them.
  Future<BlobRefill> refillContainerBlobs(String notebookId) async {
    final ref = notebooks.where((n) => n.id == notebookId).firstOrNull;
    if (ref == null) return const BlobRefill(missing: {}, restored: 0);
    final db = _db(notebookId);
    final store = _blobStore(notebookId);
    final wanted = <String>{
      for (final r in db.select('SELECT DISTINCT hash FROM blob_refs'))
        (r['hash'] as String).replaceFirst('sha256:', '')
    };
    final have = <String>{
      for (final r in db.select('SELECT hash FROM blobs'))
        (r['hash'] as String).replaceFirst('sha256:', '')
    };
    var restored = 0;
    final missing = <String>{};
    for (final hash in wanted) {
      if (have.contains(hash)) continue;
      final bytes = store.readBlob(hash);
      if (bytes == null || sha256Hex(bytes) != hash) {
        // Never insert bytes that are not what their name says. A refill is a
        // rescue, and a rescue that copies rubbish into the authoritative store
        // is worse than one that reports the hole.
        missing.add(hash);
        continue;
      }
      db.execute(
          'INSERT OR IGNORE INTO blobs(hash,bytes,mime,size,created_at) '
          'VALUES(?,?,?,?,?)',
          [hash, bytes, sniffMime(bytes), bytes.length, nowMs()]);
      restored++;
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
    db.execute('PRAGMA wal_checkpoint(TRUNCATE);');
    debugPrint('[openote/store] $notebookId: put $restored blob(s) back into '
        'the notebook file, ${missing.length} could not be restored');
    return BlobRefill(restored: restored, missing: missing);
  }

  // ── v0.17 Step 8 item 1: rebuild the container from its own log ──────

  /// Where the half-built replacement lives while it is being built, and where
  /// the container it replaces is set aside during the swap.
  ///
  /// Both are **siblings of the container**, deliberately: the swap is two
  /// renames, and a rename is only atomic within one volume. They are also
  /// outside the `.onotebook`, so nothing a cloud client replicates ever sees
  /// a partially written database (v0.17 Step 4).
  static String _rebuildTempPath(String file) => '$file.rebuild';
  static String _rebuildAsidePath(String file) => '$file.previous';

  /// Put a notebook back together after a rebuild was killed mid-swap.
  ///
  /// **Driven by the files, never by a marker**, and that is the design rather
  /// than a detail. The spike that destroyed a 329-page notebook did it by
  /// obeying a marker — *"just run the migration again"* — on a disk state the
  /// marker did not actually describe. There are exactly three states to
  /// settle and each one is decided by looking:
  ///
  ///  * `.previous` there, container **gone** — killed between the two renames.
  ///    The notebook is the file set aside; put it back.
  ///  * `.previous` there, container there — the swap finished and only the
  ///    tidy-up was lost. The container is the new one; drop the old.
  ///  * `.rebuild` there — killed while building. It was never in place and
  ///    nothing has read it; drop it.
  ///
  /// Called from [_loadWorkspace] **before** the `existsSync` filter, which is
  /// the ordering that matters: that filter drops any entry whose file is
  /// missing, and `_saveWorkspace` then rewrites the registry from what
  /// survived. Without this line a kill in the one-rename-wide window would
  /// prune the notebook from the registry at the next start, permanently — the
  /// exact harm `workspaceFormat` exists to prevent, reached by another road.
  static void _settleInterruptedRebuild(String file) {
    try {
      final aside = File(_rebuildAsidePath(file));
      if (aside.existsSync()) {
        if (FileSystemEntity.typeSync(file, followLinks: true) ==
            FileSystemEntityType.notFound) {
          debugPrint('[openote/store] a rebuild was interrupted mid-swap; '
              'putting ${p.basename(file)} back');
          aside.renameSync(file);
        } else {
          aside.deleteSync();
        }
      }
      final tmp = File(_rebuildTempPath(file));
      if (tmp.existsSync()) tmp.deleteSync();
      for (final side in const ['-wal', '-shm']) {
        for (final base in [_rebuildTempPath(file), _rebuildAsidePath(file)]) {
          final f = File('$base$side');
          if (f.existsSync()) f.deleteSync();
        }
      }
    } catch (e) {
      // Never fatal. A workspace that cannot be tidied still has to load, and
      // both leftovers are inert: `.previous` is a whole valid notebook and
      // `.rebuild` was never in place. The leftovers scan reports them.
      debugPrint('[openote/store] could not settle a rebuild leftover for '
          '${p.basename(file)}: $e');
    }
  }

  /// Rebuild [notebookId]'s container from the append-only log, and put the
  /// result in place of the old one (v0.17 plan, Step 8 item 1).
  ///
  /// **This is the call `pendingForeignOps` structurally cannot make.** That one
  /// opens with `if (dev == device.id) continue` (`sync_recorder.dart`), because
  /// its job is folding in what *other* devices wrote. A single-device
  /// notebook's entire history lives in exactly the file it skips, so the join
  /// path has never been a rebuild path: a fresh device works because it has no
  /// log of its own, and a device that loses its cache but keeps its `deviceId`
  /// gets back only what other devices wrote. This reads every device's log,
  /// this one's included. Measured by the plan at 102–120 ms for 329 pages and
  /// 2,780 ops.
  ///
  /// **It is a wall of refusals with a small action at the end**, for the same
  /// reason [reclaimContainerBlobs] is: a rebuild that proceeds when the log
  /// cannot supply the whole notebook does not report an error, it produces a
  /// notebook that passes `PRAGMA integrity_check` and is missing things. The
  /// gates, in order:
  ///
  ///  1. the log opens and is not empty;
  ///  2. no op is beyond what this build can read (Step 3's envelope gate) —
  ///     writing a container from a half-read history is how an "edit" becomes
  ///     an undo of changes the user never asked to lose;
  ///  3. **every live node and every stored page the container holds is in the
  ///     rebuilt state.** This is the negative control: a notebook whose
  ///     container knows things its log does not — one created with logging off,
  ///     one whose log was truncated below a page — is refused rather than
  ///     silently reduced;
  ///  4. every blob the result names has a **byte-identical** file in `blobs/`.
  ///     Page JSON names a picture by hash, so a page whose bytes are gone is
  ///     byte-identical to one whose bytes are fine, and only re-hashing can
  ///     tell them apart. A spike skipped this and destroyed 193 image blocks
  ///     across 40 pages while printing `MIGRATION COMPLETE`;
  ///  5. free space ≥ 2.0 × (container + write-ahead log), measured in Step 7.
  ///
  /// Nothing is touched until every one of them passes, and the container is
  /// only removed once the replacement is built, verified and in place.
  ///
  /// **The replacement holds no `blobs` rows, and that is deliberate.** From
  /// Step 6 the bytes live in `.onotebook/blobs/` and the container reads
  /// through to them, so a rebuilt container is Step 7's shape whether or not
  /// Step 7's reclaim has been run — measured on the owner's real Drive
  /// notebook, 31,715,328 B → 1,495,040 B, against the 1,470,464 B the plan
  /// recorded for `DELETE FROM blobs; VACUUM` on the same shape. Gate 4 is what
  /// makes that safe rather than lossy, and [refillContainerBlobs] is the way
  /// back for anyone who needs the old shape.
  ///
  /// **The derived tables are not carried across either, and nothing is.**
  /// `block_authors` and `recent_deletions` (Step 8a) are folds of the very log
  /// this replays, so `AppState.rebuildContainerFromLog` forgets how far the
  /// fold had got and lets the next refresh re-derive them.
  Future<ContainerRebuild> rebuildContainerFromLog(String notebookId) async {
    ContainerRebuild refuse(String why, [String? details]) =>
        ContainerRebuild(refusal: why, details: details);

    final ref = notebooks.where((n) => n.id == notebookId).firstOrNull;
    if (ref == null) {
      // stays-english: rebuild from history has no screen (wording sheet 4, Q2)
      return refuse('That notebook is not open, so there is nothing to '
          'rebuild.');
    }
    if (reclaimInProgress) {
      return refuse(
          _strings.storageBusy,
          // stays-english: technical detail, under Details
          'marker: ${readReclaimMarker()}');
    }

    // ── Gate 1: there is a history to rebuild from. ────────────────────
    final store = OpLogStore.forNotebook(ref.file, logDir: ref.logDir);
    if (!store.opsDir.existsSync()) {
      return refuse(
          // stays-english: rebuild from history has no screen (wording sheet 4, Q2)
          "Openote could not find this notebook's own folder, so there is no "
          'history to rebuild it from. Nothing has been changed.',
          // stays-english: technical detail, for logs and Details
          'no ops directory at ${store.opsDir.path}');
    }
    final List<Op> ops;
    try {
      ops = store.readAll();
    } catch (e) {
      return refuse(
          // stays-english: rebuild from history has no screen (wording sheet 4, Q2)
          "Openote could not read this notebook's history. Nothing has been "
          'changed.',
          '$e');
    }
    if (ops.isEmpty) {
      return refuse(
          // stays-english: rebuild from history has no screen (wording sheet 4, Q2)
          "This notebook's folder has no history in it, so rebuilding would "
          'produce an empty notebook. Nothing has been changed.',
          // stays-english: technical detail, for logs and Details
          'readAll() over ${store.opsDir.path} returned no ops');
    }

    final state = Materializer()..applyAll(ops);

    // ── Gate 2: nothing in the log is beyond this build. ───────────────
    if (state.unsupported.isNotEmpty) {
      return refuse(
          // stays-english: rebuild from history has no screen (wording sheet 4, Q2)
          'Part of this notebook was written by a newer version of Openote, so '
          'this one cannot rebuild it without leaving that part out. Update '
          'Openote and try again. Nothing has been changed.',
          // stays-english: technical detail, for logs and Details
          '${state.unsupported.length} op(s) with an envelope this build '
          'cannot read; first: ${state.unsupported.first.kind}');
    }

    // ── Gate 3: the replay reproduces the container, field for field. ──
    //
    // **The gate the whole call stands on, and the only one that can see the
    // notebook the log has never fully described.** Comparing ids would not do
    // it: `AppState._backfillTree` records a `node.upsert` for every container
    // node the log has never heard of, so a notebook saved before the log
    // existed has a log that *names* every page and holds not one of their
    // blocks. Ids would match and the rebuild would produce empty pages.
    //
    // So this compares content — the same comparison `SyncRecorder.verifyPage`
    // has always made, in bulk: canonical page JSON with blocks keyed by id on
    // both sides, plus every `nodes` column. Anything the container has that
    // the replay does not reproduce stops the rebuild before a byte is written.
    final db = _db(notebookId);
    final containerNodes = _count(db, 'nodes');
    final containerPages = _count(db, 'page_mirror');
    final differences = _rebuildDifferences(db, state);
    if (differences.isNotEmpty) {
      return refuse(
          // stays-english: rebuild from history has no screen (wording sheet 4, Q2)
          'Openote will not do this. Rebuilding this notebook from its saved '
          'history would not give back what is in it now — '
          '${differences.length} page(s) or section(s) would come back '
          'different or empty. Nothing has been changed.',
          '${differences.length} difference(s), first few:\n'
          '${differences.take(5).join('\n')}\n'
          '${ops.length} op(s) replayed');
    }

    // ── Gate 5: the room to do it, before anything is written. ─────────
    final file = File(ref.file);
    final wal = File('${ref.file}-wal');
    final before = file.existsSync() ? file.lengthSync() : 0;
    final walBefore = wal.existsSync() ? wal.lengthSync() : 0;
    final need = (before + walBefore) * 2;
    final free = FreeSpace.bytesFor(ref.file);
    if (free == null) {
      return refuse(
          // stays-english: rebuild from history has no screen (wording sheet 4, Q2)
          'Openote could not check how much room is left on this disk, and it '
          'will not rebuild a notebook without knowing. Nothing has been '
          'changed.',
          // stays-english: technical detail, for logs and Details
          'FreeSpace.bytesFor returned null for ${p.dirname(ref.file)}; '
          'needed ${formatBytes(_strings, need)}');
    }
    if (free < need) {
      // Needed rounds UP and free rounds DOWN. With both rounded the same way,
      // a refusal one byte short of the bar printed "needs 60.5 MB free … and
      // this disk has 60.5 MB", which reads as a contradiction — observed
      // exactly that way on the owner's 31.7 MB notebook.
      return refuse(
          // stays-english: rebuild from history has no screen (wording sheet 4, Q2)
          'There is not enough free space to do this safely. Rebuilding needs '
          '${formatBytes(_strings, need, up: true)} free for a moment while it works, and this disk has '
          '${formatBytes(_strings, free)}. Nothing has been changed — free up some room and try '
          'again.',
          'need ${need}B (2.0 × (${before}B container + ${walBefore}B '
          'write-ahead log)), free ${free}B');
    }

    // Past here we write — but only to a file the notebook does not depend on.
    // The marker goes down first so the leftovers scan is silent for the
    // duration: `findOrphanFiles` classes a `-wal` whose `.onote` is absent as
    // an orphan, and the swap below creates exactly that state for two renames.
    _writeReclaimMarker(notebookId, 'rebuild-from-log');
    final tmpPath = _rebuildTempPath(ref.file);
    final asidePath = _rebuildAsidePath(ref.file);
    CommonDatabase? fresh;
    try {
      // Never onto an existing destination, anywhere in this method.
      // `File.renameSync` on Windows replaces silently — verified directly, and
      // it is how a re-run renamed a fabricated empty database over a real
      // 329-page notebook with no exception at all.
      _settleInterruptedRebuild(ref.file);

      fresh = openOnote(tmpPath, notebookId: notebookId, title: ref.title);
      final writer = NotebookWriter(fresh);
      final title = state.meta['title'] as String? ?? ref.title;
      fresh.execute('INSERT OR REPLACE INTO notebook_meta(key,value) '
          'VALUES(?,?)', ['title', jsonEncode(title)]);

      // **Parents before children, and every node, live or not.** Two foreign
      // keys make the order load-bearing — `nodes.parent_id` onto itself and
      // `page_mirror.page_id` onto `nodes` — and a soft-deleted node satisfies
      // both perfectly well, so unlike the sync pull this writes deleted nodes
      // in place rather than writing the live tree and soft-deleting after.
      // That is what keeps `deletedAt` at the value the log recorded instead of
      // resetting every trashed page's thirty-day clock to today.
      final ordered = <MatNode>[];
      final placed = <String>{};
      var droppedNodes = 0;
      var unknownKinds = 0;
      var progress = true;
      final pending = state.nodes.values.toList()
        ..sort((a, b) => a.id.compareTo(b.id));
      while (progress) {
        progress = false;
        pending.removeWhere((n) {
          final parent = n.parentId;
          if (parent != null && !placed.contains(parent)) return false;
          placed.add(n.id);
          ordered.add(n);
          progress = true;
          return true;
        });
      }
      // Whatever is left is a node whose parent the log no longer holds — the
      // subtree of a `node.purge`. The container cascades a purge through
      // `nodes.parent_id ON DELETE CASCADE` and [Materializer] does not, so
      // these rows were already gone from the container before this ran. Gate 3
      // above is what makes dropping them safe: it has already refused if any
      // of them is still live in the container.
      droppedNodes = pending.length;

      final stmt = fresh.prepare(
          'INSERT INTO nodes(id,kind,parent_id,title,position,color,icon,divider,'
          'level,created_at,updated_at,deleted_at) VALUES(?,?,?,?,?,?,?,?,?,?,?,?)');
      try {
        writer.runInTransaction(() {
          for (final n in ordered) {
            // A kind this build cannot name is left out rather than coerced to
            // `page`: the container's own CHECK constraint would reject it, and
            // guessing "page" is what turned six section groups per notebook
            // into pages (v0.17 Step 3).
            final kind = nodeKindFromWire(n.kind);
            if (kind == null) {
              unknownKinds++;
              continue;
            }
            // **The SPEC spelling, not whatever the log happens to say.** The
            // container declares `CHECK (kind IN ('section_group','section',
            // 'page'))`, and every log written before v0.17 Step 3 spells a
            // section group `sectionGroup` — so writing it back verbatim fails
            // the INSERT outright and takes the whole transaction with it. The
            // plan recorded exactly this: "every rebuild a spike ran needed
            // exactly 6 fixups or the INSERT failed".
            stmt.execute([
              n.id, nodeKindWire(kind), n.parentId, n.title, n.position,
              n.color, n.icon, n.divider, n.level, n.createdAt, n.updatedAt,
              n.deletedAt,
            ]);
          }
        });
      } finally {
        stmt.dispose();
      }

      // Pages, in chunks so a big notebook does not hold one transaction open
      // across the whole rebuild.
      final pageIds = [
        for (final n in ordered)
          if (n.kind == 'page' && placed.contains(n.id)) n.id
      ];
      for (var i = 0; i < pageIds.length; i += _rebuildPageChunk) {
        final slice = pageIds.sublist(
            i, math.min(i + _rebuildPageChunk, pageIds.length));
        writer.runInTransaction(() {
          for (final pid in slice) {
            final mirror = state.pageMirror(pid);
            writer.writePage(
                pid,
                [
                  for (final b in (mirror['blocks'] as List? ?? const []))
                    Block.fromJson((b as Map).cast<String, dynamic>())
                ],
                PageProps.fromJson(
                    (mirror['page'] as Map?)?.cast<String, dynamic>()));
          }
        });
        await Future<void>.delayed(const Duration(milliseconds: 1));
      }

      // **Nothing is carried across any more.** This used to copy
      // `page_versions` out of the old container and back into the new one, on
      // the grounds that the log has no op kind for page history and a repair
      // that loses history is not a repair. Plan decision 1 removed the other
      // end of that argument: the table is gone, Step 8a's `block_authors` and
      // `recent_deletions` replace it, and both are folds of the log that
      // `AppState.rebuildContainerFromLog` deliberately re-derives afterwards
      // rather than migrating. So a rebuilt container is the log, and only the
      // log — which is the property the whole call is for.

      // ── Gate 4: every picture the result names really is on disk. ────
      //
      // Read off the REBUILT container's own `blob_refs`, not off the old one:
      // that projection is what a reader follows, and it is what
      // `NotebookWriter.writePage` has just recomputed from the log's own page
      // content. Union'd with the log's `blob.put` set so a hash recorded but
      // never yet placed on a page is checked too — `importBlob` writes the op
      // before anything writes the page, so every paste and every crash between
      // the two leaves exactly that.
      final wanted = <String>{
        for (final r in fresh.select('SELECT DISTINCT hash FROM blob_refs'))
          (r['hash'] as String).replaceFirst('sha256:', ''),
        for (final h in state.blobs) h.replaceFirst('sha256:', ''),
      }.toList()
        ..sort();
      final absent = <String>[];
      final wrong = <String>[];
      for (var i = 0; i < wanted.length; i += _hashBatch) {
        final slice =
            wanted.sublist(i, math.min(i + _hashBatch, wanted.length));
        final actual =
            await _hashFiles([for (final h in slice) store.blobFile(h)?.path ?? '']);
        for (var j = 0; j < slice.length; j++) {
          if (!store.hasBlob(slice[j])) {
            absent.add(slice[j]);
          } else if (actual[j] != slice[j]) {
            wrong.add(slice[j]);
          }
        }
        await Future<void>.delayed(const Duration(milliseconds: 1));
      }
      if (absent.isNotEmpty || wrong.isNotEmpty) {
        checkpointAndClose(fresh);
        fresh = null;
        _deleteContainerFiles(tmpPath);
        return refuse(
            // stays-english: rebuild from history has no screen (wording sheet 4, Q2)
            'Openote will not do this yet. ${absent.length + wrong.length} of '
            "this notebook's ${wanted.length} pictures and drawings do not "
            "have a good copy in the notebook's own folder, and rebuilding "
            'would leave you with the folder alone. Open the notebook, leave '
            'it open for a minute so Openote can finish copying, then try '
            'again.',
            'no file: ${_fewHashes(absent)}\n'
            'wrong bytes: ${_fewHashes(wrong)}');
      }

      // Verified before it is anywhere near the registered path.
      final integrity =
          fresh.select('PRAGMA integrity_check;').first.columnAt(0) as String?;
      final builtNodes = _count(fresh, 'nodes');
      final builtPages = _count(fresh, 'page_mirror');
      checkpointAndClose(fresh);
      fresh = null;
      if (integrity != 'ok') {
        _deleteContainerFiles(tmpPath);
        return refuse(
            // stays-english: rebuild from history has no screen (wording sheet 4, Q2)
            'Openote built a replacement for this notebook and then found it '
            'was not sound, so it has thrown it away. Nothing has been '
            'changed.',
            // stays-english: technical detail, for logs and Details
            'integrity_check on $tmpPath said "$integrity"');
      }
      if (builtNodes < containerNodes || builtPages < containerPages) {
        // Belt and braces over gate 3: that gate compares ids, this compares
        // what actually landed. A write that silently dropped rows — a
        // constraint the DDL will grow later, a chunk that rolled back — must
        // not reach the swap.
        _deleteContainerFiles(tmpPath);
        return refuse(
            // stays-english: rebuild from history has no screen (wording sheet 4, Q2)
            'Openote built a replacement for this notebook and it came out '
            'smaller than the one you have, so it has thrown it away. Nothing '
            'has been changed.',
            // stays-english: technical detail, for logs and Details
            'rebuilt $builtNodes node(s) / $builtPages page(s) against '
            '$containerNodes / $containerPages in the container');
      }

      // ── The swap: two renames, neither onto anything. ────────────────
      //
      // The container's own handle is closed and checkpointed FIRST. In WAL
      // mode the `.onote` is not the notebook — the `-wal` beside it is, until
      // something folds it back in — and moving the main file while a `-wal`
      // holds pages throws those pages away and still passes
      // `integrity_check`. Measured on the owner's My Notebook: 2 whole pages
      // and newer revisions of 6 more in a 4,128,272-byte `-wal`.
      final open = _open.remove(notebookId);
      if (open != null) checkpointAndClose(open);
      _decodedPages.remove(notebookId);
      file.renameSync(asidePath);
      File(tmpPath).renameSync(ref.file);
      _deleteContainerFiles(asidePath);

      debugPrint('[openote/store] $notebookId: rebuilt from ${ops.length} op(s)'
          ' — $builtNodes node(s), $builtPages page(s)');
      return ContainerRebuild(
        done: true,
        ops: ops.length,
        nodes: builtNodes,
        pages: builtPages,
        blobsChecked: wanted.length,
        droppedNodes: droppedNodes,
        details: unknownKinds == 0
            ? null
            // stays-english: technical detail, for logs and Details
            : '$unknownKinds node(s) left out — their kind was written by a '
                'newer version of Openote',
      );
    } catch (e) {
      try {
        if (fresh != null) checkpointAndClose(fresh);
      } catch (_) {/* the throw below is the one worth reporting */}
      // The files decide, not this catch: whatever stage it failed at,
      // `_settleInterruptedRebuild` restores the container or drops the
      // half-built one, exactly as it would after a hard kill at the same
      // point. One recovery path, exercised by every failure.
      _settleInterruptedRebuild(ref.file);
      return refuse(
          // stays-english: rebuild from history has no screen (wording sheet 4, Q2)
          'Openote could not rebuild this notebook. Your notes have not been '
          'changed — everything is still where it was.',
          '$e');
    } finally {
      _clearReclaimMarker();
    }
  }

  // ── v0.17 Step 8: the rename, and the way back ───────────────────────

  /// The folder holding every notebook's working copy.
  ///
  /// **Local, and never inside a synced tree.** ADR-0006 §3 drew `cache.onote`
  /// inside `MyNotebook.onotebook/`, and §8 of that same ADR — six days later —
  /// made that directory the git repo root and the thing Drive, OneDrive,
  /// Dropbox and Syncthing replicate file by file. The drawing therefore puts a
  /// live WAL SQLite database back into the replicated set: the exact
  /// 31,954,368 bytes commit 435b2bd removed from the owner's own Drive, and the
  /// torn-database hazard ADR-0006 §2 calls a live risk. The ADR is what is
  /// wrong. The working copy goes here instead.
  ///
  /// Three properties, each one paid for by a specific failure:
  ///
  ///  * **Under the workspace**, which is where every container has always
  ///    lived. Nothing that was local becomes synced and nothing that was synced
  ///    becomes local; the only tree a person is ever told to put in Drive is
  ///    the `.onotebook`, and it does not come here.
  ///  * **Keyed by the notebook id, not its title.** The title is renameable and
  ///    two notebooks can share one; the id is the identity, which is exactly
  ///    what [NotebookRef.file]'s own comment says. A per-notebook directory
  ///    also pens in the `-wal`, the `-shm` and the `.rebuild`/`.previous` files
  ///    the rebuild swap makes, so none of them can ever collide with another
  ///    notebook's.
  ///  * **One level down**, so [findOrphanFiles]'s deliberately top-level-only
  ///    workspace scan cannot see a container mid-migration. That scan marks an
  ///    unclaimed workspace `.onote` `safeToDelete`, and a `-wal` whose `.onote`
  ///    is absent an orphan — offering a person their own half-migrated
  ///    notebook to delete is the one way that feature could destroy notes.
  ///
  /// The leading dot keeps it out of the way in the user's own Documents folder.
  /// It is never a path anybody has to type: `workspace.json` is the only thing
  /// that knows the way in, which is also why [workspaceFormat] guards it.
  Directory cacheDirFor(String notebookId) =>
      Directory(p.join(workspaceDir.path, '.cache', notebookId));

  /// Where [notebookId]'s working copy lives once it has been migrated.
  String cachePathFor(String notebookId) =>
      p.join(cacheDirFor(notebookId).path, workingCopyFileName);

  /// Whether this notebook's container has been migrated to a working copy.
  ///
  /// By path rather than by reading the file: this is asked on every registry
  /// write, and a `user_version` probe is a file open per notebook per save.
  bool isDemoted(NotebookRef ref) => p.equals(ref.file, cachePathFor(ref.id));

  /// Decide what a half-finished migration left behind, by looking at the files.
  ///
  /// **Driven by the disk, never by a marker**, for the reason
  /// [_settleInterruptedRebuild] is: the spike that destroyed a 329-page
  /// notebook did it by obeying a marker on a disk state the marker did not
  /// describe. There are three states and each is decided by looking:
  ///
  ///  * The registry already names the cache — the migration committed. Nothing
  ///    to settle.
  ///  * The registry names a container that is **there**, and a cache directory
  ///    exists anyway — an attempt that never committed. It cannot be the only
  ///    copy of anything, because both directions write `workspace.json` BEFORE
  ///    they delete the container they came from, so drop it.
  ///  * The registry names a container that is **gone**, and a working copy is
  ///    sitting in the cache — the one state where deleting would be the wrong
  ///    move. Adopt the cache instead. This is the difference between "the app
  ///    tidied up" and "the notebook is not in the list any more", and the
  ///    `existsSync` filter in [_loadWorkspace] makes the second one permanent.
  ///
  /// Returns the path the entry should use.
  String _settleDemotion(String notebookId, String file, String? logDir) {
    try {
      final cache = cachePathFor(notebookId);
      if (p.equals(file, cache)) return file;
      final dir = cacheDirFor(notebookId);
      if (!dir.existsSync()) return file;
      if (File(file).existsSync()) {
        debugPrint('[openote/store] dropping a cache directory left by an '
            'unfinished migration of $notebookId');
        dir.deleteSync(recursive: true);
        return file;
      }
      // The notes folder has to be named explicitly for a working copy to be
      // usable at all — [NotebookRef.logDir] — and the migration records it on
      // the same write that records the cache path. Without one there is nothing
      // to adopt: the ops would be looked for inside the cache directory itself.
      if (logDir != null && File(cache).existsSync()) {
        debugPrint('[openote/store] $notebookId: the notebook file is gone and '
            'a working copy is here; using the working copy');
        return cache;
      }
      return file;
    } catch (e) {
      // Never fatal. Both leftovers are inert and the registry still loads.
      debugPrint('[openote/store] could not settle a migration leftover for '
          '$notebookId: $e');
      return file;
    }
  }

  /// Move this notebook's container into its cache directory as `cache.onote`,
  /// stamp it as a working copy, and drop the old page snapshots
  /// (v0.17 plan, Step 8 — the rename).
  ///
  /// **Opt-in, one notebook at a time, and never on open.** Decision 4 of the
  /// plan ships macOS without a human pass, so a one-way v1 → v2 migration will
  /// run for the first time on a platform nobody has driven by hand. The
  /// response is not to soften the risk: it is that the person chooses the
  /// moment, the app runs indefinitely without it, and if a problem is ever
  /// reported the answer is *"don't press it yet"* rather than *"we already
  /// did"*.
  ///
  /// **A wall of refusals with a small action at the end**, the same shape as
  /// [reclaimContainerBlobs] and [rebuildContainerFromLog], because every gate
  /// here exists because something without it destroyed real data:
  ///
  ///  1. the registry is writable. If `workspace.json` was written by a newer
  ///     build this one loads it and never writes it back — so the move would
  ///     happen on disk and be forgotten, and the next start would look for the
  ///     container at the path it used to be;
  ///  2. there is a notes folder with a history in it, and it is not inside the
  ///     cache. That folder becomes the only permanent copy of the notebook's
  ///     structure, and [NotebookRef.logDir] has to name it explicitly from here
  ///     on because the sibling-of-the-container default stops meaning anything;
  ///  3. **the log can supply the whole notebook.** Calling a file a cache is a
  ///     promise that it can be rebuilt, and [_rebuildDifferences] is the only
  ///     thing that can tell a notebook whose log describes it from one whose
  ///     log merely names its pages. A notebook that fails this is refused with
  ///     nothing touched — it is not broken, it simply is not a cache;
  ///  4. free space ≥ 2.0 × (container + write-ahead log), the same bar Step 7
  ///     measured, checked before the marker goes down.
  ///
  /// **The order of the last three steps is the crash safety**, and it is the
  /// opposite of the obvious one: copy, then write the registry, then delete.
  /// Deleting first — or renaming — leaves a window in which `workspace.json`
  /// names a file that is not there, and [_loadWorkspace] drops such an entry
  /// and rewrites the registry without it. That is a notebook pruned from the
  /// list permanently for a kill inside a millisecond-wide window, which is the
  /// same disaster [workspaceFormat] exists to prevent, reached by another road.
  Future<ContainerDemotion> demoteContainerToCache(String notebookId) async {
    ContainerDemotion refuse(String why, [String? details]) =>
        ContainerDemotion(refusal: why, details: details);

    final ref = notebooks.where((n) => n.id == notebookId).firstOrNull;
    if (ref == null) {
      return refuse(_strings.storageNotOpen);
    }
    if (isDemoted(ref)) {
      return refuse(_strings.storageAlreadyUpdated,
          'already at ${ref.file}'); // stays-english: technical detail, under Details
    }
    if (reclaimInProgress) {
      return refuse(
          _strings.storageBusy,
          // stays-english: technical detail, under Details
          'marker: ${readReclaimMarker()}');
    }
    // ── Gate 1: this build is allowed to write the list of notebooks. ──
    if (registryReadOnly != null) {
      return refuse(
          _strings.storageNeedsUpdate,
          registryReadOnly!.details);
    }
    final file = File(ref.file);
    if (!file.existsSync()) {
      return refuse(
          _strings.storageNoFolder,
          'no file at ${ref.file}'); // stays-english: technical detail, under Details
    }

    // ── Gate 2: there is a notes folder, and it is not inside the cache. ──
    final logs = ref.logDirPath;
    if (p.isWithin(cacheDirFor(notebookId).path, logs) ||
        p.equals(p.basename(logs), workingCopyFileName)) {
      return refuse(
          _strings.storageNoFolder,
          // stays-english: technical detail, under Details
          'refusing to record a log directory inside the cache: $logs');
    }
    final store = OpLogStore.forNotebook(ref.file, logDir: ref.logDir);
    if (!store.opsDir.existsSync()) {
      return refuse(
          _strings.storageNoFolder,
          'no ops directory at ${store.opsDir.path}'); // stays-english: technical detail, under Details
    }
    final List<Op> ops;
    try {
      ops = store.readAll();
    } catch (e) {
      return refuse(_strings.storageHistoryUnreadable, '$e');
    }
    if (ops.isEmpty) {
      return refuse(
          _strings.storageNoHistory,
          // stays-english: technical detail, under Details
          'readAll() over ${store.opsDir.path} returned no ops');
    }
    final state = Materializer()..applyAll(ops);
    if (state.unsupported.isNotEmpty) {
      return refuse(
          _strings.storageNeedsUpdate,
          // stays-english: technical detail, under Details
          '${state.unsupported.length} op(s) with an envelope this build '
          'cannot read; first: ${state.unsupported.first.kind}');
    }

    // ── Gate 3: the history really does describe this notebook. ────────
    final db = _db(notebookId);
    final differences = _rebuildDifferences(db, state);
    if (differences.isNotEmpty) {
      return refuse(
          _strings.storageHistoryMissing(differences.length),
          // stays-english: technical detail, under Details
          '${differences.length} difference(s), first few:\n'
          '${differences.take(5).join('\n')}\n'
          '${ops.length} op(s) replayed');
    }

    // ── Gate 4: the room, before anything is written. ──────────────────
    final wal = File('${ref.file}-wal');
    final before = file.lengthSync();
    final walBefore = wal.existsSync() ? wal.lengthSync() : 0;
    final need = (before + walBefore) * 2;
    final free = FreeSpace.bytesFor(ref.file);
    if (free == null) {
      return refuse(
          _strings.storageNoSpaceCheck,
          // stays-english: technical detail, under Details
          'FreeSpace.bytesFor returned null for ${p.dirname(ref.file)}; '
          'needed ${formatBytes(_strings, need)}');
    }
    if (free < need) {
      return refuse(
          _strings.storageNeedsSpace(formatBytes(_strings, need, up: true), formatBytes(_strings, free)),
          // stays-english: technical detail, under Details
          'need ${need}B (2.0 × (${before}B container + ${walBefore}B '
          'write-ahead log)), free ${free}B');
    }

    final oldFile = ref.file;
    final oldLogDir = ref.logDir;
    final dest = cachePathFor(notebookId);
    _writeReclaimMarker(notebookId, 'demote-to-cache');
    var committed = false;
    try {
      // Anything already in the cache directory is from an attempt that never
      // committed — see [_settleDemotion] — and a copy onto an existing file is
      // the one thing this plan never does.
      final dir = cacheDirFor(notebookId);
      if (dir.existsSync()) dir.deleteSync(recursive: true);
      dir.createSync(recursive: true);

      // **Checkpointed, and opened in order to be checkpointed if it was
      // closed.** In WAL mode the `.onote` is not the notebook — the `-wal`
      // beside it is, until something folds it back in. Measured on the owner's
      // own notebooks: My Notebook's 4,128,272-byte `-wal` held 2 whole pages,
      // newer revisions of 6 more, 1 of 5 blobs and 5 of 22 `page_versions`.
      // Copying the main file without this throws all of that away and the
      // result passes `PRAGMA integrity_check`.
      // See [checkpointAndClose]: copying a main file whose `-wal` is not
      // folded in loses what it held, and the original is deleted after.
      await _copyUntouched(notebookId, oldFile, dest,
          fold: () => checkpointAndClose(_open.remove(notebookId) ??
              openExistingOnote(ref.file, notebookId: notebookId, title: ref.title)),
          // stays-english: a log line, never shown
          failure: 'the copy of the notes file did not complete');

      // Stamp it, and drop the old snapshots. Both happen on the COPY, so a
      // failure anywhere here leaves the original untouched and the registry
      // still pointing at it.
      final fresh =
          openExistingOnote(dest, notebookId: notebookId, title: ref.title);
      var dropped = 0;
      try {
        // **The one irreversible half of this migration** (plan decision 1).
        // `page_versions` held up to thirty full copies of every page; Step 8a
        // shipped what replaces it, and nothing in `lib/` has read this table
        // since. `undemote` cannot bring the rows back, which is why the dialog
        // says so before the button is pressed.
        try {
          dropped = _count(fresh, 'page_versions');
        } catch (_) {
          // A notebook made by a build that never created it. Nothing to drop.
        }
        fresh.execute('DROP TABLE IF EXISTS page_versions;');
        fresh.execute('VACUUM;');
        fresh.execute('PRAGMA user_version = $onoteWorkingCopyVersion;');
        final integrity =
            fresh.select('PRAGMA integrity_check;').first.columnAt(0) as String?;
        if (integrity != 'ok') {
          throw StateError('integrity_check on the copy said "$integrity"');
        }
      } finally {
        checkpointAndClose(fresh);
      }

      // ── Commit: the registry first, the deletion second. ─────────────
      //
      // Both facts land on one atomic `workspace.json` write — the new path AND
      // the notes folder, which stops being derivable from it — and the old
      // container is not touched until that write has returned.
      ref.logDir = logs;
      ref.file = dest;
      _dropHandle(notebookId);
      await _saveNow();
      committed = true;

      // Best-effort, and last. A lock or a permission on the original must not
      // fail a migration whose result is already recorded; what is left behind
      // is an ordinary leftover the "Find leftovers…" scan already reports.
      try {
        _deleteContainerFiles(oldFile);
      } catch (_) {/* see above */}

      debugPrint('[openote/store] $notebookId: $oldFile → $dest, '
          '$dropped page snapshot(s) dropped');
      return ContainerDemotion(
        done: true,
        from: oldFile,
        to: dest,
        snapshotsDropped: dropped,
        bytes: File(dest).existsSync() ? File(dest).lengthSync() : 0,
      );
    } catch (e) {
      if (!committed) {
        ref.file = oldFile;
        ref.logDir = oldLogDir;
        _dropHandle(notebookId);
        try {
          final dir = cacheDirFor(notebookId);
          if (dir.existsSync()) dir.deleteSync(recursive: true);
        } catch (_) {/* [_settleDemotion] drops it at the next start */}
      }
      return refuse(
          _strings.storageUpdateFailed,
          '$e');
    } finally {
      _clearReclaimMarker();
    }
  }

  /// Put a migrated notebook back the way it was (v0.17 Step 8's inverse).
  ///
  /// **Written, tested and executed in the same change as the rename**, because
  /// an inverse that has never been run is a paragraph rather than a rollback.
  /// Part 6 of the plan makes it a release blocker for the release that ships
  /// the rename.
  ///
  /// Four things go back, and they are exactly the four the plan names: the
  /// container returns to the workspace as an ordinary `.onote`, its
  /// `user_version` goes back to [onoteFormatMajor], [refillContainerBlobs]
  /// puts the picture bytes back into the `blobs` table so a build that reads
  /// pictures out of the container can render them, and `workspace.json`'s
  /// format falls back to 1 on the same write — see [_formatToWrite] — so an
  /// older Openote can use the registry again instead of holding it read-only.
  ///
  /// **The one thing it cannot undo is the page snapshots**, and it does not
  /// pretend to: `page_versions` was dropped and the log has never held a page
  /// history, so there is nothing to restore from. That is why the dialog says
  /// it before the button is pressed rather than here afterwards.
  ///
  /// Same commit order as [demoteContainerToCache], for the same reason: copy,
  /// registry, delete.
  Future<ContainerDemotion> undemoteContainerFromCache(String notebookId) async {
    ContainerDemotion refuse(String why, [String? details]) =>
        ContainerDemotion(refusal: why, details: details);

    final ref = notebooks.where((n) => n.id == notebookId).firstOrNull;
    if (ref == null) {
      return refuse(_strings.storageNotOpen);
    }
    if (!isDemoted(ref)) {
      return refuse(_strings.storageAlreadyUndone,
          'not a working copy: ${ref.file}'); // stays-english: technical detail, under Details
    }
    if (reclaimInProgress) {
      return refuse(
          _strings.storageBusy,
          // stays-english: technical detail, under Details
          'marker: ${readReclaimMarker()}');
    }
    if (registryReadOnly != null) {
      return refuse(
          _strings.storageNeedsUpdate,
          registryReadOnly!.details);
    }
    final file = File(ref.file);
    if (!file.existsSync()) {
      return refuse(
          _strings.storageNoFolder,
          'no file at ${ref.file}'); // stays-english: technical detail, under Details
    }
    final wal = File('${ref.file}-wal');
    final before = file.lengthSync();
    final walBefore = wal.existsSync() ? wal.lengthSync() : 0;
    final need = (before + walBefore) * 2;
    final free = FreeSpace.bytesFor(ref.file);
    if (free == null) {
      return refuse(_strings.storageNoSpaceCheck,
          'FreeSpace.bytesFor returned null; need ${need}B'); // stays-english: technical detail, under Details
    }
    if (free < need) {
      return refuse(_strings.storageNeedsSpace(formatBytes(_strings, need, up: true), formatBytes(_strings, free)),
          'need ${need}B, free ${free}B'); // stays-english: technical detail, under Details
    }

    final oldFile = ref.file;
    final dest = _freeNotebookPath(ref.title);
    _writeReclaimMarker(notebookId, 'undemote-from-cache');
    var committed = false;
    try {
      // See [checkpointAndClose]: copying a main file whose `-wal` is not
      // folded in loses what it held, and the original is deleted after.
      await _copyUntouched(notebookId, oldFile, dest,
          fold: () => checkpointAndClose(_open.remove(notebookId) ??
              openExistingOnote(ref.file, notebookId: notebookId, title: ref.title)),
          // stays-english: a log line, never shown
          failure: 'the copy of the notes file did not complete');
      final fresh =
          openExistingOnote(dest, notebookId: notebookId, title: ref.title);
      try {
        fresh.execute('PRAGMA user_version = $onoteFormatMajor;');
      } finally {
        checkpointAndClose(fresh);
      }

      // [NotebookRef.logDir] stays exactly as it is rather than being cleared
      // back to null. The notes folder has not moved, `_freeNotebookPath` may
      // not hand back the name it originally had (the title can have changed,
      // or something else can be sitting on the name), and every build ever
      // released reads this field — so naming it is right and deriving it is a
      // guess.
      ref.file = dest;
      _dropHandle(notebookId);
      await _saveNow();
      committed = true;

      try {
        cacheDirFor(notebookId).deleteSync(recursive: true);
      } catch (_) {/* [_settleDemotion] drops it at the next start */}

      // Last, and only once the notebook is where an older build looks for it:
      // an older build reads pictures by following `blob_refs` into `blobs`, so
      // this is what makes them render rather than come up empty.
      final back = await refillContainerBlobs(notebookId);
      debugPrint('[openote/store] $notebookId: $oldFile → $dest, '
          '${back.restored} picture(s) put back');
      return ContainerDemotion(
        done: true,
        from: oldFile,
        to: dest,
        blobsRestored: back.restored,
        bytes: File(dest).existsSync() ? File(dest).lengthSync() : 0,
        details: back.missing.isEmpty
            ? null
            // stays-english: technical detail, for logs and Details
            : '${back.missing.length} picture(s) had no good copy in the '
                "notebook's folder: ${_fewHashes(back.missing.toList())}",
      );
    } catch (e) {
      if (!committed) {
        ref.file = oldFile;
        _dropHandle(notebookId);
        try {
          if (File(dest).existsSync()) _deleteContainerFiles(dest);
        } catch (_) {/* the leftovers scan reports it */}
      }
      return refuse(
          _strings.storageUndoFailed,
          '$e');
    } finally {
      _clearReclaimMarker();
    }
  }

  /// Pages per transaction during a rebuild. The same order of magnitude as the
  /// sync pull's chunk, and for the same reason: big enough that transaction
  /// overhead is noise, small enough that one rollback is not the whole
  /// notebook.
  static const int _rebuildPageChunk = 64;

  /// Stop listing differences after this many. The list is for a person to
  /// read in the Advanced fold; on a notebook the log has never described it
  /// would otherwise be one line per page.
  static const int _rebuildDiffCap = 200;

  /// Everything the container holds that replaying its log does not reproduce.
  ///
  /// **The comparison of record.** Deliberately the same one
  /// `SyncRecorder.verifyPage` has made since shadow mode shipped — canonical
  /// page JSON with blocks keyed by id — because that is the property three
  /// investigation passes measured on the owner's real notebooks (329 of 329
  /// pages, 328 of 328, 14 of 14) and a second, subtly different comparison
  /// here would be a second chance to be wrong.
  ///
  /// **Blocks are compared as a set keyed by id, not as a list.** The container
  /// stores whatever order the app's list happened to be in, which carries no
  /// meaning — render order is the `z` field, and flow order is `y`
  /// (`AppState`'s flow restack sorts on it) — while a replay can only
  /// reconstruct them in id order. Comparing positions would report differences
  /// that are not differences. Every other field, including `createdAt`,
  /// `updatedAt` and `deletedAt`, is compared exactly.
  ///
  /// Page-level equality is **not** enough on its own and this is the single
  /// most important sentence about it: `page_mirror` names a picture by hash,
  /// so a page whose blob bytes have been destroyed is byte-identical to the
  /// same page with its bytes intact. A spike proved that the hard way — 329 of
  /// 329 pages "identical" over 278 hashes with no bytes anywhere and 193 broken
  /// image blocks. Gate 4 in [rebuildContainerFromLog] re-hashes the files; this
  /// is only the half that compares structure and content.
  List<String> _rebuildDifferences(CommonDatabase db, Materializer state) {
    final out = <String>[];
    for (final r in db.select('SELECT id,kind,parent_id,title,position,color,'
        'icon,divider,level,created_at,updated_at,deleted_at FROM nodes')) {
      final id = r['id'] as String;
      final n = state.nodes[id];
      if (n == null) {
        // stays-english: technical detail, for logs and Details
        out.add('$id: in the notebook, absent from its history');
        if (out.length >= _rebuildDiffCap) return out;
        continue;
      }
      // **Through the enum, not as raw strings.** Until v0.17 Step 3 the writer
      // spelled a section group the Dart way — `sectionGroup` — while the
      // container's own CHECK constraint says `section_group`, and Step 3
      // fixed the writer while promising the reader accepts both forever. So
      // every log written before that release carries the old spelling, and a
      // raw comparison reports a difference that is not one: measured on the
      // owner's real 329-page notebook, exactly 6 nodes of 360, which is the
      // count the plan's own §2.2 recorded.
      final kindNow = nodeKindFromWire(n.kind);
      final was = <String, Object?>{
        'kind': nodeKindFromWire(r['kind'] as String)?.name ?? r['kind'],
        'parentId': r['parent_id'],
        'title': r['title'],
        'position': r['position'],
        'color': r['color'],
        // Never picked and taken off again are the same thing to look at.
        'icon': r['icon'] ?? '',
        'divider': r['divider'] ?? '',
        'level': r['level'],
        'createdAt': r['created_at'],
        'updatedAt': r['updated_at'],
        'deletedAt': r['deleted_at'],
      };
      final now = <String, Object?>{
        'kind': kindNow?.name ?? n.kind,
        'parentId': n.parentId,
        'title': n.title,
        'position': n.position,
        'color': n.color,
        'icon': n.icon ?? '',
        'divider': n.divider ?? '',
        'level': n.level,
        'createdAt': n.createdAt,
        'updatedAt': n.updatedAt,
        'deletedAt': n.deletedAt,
      };
      for (final k in was.keys) {
        if (canonicalJson(was[k]) != canonicalJson(now[k])) {
          out.add('$id.$k: notebook ${was[k]}, history ${now[k]}');
          if (out.length >= _rebuildDiffCap) return out;
        }
      }
    }
    for (final r in db.select('SELECT page_id,json FROM page_mirror')) {
      final pid = r['page_id'] as String;
      String fromContainer;
      try {
        final m = (jsonDecode(r['json'] as String) as Map).cast<String, dynamic>();
        final blocks = [
          for (final b in (m['blocks'] as List? ?? const [])) b as Map
        ]..sort((a, b) =>
            (a['id'] as String? ?? '').compareTo(b['id'] as String? ?? ''));
        fromContainer = canonicalJson({
          'schema': 'onote-page/1',
          'pageId': pid,
          'page': m['page'] ?? <String, dynamic>{},
          'blocks': blocks,
        });
      } catch (e) {
        // Unreadable stored JSON is a difference, not a pass. A page this
        // cannot decode is one nothing can prove the replay reproduces, and
        // waving it through is how a corrupt page becomes an empty one.
        // stays-english: technical detail, for logs and Details
        out.add('$pid: the stored page could not be read ($e)');
        if (out.length >= _rebuildDiffCap) return out;
        continue;
      }
      if (canonicalJson(state.pageMirror(pid)) != fromContainer) {
        // stays-english: technical detail, for logs and Details
        out.add('$pid: rebuild-from-log does not match the stored page');
        if (out.length >= _rebuildDiffCap) return out;
      }
    }
    return out;
  }

  /// The mime a blob's bytes announce.
  ///
  /// The `blobs` row carried one and the reclaim deleted it with the row, so on
  /// the way back it is read from the content. Only [blobIndex] — the Step 5
  /// backfill — ever consumes it, so an unrecognised type costs a generic
  /// label and nothing else; guessing wrong from a filename would cost more.
  ///
  /// Public because `save_picture.dart` asks the same question of bytes it is
  /// about to write out: an in-flow `![](sha256:…)` reference carries no mime
  /// of its own, and a second copy of these magic numbers is exactly the kind
  /// of duplication that has already let one grammar drift from another here.
  static String sniffMime(Uint8List b) {
    bool starts(List<int> magic, {int at = 0}) {
      if (b.length < at + magic.length) return false;
      for (var i = 0; i < magic.length; i++) {
        if (b[at + i] != magic[i]) return false;
      }
      return true;
    }

    if (starts([0x89, 0x50, 0x4e, 0x47])) return 'image/png';
    if (starts([0xff, 0xd8, 0xff])) return 'image/jpeg';
    if (starts([0x47, 0x49, 0x46, 0x38])) return 'image/gif';
    if (starts([0x52, 0x49, 0x46, 0x46]) &&
        starts([0x57, 0x45, 0x42, 0x50], at: 8)) {
      return 'image/webp';
    }
    if (starts([0x42, 0x4d])) return 'image/bmp';
    // Both byte orders: 'II' little-endian, 'MM' big-endian.
    if (starts([0x49, 0x49, 0x2a, 0x00]) || starts([0x4d, 0x4d, 0x00, 0x2a])) {
      return 'image/tiff';
    }
    if (starts([0x4f, 0x49, 0x53, 0x31])) return inkMimeType; // 'OIS1'
    return 'application/octet-stream';
  }

  static int _count(CommonDatabase db, String table) =>
      db.select('SELECT count(*) c FROM $table').first['c'] as int;

  /// How many blob files one background hash costs, matching
  /// `SyncRecorder._proveBatch`: big enough that isolate spawn is noise against
  /// the hashing, small enough that a batch of huge ink blobs cannot make the
  /// app feel stuck.
  static const int _hashBatch = 32;

  /// Read and SHA-256 each path off this isolate. Measured on the owner's
  /// Honours-4: re-hashing all 488 blobs is 2.8 s of CPU, and its worst single
  /// file — 1.8 MB of binary ink — is a 164 ms block that no per-file yield can
  /// divide. Null for anything unreadable, which matches no hash.
  static Future<List<String?>> _hashFiles(List<String> paths) =>
      offThread(() => [
            for (final path in paths)
              () {
                try {
                  return sha256Hex(File(path).readAsBytesSync());
                } catch (_) {
                  return null;
                }
              }()
          ]);

  /// A few hashes for the Advanced fold — never the whole list, which on a
  /// broken import is hundreds of lines.
  static String _fewHashes(List<String> h) =>
      h.isEmpty ? 'none' : '${h.length}: ${h.take(5).join(', ')}';

  /// A free `<base>.onotebook` directory in the workspace, for a notebook
  /// arriving as logs rather than as a container.
  String freeLogDirPath(String title) {
    var base = title.replaceAll(RegExp(r'[^\w\- ]'), '').trim();
    // stays-english: a name on disk, ASCII after the cleaning above
    if (base.isEmpty) base = 'Notebook';
    var dir = p.join(workspaceDir.path, '$base.onotebook');
    var i = 2;
    while (Directory(dir).existsSync()) {
      dir = p.join(workspaceDir.path, '$base-$i.onotebook');
      i++;
    }
    return dir;
  }

  /// A unique `<base>.onote` path in the workspace (suffixing `-2`, `-3`, … as
  /// needed). Shared by create and duplicate so both name files the same way.
  String _freeNotebookPath(String title) {
    var base = title.replaceAll(RegExp(r'[^\w\- ]'), '').trim();
    // stays-english: a name on disk, ASCII after the cleaning above
    if (base.isEmpty) base = 'Notebook';
    var file = p.join(workspaceDir.path, '$base.onote');
    var i = 2;
    while (File(file).existsSync()) {
      file = p.join(workspaceDir.path, '$base-$i.onote');
      i++;
    }
    return file;
  }

  /// Copy a notebook, contents and all. The container is byte-copied — pages,
  /// text and the derived history index travel exactly — and so are the two
  /// directories that hold content BESIDE the log rather than inside the
  /// container: `media/` (recordings) and `blobs/` (picture bytes, which from
  /// v0.17 Step 6 live only there). `ops/` deliberately does not travel: the
  /// logs are the history of the notebook they were written for and must not
  /// be inherited by a new id. The copy gets a fresh workspace id; its
  /// internal `notebook_id` metadata is rewritten so the two don't collide
  /// once sync lands.
  Future<NotebookRef> duplicateNotebook(String id, {String? title}) async {
    final src = notebooks.firstWhere((n) => n.id == id);
    final newTitle = title ?? _strings.defaultCopyName(src.title);
    // Settle any pending writes to the source before copying its bytes.
    final open = _open[id];
    if (open != null) open.execute('PRAGMA wal_checkpoint(TRUNCATE)');
    return adoptCopyAsNewNotebook(
        container: src.file, logDir: src.logDirPath, title: newTitle);
  }

  /// **A notebook file and the folder beside it, made into a new notebook**:
  /// a fresh id and name, its pictures and recordings copied, its history
  /// left behind. [duplicateNotebook] copies a notebook here this way, and
  /// opening a backup copies a dated copy this way.
  ///
  /// The source is only read. Nothing in [container] or [logDir] changes.
  Future<NotebookRef> adoptCopyAsNewNotebook(
      {required String container,
      required String logDir,
      required String title}) async {
    final newTitle = title;
    final src = (logDirPath: logDir);
    final dstPath = _freeNotebookPath(newTitle);
    await File(container).copy(dstPath);
    final newId0 = newId();
    final ref = NotebookRef(id: newId0, file: dstPath, title: newTitle);
    notebooks.add(ref);
    final db = openOnote(dstPath, notebookId: newId0, title: newTitle);
    // **Stamped back down to a notebook file.** Duplicating a MIGRATED notebook
    // byte-copies a container stamped [onoteWorkingCopyVersion] to an ordinary
    // `.onote` in the workspace — and `isOpenoteWorkingCopy` reads that stamp
    // straight out of the file header to decide whether a double-clicked file is
    // Openote's own cache. Left as it was, every duplicate of a migrated
    // notebook would be a v2 file that is not a cache, which breaks the one
    // invariant that test stands on and would make the copy refuse to open on a
    // build that predates v0.17.
    //
    // **Checkpointed straight away**, because `user_version` is a field in the
    // 100-byte file HEADER and in WAL mode a changed header sits in the `-wal`
    // until something folds it back in. `isOpenoteWorkingCopy` reads that header
    // directly, with nothing opened — so without this line a duplicate copied
    // onto a USB stick before the app next closed would still say v2 on disk,
    // and every build, old and new, would refuse the file.
    db.execute('PRAGMA user_version = $onoteFormatMajor;');
    db.execute('PRAGMA wal_checkpoint(TRUNCATE);');
    db.execute(
        "INSERT INTO notebook_meta(key,value) VALUES('notebook_id',?) "
        'ON CONFLICT(key) DO UPDATE SET value=excluded.value',
        [jsonEncode(newId0)]);
    db.execute(
        "INSERT INTO notebook_meta(key,value) VALUES('title',?) "
        'ON CONFLICT(key) DO UPDATE SET value=excluded.value',
        [jsonEncode(newTitle)]);
    _open[newId0] = db;
    // Videos are files beside the container, not rows inside it, so copying
    // the container alone would give you a duplicate whose recordings had
    // silently vanished. Only `media/` — the op logs belong to the notebook
    // they were written for and must not be inherited by a new id.
    final srcMedia = Directory(p.join(src.logDirPath, 'media'));
    if (srcMedia.existsSync()) {
      await _copyDirectory(
          srcMedia, Directory(p.join(ref.logDirPath, 'media')));
    }
    // Pictures are the same shape one step further out: from v0.17 Step 6 a
    // pasted image's bytes live ONLY in `blobs/` beside the log — the
    // container's `blobs` table is empty — so a duplicate made from the
    // container and `media/` alone rendered every picture blank, and for a
    // demoted notebook that is every picture it has. The duplicate's `logDir`
    // is null, so its `logDirPath` is the fresh `.onotebook` beside the new
    // container; [_copyDirectory] hash-verifies each file on the way in,
    // which matters more than usual because this is the copy's only copy from
    // birth. The source's `blobs/` is found through ITS `logDirPath`, which
    // is what makes the same line serve a shared or demoted source too.
    final srcBlobs = Directory(p.join(src.logDirPath, 'blobs'));
    if (srcBlobs.existsSync()) {
      await _copyDirectory(
          srcBlobs, Directory(p.join(ref.logDirPath, 'blobs')));
    }
    await _saveNow();
    return ref;
  }

  /// Page/section counts for the notebook manager, without opening the notebook
  /// in the UI. Cheap: two indexed COUNTs.
  ({int sections, int pages}) notebookCounts(String id) {
    try {
      final db = _db(id);
      int count(String kind) => db.select(
          'SELECT COUNT(*) AS c FROM nodes WHERE kind=? AND deleted_at IS NULL',
          [kind]).first['c'] as int;
      return (sections: count('section'), pages: count('page'));
    } catch (_) {
      return (sections: 0, pages: 0); // unreadable file — manager shows dashes
    }
  }

  Future<void> renameNotebook(String id, String title) async {
    final ref = notebooks.firstWhere((n) => n.id == id);
    ref.title = title;
    await _saveNow();
  }

  /// Move a notebook to the recycle bin (ORG-7). Closes its db handle but keeps
  /// the .onote file, so [restoreNotebook] brings it back untouched.
  Future<void> trashNotebook(String id) async {
    final i = notebooks.indexWhere((n) => n.id == id);
    if (i < 0) return;
    final ref = notebooks.removeAt(i);
    ref.deletedAt = nowMs();
    trashedNotebooks.add(ref);
    _open.remove(id)?.dispose();
    _decodedPages.remove(id);
    await _saveNow();
  }

  Future<void> restoreNotebook(String id) async {
    final i = trashedNotebooks.indexWhere((n) => n.id == id);
    if (i < 0) return;
    final ref = trashedNotebooks.removeAt(i);
    ref.deletedAt = null;
    notebooks.add(ref);
    await _saveNow();
  }

  /// Permanently delete a trashed notebook: its container AND its op logs.
  ///
  /// The log directory used to be left behind — purge deleted `ref.file` and
  /// nothing else — so every emptied notebook stranded its `.onotebook`
  /// (logs, and every blob it ever held) somewhere the app would never look
  /// again. On a synced notebook that is hundreds of megabytes of the user's
  /// cloud quota, permanently, with no way to find it except by hand.
  ///
  /// The one thing it must never do is delete a log directory another
  /// notebook still writes to: a device that joined a shared folder points
  /// its `logDir` there while keeping a private container, so two entries can
  /// legitimately name the same logs.
  ///
  /// **And "another notebook" includes another COMPUTER.** `_logDirIsShared`
  /// only ever asked this workspace, which cannot see the other device at all,
  /// so purging a folder-joined notebook deleted the shared `.onotebook`
  /// outright — the other machine's `<device>.oplog` and every blob in it —
  /// while leaving the shared `.onote` behind, because on a joined notebook
  /// `ref.file` names this device's PRIVATE copy in the workspace and the
  /// shared container was never a registry entry at all. Measured, and it is
  /// the on-disk state the report described: `G:\My Drive\Openote` held
  /// `Eric - Computing Science Honours.onote` (35.9 MB) with its `-wal` and
  /// `-shm` and **no `.onotebook`** — a dead container the setup screen then
  /// offered as a notebook to join. Exactly the wrong half of the pair was
  /// removed, and the half that survived was the one nobody could use.
  ///
  /// See [_mayDeleteLogDir] for the rule that replaced it, and note the sync
  /// dialog's leftovers panel already reasoned this way — it refuses to delete
  /// anything outside the workspace because "a leftover in a SHARED folder may
  /// be another device's notebook". Purge simply did not agree with it.
  ///
  /// **[scope] says how far the deletion reaches** — see [PurgeScope]. The
  /// default is the rule this method has always followed; the other two exist
  /// for a notebook that lives in a shared folder, where "delete" can mean
  /// either of two very different things and the person has to be the one who
  /// picks.
  Future<void> purgeNotebook(String id,
      {PurgeScope scope = PurgeScope.auto}) async {
    final i = trashedNotebooks.indexWhere((n) => n.id == id);
    if (i < 0) return;
    final ref = trashedNotebooks.removeAt(i);
    _open.remove(id)?.dispose();
    _decodedPages.remove(id);
    // "This computer only" must not reach a container that sits in the shared
    // folder (the layout of a notebook moved into Drive before v0.17): that
    // file is the notebook, not this machine's working copy of it.
    if (scope != PurgeScope.thisComputerOnly ||
        p.isWithin(workspaceDir.path, ref.file)) {
      _deleteContainerFiles(ref.file);
    }
    // The cache directory too, and unconditionally: it is named by THIS
    // notebook's id and nothing else can ever be in it, so a purge that left it
    // would strand a whole container the way purge used to strand `.onotebook`
    // directories. Harmless when the notebook was never migrated — there is
    // nothing there.
    try {
      final cache = cacheDirFor(id);
      if (cache.existsSync()) cache.deleteSync(recursive: true);
    } catch (_) {/* a lock or a permission must not fail the purge */}
    final deleteLogs = switch (scope) {
      PurgeScope.auto => _mayDeleteLogDir(ref),
      PurgeScope.thisComputerOnly => false,
      // The person said "everywhere", so other devices' logs in the folder do
      // not stop it. Another entry in THIS workspace using the same logs still
      // does: that is a second notebook of the user's own, not a copy of this.
      PurgeScope.everywhere => !_logDirIsShared(ref),
    };
    if (deleteLogs) {
      try {
        final logs = Directory(ref.logDirPath);
        if (logs.existsSync()) logs.deleteSync(recursive: true);
      } catch (_) {/* a lock or a permission must not fail the purge */}
      if (scope == PurgeScope.everywhere) _deleteSharedContainerBeside(ref);
    }
    await _saveNow();
  }

  /// The `.onote` that sits beside a shared `.onotebook` — the notebook's
  /// container as it was left in the folder — removed together with its
  /// `-wal` and `-shm`.
  ///
  /// Only on "delete everywhere", and only the pair's own file: leaving it
  /// would be the dead container that setup then offers to join (see
  /// [purgeNotebook]'s history). Skipped when it is this entry's own container,
  /// which has already gone.
  void _deleteSharedContainerBeside(NotebookRef ref) {
    const ext = '.onotebook';
    final logs = ref.logDirPath;
    if (!logs.endsWith(ext)) return;
    final beside = '${logs.substring(0, logs.length - ext.length)}.onote';
    if (p.equals(beside, ref.file)) return;
    _deleteContainerFiles(beside);
  }

  /// A container and the two files SQLite keeps beside it.
  ///
  /// Deleting the `.onote` alone strands its `-wal` and `-shm`, and they are
  /// not small: the real workspace held a 32 KB `-shm` and a 4.1 MB `-wal` for
  /// a notebook that no longer existed, and `findOrphanFiles` had to grow a
  /// case for them because nothing ever cleaned them up at the source. The
  /// `-wal` is the worse of the two — it holds committed pages that never made
  /// it into the main file, so a stranded one is real content in a file
  /// nothing will ever open again.
  static void _deleteContainerFiles(String container) {
    for (final path in [container, '$container-wal', '$container-shm']) {
      try {
        final f = File(path);
        if (f.existsSync()) f.deleteSync();
      } catch (_) {/* best-effort; the workspace entry is already gone */}
    }
  }

  /// Whether this device owns [ref]'s log directory outright, and may delete
  /// it.
  ///
  /// Two shapes are private to this machine and safe to remove:
  ///
  ///   * **inside the workspace** — [freeLogDirPath] puts a git-cloned
  ///     notebook's logs there, and a local notebook's logs are simply its
  ///     container's sibling; nothing else can be writing to them; and
  ///   * **a directory holding nobody's log but ours.** A log file is named
  ///     after the device that writes it and exactly one device ever appends
  ///     to it, so "every `*.oplog` under `ops/` is this installation's" means
  ///     there is no other machine's history in there to lose.
  ///
  /// Anything else means other machines write their own files into that
  /// directory and it is not ours to remove. Purging then means "take it off
  /// this computer" — which is what the user asked for, and all we can
  /// honestly deliver.
  ///
  /// **Amended for v0.17 Step 4.** The second rule used to be "the sibling of
  /// this notebook's own container", on the reasoning that a device which
  /// *moved* its notebook into Drive sent the container and the logs there
  /// together. Step 4 stops the container going, so that test now answers
  /// "someone else's" for every notebook this device shared itself — which
  /// would strand this machine's own `.onotebook` in Drive for ever, the exact
  /// leftover [purgeNotebook] was written to stop. Asking whose logs are in
  /// there is a stronger rule than the pairing was in any case: it also
  /// refuses when a second computer has joined a folder this device created,
  /// which the old rule got wrong in the dangerous direction.
  bool _mayDeleteLogDir(NotebookRef ref) {
    if (_logDirIsShared(ref)) return false;
    final logs = ref.logDirPath;
    if (p.isWithin(workspaceDir.path, logs)) return true;
    return _logsAreAllOurs(logs);
  }

  /// Whether every device log in [logDir] was written by this installation.
  ///
  /// A listing, never an open: this runs on a directory in someone's Drive and
  /// answering the question must not create a file there.
  ///
  /// An empty `ops/` is ours (there is nothing to lose). A workspace with no
  /// device id has never recorded anything, so any log it finds belongs to
  /// somebody else — and an unreadable directory is not one to start deleting
  /// from.
  bool _logsAreAllOurs(String logDir) {
    try {
      final ops = Directory(p.join(logDir, 'ops'));
      if (!ops.existsSync()) return true;
      final mine = getSetting(DeviceIdentity.settingsKey) as String?;
      for (final f in ops.listSync(followLinks: false).whereType<File>()) {
        if (p.extension(f.path) != '.oplog') continue;
        if (p.basenameWithoutExtension(f.path) != mine) return false;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Whether deleting [id] for good would leave a shared folder untouched.
  ///
  /// The confirmation dialog needs this BEFORE the click: "and all its pages
  /// will be removed for good" is a promise this cannot keep for a notebook
  /// joined from a folder, and saying so is the difference between a user who
  /// thinks their notes are gone everywhere and one who knows where they are.
  bool purgeKeepsSharedFolder(String id) {
    final ref = [...notebooks, ...trashedNotebooks]
        .where((n) => n.id == id)
        .firstOrNull;
    return ref != null && !_mayDeleteLogDir(ref);
  }

  /// Remove a live notebook and its files outright, bypassing the recycle bin.
  ///
  /// For a notebook that was never the user's — the half-built target of a
  /// cancelled or crashed import. The recycle-bin route is wrong for it twice
  /// over: it would offer to restore half a notebook, and `deleteNotebook`
  /// refuses the *last* notebook (there is always somewhere to be), so on a
  /// workspace with nothing else in it a cancelled import was silently kept.
  Future<void> discardNotebook(String id) async {
    final i = notebooks.indexWhere((n) => n.id == id);
    if (i < 0) return;
    trashedNotebooks.add(notebooks.removeAt(i));
    await purgeNotebook(id);
  }

  /// Does any OTHER registry entry (live or trashed) use this notebook's log
  /// directory? Shared logs belong to whoever is still using them.
  bool _logDirIsShared(NotebookRef ref) {
    final mine = ref.logDirPath;
    for (final n in [...notebooks, ...trashedNotebooks]) {
      if (n.id == ref.id) continue;
      if (p.equals(n.logDirPath, mine)) return true;
    }
    return false;
  }

  // ── Recycle-bin retention (ORG-7): auto-purge after N days ──────────────

  /// Deleted notebooks and nodes are permanently removed this long after they
  /// were trashed, so the recycle bin doesn't grow without bound.
  static const int recycleRetentionDays = 30;

  int _retentionCutoff() =>
      nowMs() - const Duration(days: recycleRetentionDays).inMilliseconds;

  /// Purge trashed notebooks past their retention window. Returns how many.
  ///
  /// [scopeFor] lets the caller decide how far each deletion reaches. Nobody
  /// is at the keyboard when the thirty days run out, so a notebook in a
  /// shared folder must never lose its files from the folder by the clock.
  Future<int> purgeExpiredNotebooks(
      {PurgeScope Function(NotebookRef)? scopeFor}) async {
    final cutoff = _retentionCutoff();
    final expired = trashedNotebooks
        .where((n) => (n.deletedAt ?? 0) < cutoff)
        .toList();
    for (final n in expired) {
      await purgeNotebook(n.id, scope: scopeFor?.call(n) ?? PurgeScope.auto);
    }
    return expired.length;
  }

  /// Purge soft-deleted nodes in [notebookId] past their retention window.
  void purgeExpiredNodes(String notebookId) {
    final db = _db(notebookId);
    db.execute(
        'DELETE FROM nodes WHERE deleted_at IS NOT NULL AND deleted_at < ?',
        [_retentionCutoff()]);
    // **There is no `page_versions` sweep here any more** (plan decision 1).
    // This used to be the other half of the hole [NotebookWriter.purgeNode]
    // closed — the table declared no foreign key onto `nodes`, so an expired
    // page's snapshots outlived it for good, measured at 1,002,020 leaked bytes
    // for one expired page of average size. `block_authors` declares the
    // `ON DELETE CASCADE` the old table never did and `recent_deletions`' cap of
    // ten is its own prune, so the leak is designed out rather than swept up.
    //
    // …and the same for the copy of the page that lives in memory. This method
    // evicted nothing at all, which is the same hole [purgeNode] had for its
    // subtree, only wider: it names no ids, so a page whose retention ran out
    // stayed in `_decodedPages` in full. Measured: read a page, trash it,
    // backdate it past the window, run this — `readPageShared` still returned
    // its blocks while `readPage` returned nothing. Nobody has to press
    // anything for that; this runs by itself at startup.
    //
    // The orphan predicate again rather than a list of ids, for the reason
    // above: the DELETE takes whole subtrees through the cascade and never
    // names what it took. Safe as an eviction rule because `page_mirror.page_id`
    // is `REFERENCES nodes(id)` with `foreign_keys=ON` — a cached page with no
    // `nodes` row has no stored JSON either, so the only thing it can be
    // holding is a dead page or the empty one [readPage] returns for a missing
    // row, and both are re-read for free.
    final cached = _decodedPages[notebookId];
    if (cached == null || cached.isEmpty) return;
    final live = {
      for (final r in db.select('SELECT id FROM nodes')) r['id'] as String
    };
    cached.removeWhere((id, _) => !live.contains(id));
  }

  // ── Tree nodes ─────────────────────────────────────────────────────────

  List<TreeNode> loadNodes(String notebookId) =>
      _writer(notebookId).loadNodes();

  TreeNode upsertNode(String notebookId, TreeNode n) =>
      _writer(notebookId).upsertNode(n);

  /// Does this container hold a row for [nodeId] — deleted or not?
  ///
  /// Deliberately NOT `loadNodes().any(...)`: that returns only live nodes,
  /// and the question every caller here is actually asking is "will a foreign
  /// key onto `nodes(id)` be satisfied", which a soft-deleted row satisfies
  /// perfectly well. Used by the sync pull to decide whether a page it is
  /// about to mirror has somewhere to hang; see `_syncPullLocked`.
  bool hasNode(String notebookId, String nodeId) =>
      _db(notebookId).select('SELECT 1 FROM nodes WHERE id=?', [nodeId]).isNotEmpty;

  /// Every node this container holds a row for, deleted or not: [hasNode] for
  /// all of them at once. What is not here has been deleted permanently.
  Set<String> nodeIdsIn(String notebookId) => {
        for (final r in _db(notebookId).select('SELECT id FROM nodes'))
          r['id'] as String
      };

  List<String> _descendants(CommonDatabase db, String id) {
    final out = <String>[id];
    final queue = [id];
    while (queue.isNotEmpty) {
      final cur = queue.removeLast();
      for (final r in db.select('SELECT id FROM nodes WHERE parent_id=?', [cur])) {
        final cid = r['id'] as String;
        out.add(cid);
        queue.add(cid);
      }
    }
    return out;
  }

  /// Soft-delete a node and everything under it (ORG-7 recycle bin).
  ///
  /// **[at] exists so the container and the log can agree.** They used to take
  /// two independent `nowMs()` readings for one deletion — this one, and
  /// `SyncRecorder.nodeDeleted`'s `at ?? nowMs()` — so whenever the pair
  /// straddled a millisecond boundary the notebook and its history recorded
  /// different deletion times. Nothing compared them until
  /// [rebuildContainerFromLog] did, and then the rebuild refused, at random, on
  /// any notebook with something in its recycle bin. It also meant the thirty-
  /// day retention promise was measured from a different instant on each side,
  /// and that a delete folded in from another device was stamped with THIS
  /// device's clock rather than the one the log recorded.
  void softDeleteNode(String notebookId, String nodeId, {int? at}) {
    final db = _db(notebookId);
    final ts = at ?? nowMs();
    for (final id in _descendants(db, nodeId)) {
      db.execute(
          'UPDATE nodes SET deleted_at=? WHERE id=? AND deleted_at IS NULL',
          [ts, id]);
    }
  }

  /// Restore a node, its descendants, and its ancestors (so it reattaches).
  ///
  /// Returns every id that was in the recycle bin and is not now, so the log
  /// can say the same (S6): a restore recorded for [nodeId] alone left an
  /// ancestor or a separately deleted page deleted on every other device.
  List<String> restoreNode(String notebookId, String nodeId) {
    final db = _db(notebookId);
    final restored = <String>[];
    void restore(String id) {
      final was = db
          .select('SELECT deleted_at FROM nodes WHERE id=?', [id])
          .firstOrNull?['deleted_at'];
      if (was == null) return;
      db.execute('UPDATE nodes SET deleted_at=NULL WHERE id=?', [id]);
      restored.add(id);
    }

    for (final id in _descendants(db, nodeId)) {
      restore(id);
    }
    var parent = db
        .select('SELECT parent_id FROM nodes WHERE id=?', [nodeId])
        .firstOrNull?['parent_id'] as String?;
    while (parent != null) {
      restore(parent);
      parent = db
          .select('SELECT parent_id FROM nodes WHERE id=?', [parent])
          .firstOrNull?['parent_id'] as String?;
    }
    return restored;
  }

  /// Every node in the recycle bin, with the instant it went in.
  Map<String, int> deletedNodeStamps(String notebookId) => {
        for (final r in _db(notebookId)
            .select('SELECT id, deleted_at FROM nodes WHERE deleted_at IS NOT NULL'))
          r['id'] as String: r['deleted_at'] as int
      };

  /// Take exactly these rows out of the recycle bin: no subtree, no
  /// ancestors. For the sync pull, which knows node by node what the log says.
  void restoreRows(String notebookId, Iterable<String> ids) {
    final db = _db(notebookId);
    for (final id in ids) {
      db.execute('UPDATE nodes SET deleted_at=NULL WHERE id=?', [id]);
    }
  }

  /// [n] written as a node in the recycle bin since [deletedAt]: a node the
  /// log says is deleted, which a live child still hangs from (#67). A row
  /// already in the bin keeps its own instant; a live row goes in at once,
  /// in this same statement, so it is never shown live in between.
  void upsertDeletedNode(String notebookId, TreeNode n, int deletedAt) {
    upsertNode(notebookId, n);
    _db(notebookId).execute(
        'UPDATE nodes SET deleted_at=? WHERE id=? AND deleted_at IS NULL',
        [deletedAt, n.id]);
  }

  /// [nodeId] and every node under it, as this container holds them.
  List<String> subtreeIds(String notebookId, String nodeId) =>
      hasNode(notebookId, nodeId) ? _descendants(_db(notebookId), nodeId) : const [];

  /// The node's row, deleted or not, or null.
  ({TreeNode node, int? deletedAt})? nodeRow(String notebookId, String nodeId) {
    final r = _db(notebookId).select(
        'SELECT id, kind, parent_id, title, position, color, icon, divider, level, '
        'created_at, deleted_at FROM nodes WHERE id=?',
        [nodeId]).firstOrNull;
    if (r == null) return null;
    final kind = nodeKindFromWire(r['kind'] as String);
    if (kind == null) return null;
    return (
      node: TreeNode(
        id: r['id'] as String,
        kind: kind,
        parentId: r['parent_id'] as String?,
        title: r['title'] as String? ?? '',
        position: r['position'] as String? ?? '',
        color: r['color'] as String?,
        icon: r['icon'] as String?,
        divider: r['divider'] as String?,
        level: (r['level'] as int?) ?? 0,
        createdAt: r['created_at'] as int?,
      ),
      deletedAt: r['deleted_at'] as int?,
    );
  }

  /// Permanently delete a node and its subtree. The FK cascade clears
  /// `page_mirror`, `blob_refs` and `block_authors`; [NotebookWriter.purgeNode]
  /// is still the funnel rather than here because the import writer calls it
  /// directly, from its own isolate.
  List<String> purgeNode(String notebookId, String nodeId) {
    // A purged page must not survive in the decoded cache: a page recreated
    // later under the same id (a restore, a sync replay) would read as its
    // dead predecessor.
    //
    // **Every id the purge took, not just the one we named.** `nodes.parent_id`
    // is `REFERENCES nodes(id) ON DELETE CASCADE`, so purging a SECTION deletes
    // its pages' rows without those page ids passing through here — and the
    // recycle bin purges sections, which is the common case rather than the
    // rare one. Evicting only [nodeId] left every page inside it cached:
    // measured, purging a section and then asking `readPageShared` for a page
    // that had been inside it returned that page's pre-purge blocks, while
    // `readPage` — the same page, straight from SQLite — correctly returned
    // nothing. Recreate the id from a device that never saw the purge
    // (`Materializer` handles `nodePurge` with a bare `nodes.remove` and keeps
    // no tombstone) and the new page reads as the dead one. This is the same
    // cascade blind spot 1be2d28 closed for `page_versions`, through the same
    // `_subtree` walk — which [NotebookWriter.purgeNode] now returns rather
    // than have a second one written here.
    final purged = _writer(notebookId).purgeNode(nodeId);
    final cached = _decodedPages[notebookId];
    if (cached != null) {
      for (final id in purged) {
        cached.remove(id);
      }
    }
    return purged;
  }

  /// What the recycle bin lists: each thing the person deleted, once.
  ///
  /// Deleting a section stamps its pages (and a group's sections) with the same
  /// instant as the section itself, so they are LEFT OUT here when their parent
  /// went in at that same moment: the bin shows the section, and restoring it
  /// brings the pages back with it ([restoreNode] walks the subtree). A page
  /// deleted on its own EARLIER keeps its own, older stamp, so it still has its
  /// own row; and a page whose section has been restored (by restoring just
  /// that page's neighbour) is shown again, because its parent is no longer
  /// deleted.
  List<({String id, String kind, String title, int deletedAt})> loadDeletedNodes(
      String notebookId) {
    final rows = _db(notebookId).select(
        'SELECT n.id AS id, n.kind AS kind, n.title AS title, '
        'n.deleted_at AS deleted_at FROM nodes n '
        'LEFT JOIN nodes p ON p.id = n.parent_id '
        'WHERE n.deleted_at IS NOT NULL '
        'AND NOT (p.deleted_at IS NOT NULL AND p.deleted_at = n.deleted_at) '
        'ORDER BY n.deleted_at DESC');
    return [
      for (final r in rows)
        (
          id: r['id'] as String,
          kind: r['kind'] as String,
          title: r['title'] as String,
          deletedAt: r['deleted_at'] as int,
        )
    ];
  }

  // ── Version history ────────────────────────────────────────────────────
  //
  // **`page_versions` is gone, and with it `maybeSnapshotVersion`,
  // `listVersions` and `versionJson`** (v0.17 plan, decision 1). The table
  // stored up to thirty complete copies of every page and was bounded by how
  // long a notebook had been edited, i.e. by nothing — `database.dart` records
  // 9,840 snapshots in a 322 MB container as the worst shape the owner's
  // 328-page notebook could reach. What replaces it is below, and the plain
  // statement of what a person loses is in the plan's Step 8a: they can see who
  // last changed each thing on a page and get back the last ten notable
  // deletions; they cannot wind a page back to how it looked at 09:40.
  //
  // Removing the READS as well as the writes is deliberate rather than tidy.
  // The schema no longer creates the table, so a read left behind would throw on
  // every notebook made from here on — which is exactly the "left pointing at a
  // table that is gone" the plan warns about. Rows already on disk are inert
  // until `demoteContainerToCache` drops them.

  // ── Simplified version history (v0.17 plan, Step 8a) ──────────────────
  //
  // Two thin delegates, and deliberately nothing more. All the behaviour is in
  // `history_store.dart` and `model/history.dart`; this class owns the one
  // thing they cannot reach, which is the container handle.

  /// The derived attribution index and ten-deep deletion list, read back out of
  /// [notebookId]'s container.
  NotebookHistory loadHistory(String notebookId) =>
      HistoryStore(_db(notebookId)).load();

  /// Persist whatever [history] has folded since its last flush. Returns rows
  /// touched — one per op the save was already recording, which is the "this
  /// is free" claim made countable.
  int flushHistory(String notebookId, NotebookHistory history) =>
      HistoryStore(_db(notebookId)).flush(history);

  /// Distinct pages that link to [pageId] (backlinks, TEXT-8).
  List<String> backlinkPageIds(String notebookId, String pageId) {
    final rows = _db(notebookId).select(
        'SELECT DISTINCT src_page_id FROM refs '
        'WHERE dst_page_id=? AND src_page_id<>?',
        [pageId, pageId]);
    return [for (final r in rows) r['src_page_id'] as String];
  }

  // ── Page content (mirror-write mode, spec §4) ──────────────────────────

  /// How many times a page has been read and decoded out of SQLite — cache
  /// misses, in effect, since [readPageShared] only lands here when it has
  /// nothing cached. For tests that assert caching by COUNT: the wall-clock
  /// versions measured how busy the CI runner was, not whether the cache
  /// worked, and failed on loaded macOS/Linux runners while the cache was
  /// doing its job perfectly.
  static int debugPageDecodes = 0;

  PageData readPage(String notebookId, String pageId) {
    final data = readPageStored(notebookId, pageId);
    // **Ink comes back out of its blob here.** Every consumer above this line —
    // the painter, the eraser, lasso, drag, resize, the three exporters —
    // keeps seeing the stroke list it has always seen. Only what is written to
    // disk changed, which is where the 63 MB was.
    //
    // A page with no ink pays nothing: `workingAll` returns the same list
    // object when it changed nothing.
    return PageData(
      InkStorage.workingAll(data.blocks, (h) => getBlob(notebookId, h)),
      data.props,
      stored: data.blocks,
    );
  }

  /// The page exactly as stored: ink still in its blob, one block for each
  /// group or source of loose strokes. This is the shape the history records,
  /// so a comparison with the history, and a change planned from it, work on
  /// this. Everything else wants [readPage].
  PageData readPageStored(String notebookId, String pageId) {
    debugPageDecodes++;
    final rows = _db(notebookId)
        .select('SELECT json FROM page_mirror WHERE page_id=?', [pageId]);
    if (rows.isEmpty) return PageData([], PageProps());
    return _decodePage(rows.first['json'] as String);
  }

  static PageData _decodePage(String json) {
    final j = jsonDecode(json) as Map<String, dynamic>;
    return PageData(
      [
        for (final b in (j['blocks'] as List? ?? const []))
          Block.fromJson((b as Map).cast<String, dynamic>())
      ],
      PageProps.fromJson((j['page'] as Map?)?.cast<String, dynamic>()),
    );
  }

  // ── Read-only page access for the summary surfaces ────────────────────
  //
  // The tags rollup, the planner's agenda and the flashcard deck all derive
  // from "every tagged line in the notebook". Deriving that by decoding every
  // page's JSON on the UI thread is what made opening the study tab on a big
  // imported notebook a multi-second freeze — reported directly: "opening the
  // tab is very slow… there has to be a more efficient way".
  //
  // Two layers fix it without introducing a maintained index that could
  // drift (the reasoning at `allTags` still holds — one source of truth):
  //
  //  1. **A SQL prefilter.** Tags live in block content as a `"tags"` key, so
  //     `json LIKE '%"tags":%'` finds every page that could possibly matter —
  //     inside SQLite, in C, without decoding anything. False positives (a
  //     page whose *text* contains the literal string) merely get decoded and
  //     contribute nothing; false negatives are impossible because
  //     `NoteTag.writeInto` writes exactly that key. Most pages carry no tags,
  //     so this alone cuts the work by an order of magnitude.
  //  2. **A decoded-page cache**, invalidated per page on write. `docRevision`
  //     bumps on ANY page save, so the callers' own memos rebuild from scratch
  //     after every keystroke-debounce — with this cache a rebuild re-decodes
  //     only the pages that actually changed.

  final Map<String, Map<String, PageData>> _decodedPages = {};
  static const _decodedPagesMax = 600;

  /// [readPage], through the cache. **The result is shared and must be
  /// treated as read-only** — mutating a block from it would corrupt what
  /// every later caller sees. Editors go through [readPage], which hands out
  /// fresh objects.
  /// How many times a caller has asked for a page through the shared cache.
  ///
  /// Distinct from [debugPageDecodes], and the distinction is the whole point.
  /// That one counts cache MISSES at this layer, so it answers "did we hit
  /// SQLite?" — which a small fixture never does twice however broken the
  /// callers are. This one counts the ASK, which is what the per-keystroke
  /// caches upstream (deck counts, the tag rollup, the planner agenda) exist to
  /// avoid making at all: each of them walks every page in the notebook, and a
  /// cache that stopped holding would show up here as hundreds of reads and in
  /// `debugPageDecodes` as zero.
  ///
  /// Found by writing the assertion the other way round first: a test that
  /// required the decode counter to MOVE when a deck was invalidated failed,
  /// which is what exposed the zero it was pairing with as vacuous.
  static int debugSharedPageReads = 0;

  PageData readPageShared(String notebookId, String pageId) {
    debugSharedPageReads++;
    final perNb = _decodedPages.putIfAbsent(notebookId, () => {});
    final hit = perNb[pageId];
    if (hit != null) return hit;
    if (perNb.length >= _decodedPagesMax) perNb.clear();
    return perNb[pageId] = readPage(notebookId, pageId);
  }

  /// **What each page's stored content can hold, found once and remembered.**
  ///
  /// The questions "which pages have tags / cards / tables / old ink" each used
  /// to be a text search over the stored content of every page, asked again by
  /// every screen that wanted the answer: opening a notebook ran several of
  /// them one after the other, and the study badge ran one on every page
  /// switch. On a notebook with a lot of ink that is the largest cost of
  /// opening it and of moving about in it.
  ///
  /// Now one pass answers all five questions for a page, and the answer is
  /// kept with the page's `mirror_rev` and `updated_at`, which both change with
  /// every write of it. A later ask searches only the pages whose pair has
  /// moved. The memory belongs to the open database handle, so a rebuilt or
  /// reopened container starts from nothing. Like the searches it replaces this
  /// can over-collect and cannot miss: each flag is the same text test.
  List<String> _pagesWith(String notebookId, _PageFeature feature) {
    final db = _db(notebookId);
    final known = _pageFeatures[db] ??= {};
    final bit = 1 << feature.index;
    // Pages not yet tested for this feature, or written since they were.
    final stale = <String, (int, int)>{};
    final live = <String>{};
    final asked = _pageFeaturesAsked[db] ?? 0;
    if (asked & bit == 0) {
      // The first ask for this question: one pass that reads each page once
      // and answers both "what version is it" and the question, instead of
      // two. What was remembered about other questions is kept for a page
      // whose version has not moved.
      _pageFeaturesAsked[db] = asked | bit;
      for (final r in db.select(feature.firstSql)) {
        final id = r['page_id'] as String;
        live.add(id);
        final rev = r['mirror_rev'] as int, at = r['updated_at'] as int;
        final k = known[id];
        final same = k != null && k.rev == rev && k.at == at;
        final hit = (r['hit'] as int) != 0;
        known[id] = (
          rev: rev,
          at: at,
          tested: (same ? k.tested : 0) | bit,
          flags: ((same ? k.flags : 0) & ~bit) | (hit ? bit : 0)
        );
      }
    } else {
      final rows = db
          .select('SELECT page_id, mirror_rev, updated_at FROM page_mirror');
      for (final r in rows) {
        final id = r['page_id'] as String;
        live.add(id);
        final rev = r['mirror_rev'] as int, at = r['updated_at'] as int;
        var k = known[id];
        if (k == null || k.rev != rev || k.at != at) {
          k = known[id] = (rev: rev, at: at, tested: 0, flags: 0);
        }
        if (k.tested & bit == 0) stale[id] = (rev, at);
      }
    }
    known.removeWhere((id, _) => !live.contains(id));
    if (stale.isNotEmpty) {
      // Most pages stale (the first ask, or after a big import): one pass over
      // everything is cheaper than one search per page.
      final all = stale.length * 4 >= live.length;
      final ps = db.prepare(
          '${feature.sql}${all ? '' : ' WHERE page_id = ?'}');
      try {
        void note(Row r) {
          final id = r['page_id'] as String;
          final k = known[id];
          if (k == null || !stale.containsKey(id)) return;
          known[id] = (
            rev: k.rev,
            at: k.at,
            tested: k.tested | bit,
            flags: (r['hit'] as int) != 0 ? k.flags | bit : k.flags & ~bit
          );
        }

        if (all) {
          for (final r in ps.select(const [])) {
            note(r);
          }
        } else {
          for (final id in stale.keys) {
            for (final r in ps.select([id])) {
              note(r);
            }
          }
        }
      } finally {
        ps.dispose();
      }
    }
    return [
      for (final e in known.entries)
        if (e.value.flags & bit != 0) e.key
    ];
  }

  final Expando<int> _pageFeaturesAsked = Expando('pageFeaturesAsked');
  final Map<String, Future<void>> _warmingPageFeatures = {};

  static final int _allPageFeatureBits = (1 << _PageFeature.values.length) - 1;

  /// Whether the five page questions have already been answered for
  /// [notebookId], so asking one costs a look at the page versions and no
  /// more. False until [warmPageFeatures] has finished or each has been asked
  /// once. Always true where there is no disk to read behind the UI.
  bool pageFeaturesReady(String notebookId) {
    if (!workspaceIsOnDisk) return true;
    final db = _open[notebookId];
    return db != null && (_pageFeaturesAsked[db] ?? 0) == _allPageFeatureBits;
  }

  /// Answers all five page questions for every page of [notebookId] on another
  /// thread, and remembers them the way [_pagesWith] does. The first ask of a
  /// big notebook reads every page, which took over a second with long
  /// handwriting pages and held the window still; this moves that wait out of
  /// the frame. Nothing is guessed: until it lands the questions are simply
  /// not answered, and a page written meanwhile is found stale by its version
  /// and asked again.
  Future<void> warmPageFeatures(String notebookId) {
    if (pageFeaturesReady(notebookId)) return Future.value();
    return _warmingPageFeatures[notebookId] ??= _warmPageFeatures(notebookId)
        .whenComplete(() {
      _warmingPageFeatures.remove(notebookId);
    });
  }

  Future<void> _warmPageFeatures(String notebookId) async {
    final CommonDatabase db;
    final String file;
    try {
      db = _db(notebookId);
      file = notebooks.firstWhere((n) => n.id == notebookId).file;
    } catch (_) {
      return;
    }
    final List<(String, int, int, int)> rows;
    try {
      rows = Platform.environment.containsKey('FLUTTER_TEST')
          ? scanPageFeatures(file)
          : await offThread(() => scanPageFeatures(file));
    } catch (_) {
      return;
    }
    // The notebook was closed or reopened while that ran: that handle's
    // memory is gone with it.
    if (!identical(_open[notebookId], db)) return;
    final known = _pageFeatures[db] ??= {};
    final live = <String>{};
    for (final (id, rev, at, flags) in rows) {
      live.add(id);
      final k = known[id];
      if (k == null) {
        known[id] =
            (rev: rev, at: at, tested: _allPageFeatureBits, flags: flags);
      } else if (k.rev == rev && k.at == at) {
        known[id] =
            (rev: rev, at: at, tested: _allPageFeatureBits, flags: flags);
      }
      // else written since the scan began: its own version will say so.
    }
    known.removeWhere((id, _) => !live.contains(id));
    _pageFeaturesAsked[db] = _allPageFeatureBits;
  }


  final Expando<
      Map<String, ({int rev, int at, int tested, int flags})>> _pageFeatures =
      Expando('pageFeatures');

  /// Ids of pages whose stored JSON can contain tags, cheaply.
  List<String> pageIdsWithTags(String notebookId) =>
      _pagesWith(notebookId, _PageFeature.tags);

  /// Pages that still hold their handwriting as inline JSON stroke arrays.
  ///
  /// A SQL prefilter, for the reason spelled out above [pageIdsWithTags]:
  /// decoding all 328 pages of a real notebook to discover that 215 have no ink
  /// is most of the work for none of the win. `"strokes":[{` is deliberately
  /// narrower than `"strokes"` — it excludes an empty array and excludes an
  /// already-converted page, so the conversion is re-runnable and a second run
  /// finds nothing.
  /// Pages holding a table BLOCK — the shape a table had before it could
  /// live inside a paragraph.
  ///
  /// A string scan of the page mirror, exactly like [pageIdsWithInlineInk] and
  /// for the same reason: materialising three hundred pages to discover that
  /// two of them have a table is most of the work for none of the answer.
  /// `Block.toJson` writes the type as exactly `"type":"table"`.
  List<String> pageIdsWithTableBlocks(String notebookId) =>
      _pagesWith(notebookId, _PageFeature.tableBlock);

  /// Ids of pages that can hold a **card**, cheaply: a tagged line, a card
  /// inside a paragraph (an atom of type `card`), or a card block of its own.
  /// (A card written the old one-line way is not one: it is converted, not
  /// read, so it is looked for by [pageIdsWithLegacyCardLines] instead.)
  ///
  /// Wider than [pageIdsWithTags] on purpose. The deck used to ask only for
  /// tags, so a closed page whose only cards were written some other way was
  /// missing from study until it was opened. Like the tag filter this can only
  /// over-collect (a page whose text happens to contain one of these strings is
  /// decoded and contributes nothing); it cannot miss a card, because each
  /// form writes exactly one of these strings.
  List<String> pageIdsWithCards(String notebookId) =>
      _pagesWith(notebookId, _PageFeature.card);


  /// Pages that can hold a card written the old way (`?[front](back)`): a
  /// string scan of the page mirror, like [pageIdsWithTableBlocks]. It can only
  /// over-collect (a page that merely mentions `?[`); the upgrade then looks
  /// at each and changes only a line it can prove.
  ///
  /// Also every page with a card box (`"type":"flashcard"`), which becomes a
  /// text box holding the card.
  List<String> pageIdsWithLegacyCardLines(String notebookId) =>
      _pagesWith(notebookId, _PageFeature.legacyCard);

  /// Which pages show each stored file, from the container's `blob_refs`.
  ///
  /// For *Largest files*, which only reads. `blob_refs` is a projection, so a
  /// file missing here is not proof that nothing shows it; see
  /// `store/largest_files.dart`.
  Map<String, Set<String>> blobOwners(String notebookId) {
    final out = <String, Set<String>>{};
    for (final r in _db(notebookId).select('SELECT page_id, hash FROM blob_refs')) {
      final hash = (r['hash'] as String).replaceFirst('sha256:', '');
      (out[hash] ??= <String>{}).add(r['page_id'] as String);
    }
    return out;
  }

  /// The notebook's tree as *Largest files* needs it: ids, titles, and whether
  /// each is in the recycle bin.
  Map<String, SpaceNode> spaceNodes(String notebookId) => {
        for (final r in _db(notebookId)
            .select('SELECT id, kind, parent_id, title, deleted_at FROM nodes'))
          r['id'] as String: SpaceNode(
              id: r['id'] as String,
              kind: r['kind'] as String,
              title: r['title'] as String,
              parentId: r['parent_id'] as String?,
              deleted: r['deleted_at'] != null)
      };

  List<String> pageIdsWithInlineInk(String notebookId) =>
      _pagesWith(notebookId, _PageFeature.inlineInk);

  /// Every block id in [notebookId], from the raw JSON, without decoding it.
  ///
  /// `jsonEncode` writes a block's identity as exactly `"id":"<uuid>"`, so a
  /// string scan recovers all of them at a fraction of the cost of
  /// materialising every page. It can also pick up a lookalike from note
  /// *text* — accepted, because the one consumer (card-state pruning) treats
  /// membership as "do not prune", where an extra id is harmless and a missing
  /// one destroys review history.
  ///
  /// With [onPages], only the blocks of those pages. Card-state pruning passes
  /// the live, unlocked pages the deck is actually built from: a locked or
  /// binned page's cards are not in the deck, so counting its blocks as "ours"
  /// made grading on another page prune that page's whole review history (#68).
  Set<String> allBlockIds(String notebookId, {Set<String>? onPages}) {
    final out = <String>{};
    for (final r
        in _db(notebookId).select('SELECT page_id, json FROM page_mirror')) {
      if (onPages != null && !onPages.contains(r['page_id'] as String)) continue;
      for (final m in _blockIdRe.allMatches(r['json'] as String)) {
        out.add(m.group(1)!);
      }
    }
    return out;
  }

  static final _blockIdRe = RegExp(r'"id":"([0-9a-f-]{36})"');

  /// Every scrap of page content this container holds, as raw JSON text.
  ///
  /// For the video sweep, which has to answer "does anything anywhere still
  /// name this file?" and where a missed reference deletes a lecture. Three
  /// deliberate choices, each of which is a way the obvious query would be
  /// wrong:
  ///
  ///  * **No `deleted_at` filter.** A page in the recycle bin keeps its
  ///    `page_mirror` row untouched — only `nodes.deleted_at` is stamped — and
  ///    it can be restored for thirty days. The usual
  ///    `WHERE deleted_at IS NULL` would hide precisely the pages whose videos
  ///    look unused, which is the deleted-page-comes-back-empty shape.
  ///  * **No `page_versions` any more, and that is a reduction in pinning
  ///    rather than a hole.** This used to yield up to thirty autosnapshots per
  ///    page as well, so a video removed from a page this morning was still
  ///    named by every snapshot taken before that — for ever, on a single-device
  ///    notebook, because a snapshot is only evicted when thirty newer ones of
  ///    the *same* page exist. Plan decision 1 dropped the table and put
  ///    `recent_deletions`' ten-deep list in its place as an explicit, bounded
  ///    garbage-collection root: [MediaGc] reads its `pins` column, so a video
  ///    in the last ten notable deletions is still safe and one that has fallen
  ///    off the end becomes reclaimable after `kVideoReclaimMinimumAge` — which
  ///    is what that constant was written to be.
  ///  * **Raw text, not decoded pages.** Decoding asks the schema's question;
  ///    the sweep needs the bytes' question. It is also what keeps this from
  ///    materialising a notebook's worth of `Block` objects to look for one
  ///    string.
  ///
  /// Lazy: the caller stops as soon as every candidate has been accounted for.
  Iterable<String> everyStoredPageText(String notebookId) sync* {
    final db = _db(notebookId);
    for (final r in db.select('SELECT json FROM page_mirror')) {
      yield r['json'] as String;
    }
  }

  /// Run [fn] in ONE transaction on [notebookId]'s database. [writePage] uses
  /// savepoints so it nests; imports batch hundreds of page writes into a
  /// single commit instead of paying per-page transaction overhead.
  T runInTransaction<T>(String notebookId, T Function() fn) =>
      _writer(notebookId).runInTransaction(fn);

  void writePage(
      String notebookId, String pageId, List<Block> blocks, PageProps props) {
    // The write is the single funnel every page change goes through — saves,
    // imports, sync pulls, restores — so evicting here is what makes the
    // shared decoded-page cache above trustworthy.
    _decodedPages[notebookId]?.remove(pageId);
    _writer(notebookId).writePage(pageId, blocks, props);
  }

  // ── Blobs (content-addressed) ──────────────────────────────────────────

  /// Where this notebook's blob **bytes** live: `<log dir>/blobs/<sha256>`.
  ///
  /// Built per call rather than cached, for the same reason [_writer] is: the
  /// answer moves under us. `moveNotebookTo` and `adoptLogDirectory` both
  /// rewrite [NotebookRef.logDir], and a cached store would go on writing
  /// pictures into the folder the notebook used to be in.
  OpLogStore _blobStore(String notebookId) {
    final nb = notebooks.firstWhere((n) => n.id == notebookId);
    return OpLogStore.forNotebook(nb.file, logDir: nb.logDir);
  }

  /// Store bytes and return their content hash. **The container is not
  /// touched** (v0.17 Step 6).
  ///
  /// The hash is derived from the bytes, never taken on trust, because that is
  /// the whole of content-addressing: the same picture must produce the same
  /// filename on every device, which is what lets blobs skip merging.
  ///
  /// Deliberately not routed through the op-log recorder. The recorder writes
  /// the same file (idempotently) *and* records the `blob.put` op, but
  /// `AppState._recorderFor` can legitimately return null — a log that would
  /// not open, logging switched off in a test — and after Step 6 that would
  /// mean bytes landing nowhere at all. The op can be missed and recovered; the
  /// bytes cannot.
  String putBlob(String notebookId, Uint8List bytes, String mime) {
    final hash = sha256Hex(bytes);
    _blobStore(notebookId).writeBlob(hash, bytes);
    return hash;
  }

  /// Write a blob the way builds before v0.17 Step 6 did: into the container's
  /// `blobs` table, and nowhere else.
  ///
  /// **The only way left to construct the state every existing notebook is
  /// actually in**, which is the state Step 6's read path exists for — Step 5
  /// measured 378 of 488 blobs on the owner's own notebooks with bytes here and
  /// no file. [putBlob] cannot build it any more, so without this the backfill,
  /// the repair and the read-through fallback would all be tested only against
  /// notebooks that never had the problem.
  ///
  /// Test-only, and deliberately so: nothing that ships may put bytes back into
  /// the container. (Step 7's `refillContainerBlobs` inverse will need this
  /// same statement, and this is where it starts.)
  @visibleForTesting
  String putContainerBlobForTest(
      String notebookId, Uint8List bytes, String mime) {
    final hash = sha256Hex(bytes);
    _db(notebookId).execute(
        'INSERT OR IGNORE INTO blobs(hash,bytes,mime,size,created_at) '
        'VALUES(?,?,?,?,?)',
        [hash, bytes, mime, bytes.length, nowMs()]);
    return hash;
  }

  /// Bytes of a blob: `blobs/` first, the container's legacy `blobs` table
  /// second (v0.17 Step 6).
  ///
  /// **The fallback is the whole point of shipping Step 6 before Step 7.** Step
  /// 5 measured 378 of 488 blobs missing from `blobs/` on the owner's own
  /// notebooks; they are backfilled in the background on first open, so for the
  /// first few seconds of every upgraded notebook's life a read that finds no
  /// file is *normal* and the bytes are still in the container. Reading
  /// file-only would blank those pictures for the duration of the backfill;
  /// reading table-first would leave the file path untested in the field, which
  /// is exactly what this step exists to test.
  ///
  /// **Every fallback is recorded**, because Step 7 empties the table: a hash
  /// in [blobsServedFromContainer] is a picture that would come up blank the
  /// day that happens, and a migration must refuse while any remain. Silence
  /// here is the failure mode a spike already reproduced — `MIGRATION COMPLETE`
  /// over 193 destroyed image blocks.
  ///
  /// **Not verified on read — except for hashes on the held register.**
  /// Re-hashing costs 2.8 s across a real notebook's 488 blobs, which cannot
  /// be paid per repaint. `SyncRecorder.proveBlobs` (Step 5) is the verifier
  /// and it runs at every open; the sync pull checks each blob file that was
  /// present when its op folded, and puts every one it could NOT vouch for —
  /// not arrived yet, or holding the wrong bytes — on [holdBlobUntilVerified]'s
  /// register. A held hash is the one case this method re-hashes: once, here,
  /// before the file is first served, which is what covers the
  /// documented-normal log-before-picture ordering where the file lands
  /// AFTER its op has folded and no later pull would ever name it again.
  Uint8List? getBlob(String notebookId, String hash) {
    final bare = hash.replaceFirst('sha256:', '');
    final fromFile = _trustedBlobFile(notebookId, bare);
    if (fromFile != null) {
      // Both registers are "as of now", not "ever": the backfill and a cloud
      // client both land files while the app is running, and a Step 7 gate that
      // could never be cleared without a restart would refuse for ever.
      _blobsFromContainer[notebookId]?.remove(bare);
      _blobsNowhere[notebookId]?.remove(bare);
      return fromFile;
    }
    final bytes = containerBlob(notebookId, bare);
    final seen = (bytes == null ? _blobsNowhere : _blobsFromContainer)
        .putIfAbsent(notebookId, () => <String>{});
    if (seen.add(bare)) {
      debugPrint(bytes == null
          ? '[openote/store] blob $bare has no bytes in $notebookId — not in '
              "the notebook's folder and not in the notebook file"
          : '[openote/store] blob $bare came from the notebook file; the copy '
              "in the notebook's folder is not there yet");
    }
    return bytes;
  }

  /// [OpLogStore.readBlob], gated by the held register.
  ///
  /// A hash that is not held reads straight through — the common case, and it
  /// must stay free of hashing. A held hash is re-verified first and released
  /// the moment its file passes, so the register clears itself when the
  /// backfill, `proveBlobs`' repair or the cloud client's re-delivered copy
  /// puts the good bytes in place. While it fails, the file is invisible to
  /// the read path and the caller falls back to the container exactly as if
  /// no file existed.
  Uint8List? _trustedBlobFile(String notebookId, String bare) {
    final held = _blobsHeld[notebookId];
    if (held == null || !held.contains(bare)) {
      return _blobStore(notebookId).readBlob(bare);
    }
    if (!_blobStore(notebookId).blobBytesMatch(bare)) return null;
    held.remove(bare);
    if (held.isEmpty) _blobsHeld.remove(notebookId);
    return _blobStore(notebookId).readBlob(bare);
  }

  /// Whether [hash] has no bytes anywhere this device can see: no file in the
  /// notebook's folder (not even one waiting to be checked) and no copy in
  /// the notebook file. Not the same as [getBlob] returning null, which also
  /// covers a file that is there but cannot be read right now.
  bool blobAbsentEverywhere(String notebookId, String hash) {
    final bare = hash.replaceFirst('sha256:', '').toLowerCase();
    return !_blobStore(notebookId).hasBlob(bare) &&
        containerBlob(notebookId, bare) == null;
  }

  /// Keep [hash]'s file out of the read path until its bytes verify.
  ///
  /// **This exists so the sync pull never deletes in the shared folder.**
  /// `blobs/` is replicated: discarding a file whose bytes looked wrong
  /// replicated that deletion to every other device's good copy, and once
  /// Step 7 empties the container there is no copy left anywhere — permanent,
  /// all-device loss on the strength of one device's local evidence (which
  /// `blobBytesMatch` cannot even distinguish from a file it merely could not
  /// read). Holding the hash has only local consequences: [getBlob] treats
  /// the file as absent and falls back to the container, and the entry lifts
  /// itself the first time the file's bytes match the name — after
  /// `proveBlobs`' repair (which does hold verified container bytes), or
  /// after the cloud client finishes or re-delivers the copy.
  ///
  /// Also the register for a blob op whose FILE has not arrived at all: the
  /// file lands after the op has folded, nothing ever names that hash again,
  /// and without this it would be served all session without one check.
  void holdBlobUntilVerified(String notebookId, String hash) {
    _blobsHeld
        .putIfAbsent(notebookId, () => <String>{})
        .add(hash.replaceFirst('sha256:', ''));
  }

  /// Sweep the held register against what is on disk now.
  ///
  /// Called by every sync pull — including the empty ones the folder watcher
  /// fires when a blob file lands — so a late-arriving file is verified close
  /// to its arrival rather than only on its first read. Returns how many
  /// verified; free when nothing is held, which is always in a healthy
  /// notebook.
  int verifyHeldBlobs(String notebookId) {
    final held = _blobsHeld[notebookId];
    if (held == null || held.isEmpty) return 0;
    final store = _blobStore(notebookId);
    final cleared = [
      for (final bare in held)
        if (store.blobBytesMatch(bare)) bare
    ];
    held.removeAll(cleared);
    if (held.isEmpty) _blobsHeld.remove(notebookId);
    return cleared.length;
  }

  /// Hashes whose `blobs/` file may not be trusted yet — absent when its op
  /// folded, or found holding the wrong bytes. Per notebook, session-scoped:
  /// a restart re-runs `proveBlobs`, which is the durable verifier.
  final Map<String, Set<String>> _blobsHeld = {};

  /// Bytes from the container's legacy `blobs` table alone.
  ///
  /// Kept separate from [getBlob] on purpose, for the two callers that must
  /// *not* see `blobs/`: the backfill, whose job is to copy what exists only in
  /// the container, and `proveBlobs`' repair, which replaces a blob file whose
  /// bytes are wrong — handed the file's own bytes it would compare them
  /// against themselves, find no match, and report an unrepairable blob where
  /// the container was holding a perfect copy all along.
  Uint8List? containerBlob(String notebookId, String hash) {
    final rows = _db(notebookId).select(
        'SELECT bytes FROM blobs WHERE hash=?', [hash.replaceFirst('sha256:', '')]);
    return rows.isEmpty ? null : rows.first['bytes'] as Uint8List;
  }

  /// Hashes this session served from the container because `blobs/` had no
  /// file. **The Step 7 gate, from the read side.** Empty is the state a
  /// reclaim may run in; anything here is a picture the reclaim would erase.
  Set<String> blobsServedFromContainer(String notebookId) =>
      Set.unmodifiable(_blobsFromContainer[notebookId] ?? const <String>{});

  /// Hashes with no bytes in either place. Not necessarily an error — a shared
  /// notebook's log routinely arrives before its pictures do — but never
  /// silent.
  Set<String> blobsWithNoBytes(String notebookId) =>
      Set.unmodifiable(_blobsNowhere[notebookId] ?? const <String>{});

  final Map<String, Set<String>> _blobsFromContainer = {};
  final Map<String, Set<String>> _blobsNowhere = {};

  /// Pages whose content contains [query], with a snippet around the first hit.
  ///
  /// Brute force over `page_mirror` by design (TEXT-7). An FTS5 index would be
  /// faster, but it is a second thing to keep correct — it must be rebuilt on
  /// every write, it can silently drift from the content, and the spec then has
  /// to describe it for third-party writers. Scanning JSON is ~10 ms for a
  /// 300-page notebook, which is well inside "instant" for a search box.
  /// Revisit when a real notebook makes it slow, not before.
  /// Every page whose stored JSON contains [needle], by id.
  ///
  /// The cheap, exact way to find where one import's slides ended up: the
  /// mirror holds each page as text, the needle is a content hash, and
  /// nothing has to be decoded to answer. [searchPageContent] runs the same
  /// scan for words and then builds a readable snippet, which this has no use
  /// for.
  List<String> pageIdsContaining(String notebookId, String needle) {
    if (needle.isEmpty) return const [];
    final out = <String>[];
    final rows =
        _db(notebookId).select('SELECT page_id, json FROM page_mirror');
    for (final r in rows) {
      if ((r['json'] as String).contains(needle)) {
        out.add(r['page_id'] as String);
      }
    }
    return out;
  }

  /// Which save of each page this is, so [NotebookSearch] reads again only
  /// what changed.
  Map<String, ({int rev, int at})> pageRevisions(String notebookId) => {
        for (final r in _db(notebookId)
            .select('SELECT page_id, mirror_rev, updated_at FROM page_mirror'))
          r['page_id'] as String: (
            rev: r['mirror_rev'] as int,
            at: r['updated_at'] as int
          )
      };

  /// A page that uses one of [hashes], or null. Pages in the recycle bin, or
  /// under something that is, only with [orInBin].
  TreeNode? pageUsingBlob(String notebookId, Set<String> hashes,
      {bool orInBin = false}) {
    final live = orInBin ? null : {for (final n in loadNodes(notebookId)) n.id};
    for (final h in hashes) {
      for (final r in _db(notebookId).select(
          'SELECT DISTINCT page_id FROM blob_refs WHERE hash IN (?, ?)',
          [h, 'sha256:$h'])) {
        final id = r['page_id'] as String;
        if (live != null && !live.contains(id)) continue;
        final row = nodeRow(notebookId, id);
        if (row != null) return row.node;
      }
    }
    return null;
  }

  /// A page as it is saved, undecoded, or null.
  String? pageJson(String notebookId, String pageId) => _db(notebookId)
      .select('SELECT json FROM page_mirror WHERE page_id=?', [pageId])
      .firstOrNull?['json'] as String?;

  /// The AI helpers' search. The sidebar's is [NotebookSearch].
  List<({String pageId, String snippet})> searchPageContent(
      String notebookId, String query,
      {int limit = 50}) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    final out = <({String pageId, String snippet})>[];
    final rows = _db(notebookId).select('SELECT page_id, json FROM page_mirror');
    for (final r in rows) {
      final json = r['json'] as String;
      // Cheap reject on the raw JSON before parsing: most pages don't match,
      // and decoding every page's block tree to find that out is the expensive
      // part.
      if (!json.toLowerCase().contains(q)) continue;
      out.add((
        pageId: r['page_id'] as String,
        snippet: _snippetFrom(json, q),
      ));
      if (out.length >= limit) break;
    }
    return out;
  }

  /// A readable line of context around the first match, from the page's text
  /// blocks only — a raw-JSON substring would show field names and coordinates.
  static String _snippetFrom(String json, String lowerQuery) {
    try {
      final j = jsonDecode(json) as Map<String, dynamic>;
      for (final b in (j['blocks'] as List? ?? const [])) {
        final content = (b as Map)['content'] as Map?;
        // `sourceText` is an imported PDF slide's hidden text layer, so a
        // lecture deck is findable by its words even though the page shows a
        // picture (see export/pdf_import.dart).
        final text = content?['text'] ?? content?['sourceText'];
        if (text is! String) continue;
        final i = text.toLowerCase().indexOf(lowerQuery);
        if (i < 0) continue;
        final start = (i - 30).clamp(0, text.length);
        final end = (i + lowerQuery.length + 40).clamp(0, text.length);
        final s = text.substring(start, end).replaceAll('\n', ' ').trim();
        return '${start > 0 ? '…' : ''}$s${end < text.length ? '…' : ''}';
      }
    } catch (_) {/* fall through to no snippet */}
    return '';
  }

  /// Every blob hash with its mime and size, but **not** its bytes.
  ///
  /// Deliberately metadata-only: the caller (the op-log backfill) streams blobs
  /// one at a time via [getBlob], because loading a whole notebook's images into
  /// memory at once would be hundreds of megabytes on a real imported notebook.
  List<({String hash, String mime, int size})> blobIndex(String notebookId) => [
        for (final r in _db(notebookId)
            .select('SELECT hash,mime,size FROM blobs ORDER BY hash'))
          (
            hash: r['hash'] as String,
            mime: r['mime'] as String? ?? 'application/octet-stream',
            size: (r['size'] as num?)?.toInt() ?? 0,
          )
      ];

  void dispose() {
    // Stop the debounced registry writer first: a pending write firing after
    // the workspace has gone away throws an unhandled PathNotFoundException
    // (and in a test, after the temp directory is deleted).
    _writeDebounce?.cancel();
    _writePending = false;
    _disposed = true;
    for (final db in _open.values) {
      checkpointAndClose(db);
    }
    _open.clear();
  }

  bool _disposed = false;
}


/// The questions [Repository._pagesWith] answers about a page's stored content,
/// each with the text test that asks it. Each test is the one the page-by-page
/// searches used before the answers were remembered.
enum _PageFeature {
  tags(r"""json LIKE '%"tags":%'"""),
  card(r"""json LIKE '%"tags":%' OR json LIKE '%"type":"flashcard"%' """
      r"""OR json LIKE '%"type":"card"%' OR json LIKE '%"card":true%'"""),
  legacyCard(r"""json LIKE '%?[%' OR json LIKE '%"type":"flashcard"%'"""),
  tableBlock(r"""json LIKE '%"type":"table"%'"""),
  inlineInk(r"""json LIKE '%"strokes":[{%'""");

  const _PageFeature(this.test);

  /// The text test for one page.
  final String test;

  /// The whole search: every page with its answer.
  String get sql => 'SELECT page_id, ($test) AS hit FROM page_mirror';

  /// [sql] with each page's version beside the answer.
  String get firstSql => sql.replaceFirst(
      'SELECT page_id, ', 'SELECT page_id, mirror_rev, updated_at, ');
}


/// The five page questions for every page of the container at [path], from a
/// connection of its own, so it can run beside the open one. Each row is the
/// page, its version, and one bit per [_PageFeature] (by index).
List<(String, int, int, int)> scanPageFeatures(String path) {
  final db = openSqliteFileReadOnly(path);
  try {
    final tests = [
      for (final f in _PageFeature.values) '(${f.test})',
    ];
    final flags = [
      for (var i = 0; i < tests.length; i++) '(${tests[i]} << $i)',
    ].join(' | ');
    final out = <(String, int, int, int)>[];

    for (final r in db.select(
        'SELECT page_id, mirror_rev, updated_at, ($flags) AS f '
        'FROM page_mirror')) {
      out.add((
        r['page_id'] as String,
        r['mirror_rev'] as int,
        r['updated_at'] as int,
        r['f'] as int
      ));
    }
    return out;
  } finally {
    db.dispose();
  }
}
