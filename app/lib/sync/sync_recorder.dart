/// Records every persistent mutation as an operation (ADR-0006 step 2).
///
/// **Shadow mode.** The `.onote` container is still authoritative; this writes
/// the log *alongside* each save. That ordering is deliberate — it makes the
/// log's completeness a testable property today, long before anything depends
/// on it: rebuild the container from the log, compare, and any divergence is a
/// mutation path that forgot to record itself. Trusting an unverified log first
/// and discovering the gap after a device fails to converge is the failure this
/// avoids.
///
/// It is attached to `AppState`'s storage facade, which is the single funnel
/// every mutation already passes through.
library;

import 'dart:convert';
import 'dart:io';
import '../core/off_thread.dart';
import '../store/fs.dart';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../model/models.dart';
import '../ink/ink_codec.dart';
import '../l10n/l10n.dart';
import '../core/bytes.dart' show sha256Hex;
import 'box_history.dart';
import 'device_identity.dart';
import 'format_gate.dart';
import 'ink_merge.dart';
import '../core/ids.dart';
import 'materializer.dart';
import 'op.dart';
import 'op_log.dart';
import 'op_source.dart';
import 'page_snapshot.dart';
import 'version_choices.dart';

/// The result of [SyncRecorder.proveBlobs] — the invariant every later step of
/// the v0.17 storage plan is gated on, stated as a value rather than a boolean
/// so a failure can say *which* blobs and *how* they failed.
class BlobProof {
  const BlobProof({
    required this.checked,
    required this.missing,
    required this.repaired,
    required this.damaged,
    this.salvaged = const {},
    this.tidied = 0,
  });

  /// Blob files whose bytes were re-hashed. Not "files seen" — the number that
  /// distinguishes this from a count of directory entries.
  final int checked;

  /// Named by the log, no bytes on disk, and the container could not supply
  /// them either.
  final Set<String> missing;

  /// Missing or holding the wrong bytes, and rewritten correctly from the
  /// container. Not a failure: this is the repair working, and it is worth
  /// logging because it means something outside Openote damaged or removed
  /// a file the folder should still have held.
  final Set<String> repaired;

  /// Present, but holding the wrong bytes, and NOT repairable — the
  /// container could not supply good bytes either. The worst outcome, and
  /// the one a count of files reports as success. An ABSENT file the
  /// container also could not supply is [missing] instead, not this — see
  /// its own doc comment for why that distinction still earns a name.
  final Set<String> damaged;

  /// Blobs whose bytes were found in a file a cloud client had RENAMED, and
  /// put back under the name they belong under. A subset of [repaired], named
  /// separately because the two say different things about the folder: a
  /// repair from the container means a blob file was lost or damaged, while
  /// this means the file is fine and something outside Openote moved the
  /// goalposts — see [OpLogStore.renamedBlobCandidates].
  final Set<String> salvaged;

  /// Copies a cloud client had left under other names, removed because good
  /// bytes were verified present under a name Openote looks for. Not a repair
  /// and not a failure — it is what stops `<hash> (1)` through `<hash> (8)`
  /// accumulating. See [OpLogStore.tidyRenamedCopies].
  final int tidied;

  /// True when a rebuild from this log could reconstruct every picture, drawing
  /// and attachment byte for byte. **This is the Step 7 gate.**
  bool get ok => missing.isEmpty && damaged.isEmpty;

  /// How many blobs the notebook cannot supply. What the user is told about.
  int get holes => missing.length + damaged.length;

  @override
  // stays-english: a technical line for logs
  String toString() => 'checked $checked, missing ${missing.length}, '
      'wrong bytes repaired ${repaired.length} '
      '(${salvaged.length} from renamed files), '
      'wrong bytes unrepairable ${damaged.length}, '
      'stray copies removed $tidied';
}

/// This device's own log ends somewhere this recorder did not leave it:
/// another writer is using the same device id. The caller forks the id
/// ([DeviceIdentity.forkNow]) and opens a new recorder; nothing was appended.
class OpLogTakenOver implements Exception {
  OpLogTakenOver(this.device, this.expected, this.found);
  final String device;
  final int expected;
  final int? found;

  @override
  // stays-english: a note for the log and Details, not a message
  String toString() => 'another writer is using device id $device '
      '(expected the log to end at seq $expected, found ${found ?? '?'})';
}

class SyncRecorder {
  SyncRecorder._({
    required this.notebookId,
    required this.store,
    required this.device,
    required this.state,
    required int lamport,
    required int seq,
    required this.onSeq,
    required this.materialiseBlobs,
  })  : _lamport = lamport,
        _seq = seq,
        _committedSeq = seq;

  final String notebookId;
  final OpLogStore store;
  final DeviceIdentity device;

  /// Whether blob **bytes** are written into `blobs/` as well as the container.
  ///
  /// **Why this is optional.** Shadow mode means every image is stored twice —
  /// once in the container's `blobs` table, once as `blobs/<sha256>` — which
  /// measured at a 2.13× disk overhead on an imported notebook, paid by every
  /// notebook including the majority that never leave the machine. The op
  /// *stream* is cheap and always written; the bytes are the expensive half, and
  /// they only earn their cost when something other than this device is going to
  /// read them.
  ///
  /// So the bytes are written when the notebook is shared (in a sync folder, or
  /// mirrored) and deferred otherwise. Deferred, not lost: the container is
  /// authoritative and still holds every byte, so [backfillBlobs] can
  /// materialise the whole set later — which is exactly what it already did for
  /// notebooks created before the log existed. Turning sync on makes the normal
  /// path out of what used to be the migration path.
  ///
  /// Mutable because the answer changes under the app's feet: a notebook moved
  /// into Drive, or given a mirror, must materialise from that moment on. Set it
  /// through `AppState.materialiseBlobsIfShared`, which also runs the backfill —
  /// flipping this alone would write future blobs and leave past ones behind.
  bool materialiseBlobs;

  /// The log replayed into state, kept live so a page save can be diffed into
  /// block-level ops instead of one whole-page write.
  final Materializer state;

  final void Function(int seq) onSeq;

  int _lamport;
  int _seq;

  /// The last change this device wrote, as `(lamport, device, seq)`: how a
  /// restore says where it ended, so its Undo can tell whether anyone has
  /// changed the same things since.
  ({int lamport, String device, int seq}) get lastWritten =>
      (lamport: _lamport, device: device.id, seq: _seq);

  /// Ops written this session, for diagnostics and the verification report.
  int get opsWritten => _written;
  int _written = 0;

  /// Open (or create) the log for a notebook and replay it into memory.
  ///
  /// **Synchronous, and priced accordingly.** The replay reads and JSON-decodes
  /// every op ever written — measured at ~0.5 s for a 2000-page imported
  /// notebook's 14 MB log, on a fast machine. On the UI thread that is a
  /// visible freeze, which is why interactive callers go through [openAsync]
  /// and this stays for mutation paths that cannot wait and for tests.
  static SyncRecorder open({
    required String notebookId,
    required String notebookPath,
    required String title,
    String? logDir,
    required Object? Function(String key) readSetting,
    required void Function(String key, Object? value) writeSetting,
    int? Function()? seqOf,
    void Function(int seq)? rememberSeq,
    bool materialiseBlobs = true,
    bool seedTitle = true,
  }) {
    final store = OpLogStore.forNotebook(notebookPath, logDir: logDir);
    store.ensureInitialised(
        notebookId: notebookId,
        title: title,
        words:
            onoteStrings(onoteParseLocale(readSetting('uiLocale') as String?)));
    final device = DeviceIdentity.resolve(
      store: store,
      notebookId: notebookId,
      readSetting: readSetting,
      writeSetting: writeSetting,
      seqOf: seqOf,
      rememberSeq: rememberSeq,
    );
    if (device.forked) {
      // Not silent: an install that forked was almost certainly cloned or
      // restored, and the user may be about to see two "devices" that are one
      // machine. Better a log line now than a convergence mystery later.
      debugPrint('[openote/sync] device id forked to ${device.id} — another '
          'installation had written to the previous id\'s log');
    }

    // ONE pass over the logs. readAll + highestLamport + lastSeq each re-read
    // every file, which tripled open time — and open time scales with log
    // size, so on a heavily-edited notebook it was the difference between a
    // fast open and a hitch.
    final all = store.readAll();
    var lamport = 0, seq = 0;
    for (final op in all) {
      if (op.lamport > lamport) lamport = op.lamport;
      if (op.device == device.id && op.seq > seq) seq = op.seq;
    }
    // Capped tails from here on, created only for keys that get an op after
    // open, so a cold notebook costs what it did before the rework.
    final state = Materializer(keepOps: false)
      ..applyAll(all)
      ..dropTails();
    final seen = _watermarks(store, notebookId, readSetting);
    final behind = _behindPages(all, seen);
    _addLateInCopies(
        behind, store, seen, _copyMarks(store, notebookId, readSetting));
    final recorder = SyncRecorder._(
      notebookId: notebookId,
      store: store,
      device: device,
      state: state,
      lamport: lamport,
      seq: seq,
      onSeq: (s) {
        rememberSeq?.call(s);
        writeSetting(DeviceIdentity.seqKey(notebookId), s);
      },
      materialiseBlobs: materialiseBlobs,
    ).._noteBehindAtOpen(behind);
    if (!seedTitle) return recorder;
    // Seed the title so a notebook that has never been renamed still carries
    // one in the log. `notebookMeta` diffs, so this writes once and is a no-op
    // on every subsequent open.
    recorder.notebookMeta({'title': title});
    return recorder;
  }

  /// [open], with the heavy half — reading and replaying every op — in a
  /// background isolate.
  ///
  /// The UI thread's share of this is milliseconds regardless of log size: the
  /// manifest touch, the identity check (against seq maxima the replay already
  /// computed, not a re-read), and receiving the replayed state — which
  /// `Isolate.run` hands over via `Isolate.exit`, ownership transfer rather
  /// than copy, so the multi-megabyte materialised state does not repeat the
  /// mistake the import's layout request made.
  ///
  /// **Does NOT seed the title op, deliberately.** The caller decides whether
  /// this recorder is actually installed — a synchronous open may have won the
  /// race while the replay ran, and the loser must be discardable without ever
  /// having written anything. Call [seedTitle] after installing.
  static Future<SyncRecorder> openAsync({
    required String notebookId,
    required String notebookPath,
    required String title,
    String? logDir,
    required Object? Function(String key) readSetting,
    required void Function(String key, Object? value) writeSetting,
    int? Function()? seqOf,
    void Function(int seq)? rememberSeq,
    bool materialiseBlobs = true,
  }) async {
    final store = OpLogStore.forNotebook(notebookPath, logDir: logDir);
    store.ensureInitialised(
        notebookId: notebookId,
        title: title,
        words:
            onoteStrings(onoteParseLocale(readSetting('uiLocale') as String?)));

    // One pass over the logs, off-thread. Everything it produces is plain
    // data (maps, sets, lists of ops), which is what makes the O(1) handoff
    // possible.
    final (state, seqByDevice, lamport, behind) = await _replayInIsolate(
        notebookPath,
        logDir,
        _watermarks(store, notebookId, readSetting),
        _copyMarks(store, notebookId, readSetting));

    final device = DeviceIdentity.resolve(
      store: store,
      notebookId: notebookId,
      readSetting: readSetting,
      writeSetting: writeSetting,
      lastSeqOf: (id) => seqByDevice[id] ?? 0,
      seqOf: seqOf,
      rememberSeq: rememberSeq,
    );
    if (device.forked) {
      debugPrint('[openote/sync] device id forked to ${device.id} — another '
          'installation had written to the previous id\'s log');
    }

    return SyncRecorder._(
      notebookId: notebookId,
      store: store,
      device: device,
      state: state,
      lamport: lamport,
      seq: seqByDevice[device.id] ?? 0,
      onSeq: (s) {
        rememberSeq?.call(s);
        writeSetting(DeviceIdentity.seqKey(notebookId), s);
      },
      materialiseBlobs: materialiseBlobs,
    ).._noteBehindAtOpen(behind);
  }

  /// Each other device's watermark ([foreignSeqKey]), read before the replay.
  /// This device's own id is filtered out afterwards, once it is resolved.
  static Map<String, int> _watermarks(OpLogStore store, String notebookId,
          Object? Function(String key) readSetting) =>
      {
        for (final d in store.deviceIds())
          d: (readSetting(foreignSeqKey(notebookId, d)) as num?)?.toInt() ?? 0
      };

  /// Per device, the pages its ops above [seen] touch: what the container
  /// has not been given yet.
  static Map<String, Set<String>> _behindPages(
      Iterable<Op> all, Map<String, int> seen) {
    final out = <String, Set<String>>{};
    for (final op in all) {
      if (op.seq <= (seen[op.device] ?? 0)) continue;
      for (final k in keysOf(op)) {
        if (k.startsWith('page:')) {
          (out[op.device] ??= <String>{}).add(k.substring(5));
        }
      }
    }
    return out;
  }

  /// Each conflict copy's resume mark ([foreignOffsetKey] under the copy's
  /// file name), read before the replay. Empty when there are no copies.
  static Map<String, int> _copyMarks(OpLogStore store, String notebookId,
          Object? Function(String key) readSetting) =>
      {
        for (final c in store.logNames().strays)
          c: (readSetting(foreignOffsetKey(notebookId, c)) as num?)?.toInt() ??
              0
      };

  /// Pages a conflict copy changed after its resume mark with an op under
  /// its device's watermark (a hole it fills, or a second version): the seq
  /// watermark cannot say those are not in the container, the copy's mark
  /// can. An op the device's own log also holds is not new.
  static void _addLateInCopies(Map<String, Set<String>> behind,
      OpLogStore store, Map<String, int> seen, Map<String, int> copyMarks) {
    final late = <Op>[];
    copyMarks.forEach((copy, mark) {
      for (final op in store.readDeviceFromSync(copy, mark)) {
        if (op.seq <= (seen[op.device] ?? 0)) late.add(op);
      }
    });
    if (late.isEmpty) return;
    final inOwnLog = <OpStamp>{
      for (final dev in {for (final o in late) o.device})
        for (final o in store.readDevice(dev)) stampOf(o)
    };
    for (final op in late) {
      if (inOwnLog.contains(stampOf(op))) continue;
      for (final k in keysOf(op)) {
        if (k.startsWith('page:')) {
          (behind[op.device] ??= <String>{}).add(k.substring(5));
        }
      }
    }
  }

  void _noteBehindAtOpen(Map<String, Set<String>> byDevice) {
    for (final e in byDevice.entries) {
      if (e.key != device.id) containerBehind.addAll(e.value);
    }
  }

  /// The title seeding [open] does inline — split out so [openAsync] callers
  /// can defer it until the recorder is definitely the installed one.
  void seedTitle(String title) => notebookMeta({'title': title});

  /// The replay, in its own function so the `Isolate.run` closure's scope
  /// holds exactly two strings and nothing else.
  ///
  /// **Not an inline lambda in [openAsync], and it cannot become one.** A Dart
  /// closure captures its enclosing *context*, not just the variables it
  /// names — inlined, it dragged `writeSetting` along, which is a tearoff of
  /// `Repository.setSetting`, which holds the workspace write-debounce
  /// `Timer`, which is unsendable. The failure is a runtime throw on spawn,
  /// found by test, not by the compiler.
  static Future<(Materializer, Map<String, int>, int, Map<String, Set<String>>)>
      _replayInIsolate(String notebookPath, String? logDir,
          Map<String, int> seen, Map<String, int> copyMarks) {
    return offThread(() {
      final store = OpLogStore.forNotebook(notebookPath, logDir: logDir);
      final all = store.readAll();
      var lamport = 0;
      final seqs = <String, int>{};
      for (final op in all) {
        if (op.lamport > lamport) lamport = op.lamport;
        if (op.seq > (seqs[op.device] ?? 0)) seqs[op.device] = op.seq;
      }
      // Tails dropped HERE, before the hand-off: a self-contained replay keeps
      // every op per key, which must not be what crosses back.
      final behind = _behindPages(all, seen);
      _addLateInCopies(behind, store, seen, copyMarks);
      return (
        Materializer(keepOps: false)
          ..applyAll(all)
          ..dropTails(),
        seqs,
        lamport,
        behind,
      );
    });
  }

  /// Every op in the logs for each of [keys], read off the UI thread. The
  /// slow path of [Materializer]: a key rebuilt from the log because an op
  /// arrived that sorts before what its tail still holds (a device that was
  /// offline for a long time).
  static Future<({String where, Map<String, List<Op>> ops})> _opsForKeys(
      String dirPath, Set<String> keys) {
    return offThread(() {
      final out = {for (final k in keys) k: <Op>[]};
      for (final op in OpLogStore(Directory(dirPath)).readAll()) {
        for (final k in keysOf(op)) {
          out[k]?.add(op);
        }
      }
      return (where: offThreadName, ops: out);
    });
  }

  /// Where the last slow-path read ran, for a test (see [offThreadName]).
  @visibleForTesting
  static String? debugSlowPathIsolate;

  Op _op(OpKind kind, Map<String, dynamic> data,
          {int version = opWriteVersion}) =>
      Op(
        device: device.id,
        seq: ++_seq,
        lamport: ++_lamport,
        timestamp: nowMs(),
        kind: kind,
        data: data,
        version: version,
      );

  /// Ops in this notebook's log that this build cannot apply because their
  /// **envelope** is newer or encrypted. Empty for every log in existence
  /// today; see [Materializer.unsupported].
  List<Op> get unsupportedOps => state.unsupported;

  /// Whether this log has moved past what this build understands.
  ///
  /// When true the notebook is read-only: nothing may be appended to a history
  /// that has already been half-read, because every op this recorder writes is
  /// a diff against [state], and [state] is missing whatever the unreadable
  /// ops did. An "edit" computed that way is not an edit, it is an undo of
  /// changes the user never asked to lose (v0.17 plan, Step 3).
  bool get logIsAhead => state.unsupported.isNotEmpty;

  /// Append [ops], apply them to the in-memory state, and remember the seq we
  /// reached so the fork check can spot another writer next time.
  void _commit(List<Op> built) {
    if (built.isEmpty) return;
    // **Seq is allocated here, at append** (transport review P2). [_op] numbers
    // every op it builds, including candidates that are only measured and
    // thrown away (`_diffText` builds a patch and a whole-block op to compare
    // their sizes), so the batch is renumbered from the last seq actually
    // written, and any way out below that does not append gives the numbers
    // back. A log with no holes is what lets a reader treat a hole as a lost
    // write.
    final firstSeq = _committedSeq + 1;
    // **The base stamp** (ADR-0009 §3): each op on a box names the last op
    // that changed that box here, so the device whose edit another device's
    // op hides can tell (it did not see mine) and repair it. 1.0.x ignores
    // the field. Null for a box this device has no op for yet.
    final lastHere = <String, List<Object>>{};
    Object? withBase(Op op, int seq) {
      final box = boxOf(op);
      if (box == null || op.map.containsKey('b')) return op.data;
      final key = '${box.pageId}\u0000${box.blockId}';
      final w = state.pages[box.pageId]?.winner(box.blockId);
      final b =
          lastHere[key] ?? (w == null ? null : [w.lamport, w.device, w.seq]);
      lastHere[key] = [op.lamport, op.device, seq];
      return {...op.map, 'b': b};
    }

    final ops = [
      for (var i = 0; i < built.length; i++)
        Op(
          device: built[i].device,
          seq: firstSeq + i,
          lamport: built[i].lamport,
          timestamp: built[i].timestamp,
          kind: built[i].kind,
          data: withBase(built[i], firstSeq + i),
          version: built[i].version,
          encryption: built[i].encryption,
          rawTag: built[i].rawTag,
        )
    ];
    _seq = firstSeq - 1 + ops.length;
    // Silent here on purpose, and only here: the message is already on screen
    // via `AppState.saveError`, and this is the backstop under the gates in
    // `AppState` rather than the thing the user is told by. Same pattern as
    // `Repository._saveWorkspace`'s `registryReadOnly` return.
    if (logIsAhead) {
      _seq = firstSeq - 1;
      return;
    }
    try {
      _checkOwnLog(firstSeq - 1);
      // **Remembered BEFORE the append, not after.** This reserves the range
      // rather than reporting it: a crash between the two lines leaves the
      // record ahead of the log, which reads as "nothing unexpected" on the
      // next open. The other order left the log ahead of the record, which
      // reads as a second writer and forked the device id.
      onSeq(_seq);
      debugBeforeAppend?.call();
      store.append(device.id, ops);
      _committedSeq = _seq;
      _ownLogLength = store.logFor(device.id).lengthSync();
    } catch (_) {
      _seq = firstSeq - 1;
      // Whatever an append that threw left behind is checked by the next one.
      _ownLogLength = null;
      rethrow;
    }
    for (final op in ops) {
      state.apply(op);
    }
    _written += ops.length;
  }

  /// The seq of the last op this device actually wrote.
  int _committedSeq;

  /// The own log's length after this recorder's last append; null until the
  /// first append, or after one that failed.
  int? _ownLogLength;

  /// Set once another writer has been found in this device's log: nothing
  /// more is appended under this id.
  bool takenOver = false;

  /// Called once, when [takenOver] is first set: the owner forks the id and
  /// drops this recorder, so the next write opens one under the new id.
  void Function()? onTakenOver;

  /// Lets a test make the next append throw.
  @visibleForTesting
  void Function()? debugBeforeAppend;

  /// **Compare-and-append** (sync-core-rework.md D4): the own log must end
  /// where this recorder left it, at seq [expectLast]. One writer per log is
  /// the whole correctness argument of the format; a restored or cloned
  /// install, or a second Openote on one workspace, would otherwise append
  /// seqs another writer already used, and every other device would skip the
  /// second writer's ops for ever. Cheap in the normal case: the length is
  /// compared, and the last op is read only when it moved under us.
  void _checkOwnLog(int expectLast) {
    if (takenOver) throw OpLogTakenOver(device.id, expectLast, null);
    final f = store.logFor(device.id);
    final len = f.existsSync() ? f.lengthSync() : 0;
    if (_ownLogLength != null && len == _ownLogLength) return;
    final onDisk = store.lastOp(device.id)?.seq ?? 0;
    if (onDisk != expectLast) {
      takenOver = true;
      onTakenOver?.call();
      throw OpLogTakenOver(device.id, expectLast, onDisk);
    }
    _ownLogLength = len;
  }

  // ── Recording ────────────────────────────────────────────────────────

  /// [afterPurge]: the node is being put back because a purge on another
  /// device had not seen this device's work on it (S6); the recycle bin says
  /// so. Older builds ignore the key.
  void node(TreeNode n, {bool afterPurge = false}) => _commit([
        _op(OpKind.nodeUpsert, {
          if (afterPurge) 'afterPurge': true,
          'id': n.id,
          // The SPEC spelling, not `n.kind.name`. See [nodeKindWire]: Dart says
          // `sectionGroup`, the published format and the container's own CHECK
          // constraint both say `section_group`, and the reader's fallback
          // turned the difference into six pages per notebook.
          'kind': nodeKindWire(n.kind),
          'parentId': n.parentId,
          'title': n.title,
          'position': n.position,
          'color': n.color,
          if (n.icon != null) 'icon': n.icon,
          if (n.divider != null) 'divider': n.divider,
          'level': n.level,
          'createdAt': n.createdAt,
          'updatedAt': n.updatedAt,
        })
      ]);

  void nodeDeleted(String id, {int? at}) => _commit([
        _op(OpKind.nodeDelete, {'id': id, 'deletedAt': at ?? nowMs()})
      ]);

  void nodeRestored(String id) => _commit([
        _op(OpKind.nodeRestore, {'id': id})
      ]);

  /// [id] is gone for good. The op carries `seen`, the last seq this state
  /// had applied from each device (this one included), so a device whose
  /// later work the purge had not seen can tell and put that work in the
  /// recycle bin instead of losing it (S6, ADR-0009 §4). Older builds ignore
  /// the key.
  void nodePurged(String id) => _commit([
        _op(OpKind.nodePurge, {'id': id, 'seen': _seenNow()})
      ]);

  Map<String, int> _seenNow() =>
      {...state.highestApplied(), device.id: _committedSeq};

  /// **What this device must put back after another device's purge** (S6,
  /// ADR-0009 §4: the late edit goes to the recycle bin, marked).
  ///
  /// For each `node.purge` in [pending] from another device: the nodes and
  /// pages under the purged one ([subtree], as this device's container holds
  /// them) that this device has work on which the purge had not seen. Not
  /// seen is exact when the purge carries `seen` (my ops above the seq it
  /// names); a purge from an older build does not, and then only my ops at
  /// or above its Lamport count, which it cannot have seen. Anything else
  /// the purging device saw, so the purge stands.
  Set<String> hiddenByPurge(
      Iterable<Op> pending, List<String> Function(String id) subtree) {
    final purges = [
      for (final o in pending)
        if (o.kind == OpKind.nodePurge && o.device != device.id) o
    ];
    if (purges.isEmpty) return const {};
    final mine = store.readDevice(device.id);
    final unseenBy = <String, Set<OpStamp>>{};
    for (final purge in purges) {
      final id = purge.map['id'];
      if (id is! String) continue;
      final under = {id, ...subtree(id)};
      final seen = purge.map['seen'];
      final seenMine =
          seen is Map ? (seen[device.id] as num?)?.toInt() ?? 0 : null;
      for (final o in mine) {
        // Deleting it too is not work to keep: it is in the bin either way.
        if (o.kind == OpKind.nodeDelete || o.kind == OpKind.nodePurge) continue;
        final unseen =
            seenMine != null ? o.seq > seenMine : o.lamport >= purge.lamport;
        if (!unseen) continue;
        for (final k in keysOf(o)) {
          final at = k.indexOf(':');
          if (at < 0) continue;
          final kind = k.substring(0, at);
          if (kind != 'node' && kind != 'page') continue;
          final target = k.substring(at + 1);
          if (under.contains(target)) {
            (unseenBy[target] ??= <OpStamp>{}).add(stampOf(o));
          }
        }
      }
    }
    if (unseenBy.isEmpty) return const {};
    // **Only work that changed something.** Opening a page records it again
    // when its stored shape moved on (the title-band repair, a newer build's
    // fields), and that is not work the purge hid. So each candidate is
    // replayed from its own ops twice, with and without mine that the purge
    // had not seen, and kept only where what a person sees differs: the
    // node's name and place, and each box's kind and content.
    final all = store.readAll();
    final out = <String>{};
    unseenBy.forEach((id, unseen) {
      final keys = {'node:$id', 'page:$id'};
      final ops = [
        for (final o in all)
          if (o.kind != OpKind.nodePurge &&
              o.kind != OpKind.nodeDelete &&
              keysOf(o).any(keys.contains))
            o
      ]..sort(Op.compare);
      String visible(bool withMine) {
        final m = Materializer();
        for (final o in ops) {
          if (!withMine && unseen.contains(stampOf(o))) continue;
          m.apply(o);
        }
        final n = m.nodes[id];
        final page = m.pages[id];
        return canonicalJson({
          'node': n == null
              ? null
              : {'title': n.title, 'parent': n.parentId, 'kind': n.kind},
          'boxes': {
            for (final e in (page?.blocks ?? const {}).entries)
              e.key: {'type': e.value['type'], 'content': e.value['content']}
          },
        });
      }

      if (visible(true) != visible(false)) out.add(id);
    });
    return out;
  }

  /// Notebook-level properties (title today).
  ///
  /// Without this a rebuild recovers every page and its whole tree but not what
  /// the notebook is *called* — the manifest carries the title only from
  /// creation, so a rename would be invisible to a second device. Small, and
  /// exactly the kind of omission that makes a log "nearly" complete.
  void notebookMeta(Map<String, dynamic> props) {
    final changed = <String, dynamic>{
      for (final e in props.entries)
        if (canonicalJson(state.meta[e.key]) != canonicalJson(e.value))
          e.key: e.value
    };
    if (changed.isEmpty) return;
    _commit([_op(OpKind.notebookMeta, changed)]);
  }

  /// Store a blob's bytes in `blobs/` and record that it exists.
  ///
  /// The op carries only hash, mime and size — the bytes go in a
  /// content-addressed file. Putting megabytes of image into an append-only log
  /// would make it unbounded and unreadable, and defeats the property that
  /// makes blobs easy: identical content produces an identical filename on
  /// every device, so blobs need no merge and can be fetched lazily.
  ///
  /// The **op** is recorded either way; only the bytes wait on
  /// [materialiseBlobs]. Deliberately: hash, mime and size are ~100 bytes, they
  /// are what a later materialisation needs in order to know what to fetch, and
  /// keeping the op stream identical whether or not a notebook syncs means
  /// turning sync on never has to synthesise history it did not record.
  void blob(String hash, String mime, int size, Uint8List bytes) {
    // **Ink is always written, whatever [materialiseBlobs] says.**
    //
    // Deferring blob bytes is a size trade for ATTACHMENTS: an image is also
    // in the container, so a local-only notebook loses nothing by not copying
    // it out, and turning sync on backfills the set.
    //
    // Ink is not an attachment — it is the page's content. Until now an ink
    // block carried its strokes inline in `block.set`, so a local-only log was
    // COMPLETE and a rebuild reconstructed the handwriting. Now the block
    // holds a reference, and deferring the bytes would make the log unable to
    // rebuild the notebook it describes — quietly, and only discoverable on
    // another machine or after a cache rebuild. That is the one property
    // ADR-0006's shadow mode exists to protect.
    //
    // The cost is bounded and small: a whole notebook of handwriting measured
    // 3.2 MB compressed, against the 26 MB of images the deferral was written
    // for.
    if (materialiseBlobs || mime == inkMimeType) {
      store.writeBlob(hash, bytes);
    }
    if (state.blobs.contains(hash)) {
      return; // already recorded; bytes are immutable
    }
    _commit([
      _op(OpKind.blobPut, {'hash': hash, 'mime': mime, 'size': size})
    ]);
  }

  /// **Record that these files were deleted on purpose, then delete their
  /// bytes.** The order is the safety: the record goes first, so a stop between
  /// the two leaves bytes nobody needs, never a file the log still expects.
  ///
  /// The caller has already taken every box that showed them off its page.
  /// Returns the bytes freed on this device.
  int forgetBlobs(Iterable<String> hashes) {
    final bare = {
      for (final h in hashes)
        if (validBlobHash(h) != null) validBlobHash(h)!
    };
    if (bare.isEmpty) return 0;
    _commit([
      for (final h in bare) _op(OpKind.blobForget, {'hash': 'sha256:$h'})
    ]);
    var freed = 0;
    for (final h in bare) {
      freed += store.deleteBlob(h);
    }
    return freed;
  }

  /// Copy blobs that exist only in the container into `blobs/`.
  ///
  /// Two callers, one mechanism. Notebooks created before the log existed hold
  /// every image in SQLite alone — so a rebuild-from-log would reconstruct page
  /// structure referencing bytes it cannot supply, the difference between a log
  /// that *looks* complete and one that is. And since [materialiseBlobs] made
  /// byte-writing conditional, every local-only notebook is in that same state
  /// by design, so this is also what runs the moment one starts syncing.
  ///
  /// Returns 0 without reading anything when [materialiseBlobs] is false —
  /// otherwise it would pull the whole `blobs` table out of SQLite and throw the
  /// bytes away. Set the flag first (see `AppState.materialiseBlobsIfShared`).
  ///
  /// Deliberately incremental and awaitable: a real imported notebook has
  /// hundreds of images totalling tens of megabytes, and doing that
  /// synchronously at open would stall the UI. [read] is called one hash at a
  /// time rather than taking a map, so the whole notebook's images are never in
  /// memory at once.
  Future<int> backfillBlobs({
    required List<({String hash, String mime, int size})> index,
    required Uint8List? Function(String hash) read,
  }) async {
    if (!materialiseBlobs) return 0;
    debugBackfillYields = 0;
    var copied = 0;
    for (final b in index) {
      if (store.hasBlob(b.hash) && state.blobs.contains(b.hash)) continue;
      final bytes = read(b.hash);
      if (bytes == null) continue; // referenced but missing; nothing to copy
      blob(b.hash, b.mime, b.size, bytes);
      copied++;
      // A REAL delay, not Duration.zero. This loop runs on the UI isolate
      // (fsync per blob, hundreds of blobs), and on Windows the UI isolate
      // lives on the Win32 message loop, where posted messages outrank
      // hardware input — a zero timer is itself posted work due immediately,
      // so the queue never goes idle and mouse/keyboard starve for the whole
      // backfill. One millisecond per blob lets the loop actually wait, which
      // is when Win32 delivers input.
      await Future<void>.delayed(const Duration(milliseconds: 1));
      debugBackfillYields++;
    }
    if (copied > 0) {
      debugPrint('[openote/sync] backfilled $copied blob(s) into '
          '${store.blobsDir.path}');
    }
    return copied;
  }

  /// Re-read every blob the log names and check its bytes against its name.
  ///
  /// **A count is not a proof.** `missingBlobs()` asks `existsSync`, and
  /// `backfillBlobs` skips any hash that already has a file, so a blob written
  /// short by a full disk, or copied in half by a cloud client, is invisible to
  /// both: the notebook reports complete coverage while one of its pictures is
  /// rubbish. A spike stopped a backfill at 100 of 488 blobs, ran the v0.17
  /// migration to completion and it printed MIGRATION COMPLETE with
  /// `integrity_check` ok, having destroyed 193 image blocks across 40 pages —
  /// and that hole was merely *absent* bytes, which is the easy case to notice.
  /// Step 7 deletes the container's copy on the strength of this answer, so
  /// this is the last moment the wrong bytes can be told from the right ones.
  ///
  /// [read] supplies replacement bytes for a file that fails — the container's
  /// `blobs` table while it is still authoritative. A file whose bytes are
  /// wrong is **deleted and rewritten** from it (the only way, since
  /// `writeBlob` refuses to overwrite), and a file that is simply ABSENT is
  /// written fresh from it the same way — [BlobProof.missing] used to skip
  /// this and trust that `backfillBlobs` had already tried, but that is only
  /// true the moment a fresh open's backfill has just finished; a file
  /// deleted from `blobs/` an hour into a session (an antivirus quarantine, a
  /// cloud client evicting what it thinks it can re-fetch, a person tidying
  /// the folder by hand) sat there un-repaired until the notebook was closed
  /// and reopened, and every caller of [BlobProof] in between read `missing`
  /// as gospel that this computer's own copy was gone too — see
  /// `AppState._noteBlobProof`, which used to tell a user *"the pictures are
  /// still fine on this computer"* on the strength of a check that had never
  /// actually looked. Either failure — wrong bytes or none at all — is only
  /// reported [BlobProof.damaged] or [BlobProof.missing] once this has tried
  /// the container and it could not help either.
  ///
  /// **The hashing runs off this isolate, and that is not the usual pacing
  /// argument.** `backfillBlobs` yields a real millisecond per blob because its
  /// cost is a write and an fsync, and one blob is a short block. Hashing is
  /// CPU: measured on the owner's Honours-4, re-reading and re-hashing all 488
  /// blobs is 2.8 s of computation, and its worst SINGLE file — 1.8 MB of
  /// binary ink — is a 164 ms block on its own. A per-file yield cannot divide
  /// that, because one file is one block. So the read and the hash both go to a
  /// background isolate in batches, and the UI isolate does only the comparison
  /// and any repair.
  Future<BlobProof> proveBlobs({
    Uint8List? Function(String hash)? read,
    bool tidyAll = false,
  }) async {
    // Per proof, so a test can count this run's batches without having to
    // remember to reset first.
    debugHashIsolate = null;
    debugHashBatches = 0;
    final missing = <String>{};
    final repaired = <String>{};
    final damaged = <String>{};
    final salvaged = <String>{};
    final present = <String>[];

    // Built at most once, and only if something actually goes wrong: a
    // notebook whose blobs are all present never lists the directory at all.
    Map<String, File>? renamed;
    Uint8List? salvage(String hash) {
      renamed ??= store.renamedBlobCandidates();
      final f = renamed![hash];
      if (f == null) return null;
      try {
        final bytes = f.readAsBytesSync();
        // The name is the claim; the bytes are the proof. Anything that does
        // not hash to what it says it is stays where it is.
        return sha256Hex(bytes) == hash ? bytes : null;
      } catch (_) {
        return null;
      }
    }

    for (final ref in state.blobs) {
      final hash = ref.replaceFirst('sha256:', '');
      if (store.hasBlob(hash)) {
        present.add(hash);
        continue;
      }
      // No bytes at all — but not necessarily nowhere: try the container
      // before reporting a hole a fresh copy would have closed for free,
      // the same chance a merely-CORRUPTED file gets below.
      // The container first, unchanged; then a file a cloud client renamed,
      // which is the last place good bytes can still be hiding.
      final fromContainer = read?.call(hash);
      final fresh = (fromContainer != null && sha256Hex(fromContainer) == hash)
          ? fromContainer
          : salvage(hash);
      if (fresh != null) {
        try {
          store.writeBlob(hash, fresh);
          repaired.add(hash);
          if (fromContainer == null) salvaged.add(hash);
          continue;
        } catch (_) {
          // A read-only folder, a full disk — fall through to missing.
        }
      }
      missing.add(hash);
    }
    var checked = 0;
    for (var i = 0; i < present.length; i += _proveBatch) {
      final slice =
          present.sublist(i, math.min(i + _proveBatch, present.length));
      final actual = await _hashFiles(
          [for (final h in slice) store.blobFile(h)?.path ?? '']);
      for (var j = 0; j < slice.length; j++) {
        final hash = slice[j];
        checked++;
        if (actual[j] == hash) continue;
        // Wrong bytes, or unreadable. Either way the name is a lie, and
        // `writeBlob` would skip it for ever, so the file goes first.
        // Same ladder as above: the container, then a renamed copy. A file
        // holding the wrong bytes is exactly as repairable from a sibling as
        // an absent one, and a cloud client that renames also copies.
        final fromContainer = read?.call(hash);
        final fresh =
            (fromContainer != null && sha256Hex(fromContainer) == hash)
                ? fromContainer
                : salvage(hash);
        if (fresh != null) {
          try {
            store.discardBlob(hash);
            store.writeBlob(hash, fresh);
            repaired.add(hash);
            if (fromContainer == null) salvaged.add(hash);
          } catch (_) {
            // A read-only folder, a full disk. The wrong file may now be gone,
            // and that is deliberate: a hash with no bytes is honestly reported
            // by `missingBlobs()`, where a hash with the wrong bytes is not.
            damaged.add(hash);
          }
        } else {
          damaged.add(hash);
        }
      }
      // The `await` above already hands the loop back, so this is belt and
      // braces for the repair path's writes — and a REAL millisecond, never
      // `Duration.zero`: on Windows a zero timer is posted work due
      // immediately, so the Win32 message loop never goes idle and input
      // starves for the whole run.
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
    // **After the repair, and only for blobs whose bytes are now proven.**
    // Every hash that reached here either verified in place or was rewritten
    // from verified bytes, so a stray copy of one is genuinely redundant.
    // `tidyRenamedCopies` re-hashes before deleting anything regardless,
    // because a deletion in `blobs/` replicates to every other device.
    //
    // **Only when something was actually wrong.** Tidying needs a directory
    // listing, and a notebook whose blobs are all present must not pay for one
    // — that is the property `renamedBlobCandidates` is lazy to preserve. A
    // notebook that repaired nothing has nothing to tidy from: stray copies
    // only exist where a cloud client has been renaming, and renaming is what
    // puts a hash in `repaired` in the first place.
    //
    // **Except for copies a repair left before this tidy existed** (backlog
    // §1.12): 17 files on the owner's notebook, all from one repair, and with
    // nothing left to repair no later open would ever look for them — nor
    // retry a copy a cloud client had locked. [tidyAll] is the one look for
    // those, which the app asks for once per notebook.
    final tidied = repaired.isEmpty && !tidyAll
        ? 0
        : store.tidyRenamedCopies(
            [...present, ...repaired].where((h) => !damaged.contains(h)));
    return BlobProof(
        checked: checked,
        missing: missing,
        repaired: repaired,
        damaged: damaged,
        tidied: tidied,
        salvaged: salvaged);
  }

  /// How many blob files one background hash costs. Big enough that isolate
  /// spawn is noise against the hashing, small enough that a batch of huge ink
  /// blobs cannot make the notebook feel stuck at open.
  static const int _proveBatch = 32;

  /// **Which isolate the last background hash actually ran on**, and how many
  /// batches it took. Written by [_hashFiles], read only by a test.
  ///
  /// `proveBlobs` promises the hashing happens off the UI isolate, and that
  /// promise had only a wall-clock proxy behind it: a 1 ms `Timer.periodic`
  /// whose tick count stood in for "the window was free". On a loaded machine
  /// the OS starves that timer with the code entirely correct — observed at
  /// 6–9 ticks against a threshold of 10 — so the test failed for a reason
  /// that had nothing to do with the property.
  ///
  /// The isolate's own name is the property itself, reported from inside and
  /// compared against this isolate's. It is deliberately a NAME and not a
  /// flag, because a flag can only say "it did not run here", which a version
  /// that stopped hashing in the background altogether would also satisfy —
  /// silently. See `blob_proof_test.dart`.
  ///
  /// Static, so two notebooks proving at the same time would interleave these
  /// — which is why nothing in the app reads them, and why a test that does
  /// proves one notebook at a time. They are a record of the last hand-off,
  /// not a tally.
  @visibleForTesting
  static String? debugHashIsolate;
  @visibleForTesting
  static int debugHashBatches = 0;

  /// **How many times the last backfill handed the event loop back.**
  ///
  /// One per blob copied, which is the fact its test was reaching for through
  /// a tick count. Same reasoning as [debugHashIsolate]: the pacing is a
  /// property of this loop and can be counted here, where a 1 ms timer's
  /// luck does not come into it.
  @visibleForTesting
  static int debugBackfillYields = 0;

  /// Read and SHA-256 each path, off this isolate, in order.
  ///
  /// Returns null for a path it could not read — a permission error, a file a
  /// cloud client has locked. "I could not check" must never come back looking
  /// like a match, and null matches no hash.
  static Future<List<String?>> _hashFiles(List<String> paths) async {
    final done = await offThread(() => (
          // One string read, sent back once per 32 files. See
          // [debugHashIsolate] for what it buys.
          where: offThreadName,
          hashes: <String?>[
            for (final path in paths)
              () {
                try {
                  return sha256Hex(File(path).readAsBytesSync());
                } catch (_) {
                  return null;
                }
              }()
          ],
        ));
    debugHashIsolate = done.where;
    debugHashBatches++;
    return done.hashes;
  }

  // ── Ingestion: other devices' logs ───────────────────────────────────

  /// Ops from OTHER devices that this device has not applied yet.
  ///
  /// The watermark is per foreign device, stored locally. It is not "what
  /// exists" but "what I have folded into my container" — those differ exactly
  /// when another device has synced a log in, which is the whole point.
  ///
  /// **A STAGING BUFFER, SORTED ONCE, APPLIED AS ONE BATCH.**
  /// `OpLogStore.readDeviceFrom`
  /// is paced — it hands the event loop back every half megabyte — so this
  /// method now spans many turns instead of blocking for the ~1,008 ms one
  /// 64.6 MB log costs to parse. What it must NOT become is a per-device read
  /// cap: reading "the next N ops from each device" and folding them would
  /// apply ops in ARRIVAL order, and [Materializer.apply] is last-writer-wins
  /// by application order. Two devices whose logs arrived in different orders
  /// would then hold different content for the same page, for ever, with
  /// nothing to notice it — far worse than a slow fold.
  ///
  /// What keeps that from happening is structural: every op that any device
  /// contributed to this batch is in `out` before the sort runs, the sort is
  /// [Op.compare] (the deterministic total order), and the caller applies the
  /// returned list and nothing else. So the value returned here is the same
  /// list it was when the parse ran in one block — the yields move when the
  /// work happens, not what the answer is.
  Future<List<Op>> pendingForeignOps(
      Object? Function(String key) readSetting) async {
    // One listing — on a cloud-folder notebook it is real I/O.
    final (:devices, :strays) = store.logNames();
    final seen = <String, int>{};
    final hints = <String, ResumeHint>{};
    for (final name in [...devices, ...strays]) {
      if (name == device.id) continue;
      final isDevice = devices.contains(name);
      final have =
          (readSetting(foreignSeqKey(notebookId, name)) as num?)?.toInt() ?? 0;
      if (isDevice) seen[name] = have;
      // **From where we left off, not from the beginning.** Reading every
      // log whole on every pull measured 1,977 ms on a real notebook, on the
      // UI thread, even when nothing had changed. The offset is only a hint
      // now: [LogDirOpSource] checks the op ending at it before trusting it.
      // A conflict copy has one too, under its file name (the key 1.0.x
      // kept for it when it read the copy as a device).
      final at =
          (readSetting(foreignOffsetKey(notebookId, name)) as num?)?.toInt();
      if (at == null || at <= 0) continue;
      final named = _parseHintOp(readSetting(foreignHintKey(notebookId, name)));
      if (named != null) {
        hints[name] = (offset: at, seq: named.seq, lamport: named.lamport);
      } else {
        // An offset written before the op was kept beside it: take the op
        // there as the one it names, if it is one this device has applied.
        final op = store.opEndingAt(name, at);
        if (op != null && state.hasApplied(op)) {
          hints[name] = (offset: at, seq: op.seq, lamport: op.lamport);
        }
      }
    }
    // Built locally and swapped in at the end: a second caller could land
    // inside the paced read, and a half-filled hint map would hand
    // [commitPulled] an offset past ops the container never received.
    final source = LogDirOpSource(store,
        self: device.id, hints: hints, applied: state.hasApplied);
    final batch = await source.opsAfter(seen);
    lastBatch = batch;
    if (batch.hasProblems) {
      debugPrint('[openote/sync] $notebookId: '
          '${[...batch.gaps, ...batch.duplicates].join('; ')}'
          '${batch.strays.isEmpty ? '' : ' copies: ${batch.strays.join(', ')}'}'
          '${batch.forks.isEmpty ? '' : ' replaced logs: ${batch.forks.join(', ')}'}');
    }
    // An op under this device's id that it never wrote (every op it wrote is
    // applied, so only another writer's is left in the batch): another
    // install writes as this device, and their seqs collide. Fork before the
    // next append (as [_checkOwnLog] does).
    if (batch.selfSeq > 0 && !takenOver) {
      debugPrint('[openote/sync] $notebookId: a copy holds seq '
          '${batch.selfSeq} under this device\'s id; forking');
      takenOver = true;
      onTakenOver?.call();
    }
    _resumeAt
      ..clear()
      ..addAll(source.hints);
    _pulledThrough
      ..clear()
      ..addAll(batch.through);
    // THE WHOLE BATCH, IN ONE SORT ([LogDirOpSource] sorts it), BEFORE
    // ANYTHING IS APPLIED: a partially ordered fold is a divergence.
    return batch.ops;
  }

  /// Per device, the seq watermark the last [pendingForeignOps] reached.
  final Map<String, int> _pulledThrough = {};

  /// The last [pendingForeignOps]'s batch is in the container: move every
  /// device's seq watermark and every file's resume mark to where it read.
  /// The ink layout this notebook may write ([FormatGate.inkWriteVersion]),
  /// read from the device files once and again after each pull (a device
  /// that updated, or a new one, is seen there).
  int get inkWriteVersion =>
      _inkWriteVersion ??= FormatGate.inkWriteVersion(store);
  int? _inkWriteVersion;

  void commitPulled(void Function(String key, Object? value) writeSetting) {
    _inkWriteVersion = null;
    _pulledThrough.forEach((dev, seq) {
      if (dev != device.id) {
        writeSetting(foreignSeqKey(notebookId, dev), seq);
      }
    });
    _resumeAt.forEach((name, at) {
      writeSetting(foreignOffsetKey(notebookId, name), at.offset);
      writeSetting(foreignHintKey(notebookId, name), '${at.seq}:${at.lamport}');
    });
  }

  // ── Two versions of a box (conflict copies) ──────────────────────────

  /// Boxes with two versions that could not be put together, for the person
  /// to choose between ([findBoxVersions]). The log is read off the UI
  /// thread, and only when two versions of one op were folded at all.
  Future<List<BoxVersions>> versionChoices() async {
    if (state.divergent.isEmpty) return const [];
    final dirPath = store.dir.path;
    final all = await offThread(() => OpLogStore(Directory(dirPath)).readAll());
    return findBoxVersions(state, all);
  }

  /// Keep [box] (one of [c]'s versions; null removes the box): recorded as
  /// a whole `block.set` (or a removal) later than every version, so each
  /// replay ends at it. The page is then behind until the pull writes it.
  void keepVersion(BoxVersions c, Map<String, dynamic>? box) {
    _commit([
      box == null
          ? _op(OpKind.blockRemove, {'pageId': c.pageId, 'blockId': c.blockId})
          : _op(OpKind.blockSet, {
              'pageId': c.pageId,
              'block': {...box, 'id': c.blockId}
            }),
    ]);
    containerBehind.add(c.pageId);
  }

  /// Keep the current box and put every other version beside it as a box of
  /// its own. Nothing is lost whichever version was right.
  void keepBoth(BoxVersions c) {
    final present = [
      if (c.current != null) c.current!,
      for (final o in c.others)
        if (o != null) o
    ];
    if (present.isEmpty) return keepVersion(c, null);
    _commit([
      _op(OpKind.blockSet, {
        'pageId': c.pageId,
        'block': {...present.first, 'id': c.blockId}
      }),
      for (final o in present.skip(1))
        _op(OpKind.blockSet, {'pageId': c.pageId, 'block': besideCopy(o)}),
    ]);
    containerBehind.add(c.pageId);
  }

  /// What the last [pendingForeignOps] found besides ops: gaps, duplicates,
  /// stray log copies and replaced logs, for the sync status.
  OpBatch? lastBatch;

  static ({int seq, int lamport})? _parseHintOp(Object? v) {
    if (v is! String) return null;
    final parts = v.split(':');
    if (parts.length != 2) return null;
    final seq = int.tryParse(parts[0]), lamport = int.tryParse(parts[1]);
    return seq == null || lamport == null ? null : (seq: seq, lamport: lamport);
  }

  /// The seq and Lamport of the op ending at [foreignOffsetKey]'s offset,
  /// as `seq:lamport`, so the offset can be checked before it is trusted.
  static String foreignHintKey(String notebookId, String device) =>
      'syncSeenAtOp:$notebookId:$device';

  /// **Pages whose container copy is older than [state]**: other devices'
  /// ops for them are folded into the replay and not yet written into the
  /// container (sync-core-rework.md D1, D3).
  ///
  /// Filled at open from the watermarks (ops above them were never written
  /// into the container) and by [applyForeign]; emptied page by page by
  /// [wroteThrough] once the pull has written each one. It replaces the old
  /// all-or-nothing `foreignPending` guard: a save no longer needs it, because
  /// [recordEdit] records only what the user changed, but a batch job that
  /// rewrites pages from their container copy (a conversion, the video sweep)
  /// asks it whether the copy it would read is behind.
  final Set<String> containerBehind = {};

  /// The tree in [state] has changes the container has not had: the next
  /// pull writes the whole tree, as it does after another device's tree ops.
  bool treeBehind = false;

  /// This device's own log was written from elsewhere (a server's copy of
  /// it, for a notebook moved there from a cloud folder) while no recorder
  /// was open: the replay at open folded it, but the container never had
  /// it, which for every other own op it can assume. The pages those ops
  /// touch are behind, and so is the tree.
  void ownLogArrived() {
    var tree = false;
    for (final op in store.readDevice(device.id)) {
      for (final k in keysOf(op)) {
        if (k.startsWith('page:')) containerBehind.add(k.substring(5));
      }
      if (op.kind == OpKind.nodeUpsert ||
          op.kind == OpKind.nodeDelete ||
          op.kind == OpKind.nodeRestore ||
          op.kind == OpKind.nodePurge) {
        tree = true;
      }
    }
    if (tree) treeBehind = true;
  }

  /// The pull has written [state]'s copy of [pages] into the container.
  void wroteThrough(Iterable<String> pages) => containerBehind.removeAll(pages);

  static String foreignSeqKey(String notebookId, String device) =>
      'syncSeen:$notebookId:$device';

  /// Fold [ops] into this device's replayed state and report what changed, so
  /// the caller can write exactly those pages and nodes into the container.
  ///
  /// Returns the affected page ids and whether the node tree moved. Note the
  /// ops are applied to the SAME state the recorder diffs against — otherwise
  /// the next local save would re-record the remote's changes as if they were
  /// ours, doubling every incoming edit.
  ({Set<String> pages, bool treeChanged}) applyForeign(List<Op> ops) {
    final changed = _applyForeignOps(ops);
    // The slow path, on this thread: for tests and callers that cannot wait.
    // The pull uses [applyForeignAsync], which reads off the UI thread.
    if (state.staleKeys.isNotEmpty) {
      final all = store.readAll();
      state.rebuildStale((k) => all.where((o) => keysOf(o).contains(k)));
    }
    return changed;
  }

  /// [applyForeign], with the slow path's log read off the UI thread.
  Future<({Set<String> pages, bool treeChanged})> applyForeignAsync(
      List<Op> ops) async {
    final changed = _applyForeignOps(ops);
    final stale = state.staleKeys;
    if (stale.isNotEmpty) {
      final found = await _opsForKeys(store.dir.path, stale);
      debugSlowPathIsolate = found.where;
      state.rebuildStale((k) => found.ops[k] ?? const <Op>[]);
    }
    return changed;
  }

  ({Set<String> pages, bool treeChanged}) _applyForeignOps(List<Op> ops) {
    final pages = <String>{};
    var treeChanged = false;
    for (final op in ops) {
      switch (op.kind) {
        case OpKind.blockSet:
        case OpKind.blockRemove:
        case OpKind.pageProps:
        case OpKind.inkStrokes:
        case OpKind.blockPatch:
          final pid = op.map['pageId'];
          if (pid is String) pages.add(pid);
        case OpKind.nodeUpsert:
        case OpKind.nodeDelete:
        case OpKind.nodeRestore:
        case OpKind.nodePurge:
          treeChanged = true;
        case OpKind.blobPut:
        case OpKind.blobForget:
        case OpKind.notebookMeta:
        case OpKind.unknown:
          break;
      }
      state.apply(op);
      // Keep our Lamport clock ahead of everything seen, or our next op would
      // sort before theirs and replicas would order history differently.
      if (op.lamport > _lamport) _lamport = op.lamport;
    }
    containerBehind.addAll(pages);
    return (pages: pages, treeChanged: treeChanged);
  }

  /// Hidden edits already repaired (or found to need nothing), by my op and
  /// the op that hid it, so a page the next pull touches is not read again.
  final Set<String> _repairsDone = {};

  /// How many boxes [repairHidden] wrote an op for, across all recorders.
  @visibleForTesting
  static int debugRepairs = 0;

  /// **The author repairs its hidden edits** (S9, ADR-0009 §3, Option B).
  ///
  /// After a fold, for each box on [pages] this device has written: if the
  /// replay no longer shows my last edit because another device's op had
  /// not seen it (its `b` is older than my edit), or my edit was refused (a
  /// patch whose base an earlier op, arriving late, changed), the two were
  /// made at once and mine is lost. Only the author can tell, so only the
  /// author acts, with ordinary ops every build reads:
  /// - text and other fields: merged three ways from what both started from
  ///   (text spliced, both kept where they overlap); a field both changed
  ///   that cannot be put together keeps theirs and mine goes beside it as
  ///   a copy;
  /// - a drawing: stroke by stroke ([mergeInk]), or mine beside it when a
  ///   version cannot be opened;
  /// - a box they removed while I edited it: put back, with my edit;
  /// - a box I removed while they edited it: theirs stands (nothing is lost).
  ///
  /// An op from a build before `b` has none and means "saw everything", so a
  /// 1.0.x device's edit is never taken as having hidden mine (today's
  /// behaviour). Returns the pages it wrote to, which are then behind.
  Future<Set<String>> repairHidden() async {
    final found = _hiddenMine(state.pages.keys);
    if (found.isEmpty) return const {};
    final read = await _opsForKeys(
        store.dir.path, {for (final f in found) 'page:${f.$1}'});
    return _repair(found, read.ops);
  }

  /// [repairHidden] for one page, on this thread, before a save records
  /// over it. A cold start replays other devices' ops at open, with no pull,
  /// so the first save can meet a box whose replay hides my edit. Merged
  /// against that, my words would read as removed by the other person.
  /// Rare (the pull repairs as it folds), so the log read here is too.
  void repairHiddenOn(String pageId) {
    final found = _hiddenMine([pageId]);
    if (found.isEmpty) return;
    final key = 'page:$pageId';
    _repair(found, {
      key: [
        for (final o in store.readAll())
          if (keysOf(o).contains(key)) o
      ]
    });
  }

  /// Boxes on [pages] with an edit of mine the replay hides, not yet seen to.
  List<(String, String, BlockMark, BlockMark?)> _hiddenMine(
      Iterable<String> pages) {
    final found = <(String, String, BlockMark, BlockMark?)>[];
    // Every page, not only the ones a fold touched: a cold start replays
    // other devices' ops at open, with no fold. A page with nothing hidden
    // costs one map lookup.
    for (final pid in pages) {
      final page = state.pages[pid];
      if (page == null || page.hidden.isEmpty) continue;
      page.hidden.forEach((bid, byDevice) {
        final h = byDevice[device.id];
        if (h == null || (h.by == null && !h.mine.hasBase)) return;
        if (_repairsDone.contains(_repairKey(pid, bid, h))) return;
        found.add((pid, bid, h.mine, h.by));
      });
    }
    return found;
  }

  Set<String> _repair(List<(String, String, BlockMark, BlockMark?)> found,
      Map<String, List<Op>> byKey) {
    final out = <Op>[];
    final wrote = <String>{};
    for (final (pid, bid, m, by) in found) {
      _repairsDone.add(_repairKey(pid, bid, (mine: m, by: by)));
      // Through the base stamps, not the sorted log: an op of theirs can
      // sort before mine without this device having seen it.
      final history = BoxHistory(byKey['page:$pid'] ?? const <Op>[], pid, bid);
      final mineOp = history.find(m.stamp);
      if (mineOp == null || m.kind == OpKind.blockRemove) continue;
      final mine = history.boxAfter(mineOp);
      if (mine == null) continue;
      final theirs = state.pages[pid]?.blocks[bid];
      final w = state.pages[pid]?.winner(bid);
      final theirsOp = w == null ? null : history.find(w.stamp);
      final from = theirsOp == null ? null : history.common(mineOp, theirsOp);
      final base = from == null ? null : history.boxAfter(from);
      final repair = _repairOps(pid, base, mine, theirs);
      if (repair.isEmpty) continue;
      debugRepairs++;
      out.addAll(repair);
      wrote.add(pid);
    }
    _commit(out);
    if (out.isNotEmpty) {
      for (var q = _committedSeq - out.length + 1; q <= _committedSeq; q++) {
        debugRepairSeqs.add(q);
      }
    }
    containerBehind.addAll(wrote);
    return wrote;
  }

  /// The seqs of this recorder's repair ops, for the harness: written for a
  /// box the person did not touch, on purpose.
  @visibleForTesting
  final Set<int> debugRepairSeqs = {};

  static String _repairKey(
          String pid, String bid, ({BlockMark mine, BlockMark? by}) h) =>
      '$pid/$bid/${h.mine.stamp}/${h.by?.stamp}';

  /// The ops that put my version [mine] of a box back beside or into
  /// [theirs] (null: they removed it), from [base].
  List<Op> _repairOps(String pid, Map<String, dynamic>? base,
      Map<String, dynamic> mine, Map<String, dynamic>? theirs) {
    Map<String, dynamic> fresh(Map<String, dynamic> j) =>
        jsonDecode(canonicalJson(j)) as Map<String, dynamic>;
    if (theirs == null) {
      return [
        _op(OpKind.blockSet, {'pageId': pid, 'block': fresh(mine)})
      ];
    }
    final theirsJson = canonicalJson(theirs);
    if (canonicalJson(mine) == theirsJson) return const [];
    final b = base == null ? null : fresh(base);
    if (mine['type'] == 'ink' &&
        (inkInBlob(mine) || inkInBlob(theirs) || (b != null && inkInBlob(b)))) {
      if (b == null) {
        return [
          _op(OpKind.blockSet,
              {'pageId': pid, 'block': besideCopy(fresh(mine))})
        ];
      }
      return _mergeInkOps(pid, b, fresh(mine), fresh(theirs), theirsJson);
    }
    var clash = false;
    final merged =
        mergeJson(b ?? const <String, dynamic>{}, fresh(mine), fresh(theirs),
            onClash: (path) {
      if (path == 'type' || path.startsWith('content')) clash = true;
    }) as Map<String, dynamic>;
    final out = <Op>[];
    if (canonicalJson(merged) != theirsJson) {
      out.add(_op(OpKind.blockSet, {'pageId': pid, 'block': fresh(merged)}));
    }
    if (clash) {
      out.add(_op(
          OpKind.blockSet, {'pageId': pid, 'block': besideCopy(fresh(mine))}));
    }
    return out;
  }

  /// The materialised page after ingestion, in the container's mirror shape.
  Map<String, dynamic> materialisedPage(String pageId) =>
      state.pageMirror(pageId);

  /// Live nodes after ingestion.
  List<MatNode> materialisedNodes() => state.liveNodes();

  /// Nodes the log says are deleted. Needed because writing only the live ones
  /// makes a remote delete invisible — the node simply stays in the container,
  /// which is delete-LOSES, the opposite of the decision.
  List<String> materialisedDeletedIds() => [
        for (final n in state.nodes.values)
          if (n.deletedAt != null) n.id
      ];

  /// The same nodes, each with the instant the **log** recorded.
  ///
  /// The pull used to write only the ids and let `Repository.softDeleteNode`
  /// stamp this device's own clock, which quietly made two things untrue: two
  /// devices disagreed about when a page had been deleted, so its thirty-day
  /// retention ran out at a different moment on each, and the container stopped
  /// matching its own log — invisible until `rebuildContainerFromLog` compared
  /// them, and then a rebuild refused on any joined notebook with something in
  /// its recycle bin.
  List<(String, int)> materialisedDeletions() => [
        for (final n in state.nodes.values)
          if (n.deletedAt != null) (n.id, n.deletedAt!)
      ];

  /// Where [pendingForeignOps] stopped reading each file, this call.
  ///
  /// Not persisted here: only [commitPulled] writes it, once the batch has
  /// reached the container.
  final Map<String, ResumeHint> _resumeAt = {};

  /// The byte offset watermark, beside [foreignSeqKey].
  static String foreignOffsetKey(String notebookId, String device) =>
      'syncSeenAt:$notebookId:$device';

  /// Blobs referenced by ops whose bytes are not in `blobs/`. Empty means a
  /// rebuild from this log could reconstruct the notebook's content in full.
  ///
  /// A notebook with [materialiseBlobs] off reports **all** of them, and that is
  /// the honest answer rather than a bug: its log genuinely cannot supply those
  /// bytes yet. It is also the list a "prepare this for sync" action wants —
  /// though the backfill works from the container's index, which is the superset.
  Set<String> missingBlobs() {
    final have = store.blobHashes();
    return {
      for (final h in state.blobs)
        if (!have.contains(h.replaceFirst('sha256:', ''))) h
    };
  }

  /// Blocks [recordEdit] merged three ways, across all recorders: lets the
  /// harness show its seeds reach the merge.
  @visibleForTesting
  static int debugMerges = 0;

  /// [state]'s copy of [pageId], as a [PageSnapshot].
  PageSnapshot stateSnapshot(String pageId) {
    final prev = state.pages[pageId];
    return prev == null
        ? PageSnapshot.empty(pageId)
        : PageSnapshot.ofJson(pageId, prev.blocks, prev.props);
  }

  /// "Make the log say this page is [blocks] and [props]": [recordEdit] with
  /// [state]'s own copy as the before.
  ///
  /// **Not for the save path, or for anything that read the page from the
  /// container.** [state] can hold other devices' work the container has
  /// not been given yet, and diffing against it reads that work's absence as
  /// the user removing it (#60, #62). Only a caller that is the notebook's one
  /// writer (a brand-new notebook being imported) or a test means this. A
  /// source test keeps it out of `lib/`.
  @visibleForTesting
  void page(String pageId, List<Block> blocks, PageProps props) => recordEdit(
        before: stateSnapshot(pageId),
        after: PageSnapshot.of(pageId, blocks, props),
      );

  /// **Record what the user changed between [before] and [after]**
  /// (sync-core-rework.md D1).
  ///
  /// [before] is the page as the caller last received it: for the editor,
  /// what it loaded or last saved; for a batch job, the container copy it read
  /// before changing it. Both must be in the stored shape.
  ///
  /// - A block that is the same in both produces nothing, whatever [state]
  ///   holds for it. So a block another device added, which the editor never
  ///   had, cannot be removed by a save, and a block another device changed
  ///   cannot be reverted by one.
  /// - A block in [before] and not in [after] is a removal the user made. If
  ///   another device has changed it since (state differs from before), it is
  ///   kept: a removal must never take somebody else's newer work with it.
  /// - A block the user changed is diffed against [state]'s copy, because
  ///   other devices apply the op to the copy they have. If [state]'s copy
  ///   also changed since [before], the two edits are merged three ways
  ///   ([mergeJson]: text spliced, ink by stroke id, other fields by who
  ///   changed them) and the merged block is recorded as a `block.set`.
  /// - Props the same way, field by field.
  /// **Is the replay's copy of a block the one the editor was given?**
  ///
  /// [base] is in the stored form (read back through `Block`, every field
  /// written out), and the replay's copy is whatever the other device wrote.
  /// A device that wrote fewer fields (an older build, a hand-made op) gives
  /// the same block in a shorter form, and a plain compare called it changed
  /// elsewhere, so the person's delete of it was never recorded: it went from
  /// this container and came back everywhere else. So each field the other
  /// device wrote is compared as `Block` reads it; a field it did not write it
  /// cannot have changed, and here only has a default filled in (a fresh
  /// `createdAt`, say).
  static bool _sameBlock(Map<String, dynamic> theirs, String base) {
    if (canonicalJson(theirs) == base) return true;
    try {
      final copy = jsonDecode(jsonEncode(theirs)) as Map<String, dynamic>;
      final read = Block.fromJson(copy).toJson();
      final mine = (jsonDecode(base) as Map).cast<String, dynamic>();
      final mineRead = Block.fromJson(mine).toJson();
      for (final k in theirs.keys) {
        if (!read.containsKey(k)) {
          // A field `Block` does not know: compared as written.
          if (canonicalJson(theirs[k]) != canonicalJson(mine[k])) return false;
          continue;
        }
        if (canonicalJson(read[k]) != canonicalJson(mineRead[k])) return false;
      }
      return true;
    } catch (_) {
      // Unreadable: not provably the same, so the removal is not recorded.
      return false;
    }
  }

  void recordEdit({required PageSnapshot before, required PageSnapshot after}) {
    final pageId = after.pageId;
    repairHiddenOn(pageId);
    final prev = state.pages[pageId];
    final ops = <Op>[];
    // **What the log never had.** A page the container and the replay agree
    // on, apart from content the log was never given (a page or its props
    // written straight into the container when it was made; an edit an older
    // build saved without recording), gets that content recorded now, as
    // every save did before. Additions only, and never on a page that is
    // behind: there an absence in the replay may be another device's removal.
    final backfill = !containerBehind.contains(pageId);

    for (final e in after.blocks.entries) {
      final id = e.key, mine = e.value;
      final base = before.blocks[id];
      final theirsMap = prev?.blocks[id];
      // Canonical compare: an unchanged block must not produce an op, or every
      // autosave would append the whole page and the log would grow without
      // bound.
      if (base == mine) {
        if (backfill && theirsMap == null) {
          ops.add(_op(OpKind.blockSet, {
            'pageId': pageId,
            'block': jsonDecode(mine) as Map<String, dynamic>,
          }));
        }
        continue;
      }
      final theirs = theirsMap == null ? null : canonicalJson(theirsMap);
      if (theirs == mine) continue;
      // Decoded afresh: the op and the replayed state must not share a map
      // with anything the caller still holds.
      if (base != null && theirs != null && theirs != base) {
        final b = jsonDecode(base) as Map<String, dynamic>;
        final m = jsonDecode(mine) as Map<String, dynamic>;
        final t = jsonDecode(theirs) as Map<String, dynamic>;
        if (m['type'] == 'ink' &&
            (inkInBlob(b) || inkInBlob(m) || inkInBlob(t))) {
          ops.addAll(_mergeInkOps(pageId, b, m, t, theirs));
          continue;
        }
        final merged = mergeJson(b, m, t);
        debugMerges++;
        if (canonicalJson(merged) == theirs) continue;
        ops.add(_op(OpKind.blockSet, {
          'pageId': pageId,
          'block': jsonDecode(canonicalJson(merged)) as Map<String, dynamic>,
        }));
        continue;
      }
      final json = jsonDecode(mine) as Map<String, dynamic>;
      ops.add(theirsMap == null
          ? _op(OpKind.blockSet, {'pageId': pageId, 'block': json})
          : _blockOp(pageId, theirsMap, json));
    }
    for (final e in before.blocks.entries) {
      if (after.blocks.containsKey(e.key)) continue;
      final theirsMap = prev?.blocks[e.key];
      // Already gone, or changed elsewhere since the user last saw it.
      if (theirsMap == null || !_sameBlock(theirsMap, e.value)) continue;
      ops.add(_op(OpKind.blockRemove, {'pageId': pageId, 'blockId': e.key}));
    }

    final mineProps = after.props;
    final noProps = prev == null || prev.props.isEmpty;
    if (mineProps != null &&
        (mineProps != before.props || (backfill && noProps))) {
      final theirsProps = noProps ? null : canonicalJson(prev.props);
      if (theirsProps != mineProps) {
        final baseProps = before.props;
        final target = (baseProps != null &&
                theirsProps != null &&
                theirsProps != baseProps)
            ? canonicalJson(mergeJson(jsonDecode(baseProps),
                jsonDecode(mineProps), jsonDecode(theirsProps)))
            : mineProps;
        if (target != theirsProps) {
          ops.add(_op(OpKind.pageProps,
              {'pageId': pageId, 'props': jsonDecode(target)}));
        }
      }
    }
    _commit(ops);
    // Every caller has just written [after] into the container. Where the
    // replay holds more than that (another device's block, a merge), the
    // container copy is behind it until the pull writes the page through.
    if (_sameAsState(after)) {
      containerBehind.remove(pageId);
    } else {
      containerBehind.add(pageId);
    }
  }

  /// **A drawing changed here and on another device** (S7): the strokes are
  /// merged one by one into a new blob ([mergeInk]) and recorded as a
  /// `block.set`. When a version cannot be opened (its blob has not arrived),
  /// nothing is guessed: my drawing is kept as a second box in the same place,
  /// over theirs, so neither is lost.
  List<Op> _mergeInkOps(
      String pageId,
      Map<String, dynamic> base,
      Map<String, dynamic> mine,
      Map<String, dynamic> theirs,
      String theirsJson) {
    debugMerges++;
    final merged =
        mergeInk(base, mine, theirs, read: store.readBlob, write: (bytes) {
      final hash = sha256Hex(bytes);
      blob(hash, inkMimeType, bytes.length, bytes);
      return hash;
    });
    if (merged == null) {
      debugInkKeptBeside++;
      final copy = Map<String, dynamic>.of(mine)
        ..['id'] = newId()
        ..remove('groupId');
      return [
        _op(OpKind.blockSet, {'pageId': pageId, 'block': copy})
      ];
    }
    final json = canonicalJson(merged);
    if (json == theirsJson) return const [];
    return [
      _op(OpKind.blockSet,
          {'pageId': pageId, 'block': jsonDecode(json) as Map<String, dynamic>})
    ];
  }

  /// How many drawings [recordEdit] kept as a second box because a version
  /// could not be opened. For tests.
  @visibleForTesting
  static int debugInkKeptBeside = 0;

  /// Whether [state]'s copy of the page is exactly [snap].
  bool _sameAsState(PageSnapshot snap) {
    final page = state.pages[snap.pageId];
    if (page == null) return snap.blocks.isEmpty;
    if (page.blocks.length != snap.blocks.length) return false;
    if (snap.props != canonicalJson(page.props)) return false;
    for (final e in page.blocks.entries) {
      final mine = snap.blocks[e.key];
      if (mine == null || mine != canonicalJson(e.value)) return false;
    }
    return true;
  }

  /// One changed block, as the smallest op that turns [before] (the replayed
  /// copy) into [json].
  Op _blockOp(
      String pageId, Map<String, dynamic> before, Map<String, dynamic> json) {
    // Ink gets a per-stroke diff when it pays. An imported page's ink is ONE
    // block holding every stroke (multi-MB serialized); recording an erase
    // gesture as a whole `block.set` was 50–1000× write amplification.
    if (json['type'] == 'ink') {
      final inkOp = _diffInk(pageId, before, json);
      if (inkOp != null) return inkOp;
    }
    // And text gets a per-edit splice, for the same reason and with the same
    // fallback. This is the big one by volume: on a real workspace, text
    // `block.set` was 52.6% of the entire log.
    final textOp = _diffText(pageId, before, json);
    if (textOp != null) return textOp;
    return _op(OpKind.blockSet, {'pageId': pageId, 'block': json});
  }

  /// **Diff two versions of a block into one [OpKind.blockPatch], or null.**
  ///
  /// Null — meaning "record the whole block" — in every case this cannot
  /// express exactly, and the list is deliberately long. A patch that is
  /// nearly right is worse than a `block.set` that is simply large.
  ///
  ///  * anything outside `content` changed beyond geometry;
  ///  * `content` gained or lost a key;
  ///  * more than one value in `content` changed;
  ///  * the one that changed is not a string on both sides;
  ///  * the resulting op would not actually be smaller — a rewritten
  ///    paragraph has no useful common prefix, and half a block plus an
  ///    envelope is bigger than the block.
  ///
  /// One changed string covers a paragraph, a code block and an equation's
  /// source without naming any of them, which is why it tests the shape rather
  /// than the block's `type`.
  Op? _diffText(
      String pageId, Map<String, dynamic> before, Map<String, dynamic> after) {
    final blockId = after['id'] as String?;
    if (blockId == null) return null;

    // The envelope, apart from what the op can carry itself.
    const carried = {'content', 'x', 'y', 'w', 'h', 'rotation', 'updatedAt'};
    Map<String, dynamic> envelope(Map<String, dynamic> b) => {
          for (final e in b.entries)
            if (!carried.contains(e.key)) e.key: e.value,
        };
    if (canonicalJson(envelope(before)) != canonicalJson(envelope(after))) {
      return null;
    }

    final beforeContent = (before['content'] as Map?)?.cast<String, dynamic>();
    final afterContent = (after['content'] as Map?)?.cast<String, dynamic>();
    if (beforeContent == null || afterContent == null) return null;
    if (beforeContent.length != afterContent.length) return null;

    String? key;
    for (final e in afterContent.entries) {
      if (!beforeContent.containsKey(e.key)) return null;
      if (canonicalJson(beforeContent[e.key]) == canonicalJson(e.value)) {
        continue;
      }
      if (key != null) return null; // two changed values: not one splice
      key = e.key;
    }
    if (key == null) return null; // nothing in content moved; geometry only
    final old = beforeContent[key];
    final now = afterContent[key];
    if (old is! String || now is! String) return null;

    final splice = spliceBetween(old, now);
    if (splice == null) return null;

    final op = _op(
      OpKind.blockPatch,
      {
        'pageId': pageId,
        'blockId': blockId,
        'k': key,
        'base': textFingerprint(old),
        'at': splice.at,
        'del': splice.del,
        'ins': splice.ins,
        if (after['updatedAt'] != null) 'updatedAt': after['updatedAt'],
        if (_geometryMoved(before, after))
          'rect': {
            for (final g in const ['x', 'y', 'w', 'h'])
              if (after[g] != null) g: after[g],
          },
      },
      version: opPatchVersion,
    );
    // **Only when it pays, and it has to pay properly.** Both candidates are
    // encoded and compared rather than estimated from lengths.
    //
    // The margin is not arbitrary and it is not tuning. A patch is not simply
    // a smaller `block.set`: it is a smaller one that can be REFUSED, because
    // a patch whose base no longer matches is dropped and the edit resolves to
    // the other device's text. `block.set` always wins its merge. So the
    // fragility is a real cost, and it is only worth paying for a real saving
    // — half the bytes or better, which is what a paragraph edited at one
    // point looks like and what a paragraph rewritten wholesale does not.
    final asBlock = _op(OpKind.blockSet, {'pageId': pageId, 'block': after})
        .encode()
        .length;
    if (op.encode().length * 2 > asBlock) return null;
    return op;
  }

  static bool _geometryMoved(
          Map<String, dynamic> before, Map<String, dynamic> after) =>
      const ['x', 'y', 'w', 'h'].any((g) => before[g] != after[g]);

  /// Diff two versions of an ink block into one [OpKind.inkStrokes] op, or
  /// null when a whole `block.set` is the better record.
  ///
  /// Null falls back deliberately in two cases:
  /// - **the envelope changed beyond geometry** (anything but x/y/w/h/rotation/
  ///   updatedAt): a colour change, a future field — the block op is the honest
  ///   record;
  /// - **more than half the strokes changed**: dragging an ink block rewrites
  ///   every stroke's coordinates in place, and a per-stroke op for that would
  ///   be BIGGER than the block. The guard uses size as a proxy for intent —
  ///   do not "optimize" it away; erasing most of a huge block in one gesture
  ///   correctly lands on `block.set`.
  Op? _diffInk(
      String pageId, Map<String, dynamic> before, Map<String, dynamic> after) {
    final beforeStrokes =
        ((before['content'] as Map?)?['strokes'] as List?) ?? const [];
    final afterStrokes =
        ((after['content'] as Map?)?['strokes'] as List?) ?? const [];
    if (afterStrokes.isEmpty) return null; // emptied → block-level is right

    // The envelope must match apart from geometry, or this op cannot carry the
    // difference.
    Map<String, dynamic> stripped(Map<String, dynamic> b) => {
          for (final e in b.entries)
            if (!const {'content', 'x', 'y', 'w', 'h', 'rotation', 'updatedAt'}
                .contains(e.key))
              e.key: e.value,
          'content': {
            for (final e in ((b['content'] as Map?) ?? const {}).entries)
              if (e.key != 'strokes') e.key: e.value
          },
        };
    if (canonicalJson(stripped(before)) != canonicalJson(stripped(after))) {
      return null;
    }

    String? idOf(Object? s) => s is Map ? s['id'] as String? : null;
    final beforeById = <String, String>{};
    for (final s in beforeStrokes) {
      final id = idOf(s);
      if (id == null) return null; // unidentifiable stroke → whole block
      beforeById[id] = canonicalJson(s);
    }

    final afterIds = <String>{};
    // Positional inserts, computed against the post-delete list: walk the after
    // list; a stroke that is unchanged keeps its place, everything else is a
    // put at its index. Order is load-bearing — the eraser inserts split
    // fragments mid-list and verification compares the list verbatim.
    final puts = <Map<String, dynamic>>[];
    var changed = 0;
    for (var i = 0; i < afterStrokes.length; i++) {
      final s = afterStrokes[i];
      final id = idOf(s);
      if (id == null) return null;
      afterIds.add(id);
      final prevJson = beforeById[id];
      if (prevJson == null || prevJson != canonicalJson(s)) {
        puts.add({'i': i, 's': s});
        changed++;
      }
    }
    final del = [
      for (final id in beforeById.keys)
        if (!afterIds.contains(id)) id
    ];
    changed += del.length;
    if (changed == 0) {
      // Only geometry moved: record the envelope change without the strokes.
      return _op(OpKind.inkStrokes, {
        'pageId': pageId,
        'blockId': after['id'],
        'del': const [],
        'put': const [],
        'rect': _rectOf(after),
        'updatedAt': after['updatedAt'],
      });
    }
    if (changed > afterStrokes.length / 2) return null;

    return _op(OpKind.inkStrokes, {
      'pageId': pageId,
      'blockId': after['id'],
      'del': del,
      'put': puts,
      'rect': _rectOf(after),
      'updatedAt': after['updatedAt'],
    });
  }

  static Map<String, dynamic> _rectOf(Map<String, dynamic> b) => {
        'x': b['x'],
        'y': b['y'],
        'w': b['w'],
        'h': b['h'],
      };

  // ── Verification (the point of shadow mode) ──────────────────────────

  /// Rebuild from the log and compare one page against what the container
  /// holds. Returns null when they agree, else a human-readable difference.
  String? verifyPage(String pageId, List<Block> blocks, PageProps props) {
    final fresh = Materializer()..applyAll(store.readAll());
    final fromLog = canonicalJson(fresh.pageMirror(pageId));
    final fromContainer =
        canonicalJson(containerPageMirror(pageId, blocks, props));
    if (fromLog == fromContainer) return null;
    if (fresh.skipped.isNotEmpty) {
      // stays-english: a technical line
      return 'page $pageId differs, but the log contains '
          '${fresh.skipped.length} op(s) this version cannot apply — '
          'inconclusive rather than incomplete';
    }
    // stays-english: a technical line
    return 'page $pageId: rebuild-from-log does not match the container';
  }
}
