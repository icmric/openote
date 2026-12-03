/// Where other devices' ops come from (sync-core-rework.md D4, S3).
///
/// **`(device, seq)` is the contract.** A source hands back each other
/// device's ops after the seq this device has folded, as a run that goes up by
/// exactly one. A missing seq ends that device's run and is reported, never
/// skipped past: a relay that dropped a batch, or a log with a garbled line in
/// the middle, must not let a later op be folded and the earlier one lost for
/// ever. Byte offsets are a private resume hint of the file-based source and
/// mean nothing to anything else, which is what lets a server be a third
/// implementation.
///
/// Folder and git sync both deliver whole log files into `ops/`, so one
/// implementation, [LogDirOpSource], reads both; they differ in what wakes it.
library;

import 'dart:async';

import 'materializer.dart' show OpStamp, stampOf;
import 'op.dart';
import 'op_log.dart';

/// A device's run stopped because the next seq is missing.
class OpGap {
  const OpGap(this.device, this.expected, this.found);
  final String device;

  /// The seq the run needed next.
  final int expected;

  /// The seq found in its place.
  final int found;

  @override
  // stays-english: a note for the log and Details, not a message
  String toString() => '$device: waiting for $expected, found $found';
}

/// One `(device, seq)` written twice with different content: two writers
/// under one id (a restored or cloned install). Both are history and both are
/// folded, in the total order ([Op.compare] tells them apart by fingerprint);
/// where they touch one box the person chooses.
class OpDuplicate {
  const OpDuplicate(this.device, this.seq);
  final String device;
  final int seq;

  @override
  // stays-english: a note for the log and Details, not a message
  String toString() => '$device: seq $seq written twice, differently';
}

/// What [OpSource.opsAfter] found.
class OpBatch {
  OpBatch({
    required this.ops,
    required this.through,
    this.gaps = const [],
    this.duplicates = const [],
    this.strays = const [],
    this.forks = const [],
    this.selfSeq = 0,
  });

  /// Every device's run, in total order ([Op.compare]). The caller applies
  /// this list and nothing else.
  final List<Op> ops;

  /// Per device with ops here: the highest seq of its contiguous run. The
  /// watermark may move to this once the ops are in the container.
  final Map<String, int> through;

  final List<OpGap> gaps;
  final List<OpDuplicate> duplicates;

  /// Files in `ops/` that are not `<device id>.oplog` (a cloud client's
  /// conflict copy, `X (1).oplog`). Read like the rest, and named here for
  /// the details.
  final List<String> strays;

  /// Devices whose resume hint no longer matched their log (it was replaced
  /// by a different, longer one): read again from the start.
  final List<String> forks;

  /// The highest seq of an op under the reading device's own id, found in
  /// another file and not applied by it, or 0. Anything but 0 means another
  /// install writes as that device.
  final int selfSeq;

  bool get isEmpty => ops.isEmpty;

  /// Something a person should hear about: a missing op, two writers under
  /// one id, a copy of a log, or a log that was replaced.
  bool get hasProblems =>
      gaps.isNotEmpty ||
      duplicates.isNotEmpty ||
      strays.isNotEmpty ||
      forks.isNotEmpty;
}

/// The read half of a transport.
abstract interface class OpSource {
  /// Ops written by other devices after [seen] (device id → highest seq
  /// folded), each device's run contiguous from `seen + 1`. A device whose
  /// next seq is missing stops at the gap and is reported, never skipped past.
  Future<OpBatch> opsAfter(Map<String, int> seen);

  /// Fires when there may be something new (folder watcher, git poll, server
  /// push).
  Stream<void> get wake;
}

/// **The run of [device]'s ops after [have]**, from [bySeq] (seq → op, seqs
/// above [have] only). Seqs must go up by exactly one. At a missing seq the
/// run stops and the gap is reported, unless [holesArePermanent] (a source
/// where a missing seq can never arrive later, such as a whole log file), when
/// it is reported and the run continues from the next seq present.
({List<Op> ops, List<OpGap> gaps, int? through}) contiguousRun(
    String device, Map<int, Op> bySeq, int have,
    {required bool holesArePermanent}) {
  final ops = <Op>[];
  final gaps = <OpGap>[];
  final seqs = bySeq.keys.toList()..sort();
  var next = have + 1;
  for (final q in seqs) {
    if (q < next) continue;
    if (q > next) {
      gaps.add(OpGap(device, next, q));
      if (!holesArePermanent) break;
    }
    ops.add(bySeq[q]!);
    next = q + 1;
  }
  return (ops: ops, gaps: gaps, through: ops.isEmpty ? null : ops.last.seq);
}

/// Where a file-based read can resume: the end of the last op consumed, and
/// that op's seq and Lamport, so a log replaced by a different one is noticed
/// instead of being read from the middle of a line.
typedef ResumeHint = ({int offset, int seq, int lamport});

/// [OpSource] over a notebook's `ops/` folder: folder sync and git sync.
///
/// **Every op in every `*.oplog` file is history** (owner, 3 December): a
/// device's own log and a cloud client's conflict copy of it (`X (1).oplog`)
/// alike, which is what the replay at open has always read. A copy that
/// repeats its log adds nothing, because an op is identified by its stamp and
/// fingerprint, not by the file it sits in ([applied]); an op found only in a
/// copy is recovered; and two different ops under one `(device, seq)` are
/// both folded, in the total order, and reported.
class LogDirOpSource implements OpSource {
  LogDirOpSource(this.store,
      {required this.self,
      Map<String, ResumeHint> hints = const {},
      bool Function(Op op)? applied,
      Stream<void>? wake})
      : _hints = {...hints},
        _applied = applied ?? ((_) => false),
        _wake = wake ?? const Stream<void>.empty();

  final OpLogStore store;

  /// This device's id: its own log is not read (its ops are applied as they
  /// are written). Its id in another file is read: see [OpBatch.selfSeq].
  final String self;

  /// Per file name (without `.oplog`): where its last read ended.
  final Map<String, ResumeHint> _hints;

  /// Whether the state the batch is for has applied an op already.
  final bool Function(Op op) _applied;
  final Stream<void> _wake;

  @override
  Stream<void> get wake => _wake;

  /// Where each file's read can resume next time, after the last op this
  /// batch read from it. Persist it only beside the watermark, once that
  /// batch is in the container.
  Map<String, ResumeHint> get hints => Map.unmodifiable(_next);
  final Map<String, ResumeHint> _next = {};

  @override
  Future<OpBatch> opsAfter(Map<String, int> seen) async {
    final (:devices, :strays) = store.logNames();
    final out = <Op>[];
    final taken = <OpStamp>{};
    // Every op read, applied or not: the watermark covers an op the replay at
    // open folded (it reaches the container through the pages that open
    // found behind), so it is not reported as a hole next time.
    final read = <Op>[];
    final forks = <String>[];
    _next.clear();
    for (final name in [...devices, ...strays]) {
      if (name == self) continue;
      var hint = _hints[name];
      // A hint is trusted only if the op ending at its offset is still the
      // one it names, and, for a device's own log, only if it does not run
      // ahead of the watermark (it is written beside it, so it never should).
      if (hint != null) {
        final at = store.opEndingAt(name, hint.offset);
        final same =
            at != null && at.seq == hint.seq && at.lamport == hint.lamport;
        if (!same) forks.add(name);
        if (!same || (devices.contains(name) && hint.seq > (seen[name] ?? 0))) {
          hint = null;
        }
      }
      final r =
          await store.readDeviceFrom(name, hint?.offset ?? 0, withEnds: true);
      read.addAll(r.ops);
      for (final op in r.ops) {
        // Above its device's watermark an op is handed back even if the
        // replay at open applied it (the container has not had it; the
        // materialiser applies it once). Under the watermark only an op
        // never applied is: a copy repeating its log is not new.
        final above = op.device != self && op.seq > (seen[op.device] ?? 0);
        if ((!above && _applied(op)) || !taken.add(stampOf(op))) continue;
        out.add(op);
      }
      if (r.ops.isNotEmpty) {
        final last = r.ops.last;
        _next[name] = (offset: r.ends.last, seq: last.seq, lamport: last.lamport);
      } else if (hint != null) {
        _next[name] = hint;
      }
    }
    out.sort(Op.compare);

    // Per device: the run above its watermark, for the watermark and the gap
    // report. A file is append-only with one writer and travels whole, so a
    // hole with later lines after it is permanent from the moment it is seen
    // (a garbled line, or a seq a 1.0.x build numbered and never wrote): it
    // is reported and the run goes on. An op under the watermark that was
    // not applied (a copy filling a hole, a second version) is folded too; it
    // does not move the watermark.
    final byDevice = <String, Map<int, Op>>{};
    final duplicates = <OpDuplicate>[];
    var selfSeq = 0;
    for (final op in out) {
      if (op.device == self && op.seq > selfSeq) selfSeq = op.seq;
    }
    for (final op in read) {
      if (op.device == self) continue;
      final m = byDevice.putIfAbsent(op.device, () => {});
      final had = m[op.seq];
      if (had != null &&
          had.fingerprint != op.fingerprint &&
          !duplicates.any((x) => x.device == op.device && x.seq == op.seq)) {
        duplicates.add(OpDuplicate(op.device, op.seq));
      }
      m[op.seq] = had ?? op;
    }
    final through = <String, int>{};
    final gaps = <OpGap>[];
    for (final e in byDevice.entries) {
      final have = seen[e.key] ?? 0;
      final run = contiguousRun(
          e.key,
          {
            for (final o in e.value.entries)
              if (o.key > have) o.key: o.value
          },
          have,
          holesArePermanent: true);
      gaps.addAll(run.gaps);
      if (run.through != null) through[e.key] = run.through!;
    }
    return OpBatch(
      ops: out,
      through: through,
      gaps: gaps,
      duplicates: duplicates,
      strays: strays,
      forks: forks,
      selfSeq: selfSeq,
    );
  }
}
