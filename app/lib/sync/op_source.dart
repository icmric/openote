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
/// under one id (a restored or cloned install). Refused, never ordered
/// arbitrarily; the device's run stops before it.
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
  /// conflict copy, `X (1).oplog`). Reported, not read.
  final List<String> strays;

  /// Devices whose resume hint no longer matched their log (it was replaced
  /// by a different, longer one): read again from the start.
  final List<String> forks;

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
class LogDirOpSource implements OpSource {
  LogDirOpSource(this.store,
      {required this.self,
      Map<String, ResumeHint> hints = const {},
      Stream<void>? wake})
      : _hints = {...hints},
        _wake = wake ?? const Stream<void>.empty();

  final OpLogStore store;

  /// This device's id: its own log is not read.
  final String self;

  final Map<String, ResumeHint> _hints;
  final Stream<void> _wake;

  @override
  Stream<void> get wake => _wake;

  /// Where each device's read can resume next time, after the last op this
  /// batch handed back from it. Persist it only beside the watermark, once
  /// that batch is in the container.
  Map<String, ResumeHint> get hints => Map.unmodifiable(_next);
  final Map<String, ResumeHint> _next = {};

  @override
  Future<OpBatch> opsAfter(Map<String, int> seen) async {
    final (:devices, :strays) = store.logNames();
    final out = <Op>[];
    final through = <String, int>{};
    final gaps = <OpGap>[];
    final duplicates = <OpDuplicate>[];
    final forks = <String>[];
    _next.clear();
    for (final dev in devices) {
      if (dev == self) continue;
      final have = seen[dev] ?? 0;
      var hint = _hints[dev];
      // A hint is trusted only if the op ending at its offset is still the
      // one it names, and only if it does not run ahead of the watermark (it
      // is written beside it, so it never should).
      if (hint != null) {
        final at = store.opEndingAt(dev, hint.offset);
        if (hint.seq > have ||
            at == null ||
            at.seq != hint.seq ||
            at.lamport != hint.lamport) {
          if (at == null || at.seq != hint.seq || at.lamport != hint.lamport) {
            forks.add(dev);
          }
          hint = null;
        }
      }
      final r =
          await store.readDeviceFrom(dev, hint?.offset ?? 0, withEnds: true);
      // Each seq this read holds, by its first line. Usually the file is in
      // seq order; sorting by seq rather than trusting it is what lets a hole
      // filled later (a relay, a repaired line) be read when it arrives.
      final bySeq = <int, int>{};
      var refused = false;
      for (var i = 0; i < r.ops.length; i++) {
        final op = r.ops[i];
        // Not this log's writer: a log names one device, and only its ops
        // are read from it.
        if (op.device != dev || op.seq <= have) continue;
        final first = bySeq[op.seq];
        if (first == null) {
          bySeq[op.seq] = i;
        } else if (r.ops[first].encode() != op.encode()) {
          duplicates.add(OpDuplicate(dev, op.seq));
          refused = true;
          break;
        }
      }
      if (refused) {
        // Nothing from this device is folded until it is sorted out.
        if (hint != null) _next[dev] = hint;
        continue;
      }
      // A log file is append-only with one writer and travels whole, so a
      // line is never inserted before lines already there: a hole with later
      // lines after it is permanent from the moment it is seen (a garbled
      // line, or a seq a 1.0.x build numbered and never wrote). It is
      // reported, and the run goes on past it rather than holding back every
      // later op of that device for ever.
      final run = contiguousRun(
          dev, {for (final e in bySeq.entries) e.key: r.ops[e.value]}, have,
          holesArePermanent: true);
      gaps.addAll(run.gaps);
      out.addAll(run.ops);
      final taken = {for (final o in run.ops) bySeq[o.seq]!};
      if (run.through != null) through[dev] = run.through!;
      // Resume after the longest prefix of the file whose ops of this device
      // are all folded, so an op left behind a hole is read again next time.
      int? prefix;
      for (var i = 0; i < r.ops.length; i++) {
        final op = r.ops[i];
        if (op.device == dev && op.seq > have && !taken.contains(i)) break;
        prefix = i;
      }
      if (prefix != null) {
        final op = r.ops[prefix];
        _next[dev] = (offset: r.ends[prefix], seq: op.seq, lamport: op.lamport);
      } else if (hint != null) {
        _next[dev] = hint;
      }
    }
    out.sort(Op.compare);
    return OpBatch(
      ops: out,
      through: through,
      gaps: gaps,
      duplicates: duplicates,
      strays: strays,
      forks: forks,
    );
  }
}
