/// The operation record — the durable unit of change ([ADR-0006](../../../docs/adr/ADR-0006-sync-transport-and-text-model.md)).
///
/// Everything about this file is chosen so that a dumb file-sync service can
/// replicate notebooks correctly. Ops live in an **append-only, single-writer**
/// log per device, so two devices can never produce conflicting versions of one
/// file; merging is then just reading every log and applying the union in a
/// deterministic order.
///
/// **Encoding is JSON Lines** — one self-describing record per line. A torn or
/// partially-flushed tail costs the last line, not the file, which matters
/// because logs are appended to constantly and synced by processes we do not
/// control.
library;

import 'dart:convert';

import 'package:crypto/crypto.dart';

/// **The newest envelope this build can APPLY.**
///
/// Not the same number as the one it writes, and conflating the two is how a
/// format bump takes every older install offline at once. Reading is a
/// capability — "I understand v2 records" — while writing is a *choice* about
/// who else will still be able to open the notebook afterwards. See
/// [opWriteVersion].
const int opFormatVersion = 2;

/// **The envelope this build writes for ops every released build understands.**
///
/// Almost everything. An op kind an older build does not know is skipped
/// harmlessly (see [OpKind.unknown]); what an older build must NOT do is
/// half-read a log and then write on top of it, which is what the envelope
/// version guards.
const int opWriteVersion = 1;

/// **The envelope for an op only a v2 reader can be trusted with.**
///
/// [OpKind.blockPatch] alone, today. A v1 build meeting one of these does the
/// safe thing already, and has since v0.17: `Materializer.apply` files it under
/// `unsupported`, and `SyncRecorder.logIsAhead` turns that into a read-only
/// notebook — because every op that recorder would write is a diff against a
/// history it has only half read.
///
/// So the cost of writing one is precise and worth stating: **the first text
/// patch written into a notebook makes that notebook read-only on every
/// Openote older than 1.0.** That is why it is spent now, when the oldest
/// build in the world is four days old, rather than later.
const int opPatchVersion = 2;

/// What an operation does.
///
/// Ops are **block-level** by decision (ADR-0006 §6a.1): the smallest change
/// that can be expressed is "this block now holds this content". Edits to
/// different blocks of a page merge cleanly, and two edits to the *same* block
/// resolve last-writer-wins.
///
/// [blockPatch] and [inkStrokes] narrow what a *write* costs without changing
/// that: both still resolve last-writer-wins on a collision, by design. Real
/// convergence inside one paragraph needs per-element identity, which is the
/// structured text model of data model §5.1 and is not built.
///
/// **An unknown kind must survive rather than abort.** A reader replaying a
/// newer device's log has to carry what it cannot apply, or it corrupts
/// everything it can. See [unknown].
enum OpKind {
  nodeUpsert('node.upsert'),
  nodeDelete('node.delete'),
  nodeRestore('node.restore'),
  nodePurge('node.purge'),
  blockSet('block.set'),
  blockRemove('block.remove'),

  /// **The characters that changed in one string, rather than the block.**
  ///
  /// `{'pageId', 'blockId', 'k': contentKey, 'base': fingerprint,
  /// 'at': index, 'del': count, 'ins': text, 'rect': {x,y,w,h}?, 'updatedAt'}`
  ///
  /// Exists for the same reason [inkStrokes] does, measured the same way. A
  /// `block.set` carries the ENTIRE block, and an autosave fires at every
  /// pause in a sentence — so one character added to a 2,000-character
  /// paragraph cost ~2.5 KB of permanent, replicated log, and paid it again a
  /// moment later. On the author's own notebooks, text `block.set` was **52.6%
  /// of the whole log** (`test/oplog_composition_test.dart` measures this; do
  /// not take the number on faith, re-run it).
  ///
  /// `at`/`del`/`ins` is a single splice in UTF-16 code units, computed from
  /// the common prefix and suffix and **snapped to whole runes**, so a
  /// boundary never lands between the halves of a surrogate pair.
  ///
  /// **`base` is what makes it safe to merge.** A patch is meaningless against
  /// text it was not computed from, and logs from two devices merge as the
  /// union in a total order — so a patch really can arrive to be applied on
  /// top of some other device's `block.set`. Applied blind that is silent
  /// corruption; today the same collision resolves last-writer-wins and gives
  /// you a coherent block. So the op carries a fingerprint of the string it
  /// was computed against, and a reader that does not match it **drops the
  /// patch**, which lands exactly on the last-writer-wins behaviour that was
  /// there before. Written at [opPatchVersion]; see there for the cost.
  blockPatch('block.patch'),

  /// Per-stroke ink edit: `{'pageId', 'blockId', 'del': [strokeId…],
  /// 'put': [{'i': index, 's': strokeJson}…], 'rect': {x,y,w,h}?, 'updatedAt'}`.
  ///
  /// Exists because ink blocks are HUGE — the importer puts a whole page's
  /// strokes in one block (up to several MB serialized) — and an erase gesture
  /// that split a handful of strokes used to append the entire block as a
  /// `block.set`: 50–1000× write amplification, ~300–400 MB of log for one
  /// heavy cleanup session. This op records only the changed strokes.
  ///
  /// `put` entries are positional inserts applied AFTER the `del` removals,
  /// so the exact strokes-list order is reproduced — the eraser inserts split
  /// fragments mid-list, and the rebuild-equals-container check compares the
  /// list verbatim, so append-only semantics would fail verification on every
  /// single erase.
  inkStrokes('ink.strokes'),
  pageProps('page.props'),
  blobPut('blob.put'),
  notebookMeta('notebook.meta'),

  /// An op written by a newer version than this one. Retained in order and
  /// re-serialised verbatim so a round-trip through an old device is lossless.
  unknown('?');

  const OpKind(this.tag);
  final String tag;

  static OpKind parse(String s) =>
      OpKind.values.firstWhere((k) => k.tag == s, orElse: () => OpKind.unknown);
}

/// One change to a string: replace [del] code units at [at] with [ins].
class TextSplice {
  const TextSplice(this.at, this.del, this.ins);
  final int at;
  final int del;
  final String ins;
}

bool _isHigh(int u) => u >= 0xD800 && u <= 0xDBFF;
bool _isLow(int u) => u >= 0xDC00 && u <= 0xDFFF;

/// Would cutting [s] at [i] land between the halves of one character?
bool _splitsPair(String s, int i) =>
    i > 0 && i < s.length && _isLow(s.codeUnitAt(i)) && _isHigh(s.codeUnitAt(i - 1));

/// **The one splice that turns [old] into [now]**, from their common prefix
/// and suffix. Null when they are already equal.
///
/// Dart strings are UTF-16, so the obvious loop over code units will happily
/// cut an emoji, a musical symbol or a rarer CJK character in half — and each
/// half is not a character at all, it is an unpaired surrogate. Both ends back
/// off to a whole-character boundary, and both strings are checked at each:
/// the prefix is shared, but which side runs out first is not.
///
/// Deliberately one splice rather than a real diff. An autosave records what
/// changed since the last pause in a sentence, which is almost always one
/// insertion, one deletion, or a typed-over selection; anything more
/// scattered simply produces a bigger splice, and the caller falls back to
/// recording the whole block when it stops paying.
TextSplice? spliceBetween(String old, String now) {
  if (old == now) return null;
  final limit = old.length < now.length ? old.length : now.length;
  var at = 0;
  while (at < limit && old.codeUnitAt(at) == now.codeUnitAt(at)) {
    at++;
  }
  while (at > 0 && (_splitsPair(old, at) || _splitsPair(now, at))) {
    at--;
  }

  final maxSuffix =
      (old.length - at) < (now.length - at) ? old.length - at : now.length - at;
  var suffix = 0;
  while (suffix < maxSuffix &&
      old.codeUnitAt(old.length - 1 - suffix) ==
          now.codeUnitAt(now.length - 1 - suffix)) {
    suffix++;
  }
  while (suffix > 0 &&
      (_splitsPair(old, old.length - suffix) ||
          _splitsPair(now, now.length - suffix))) {
    suffix--;
  }

  return TextSplice(
      at, old.length - at - suffix, now.substring(at, now.length - suffix));
}

/// **Where an offset in the old string lands in the new one**, for the one
/// [splice] between them (sync-core-rework.md D5: the caret of the box being
/// typed in, when another device's change arrives).
///
/// Before the splice it stays; after it, it moves by what the splice added or
/// took away; inside the replaced stretch it goes to the end of the inserted
/// text. Text inserted exactly at the offset goes after it, so a caret stays
/// where the person left it. [spliceBetween] never cuts a surrogate pair, so
/// neither does this.
int mapThroughSplice(TextSplice splice, int offset) {
  if (offset <= splice.at) return offset;
  final end = splice.at + splice.del;
  if (offset >= end) return offset - splice.del + splice.ins.length;
  return splice.at + splice.ins.length;
}

/// **Apply one [OpKind.blockPatch] payload to [old]**, or null to refuse.
///
/// One function, called by both the materialiser and anything else that
/// replays a log, so there is exactly one reading of the guard. Null means
/// "leave the text alone", which lands on the last-writer-wins behaviour that
/// was there before patches existed:
///
///  * **the fingerprint does not match** — this patch was computed against a
///    different string, so another device's `block.set` is ordered between the
///    two halves of this edit. Applying it anyway is silent corruption; that
///    is the whole reason `base` is on the wire;
///  * the payload is malformed, or its range does not fit the string.
String? applyTextPatch(String old, Map<String, dynamic> d) {
  if (d['base'] != textFingerprint(old)) return null;
  final at = (d['at'] as num?)?.toInt();
  final del = (d['del'] as num?)?.toInt();
  final ins = d['ins'];
  if (at == null || del == null || ins is! String) return null;
  if (at < 0 || del < 0 || at + del > old.length) return null;
  return old.substring(0, at) + ins + old.substring(at + del);
}

/// **The fingerprint of the string a [OpKind.blockPatch] was computed from.**
///
/// Here rather than beside either user of it, because a writer and a reader
/// that disagree about this function do not fail loudly — the reader simply
/// drops every patch and the log quietly grows the way it used to.
///
/// Truncated to sixteen hex characters: this guards against applying a splice
/// to the wrong text, not against an adversary, and a collision would have to
/// be between two strings one of which somebody actually wrote.
String textFingerprint(String s) =>
    sha256.convert(utf8.encode(s)).toString().substring(0, 16);

/// One record in a device's log.
class Op {
  Op({
    required this.device,
    required this.seq,
    required this.lamport,
    required this.timestamp,
    required this.kind,
    required this.data,
    this.version = opWriteVersion,
    this.encryption = 'none',
    this.rawTag,
    String? line,
  }) : _line = line;

  /// Envelope format version this record was written with.
  final int version;

  /// The device that wrote it. Exactly one device ever appends to a given log,
  /// which is the property that makes conflicts structurally impossible.
  final String device;

  /// Monotonic within [device], starting at 1. Gaps mean a lost write.
  final int seq;

  /// Lamport counter: `max(every lamport seen) + 1` at write time. This is what
  /// orders operations *across* devices. Wall-clock time cannot do that job —
  /// two devices' clocks disagree, and a clock that jumps backwards would
  /// silently reorder history.
  final int lamport;

  /// Wall clock at write time (epoch ms). **Informative only** — shown to
  /// users, never used for ordering or conflict resolution.
  final int timestamp;

  /// Reserved for end-to-end encryption (SYNC-5). Always `'none'` today, and
  /// nothing is encrypted.
  ///
  /// It exists now because logs are append-only and live on devices we do not
  /// control: adding this field later would mean rewriting every byte of every
  /// log everywhere at once. When it becomes real, [data] carries a base64
  /// ciphertext string instead of a map, and everything outside this file is
  /// unaffected.
  final String encryption;

  final OpKind kind;

  /// The payload. A map for every op this version writes; kept as `Object?` so
  /// an encrypted (string) payload needs no format change.
  final Object? data;

  /// The on-the-wire tag when [kind] is [OpKind.unknown], so re-serialising
  /// preserves it exactly.
  final String? rawTag;

  /// **The op's log line**: the line itself when the op was read (a trailing
  /// carriage return dropped), [encode] (the line it is appended as) when it
  /// was made here. Two copies of one op (a cloud client's conflict copy
  /// repeats its log) have the same line and are one op. Two installs writing
  /// as one device give different ops, with different lines, the same
  /// `(lamport, device, seq)` (sync-core-progress.md, conflict copies).
  String get line => _line ??= encode();
  String? _line;

  /// **This process's key for [line]**, for the materialiser's record of
  /// which ops it has applied (two ints per op). Equality only: it is never
  /// written anywhere and never orders anything, since `String.hashCode` is
  /// not specified and may change between Dart versions. Ordering uses
  /// [digest], and sets of ops compare the lines themselves (`stampOf`).
  ///
  /// Not the SHA-256 [digest]: hashing every line is about 530 ms on a
  /// 150,000-op open (measured 3 Dec, against about 900 ms for the whole
  /// open), and the record only ever compares two ops already under one
  /// `(device, seq, lamport)`. Two such ops that differ and still share this
  /// value would be taken for one on this device; that needs two installs
  /// writing one seq at one Lamport and a 1-in-a-billion hash match.
  int get fingerprint => line.hashCode;

  /// **SHA-256 of [line]'s UTF-8 bytes**: the last tie-break of [compare],
  /// specified so that any reader (another Dart version, a server in
  /// TypeScript) orders two ops under one stamp alike. Worked out only when
  /// two different ops share a stamp, which almost never happens.
  List<int> get digest =>
      _digest ??= sha256.convert(utf8.encode(line)).bytes;
  List<int>? _digest;

  /// **Can this build read this op at all?** Its envelope is one this build
  /// applies ([opFormatVersion]) and its payload is not encrypted. An op that
  /// fails this must not be applied, or even looked inside: its payload may
  /// not be a map. One reading of the rule, for every reader of a log.
  bool get envelopeReadable =>
      version <= opFormatVersion && encryption == 'none';

  Map<String, dynamic> get map =>
      data is Map<String, dynamic> ? data as Map<String, dynamic> : const {};

  /// Deterministic total order across all devices.
  ///
  /// Lamport first (causality), then device id, then seq. The tie-break on
  /// device id is what makes it *total* rather than partial: two concurrent ops
  /// with the same Lamport value must still order identically on every device,
  /// or replicas diverge — which is the one bug this whole design exists to
  /// prevent, and the one that would be hardest to notice.
  ///
  /// Last, reached only by two ops with the same stamp: one op twice (the
  /// same [line]: 0, it is one op), or two installs that wrote as one device,
  /// ordered by [digest] compared byte by byte, as unsigned bytes. For every
  /// pair of distinct stamps the order is what it always was.
  static int compare(Op a, Op b) {
    final l = a.lamport.compareTo(b.lamport);
    if (l != 0) return l;
    final d = a.device.compareTo(b.device);
    if (d != 0) return d;
    final s = a.seq.compareTo(b.seq);
    if (s != 0) return s;
    if (identical(a, b) || a.line == b.line) return 0;
    final x = a.digest, y = b.digest;
    for (var i = 0; i < x.length; i++) {
      if (x[i] != y[i]) return x[i].compareTo(y[i]);
    }
    return 0;
  }

  Map<String, dynamic> toJson() => {
        'v': version,
        'dev': device,
        'seq': seq,
        'lc': lamport,
        'ts': timestamp,
        'enc': encryption,
        'op': kind == OpKind.unknown ? (rawTag ?? '?') : kind.tag,
        'd': data,
      };

  /// One log line. No trailing newline — the writer adds it, so an interrupted
  /// append leaves an incomplete line the reader can discard rather than a
  /// complete-looking line with a truncated payload.
  String encode() => jsonEncode(toJson());

  /// Parse one line, or null if it is unusable.
  ///
  /// Returns null rather than throwing because the **last line of a log is
  /// routinely torn** — a crash or a sync client copying mid-append leaves a
  /// partial write. Losing that one op is correct; refusing to open the
  /// notebook is not.
  static Op? decode(String line) {
    if (line.trim().isEmpty) return null;
    try {
      final j = jsonDecode(line);
      if (j is! Map<String, dynamic>) return null;
      final dev = j['dev'];
      final seq = j['seq'];
      final lc = j['lc'];
      if (dev is! String || seq is! int || lc is! int) return null;
      final tag = j['op'] as String? ?? '?';
      final kind = OpKind.parse(tag);
      return Op(
        version: j['v'] as int? ?? 1,
        device: dev,
        seq: seq,
        lamport: lc,
        timestamp: j['ts'] as int? ?? 0,
        encryption: j['enc'] as String? ?? 'none',
        kind: kind,
        data: j['d'],
        rawTag: kind == OpKind.unknown ? tag : null,
        // The line as a line splitter gives it, whichever reader read it.
        line: line.endsWith('\r')
            ? line.substring(0, line.length - 1)
            : line,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  String toString() => '${kind.tag}@$device#$seq(lc$lamport)';
}

/// JSON with map keys sorted at every level.
///
/// Used for the rebuild-equals-container check: two structurally identical
/// pages must compare equal even though `dart:convert` preserves insertion
/// order, and insertion order differs between "loaded from SQLite" and "replayed
/// from a log". Without this the check would report false differences and be
/// quietly disabled by whoever got tired of it.
String canonicalJson(Object? value) => jsonEncode(_canonical(value));

Object? _canonical(Object? v) {
  if (v is Map) {
    final keys = v.keys.map((k) => k.toString()).toList()..sort();
    return {for (final k in keys) k: _canonical(v[k])};
  }
  if (v is List) return [for (final e in v) _canonical(e)];
  return v;
}

// ── Three-way merge (sync-core-rework.md D1) ─────────────────────────────
//
// Used when a block (or a page's props) changed on this device AND on another
// one since the editor received it: base is what the editor received, mine is
// what the user made of it, theirs is what the replay holds now. Only the
// RESULT is recorded, as an ordinary op, so these need not be deterministic
// across devices; they only need to keep both sides' work.

/// **Merge two edits of one string.** Each side is reduced to its one splice
/// against [base] ([spliceBetween]). Splices that do not touch are both
/// applied. Splices that overlap keep both: the region as [theirs] has it,
/// then as [mine] has it ("local after remote"), unless they agree.
String mergeText(String base, String mine, String theirs) {
  if (mine == base || mine == theirs) return theirs;
  if (theirs == base) return mine;
  final m = spliceBetween(base, mine)!;
  final t = spliceBetween(base, theirs)!;
  final mEnd = m.at + m.del, tEnd = t.at + t.del;
  // Apart: both apply, each to its own stretch of base.
  // Two insertions at one point are not apart: they go through the overlap
  // rule below, so the order of the two is stated rather than accidental.
  final samePoint = m.del == 0 && t.del == 0 && m.at == t.at;
  if (mEnd <= t.at && !samePoint) {
    return base.substring(0, m.at) +
        m.ins +
        base.substring(mEnd, t.at) +
        t.ins +
        base.substring(tEnd);
  }
  if (tEnd <= m.at && !samePoint) {
    return base.substring(0, t.at) +
        t.ins +
        base.substring(tEnd, m.at) +
        m.ins +
        base.substring(mEnd);
  }
  // Overlapping (or inserting at the same point): both sides share base's
  // text before `lo` and after `hi`, so their middles can sit side by side.
  final lo = m.at < t.at ? m.at : t.at;
  final hi = mEnd > tEnd ? mEnd : tEnd;
  final tail = base.length - hi;
  final theirsMid = theirs.substring(lo, theirs.length - tail);
  final mineMid = mine.substring(lo, mine.length - tail);
  return base.substring(0, lo) +
      (theirsMid == mineMid ? theirsMid : theirsMid + mineMid) +
      base.substring(hi);
}

/// Absent, as distinct from a key holding null.
const Object _absent = Object();

/// **Field-level three-way merge of JSON values.** A field only I changed
/// takes mine; a field only they changed keeps theirs; a field both changed
/// is merged again if both are maps, merged as text if both are strings,
/// merged by stroke id if both are ink stroke lists, and otherwise takes mine
/// (the user's own most recent intent). Returns a fresh value; the inputs are
/// not modified.
Object? mergeJson(Object? base, Object? mine, Object? theirs) {
  final r = _merge(base, mine, theirs);
  return identical(r, _absent) ? null : r;
}

bool _same(Object? a, Object? b) {
  if (identical(a, b)) return true;
  if (identical(a, _absent) || identical(b, _absent)) return false;
  return canonicalJson(a) == canonicalJson(b);
}

Object? _merge(Object? base, Object? mine, Object? theirs) {
  if (_same(mine, base) || _same(mine, theirs)) return theirs;
  if (_same(theirs, base)) return mine;
  if (mine is Map && theirs is Map) {
    final b = base is Map ? base : const {};
    final out = <String, dynamic>{};
    for (final k in {...theirs.keys, ...mine.keys}) {
      final v = _merge(
        b.containsKey(k) ? b[k] : _absent,
        mine.containsKey(k) ? mine[k] : _absent,
        theirs.containsKey(k) ? theirs[k] : _absent,
      );
      if (!identical(v, _absent)) out[k as String] = v;
    }
    return out;
  }
  if (mine is String && theirs is String && base is String) {
    // A content hash (a picture's `blob`, a drawing's `base`) is a name, not
    // text: spliced together it names nothing, and the picture goes blank.
    // Mine wins, as for any other value; theirs is still in the history.
    if (_isHashRef(mine) || _isHashRef(theirs)) return mine;
    return mergeText(base, mine, theirs);
  }
  if (mine is List && theirs is List && base is List) {
    final strokes = _mergeStrokes(base, mine, theirs);
    if (strokes != null) return strokes;
  }
  return mine;
}

final RegExp _hashRef = RegExp(r'^(sha256:)?[0-9a-fA-F]{64}$');
bool _isHashRef(String s) => _hashRef.hasMatch(s);

/// Lists whose every item is a map with a string `id` (ink strokes): my
/// removals and my new or changed items are applied to theirs. Null when the
/// lists are not of that shape.
List<Object?>? _mergeStrokes(List base, List mine, List theirs) {
  String? idOf(Object? s) => s is Map ? s['id'] as String? : null;
  if (![base, mine, theirs].every((l) => l.every((s) => idOf(s) != null))) {
    return null;
  }
  final baseById = {for (final s in base) idOf(s)!: s};
  final mineIds = {for (final s in mine) idOf(s)!};
  final out = [
    for (final s in theirs)
      if (!(baseById.containsKey(idOf(s)) && !mineIds.contains(idOf(s)))) s
  ];
  for (var i = 0; i < mine.length; i++) {
    final s = mine[i];
    final id = idOf(s)!;
    final was = baseById[id];
    if (was != null && _same(was, s)) continue; // untouched by me
    final at = out.indexWhere((o) => idOf(o) == id);
    if (at >= 0) {
      out[at] = s;
    } else {
      out.insert(i < out.length ? i : out.length, s);
    }
  }
  return out;
}
