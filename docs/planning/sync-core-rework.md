# Sync core rework: safe for live editing, built once

> **Status:** planned, **not started**. Written 2026-12-03 on branch v1.0.4, from the
> [live-editing sync review](../reviews/2026-12-sync-live-editing-review.md) and the
> [issue sweep](../reviews/2026-12-issue-sweep.md).
> **Who builds it:** probably a cloud session. Section 9 is its brief.
> **Related:** [server plan](server-plan.md), [ADR-0006](../adr/ADR-0006-sync-transport-and-text-model.md),
> [ADR-0007](../adr/ADR-0007-blob-lifecycle.md), noxy229's issues #60, #61, #62, #65, #66, #67, #69, #72.

## 1. The report and the goal

In the owner's words: "while we did design the sync stuff to work with multiple people, it was never
really designed to support live editing … we need to … ensure it will be able to handle multiple real
time live editors, regular syncs, etc without data loss, crashes, bugs", and "i dont want to be
rewriting critical code like that more often than i have to".

The review found one root cause behind most of the sync data loss. **A save does not record what the
user did. It diffs the page on screen against the log replayed in memory**, so any change from
another device that is in memory but not on screen reads as "I deleted it". A second cause sits
underneath it: **the in-memory replay is last-writer-wins by arrival order**, not by the total order,
so two devices can show different content for ever.

The goal is to fix both, and to shape the code so that the server becomes one more transport. Live
editing by several people at once must then work without a second rewrite.

## 2. The rules this work must keep

These are not negotiable, and every step proves them with a test.

1. **Existing notebooks behave exactly as they do now.** Every log on disk today replays to the same
   pages, nodes and props, byte for byte in `canonicalJson`. The rebuild-equals-container check
   (`SyncRecorder.verifyPage`, `Repository` rebuild at repository.dart:2163) keeps passing.
   Earlier versions (`earlier_versions.dart` `_stateAt`, which replays a sorted prefix) shows the
   same thing.
2. **No format change in phase 1.** Phase 1 writes only ops every 1.0.x build already reads: envelope
   v1, and v2 for `block.patch` exactly as now. A 1.0.x device and a phase-1 device can share a
   notebook and converge.
3. **The merge result is a function of the sorted op list and nothing else.** Caches, windows,
   arrival order, which transport delivered it and when must change only how fast the answer comes,
   never the answer. This is the property the whole design rests on, and the one a test can check
   directly.
4. **Fail safe.** When the code cannot tell whether an op was seen, it waits or keeps both. It never
   guesses, and never writes a removal for something the user did not remove.
5. Project rules from [CLAUDE.md](../../CLAUDE.md) apply: tests only on copies of notebooks in temp
   folders, never real cloud folders; no duplicate implementations; never kill `openote.exe` or touch
   `onote_core.dll`.

## 3. Decisions

### D1. Record what the user did: diff before against after, not against the replay

**Today:** `SyncRecorder.page(pageId, blocks, props)` (sync_recorder.dart:987) diffs the saved page
against `state.pages[pageId]`. When `state` holds another device's work that the page does not, the
diff writes `block.remove` or a stale `block.set` at the highest Lamport, which wins everywhere. The
only guard is the global `foreignPending` flag, which makes `page()` record nothing at all
(sync_recorder.dart:1010). That is issue #62: the pull calls `flushSave`, the flag is up, the edit is
written to the container but not the log, and the pull then rewrites the page.

**Change:** the recorder takes both sides of the edit.

```dart
/// Ops for what changed between [before] and [after], which the caller saw and made.
/// A block that is the same in both produces nothing, whatever `state` holds for it.
void recordEdit(String pageId,
    {required PageSnapshot before, required PageSnapshot after});
```

- `before` is the page as the caller last received it: for the editor, the `editorBase` described in
  D3; for a conversion or other batch job, the container copy it read before changing it.
- A block in `before` and not in `after` is a removal the user made. A block that is in `state` but
  was never in `before` cannot produce a removal. That makes the cold-start (#60) and pull-race (C in
  the review) deletions impossible by construction, not prevented by timing.
- For a changed block, the op type is chosen as now (`_diffInk`, `_diffText` and then `block.set`).
  **The base is `state`'s copy, not `before`'s**, because replicas apply the patch to the state they
  have. When `state`'s copy differs from `before`'s, the block also changed on another device:
  - text, in phase 1: three-way merge on the device (base `before`, mine `after`, theirs `state`) using
    the single-splice rebase in D5, then record a `block.set` of the merged block. Recording the
    merged result means every replica receives one well-defined value; the merge itself does not need
    to be deterministic across devices because only its result travels.
  - anything else: field-level three-way merge (fields I changed take mine, fields only they changed
    keep theirs), then `block.set`.
- `page()` stays as a thin wrapper (`before` = `state`'s copy) for tests and any caller that really
  means "make the log say this". It must not be used by the save path after this change. A source
  test enforces that.
- **`foreignPending` goes.** It is replaced by an exact, per-page answer, `rec.containerBehind`: the
  set of pages whose container copy is older than `state` (D3). Its four consumers (table conversion
  at app_state.dart:4182 and 4205, ink conversion at 4402 and 4424, a third conversion at 4557 and
  4612, the video sweep at 5110) ask that set instead: "is any page I am about to touch behind?". The
  meaning they rely on, "the container and the log agree for this page", is kept and made exact.

Rejected: keeping a guard but making it per page. That still loses the edit in #62 (an unrecorded save
on a page that is then rewritten). The edit has to be recorded, not deferred.

### D2. The replay is order-independent: keyed rewind and replay

**Today:** `applyForeign` (sync_recorder.dart:876) calls `state.apply(op)` for each incoming op, in
sorted order within the batch but on top of whatever was already applied. A foreign `block.set` at
Lamport 5 arriving after a local one at Lamport 10 overwrites it. A fresh replay ends with the
Lamport 10 value. That is #69, and it breaks the materialiser's own contract (materializer.dart:4).

**Change:** every op is routed to the keys it touches, and each key's state is the fold of that key's
ops in total order.

| Op kind | Keys |
|---|---|
| `block.set`, `block.remove`, `block.patch`, `ink.strokes`, `page.props` | `page:<pageId>` |
| `node.upsert`, `node.delete`, `node.restore` | `node:<id>` |
| `node.purge` | `node:<id>` and `page:<id>` (it removes both, materializer.dart:161) |
| `notebook.meta` | `meta` |
| `blob.put` | `blobs` (a set, so order does not matter) |
| unknown kinds, unreadable envelopes | `skipped` / `unsupported` lists, as now |

The fold of the whole sorted list equals the per-key folds, because no op reads a key it is not routed
to. The one cross-key effect today is `node.purge` removing the page, which is why it routes to both.
This is the equivalence the property test in S1 checks.

Per key, `Materializer` keeps the current state, the stamp `(lamport, device, seq)` of the last op
applied, and a **tail**: the most recent ops for that key, sorted, plus a checkpoint of the key's
state before the first of them.

- An op stamped after the key's last stamp is applied directly and appended to the tail. This is the
  path every full replay takes, so a sorted replay costs what it costs today.
- An op stamped earlier is inserted into the tail in order, and the key is rebuilt as the checkpoint
  plus the tail. That is the out-of-order case, and with live editing on a shared page it is common.
- An op older than the checkpoint takes the **slow path**: rebuild that one key from every op for it in
  the log, off the UI thread. That happens when a device that was offline for a long time returns.
  An index of ops per page makes this cheap. The history store (`store/history_store.dart`) already
  indexes changes per page and block with device, Lamport and seq, so check whether it can give byte
  offsets per page before building another index.
- Tails are capped by count and bytes per key and are created lazily, only for keys that receive an
  op after open. Memory for a cold 2,000-page notebook then stays what it is today.

By rule 3, the cap must never change the result. It only decides between the fast rebuild and the
slow one.

Rejected: per-field stamps (last-writer-wins registers per block, per node field). They give the same
answer for `block.set`, `block.remove`, props and nodes, but not for `block.patch` and `ink.strokes`,
whose results depend on the text or stroke list they are applied to. Rewind and replay handles every
kind with one rule and is identical to today's replay by construction.

### D3. One pipeline for incoming ops: receive, record local edits, write through, apply in place

**Today:** `_syncPullLocked` (app_state.dart:2980) flushes, folds, writes changed pages in chunks under
the `_applyingPull` gate, moves the watermarks, then replaces the open page's blocks and bumps
`docRevision`. A save that waits on the gate resumes with stale blocks (review finding C), and edits
made while the pull yields are replaced by `blocks = data.blocks` (app_state.dart:3239).

**Change:**

1. **Receive.** Ops from the transport (D4) go into `state` through D2. The pages they touch are added
   to `containerBehind`. The Lamport clock advances on receive, not on fold.
2. **Write through, page by page.** For each page in `containerBehind`:
   - if it is the open page and the editor has unsaved edits, record them first with `recordEdit`
     (before = `editorBase`, after = the editor's blocks). This is what keeps #62's edit: it is in
     the log before the page is rewritten.
   - write `state`'s copy of the page into the container (the mirror write already used, which is
     idempotent) and remove the page from `containerBehind`.
   - if it is the open page, hand the editor the new copy through the in-place apply (D5), which also
     sets `editorBase` to that copy.
   These three happen in one turn of the event loop per page, so no save can land between them. The
   chunking between pages stays, for the frame budget.
3. **Move the watermarks** per device only after every page carrying that device's ops has been
   written, as now.

`editorBase` is a new field beside `blocks` in `AppState`: the page as the editor last received it
(on load, after each successful save, and after each in-place apply). The save path becomes
`recordEdit(before: editorBase, after: blocks)` and then `editorBase = after`.

`_applyingPull` stays only as the gate for the batch writes. Saves no longer need to wait on it,
because what a save records no longer depends on where the pull is.

### D4. A transport interface with seq as the contract

**Today:** `pendingForeignOps` (sync_recorder.dart:768) reads each foreign log from a byte offset kept
in settings (`syncSeenAt:`), filters by a seq watermark (`syncSeen:`), and has no check for gaps.
Byte offsets mean nothing on a server, and a relay that drops a batch would be skipped silently.

**Change:**

```dart
abstract interface class OpSource {
  /// Ops written by other devices after [seen] (device id → highest seq folded),
  /// each device's run contiguous from seen+1. A device whose next seq is missing
  /// stops at the gap and is reported, never skipped past.
  Future<OpBatch> opsAfter(Map<String, int> seen);
  /// Fires when there may be something new (folder watcher, git poll, server push).
  Stream<void> get wake;
}
```

- `seq` is the contract. The byte offset becomes a private resume hint of the folder source,
  re-validated against seq as it is now.
- **Gaps:** within one device's run, `seq` must go up by exactly one. On a gap, the batch ends that
  device's run before the gap and reports it as waiting. For a file log, a gap that persists means
  a lost write in the middle of a file, which is a fork signal. Surface it; do not paper over it.
- Folder and git implement `OpSource` on top of the code that exists (`OpLogStore.readDeviceFrom`,
  `folder_bridge.dart`, `git_sync.dart`). The server is a third implementation later. Writing our
  own ops stays local-log-first for every transport: the op is durable on this device before it is
  sent, which is also the shape the server plan needs.
- **The fuller shape**, from the [transport review](../reviews/2026-12-issue-sweep.md#transports), which
  also lists every caller to move. One interface is read and written by git, folder and server:

  ```dart
  abstract class OpTransport {
    Future<List<DeviceHead>> heads();            // (device, lastSeq, lastLamport); replaces deviceIds()
    Stream<Batch> opsAfter(String device, int seq, {int? through}); // contiguous, or a Gap event
    Future<AppendAck> append(List<Op> ops, {required int expectAfterSeq}); // own log; compare-and-append
    Future<bool> hasBlob(String id);
    Future<Uint8List?> getBlob(String id);       // on demand; null = not there yet
    Future<void> putBlob(String id, Uint8List bytes);
    Stream<void> changed();                      // replaces the folder watcher and git timer
  }
  ```

  `OpSource` above is its read half. `through` lets earlier versions compare against what the container
  has folded, instead of refusing whenever foreign ops are pending (transport review P2).
- **Rules the transport review adds, all in S3:**
  - **Watermarks are keyed by `op.device`, never by file name.** Today they are read by file name and
    written by device (`app_state.dart:3228`), so a conflict copy `X (1).oplog` is re-applied on every
    pull. Only `^<id>\.oplog$` is a device log; any other `*.oplog` is reported, not read.
  - **A duplicate `(device, seq)` with different content is refused and reported**, never ordered
    arbitrarily.
  - **Compare-and-append on the own log**, with an OS lock for the recorder's lifetime. Two processes on one
    workspace, or a restored install, otherwise reuse seqs and every other device skips the second writer's
    ops silently. A mismatch forks the device id through the existing `DeviceIdentity` path.
  - **Seq is allocated at append time** (or rolled back when an append fails or is refused), so the own log
    has no gaps and a contiguous-ack contract can work.
  - **A resume offset is verified** against the seq and Lamport of the last op consumed before it is
    trusted; on mismatch, read from the start and report a fork.
  - **Git: devices are not announced by editing the shared manifest.** Two devices announcing at once
    produce a merge conflict that stops git sync for good (reproduced). Announce through one file per
    device, or not at all (`deviceIds()` is the registry). This one is small and can ship before S3.

### D5. Remote changes are applied in place in the editor

A pull that rewrites the open page every two seconds cannot replace `blocks` and bump `docRevision`,
which rebuilds every block widget (cursor, selection, IME composition and any stroke in progress are
lost). The editor gets a narrower call:

```dart
/// The open page's blocks [changed] now hold what the container holds.
void applyRemote(String pageId, Map<String, Block?> changed); // null = removed
```

Per block:
- the user has not touched it since `editorBase`: replace it in place, keeping the widget (keyed by
  block id, not by `docRevision`);
- the user is editing it now: rebase. For text, take the remote string and re-apply the local splice
  (`spliceBetween(base, local)`), shifting it by the remote splice when the remote change is before
  it; keep the selection by the same shift. When the two splices overlap, keep both texts, local
  after remote. That is the same rule D1 uses on the save side, so there is one implementation of it
  (`op.dart`, beside `spliceBetween`);
- an ink stroke in progress, a table cell or equation being edited, or a drag: defer that block's
  update until the gesture ends, then rebase.

The [editor review](../reviews/2026-12-issue-sweep.md#editor) has the widget map and the per-widget
table this builds on. What it adds to the design:

- `applyForeign` returns, per page, the block ids upserted and removed, whether props changed, and each
  touched block's value before the batch (the rebase base).
- Widgets on this path are keyed by block id only. Today every block is keyed `id#docRevision`
  (`canvas/page_canvas.dart:1992`), so any bump rebuilds them all and the caret jumps to the end.
- `docRevision` keeps its meaning for page switch, notebook switch and rebuild. A new `contentRevision` is
  bumped by `applyRemote`, and study, planner, writing review and the caches that listen to `docRevision`
  today (listed in the editor review) move to it.
- The text session gets `applyRemote(change)` that rebases through `LiveMarkdownController.set value`, never
  `set text`, which resets selection and composing. Equations and code cells gain `didUpdateWidget`. Inline
  tables extend the existing `_external()` path, which already never overwrites a focused cell.
- Deferred changes apply on explicit events (composition end, pointer up, focus loss, drag end), never on a
  timer: the owner prefers explicit to inferred.
- An ink change must bump `updatedAt`, because the decoded-stroke cache is keyed by it.
- Selection ids are pruned when a remote op removes a block; graph followers run after a remote equation
  change.

### D6. Undo works on my changes, not on page snapshots

**Today:** the undo stack holds whole-page snapshots (#61). Undo after a pull restores a page from
before it, and the next save records the other person's blocks as removed. With D1 that removal can no
longer be recorded wrongly, because `before` (the `editorBase`, including the pulled blocks) and
`after` (the snapshot) would differ: undo would itself be a removal the user asked for. So D1 alone
does not fix #61; the undo entry has to change.

**Change:** an undo entry is the set of blocks one user action changed, each with its value before and
after. Undo restores `before` only for blocks whose current value is still that entry's `after`;
a block someone else has changed since is three-way merged (text through the same splice rebase as D5),
or left alone and reported if it cannot be merged. A block added remotely is left; a block removed
remotely stays removed. Redo is the mirror.

The editor review found the cheapest way to get "my after" without storing it for every block: entries
carry the remote-apply serial at push time, and the first time a remote apply touches a block, every live
entry records that block's value just before the remote change. Today's entries are JSON strings
(`app_state.dart:9368`, `pushUndo` `:12722`); a small class avoids re-decoding them on each remote touch.
Tree steps share the same lists and are not affected.

### D7. One format change, later, spent once (phase 2)

> **S8 (3 Dec 2026):** drafted as [ADR-0009](../adr/ADR-0009-op-format-phase-2.md), *proposed*. It
> recommends not bumping the envelope at all: base stamps as an extra data field, and the device whose
> edit was hidden writes the merge as ordinary ops. The text below is the plan as first written.

Phase 1 leaves the merge semantics of existing ops alone. Three things the server will need cannot be
done without changing what an op means, and an envelope change makes the notebook read-only on every
older build (op.dart:36). They are bundled into **one** change, decided before the server protocol is
frozen and recorded as a new ADR:

1. **A base stamp on `block.set`, `block.patch` and `ink.strokes`:** the stamp of the op that produced
   the value this edit was made against. A replica can then tell a concurrent edit from a later one
   exactly, instead of inferring it from Lamport order.
2. **Same text box, two people (review finding D).** With a base stamp, a patch whose base is not the
   current value is rebased over the ops between its base and now (the same single-splice rule as D5),
   instead of being dropped. A `block.set` whose base is not current keeps both values: the later one
   wins the block, and the earlier is kept beside it as a conflict copy the user can see. That is the
   "show both versions where they clash" the server plan promises, which does not exist today.
3. **Purge against a late upsert (review finding G).** Decide whether a `node.upsert` stamped after a
   `node.purge`, from a device that never saw the purge, recreates the node (today) or is discarded.
   The base stamp answers "never saw it".

Also checked at the same time, so the envelope is not bumped twice: an author or session id per op if
per-person undo or attribution needs it; the reserved `enc` field and the server plan's envelope key id
and nonce, which must not need a further bump.

Because of rule 3, the rebase and the keep-both rule are functions of the sorted op list. The D2 tails
make them cheap; the slow path makes them exact.

Rejected for now: the structured text model (data model §5.1, per-character identity). It is the
complete answer for text, and a much bigger change. Single-splice rebase with a base stamp covers typing
in different places of one text box, which is the common case; overlapping edits keep both. If that is
not enough in practice, §5.1 can come later under the same envelope version only if it is reserved
now. The ADR should say whether to reserve it.

### D8. A conformance corpus the server can share

The server is TypeScript. If it ever materialises pages (for the web viewer, history or hand-ins),
it must reach the same answer as the app. Add `app/test/fixtures/sync_conformance/`: op lists and
the page mirrors and nodes they must produce, including the out-of-order and gap cases. The Dart
materialiser runs them in a test now; a TS port can run the same files later. This is how "no
duplicate implementations" is kept across two languages: one specification, executed by both.

## 4. What depends on this, and what changes for it

| Code | Depends on | Change |
|---|---|---|
| `AppState._flushSaveOnce` (app_state.dart:14474) | `rec.page` | `recordEdit(before: editorBase, after: toSave)`; set `editorBase` after a successful record |
| `AppState._syncPullLocked` (2980) and `syncPull` (2808) | `pendingForeignOps`, `applyForeign`, `markForeignSeen`, `docRevision++` | D3 pipeline, D4 source, D5 in-place apply |
| Table, ink and other conversions (4168 to 4620) | `foreignPending`, `rec.page` on container pages | ask `containerBehind` for the pages they touch; record with `before` = container copy read |
| `findUnusedVideos` (5099) | `foreignPending` | `containerBehind.isEmpty` |
| `earlier_versions.dart` `_stateAt`, `_compare` | sorted-prefix replay | none; sorted input never rewinds. Covered by the replay test |
| `Repository` rebuild (repository.dart:2163, 2682) | full replay | none; covered by the replay test |
| `SyncRecorder.verifyPage` | full replay vs container | none |
| History store catch-up (`HistoryCatchUp`) | byte offsets into logs | none in phase 1; it reads the local log files, not the transport |
| Undo stack | page snapshots | D6 |
| Editor widgets keyed by `docRevision` | full rebuild on pull | D5; keys by block id for the in-place path |
| 18 test files touching `Materializer` or `SyncRecorder` | today's API | keep `page()` and `applyForeign` working as wrappers until the last step, so these tests keep passing and show nothing moved |

## 5. Steps

Each step lands on its own, with its tests, and leaves the app working. The order is the order of
dependence. Sizes: S under an hour, M a few hours, L a day or more of focused work.

### S0. The harness and the replay pin (L). Do this first.

1. **Replay pin.** A test that, given a folder of real logs in an environment variable
   (`ONOTE_REPLAY_LOGS`, **copies only**; skipped when unset), replays them with the current code and
   writes a digest per page and per node (`canonicalJson`, sha256) to a golden file outside the repo,
   then compares on later runs. The owner runs it on copies of their notebooks before S1 and after each
   step. A small committed set of synthetic logs runs in CI the same way.
2. **Multi-device harness** in `app/test/sync_harness/`: N simulated devices, each a `SyncRecorder` on
   its own temp folder with its own container stand-in and editor stand-in (blocks, `editorBase`, dirty
   flag). A fake `OpSource` delivers each device's ops to the others with chosen delays, reordering
   between devices but never within one. A seeded random driver interleaves: type into a block, add or
   remove a block, save, pull (and later: undo, delete a section, purge, erase ink). Every failure
   prints its seed.
3. **Invariants** checked at every quiescent point (all ops delivered, all saves done):
   - **convergence:** every device's `state` equals a fresh sorted replay of all logs, and every
     container equals that replay;
   - **no lost acknowledged edit:** every edit that was saved on its device is in the final state, or
     was overwritten by a later edit to the same block (by total order) that the harness can name;
   - **no phantom removal:** every `block.remove` in any log removes a block that its writer had in its
     `editorBase`.
4. Reproduce the review's findings as named tests: A (#62), B (#69), C (save racing the end of a pull),
   E (#60), F (#61). They fail on today's code. Mark them `skip:` with the step that fixes them, and
   remove the skip in that step. Follow the house rule: prove each one fails by reverting the fix.

**Done when:** the five tests fail on current code for the stated reason, the harness runs 1,000 seeds
in under a minute in CI, and the replay pin has a digest file from the owner's copies.

### S1. Order-independent materialiser (D2) (M to L). Fixes B, #69.

- Restructure `Materializer` into routed keys with stamps, tails and checkpoints; keep its public
  surface (`nodes`, `pages`, `blobs`, `meta`, `skipped`, `unsupported`, `pageMirror`, `liveNodes`).
- Property test: for random op sets from the harness, any delivery order that keeps each device's ops in
  seq order gives the same state as a sorted replay. Include patches, ink and purges.
- Slow path: rebuild one key from the log off the UI thread. A test forces it with a tail cap of one.
- **Done when:** the property test passes for 10,000 seeds, the B test passes, the replay pin is
  unchanged, and open time on the large test notebook is within 5% of before.

### S2. Record what the user did (D1) (L). Fixes A, E, #60, #62; prerequisite for C.

- `recordEdit`, `PageSnapshot`, `editorBase` in `AppState`, `containerBehind` in the recorder.
- Move the save path and the conversions to it; remove `foreignPending` and its pre-scan.
- The three-way merge for a block changed on both sides, in `op.dart` beside `spliceBetween`, used here
  and by S4.
- A source test: nothing in `lib/` outside tests calls `SyncRecorder.page`.
- **Done when:** A and E pass, the harness's no-phantom-removal invariant holds for 1,000 seeds with
  cold starts in the mix, and the replay pin is unchanged.

### S3. One pipeline and the transport interface (D3, D4) (L). Fixes C.

- `OpSource`, folder and git implementations, seq contiguity and gap reporting.
- `_syncPullLocked` becomes receive, then per page record-then-write-then-apply, then watermarks.
- Remove the byte offset from the contract (it stays as the folder source's private hint, still
  persisted beside the seq so resuming stays fast).
- The D4 rules: device-keyed watermarks, strict log names, duplicate `(device, seq)` refused,
  compare-and-append with a lock, seq allocated at append, verified resume offsets.
- Earlier versions compare against what the container has folded (`through:`), not a replay to now.
- New tests: two recorders appending to one log (the second forks, nothing is skipped); a conflict copy
  `X (1).oplog` in `ops/` (reported, not re-applied each pull); a longer replaced log (resume detects it);
  an append that throws leaves no seq gap.
- **Done when:** C passes, a harness run with random gaps never advances past one, the new tests pass, and
  the existing sync tests (`cloud_sync_test`, `git_sync_test`, `sync_shadow_test`, `sync_blobs_test` and the
  rest) pass unchanged.

### Before S1: small sync fixes that need no redesign (S each)

These are safe on today's design and close real holes now. They can ship on the release branch while the
rework is in progress, and S0's harness should keep them covered:

- The pull reloads the open page only when `notebookId == nb` (#109; `app_state.dart:3237`).
- Git devices stop announcing through the shared manifest (transport review P1-C), with a two-device
  announce test in `git_sync_test.dart`.
- `validBlobHash` at the `OpLogStore` choke point (#78, #109): a foreign `blob.put` with a traversal hash
  can make every probe read an arbitrary local file today.
- The #71 size check, so a truncated blob in a shared folder is re-sent.

### S4. In-place apply in the editor (D5) (L). Fixes I; helps H, #66.

- `applyRemote`, block widgets keyed by id for this path, rebase of the block being edited,
  deferral during gestures.
- Widget tests with the desktop platform override (widget tests here default to Android): a remote
  change to another block keeps the cursor, selection and focus; a remote change to the block being
  typed in keeps the user's characters and the caret's place relative to them.
- Fix the page-switch loss in #66 at the same time; the editor review gives the path.
- **Done when:** those widget tests pass, and the harness, driving the real `AppState` for two devices,
  converges with edits arriving every 100 ms.

### S5. Undo as change sets (D6) (M). Fixes F, #61.

- **Done when:** F passes, and a test that undoes after a pull leaves the other device's blocks alone.

### S6. Remote delete, restore and purge (M). Fixes G, #67.

- Restore and purge reach other devices' containers. Pages under a section deleted remotely while
  another device added them are kept reachable (put them in the recycle bin with the section, not
  dropped as orphans at app_state.dart:3166). The purge-then-late-upsert question goes to D7.

### S7. Ink (M). Fixes J, #65, #72.

- The eraser must not delete an ink block whose blob has not arrived. Saving must not merge strokes
  across groups. Two-device ink drawing goes into the harness.

### Phase 2: S8 and S9, the format change (D7)

- **S8 (M):** write the ADR with the owner, before the server protocol is frozen. Includes the
  conformance corpus (D8) for the new semantics.
- **S9 (L):** implement it. Bump `opFormatVersion`; write the new envelope only for notebooks that
  opt in or once every device of the notebook is known to read it, which is the owner's call and goes
  in the ADR.

## 6. Questions for the owner

Each has a recommendation; none blocks S0 to S3.

1. **Branch.** A feature branch off the release branch (`sync-core` off v1.0.4), merged when S0 to S3
   are done and the replay pin holds. Recommended over doing it on the release branch.
2. **Same text box (D7.2).** Rebase plus keep both, as above. Recommended over waiting for the
   structured text model.
3. **Purge against a late upsert (D7.3).** Recommended: the purge wins (discard the upsert), because
   purge is the user saying "gone for good"; a device that never saw it should not undo it.
4. **When phase 2 writes the new envelope.** Recommended: only once every device listed in the
   notebook's manifest has announced it can read it, so nobody is put read-only by surprise.
5. **The replay pin on your notebooks.** It needs copies of your real logs. Run once before S1; the
   command is in the test file's header.
6. **A failed save, then a page switch (#66).** Recommended: refuse the switch while the page is unsaved
   and the save failed (the status bar already says why), as `shutdown` already does. The alternative is
   to park the unsaved page and write it first. Refusal is the stricter "never lose content".

## 7. Not covered by this plan

The non-sync issues (see [issue fixes plan](issue-fixes-plan.md)), the server itself, performance of
logs at a high op rate beyond what S1 measures, and card scheduling sync (workspace-local today; new
work if classes need it).

## 8. Risks

- **The materialiser is the one piece that must not drift.** S1 is the riskiest step and the one most
  covered: property test, replay pin and the full existing suite. Do not merge S1 without all three.
- **`AppState` is very large** (over 14,000 lines). Keep the new pipeline in its own file under
  `lib/sync/` and have `AppState` call it, rather than adding to `app_state.dart`.
- **Editor rebase is subtle** (IME composition, surrogate pairs). Reuse `spliceBetween`'s rune
  snapping; test with emoji and CJK input.

## 9. Brief for the session that builds it

- **Read first:** [CLAUDE.md](../../CLAUDE.md); this plan; the
  [review](../reviews/2026-12-sync-live-editing-review.md); the
  [issue sweep](../reviews/2026-12-issue-sweep.md) (its sync, transport and editor parts);
  `docs/writing-tests.md`; ADR-0006 and ADR-0007; then `app/lib/sync/op.dart`, `materializer.dart`,
  `sync_recorder.dart`, `op_log.dart` and the pull and save code in `app_state.dart` named in §4.
- **Scope:** S0 to S3, in order, then stop and report. S4 onwards only if the owner says so. Phase 2
  never without the ADR.
- **Branch:** `sync-core` off `v1.0.4` unless the owner names another. Commit per step, with the step
  number in the message. No Co-Authored-By trailer (the owner's rule). Never push to `master`, never
  open a PR against `main`, push only when asked.
- **Progress:** keep `docs/planning/sync-core-progress.md` (create it): one short entry per step with
  what was done, what was measured, and any question for the owner. A later session resumes from it.
- **Tests:** run the guard tests named in CLAUDE.md after any UI change. Prove every new test fails
  without its fix. Never use real notebooks or real cloud folders.
- **If the plan is wrong:** stop, write the reason in the progress log, and ask. Do not quietly change
  a decision in §3.
