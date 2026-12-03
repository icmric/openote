# Sync core rework: progress

> Workstream A of the 2026-12-03 batch. Branch `sync-core` off `v1.0.4`.
> Plan: [sync-core-rework.md](sync-core-rework.md) §9. Scope: "Before S1" fixes, S0, S1, S2, S3, then stop.
> Also owns: `validBlobHash` / #78, the `_syncPullLocked` tail (#109), #71.

## Functions this stream changes

Other streams: do not change these while this branch is open. Listed before any edit.

**`app/lib/state/app_state.dart`**

- `syncPull`, `_syncPullLocked`, `_rejectBadForeignBlobs` (Before S1, S3)
- `_flushSaveOnce`, `_drainSaves` (S2: `recordEdit` against `editorBase`)
- `selectPage`, `selectNotebook`: only the lines that assign `blocks` after a load, to set `editorBase` (S2)
- `rebuildContainerFromLog`: only the reload of the open page (S2)
- `convertTablesToInline`, `upgradeCardsInNotebook`, `convertInkToBinary`, `findUnusedVideos`
  (S2: `foreignPending` becomes `containerBehind`)
- `_writePage`, `importPage` (S2: record with `before` = the container copy)
- `_restore` (S2: only if the undo restore must keep `editorBase`; no D6 work)
- New fields beside `blocks`: `editorBase`. New code goes in new files under `lib/sync/`.

**Elsewhere (owned by this stream)**

- `lib/sync/materializer.dart`, `op.dart`, `sync_recorder.dart`, `op_log.dart` (`validBlobHash`,
  `announceDevice`, `deviceIds`), `folder_bridge.dart`, `folder_publish.dart` (#71 size check, `_hex64`
  copies), `git_sync.dart` (manifest announce), new `lib/sync/op_source.dart`, `lib/sync/pull_pipeline.dart`.

## Log

(one entry per finished item: issue, root cause as actually found, design note, commit, test)

### Before S1

- **#78 (and the #109 legacy blob path): blob hash at the store.** Cause as the sweep said:
  `OpLogStore.blobFileLegacy` joined `hash.replaceFirst('sha256:', '')` into a path unchecked, and
  every read (`hasBlob`, `readBlob`, `blobBytesMatch`, `discardBlob`) went through it, so
  `sha256:../../x` reached any file. Fix: one `validBlobHash` in `op_log.dart` (strip a leading
  `sha256:`, lowercase, require `^[0-9a-f]{64}$`); `blobFileCanonical`/`blobFileLegacy`/`blobFile`
  now return null for anything else, and every blob function treats null as "no such blob". One
  `blobHashPattern` replaces the three `_hex64` copies (`folder_bridge`, `folder_publish`, op_log).
  Export's `_blobsOf` keeps only valid hashes (a zip entry `blobs/../../x` otherwise). Tests:
  `sync_before_s1_test.dart` "#78" group (fail with the guard removed). The `.path` callers in
  `repository.dart` and `sync_recorder.dart` hash `''` for an invalid ref, which reads as absent.
- **#71: a picture cut short in a shared folder is sent again.** Cause: `FolderBridge.push` and
  `publishNotebookToFolder._fill` skipped any blob whose name was in the folder, so a truncated copy
  counted as sent for ever while readers rejected it every 30 s. Fix: the blob index keeps the
  `SafEntry` (preferring the canonical `<hash>.blob`), and a copy whose size differs from the local
  file is written again; an unknown size (-1) still counts as there. Tests: "#71" group.
- **#109 pull tail.** `_syncPullLocked` reloaded the open page when `pageId` matched, without
  checking `notebookId == nb`; with a duplicated notebook (same page ids) the other notebook's page
  went into the editor and was saved there. Fix: check the notebook, and check again after the
  `loadPage` await (the page or notebook may have changed meanwhile). Test: "#109" group.
- **Git: devices named through the shared manifest (transport review P1-C).** Cause: both
  `OpLogStore.announceDevice` (at every recorder open) and `DeviceLabels.set`/`ensureNamed` (at
  history catch-up, i.e. at every join) did a read-modify-write of `manifest.json`. Two devices
  doing it between syncs gave a git conflict and sync failed for good. Design: the plan allows "one
  file per device, or not at all". Chosen: `announceDevice` is gone (nothing read `firstSeen`, and
  `deviceIds()` is the registry); a device's name goes in `devices/<id>.json`, written only by that
  device. `DeviceLabels.read` still reads the manifest's map (1.0.x writes it) and a device's own
  file wins. `FolderBridge` pulls other devices' name files and pushes its own (its doc now says
  three kinds of file). Tests: `git_sync_test` "TWO DEVICES NAMING THEMSELVES AT ONCE DO NOT WEDGE
  SYNC" and the legacy-name test (both fail on the old code); the two "only its own log and new
  pictures" push tests now also allow this device's own name file.
  Compatibility note: a 1.0.x device reads names only from the manifest, so it shows a newer device
  as unnamed ("another device"). Cosmetic, and no data is involved.

### S0: the harness and the replay pin

- **Harness** (`app/test/sync_harness/harness.dart`, run by `sync_harness_test.dart`): N devices,
  each a real `SyncRecorder` on its own temp folder with a container stand-in (page mirrors) and an
  editor stand-in (open page, blocks, dirty flag, what the user touched). A fake network appends
  each device's log lines into the others' folders, in order per device, interleaved across
  devices. The seeded driver types, adds and removes blocks, opens pages (which marks dirty, as the
  app's title-band repair does), saves, pulls, delivers and restarts cold. Checked at each save: no
  lost acknowledged edit (what the container got is what the log says) and no phantom write (every
  op is for a block the user touched). Checked at quiescence: every device's state and every
  container page equal a fresh sorted replay. The device's save and pull are today's pipeline
  copied from `AppState`; S2 and S3 replace them with the shared code in `lib/sync/`.
  **Measured on today's code: 456 of 1,000 seeds break an invariant** (lost edits from the
  `foreignPending` guard, phantom removals on cold start and after pulls, divergence from #69).
  1,000 seeds take about 19 s. Skipped until S2.
- **Findings** (`sync_findings_test.dart`): A (#62), B (#69), C, E (#60), F (#61) each fail on
  today's code; checked by running them unskipped. A: container and log lose the edit. B: the
  page differs from a sorted replay. C: the user's edit typed during the pull is lost (the pull's
  `blocks = data.blocks`). E: the save writes `block.remove` for the other device's block. F: undo
  after a pull removes the other device's block. Skips name S1, S2, S3, S2 and S5.
  `AppState.debugPullIsWriting` (a `@visibleForTesting` getter) lets C land the save inside the
  pull's write window without a sleep.
- **Replay pin** (`replay_pin_test.dart`): `ONOTE_REPLAY_LOGS=<folder of copies>` replays every
  `.onotebook` under it and writes or compares sha256 digests per page and node (default golden
  file beside the folder, outside the repo). Tried on 40 harness-made notebooks here; the owner's
  copies are still needed (owner question 1).
- **Conformance corpus (D8, and the committed half of the pin)**: `test/fixtures/sync_conformance/`,
  six cases (tree and blocks, text patches, ink strokes, delete/restore/purge with a late upsert,
  unknown kinds and unsupported envelopes, a seeded mix of 160 ops from three devices). Expected
  states were written by today's replay, so they pin today's meaning of every op kind.
  `sync_conformance_test.dart` runs them; new cases only with `ONOTE_WRITE_CONFORMANCE=1`, which
  never rewrites an existing file.

### S1: the replay is order-independent (D2), fixes B (#69)

- **Root cause as found:** `applyForeign` applied each incoming op on top of whatever was already
  there, and `Materializer.apply` is last-applied-wins. An older op arriving later overwrote a newer
  one, so two devices could hold different pages for ever. `skipped` and `unsupported` were also
  kept in arrival order, so even the lists differed.
- **Design:** every op is routed to the keys it touches (`keysOf`: `page:<id>`, `node:<id>`, purge
  to both, `meta`; blobs and unknown kinds to none). Per key the materialiser keeps the last op
  applied and, after open, a lazy capped tail (128 ops or 512 KB) with a checkpoint of the key's
  state before it. In-order ops apply directly (the path every replay takes). An out-of-order op
  inside the tail rewinds to the checkpoint and replays. An op older than the tail takes the slow
  path: rebuild that key from the log, using only ops this state has applied (per-device seq
  `_through`). The recorder parks such keys as stale and `applyForeignAsync` reads the log for them
  off the UI thread; `applyForeign` (tests, callers that cannot wait) does it inline. An op
  delivered twice is applied once (same stamp in the tail, or at or under its device's `_through`,
  which is the first pull after open re-delivering what the replay already folded). `skipped` and
  `unsupported` are kept in total order. Per-kind semantics are copied verbatim from the old
  `apply`, so a sorted replay gives exactly what it gave before.
- **Tests:** `materializer_order_test.dart`: 10,000 seeds of random ops from three devices, each
  delivered in random arrival order (bursts per device, as a transport does) to a self-contained
  materialiser, to a capped one with tiny caps (forcing rewinds and slow rebuilds), to a reopened
  one that is re-sent what it already has, and twice over. All must equal the sorted replay,
  including the `skipped` lists. With arrival-order apply put back, 298 of 300 seeds fail; with the
  re-delivery rule removed, 298 of 300 fail. Two more tests: the recorder's slow path runs off the
  UI thread, and it rebuilds only from ops the state has seen. Finding B now passes. The
  conformance corpus and the 40-notebook pin still match.
- **Cost:** replaying 150k ops went from 119 ms to 143 ms (median of 9); opening (read plus
  replay) from 900 ms to 924 ms, +2.7%, inside the plan's 5% bar. Memory at open is unchanged
  (no tails until a key gets an op after open).
- **Known limit until S3:** "at or under `_through` means applied" assumes each device's ops arrive
  in seq order without gaps. Today's pull does not check for gaps; S3 makes the transport stop at
  one, which makes the assumption hold.

### S2: record what the user did (D1), fixes A (#62) and E (#60)

- **Root cause as found:** `SyncRecorder.page` diffed the saved page against the replay. The replay
  holds every device's ops, the container (and so the editor) only those already written into it, so
  a save read another device's block as removed (E, #60, and after any pull that had not reached the
  container) and a block they changed as reverted. The only guard, `foreignPending`, made `page`
  record nothing at all while foreign ops were waiting, so an edit typed just before a pull reached
  the container and never the log, and the pull then rewrote the page from the log without it (A,
  #62).
- **Design:** `recordEdit(before:, after:)` takes both sides of the edit as `PageSnapshot`s
  (`lib/sync/page_snapshot.dart`: canonical JSON per block and the props, in the stored shape,
  detached from the live blocks). A block the same in both writes nothing whatever the replay holds.
  A changed block is diffed against the replay's copy (patch, ink strokes or set, as before). If the
  replay's copy also changed since `before`, the three are merged (`mergeJson` and `mergeText` in
  `op.dart` beside `spliceBetween`: fields by who changed them, strings by single-splice rebase
  that keeps both sides where they overlap, theirs first; ink stroke lists by stroke id) and the
  result recorded as a `block.set`. Props the same way. **Two additions to the plan:** (1) a removal
  is skipped when another device has changed the block since the editor received it, so a removal
  never takes someone else's newer work with it (CLAUDE.md: content is never lost); (2) on a page
  that is not behind, a block or the props the container has and the log has nothing for are
  recorded, additions only. The full suite showed why (2) is needed: pages and their props are
  written straight into the container when they are made, and every save used to record them; the
  container-rebuild and earlier-versions tests failed without it. It also covers content a 1.0.x
  build saved while `foreignPending` refused to record it. On a page that is behind it is not done,
  because there an absence in the replay can be another device's removal. After recording,
  the recorder compares the replay's copy with what the caller wrote: where they differ (a merge, a
  block only the replay has) the page goes into `containerBehind`.
- `containerBehind` replaces `foreignPending` and its pre-scan: pages whose container copy is older
  than the replay. Filled at open from the watermarks (ops above them, by other devices) in both the
  synchronous and the isolate open, and by `applyForeign`; emptied by `wroteThrough` as the pull
  commits each slice. The pull now writes `changed.pages ∪ containerBehind`, runs when either is
  non-empty, and reloads the open page if it was written. The table, card and ink conversions and
  `findUnusedVideos` ask it instead of `foreignPending` (the in-loop checks per page).
- `AppState.editorBase`: set by `_receivePage` everywhere the editor is handed a page from the
  container (`selectPage`, the pull's reload, the ink conversion's and the rebuild's reloads), from
  `PageData.stored` (new: the stored shape `readPage` expanded the ink from, so the base matches what
  the save writes). The save records `recordEdit(before: editorBase, after)` and moves the base only
  after the recording landed, so a failed append is recorded by the next save rather than lost from
  the log. A page with no base (tests that set `blocks` directly) uses the container copy it is about
  to replace. `_writePage` and the ink conversion record with the container copy they read as the
  before. The import writer (a brand-new notebook, one writer) uses the replay's own copy.
  `SyncRecorder.page` is now `@visibleForTesting`, a thin wrapper with the replay as the before.
- **Tests:** findings A and E unskipped and pass. `record_edit_test.dart` (17): the merges, removals
  kept or recorded, ink, props, `containerBehind` at open. `record_edit_source_test.dart`: nothing in
  `lib/` calls `SyncRecorder.page` (it found all four old calls before the change). The harness device
  now records with `recordEdit` and an `editorBase`; its lost-edit check expects the merge where
  another device changed the block too. 1,000 seeds pass, and so do 500 longer runs (120 steps) with
  frequent cold starts, where a device starts with other devices' lines already in its folder; those
  reach the merge about 300 times. With `page` put back in the harness device, 74 of the 1,000 and
  all 500 of the cold-start runs fail. The
  `sync_shadow` tests about the old guard now check the same hazards through `recordEdit` and
  `containerBehind`. The replay pin and the conformance corpus are unchanged (S2 does not touch
  replay).
- **Known limit:** a block whose container copy differs from the log's on a page that is not behind
  (an edit a 1.0.x build saved without recording) is not backfilled, because which side is newer
  cannot be told; it is recorded when the block is next edited.

### S3: the pull pipeline (D3) and the transport rules (D4), fixes C (#62 in the pull)

- **Root cause as found:** the pull wrote every changed page into the container, then reloaded the
  open page from the container in a separate tail. A save that landed between the two either waited
  on `_applyingPull` (finding C: the editor's edit was overwritten by the reload when the wait ended)
  or was recorded against a page the pull had already moved on. Separately, the read side trusted
  byte offsets and file names: a cloud client's conflict copy `X (1).oplog` was read as a device whose
  watermark never moved, so its ops came back on every pull; a log replaced by a different, longer one
  was read from the middle of a line; two writers under one id interleaved seqs; and seqs that the
  `_diffText` measurement ops consumed left holes in every 1.0.x log.
- **D3, `lib/sync/pull_pipeline.dart`:** `PageWriteThrough.slice` does, per page and in one turn of
  the event loop: record the editor's unsaved edits if it is the open page (`recordEdit` against
  `editorBase`, so they are in the log and merged before the page is rewritten), write the replay's
  copy into the container, mark it written through, and hand the editor the new copy. The chunking
  between pages stays. After the changed pages, up to three passes over `containerBehind` (a page
  recorded during the pull whose merge made it behind again) before the watermarks move. The tail
  reload is gone, and saves no longer wait for the pull. `DocumentEngine.pageRewritten` tells the
  Rust engine a page's bytes changed under it. The harness drives the same class.
- **D4, `lib/sync/op_source.dart`:** `OpSource.opsAfter(seen)` is the read half of a transport:
  `(device, seq)` is the contract, each device's run is contiguous from `seen + 1`, and a missing seq
  ends the run and is reported (`contiguousRun`). `LogDirOpSource` reads `ops/` for folder and git
  sync. Only `<strict device id>.oplog` is a device (`OpLogStore.logNames`). Anything else is a
  stray, reported and not read. A log's lines are taken only if their `device` is the file's. A seq
  written twice with different content is refused, and nothing from that device is folded. The resume
  offset is a private hint stored with the op it ends at (`syncSeenAtOp:` beside `syncSeenAt:`) and
  checked with `opEndingAt` before use. A mismatch is reported as a fork and the log is read from the
  start, with the seq watermark deciding what is new. A legacy offset with no op key is checked the
  same way. Problems go to the debug log and `SyncRecorder.lastBatch`.
- **Own log:** seqs are now allocated at append. `_commit` renumbers the batch from the last
  committed seq, so a discarded measurement op or a failed append leaves no hole. Before appending, it
  checks that the log still ends where this recorder left it (length, then the last op's seq). If
  another writer appended under the same id (a restored or cloned install), the recorder stops with
  `OpLogTakenOver`, the app forks a new device id (`DeviceIdentity.forkNow`) and reopens. Nothing is
  written into the other writer's log.
- **Earlier versions:** `compareVersion(through:)` checks against what the container has folded
  (the watermarks), not a replay to now. Otherwise any other device's op that is not written through
  yet made every comparison refuse.
- **Deviations from the plan, and why:**
  1. *Holes in a log file are reported and read past, not waited on.* A log file is append-only with
     one writer and travels whole, so a missing seq with later lines after it can never arrive. And
     every 1.0.x log has such holes (the measurement ops, the `logIsAhead` early return), as do
     existing fixtures. Waiting would stop sync for ever on every existing notebook. The waiting
     contract is in `contiguousRun(holesArePermanent: false)`, tested over 1,000 random-gap seeds,
     for a relay transport where a late op can still come.
  2. *The single-writer lock is compare-and-append only, with no lock held for the life of the
     session.* `SingleInstance` already locks the workspace on this device. An OS lock on a file in a
     synced folder does not reach the other device, and on Windows it blocks the sync client from
     uploading the log. Compare-and-append catches the case the lock was for (two installs under one
     id) at the first append after the other writer's, and forks before anything interleaves.
  3. *The open-time replay still reads every `*.oplog` (`deviceIds()`), strays included,* so the
     replay pin and existing notebooks replay to the same state. Only the pull uses the strict names.
     Whether the replay should drop strays too is an owner question.
- **Tests:** finding C unskipped and passes (it fails on the S2 code). `op_source_test.dart` (11):
  gaps stop a waiting run and never advance the watermark past a missing seq (1,000 seeds); holes in
  a file are reported and read past; a conflict copy is reported and not re-applied on every pull (it
  was before); a replaced, longer log is noticed and read from the start; a duplicate seq is refused;
  an append that throws and measured patches leave no seq gap; two recorders on one log, where the
  second forks and a third device reads both with nothing skipped. `earlier_versions_test`: works
  while another device's newest op is not folded yet (fails without `through:`). Each was checked
  failing with its fix taken out. `cloud_sync_test`'s "a save made during a fold waits for it"
  checked the old wait. It now checks the outcome: neither side is lost. The harness pull uses
  `PageWriteThrough`, and 1,000 seeds and the 500 cold-start runs pass.

## Server concerns

- Device names now live in `devices/<id>.json`. A server transport needs a way to carry them (or a
  per-device metadata record); they are not ops.
- S3: a server implements `OpSource.opsAfter(seen)` by `(device, seq)` and must hold back an op
  until every earlier seq of that device is there (`contiguousRun(holesArePermanent: false)`), since
  for a relay a hole can still fill. The byte-offset resume hints are private to `LogDirOpSource`.
- S3: 1.0.x logs contain permanent seq holes. A server importing an existing notebook's logs must
  accept them as holes (or renumber on import) rather than wait for the missing seqs.
- S3: two writers under one device id are caught by compare-and-append on the local log file. A
  server would have to refuse an append whose first seq is not its last seq + 1, and the client then
  forks, the same as `OpLogTakenOver` now.
- S3: the open-time replay still reads stray `X (1).oplog` files. A server never has them, so the
  replay on a server-synced device could differ from a folder-synced one holding a stray.

## Owner questions

1. **The replay pin on your notebooks** (plan §6 question 5). Copy the `.onotebook` folders of a
   few real notebooks (not the live ones, and not inside Drive) into one folder, then run
   `ONOTE_REPLAY_LOGS=<that folder> flutter test test/replay_pin_test.dart` from `app/` on the
   v1.0.4 code (to write the pin), and again on `sync-core` (to compare). The logs are only read.
2. **Holes in existing logs** (S3). Every 1.0.x log skips seqs. The pull now reports them and reads
   past them rather than waiting for them, because in a file they can never arrive. Nothing changes
   for you. The question is only whether you want a visible note about them, or none (now: debug log
   only).
3. **Conflict copies at open** (S3). A cloud client's `X (1).oplog` is no longer read by the pull,
   but the replay when a notebook opens still reads it, so existing notebooks replay exactly as
   before. Should the replay drop such copies too? It would change what some notebooks show if a copy
   holds ops the real log lacks.

## Skipped
