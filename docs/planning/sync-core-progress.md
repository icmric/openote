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

### Conflict copies are merged, not ignored (owner, 3 December)

Owner's answer to question 3: merge a cloud client's conflict copy (`X (1).oplog`) rather than
ignore it, in the pull and at open. Where two versions really cannot be put together, the person
chooses what to keep. Gaps stay in the debug log only (question 2).

**Design, written before the code:**

- **The history is every op in every `*.oplog` file in `ops/`, by identity, not by file.** That is
  what the replay at open has always done (`readAll` reads every file), so existing notebooks open
  as before. The pull now does the same. A file named for a device and a copy are read alike, from
  each file's own checked resume hint (`syncSeenAt:<nb>:<file name>`, the key 1.0.x already kept per
  file, plus `syncSeenAtOp:`), and every op this state has not applied yet is folded. S3's refusal
  of a duplicate seq and its stray filter are replaced by this rule.
- **An op's identity is `(lamport, device, seq)` plus its content.** Two copies of one op are one op,
  applied once. Two different ops under one `(device, seq)` (two installs writing as one device,
  the case that makes a cloud client keep a copy) are both history. The total order (`Op.compare`)
  gains a last tie-break on a fingerprint of the op's line, used only when the stamp is equal, so
  every device orders them the same in any arrival order. For every op with distinct stamps,
  nothing changes. The materialiser's "already applied" test becomes exact (per device, per seq:
  the Lamport and fingerprint applied), replacing S1's `seq <= through`. That test is also what
  lets a copy fill a hole a 1.0.x log left, after the seq watermark has passed it.
- **Recovery:** an op that exists only in a copy is folded like any other, and moves the seq
  watermark of the device it names. A copy that repeats its log adds nothing and rewrites no page.
- **This device's id in a copy:** an op under this device's id that this device never wrote, with
  a seq above the last one it committed, means another writer used the id. The recorder forks to a
  new id (as S3's compare-and-append does) before its next append could reuse the seq.
- **When the person chooses:** two versions of one `(device, seq)` that touch the same box. For
  each such box, the page's history is replayed once per version, as if only that version existed.
  If those replays give different boxes, nothing can merge them automatically: the box is listed
  for the person. The status bar offers *Choose a version*, and a dialog shows the current box
  beside each other version, with *Keep both* (the other version is added beside it as a second
  box) as the default, so nothing is lost by pressing the primary button. A choice is recorded as an
  ordinary `block.set` from this device, later than both versions, so every replay of every version
  ends at the same box and the box is no longer listed on any device. 1.0.x devices read the
  choice as a normal edit. A box that is later edited without choosing (a patch) stays listed,
  because the patch lands on two different boxes.
- **Limits, stated now:** the choice covers boxes. Two versions of a page's props or of a node
  (title, place) follow the total order and are not listed. They are small and the earlier one is
  still in the history.
- **As built.** `Op.line` (the line as read, a trailing `\r` dropped, or `encode()` when made
  here); `Op.compare` ties on it (same line, one op), then on `Op.digest`, the SHA-256 of the
  line's UTF-8 bytes compared as unsigned bytes (pinned in `op_order_pin_test.dart`, 3 Dec, so a
  TypeScript server orders alike). `Op.fingerprint` is `line.hashCode`, for sets only: it never
  orders and is never stored. The materializer's tail start is the op itself, ordered by
  `Op.compare`. `Materializer`: the exact applied record
  (`hasApplied`, two flat lists per device, a side map for second versions) replaces `_through`,
  `divergent` lists `(device, seq)` with two ops applied, and a redelivered op now returns before
  anything else. `LogDirOpSource`: every file from its checked hint; above a device's watermark
  every op is handed back (the replay at open may have applied it, the container has not); under
  it only an op never applied; the watermark and the gap report come from every op read.
  `SyncRecorder`: hints per file, `commitPulled` (replaces `markForeignSeen`: watermarks and every
  file's mark, after the write), the fork on an op under its own id that it never wrote, and at
  open the pages a copy changed past its mark under a watermark (`_addLateInCopies`, in the replay's
  isolate, nothing read when there are no copies). `lib/sync/version_choices.dart`:
  `findBoxVersions`, `besideCopy`; `keepVersion`/`keepBoth` on the recorder. `AppState`:
  `versionChoices`, refreshed after an open and after each pull, and `keepVersions`, which records
  and then pulls (so an unsaved edit of the open page is recorded first). UI: the status bar's
  *Choose a version* and `ui/two_versions_dialog.dart`; strings in all seven languages; the style
  guide (word list, §7a.3) and the design board ("Two versions of a box") updated.
- **Changed from S3:** a conflict copy is no longer only reported, and a seq written twice is no
  longer refused: both are history now, as the owner asked. The S3 tests for them were changed to
  the new rule, with the reason in each.
- **Tests.** `conflict_copies_test.dart` (13): recovery, a hole filled under the watermark, a copy
  repeating its log folds nothing, a copy read again after a reopen adds nothing, a copy's late op
  marks its page behind at open, an op under this device's id forks it, every arrival order of two
  ops under one stamp gives one page, listing (and not listing) boxes, keeping one version settles
  it on another device too, keeping both. Each fails with its fix taken out (seven mutations; the
  whole file fails 7 of 13 on the S1 "applied" rule). `two_versions_test.dart` (3): the list, keep
  both and keep the other in the notebook, and the dialog. The harness gained a fifth device
  written by two installs (its log and a conflict copy hold the same op, a different op under one
  stamp, or one under another Lamport, delivered at each device's own pace) and stale copies of
  every device's log: 500 runs of 80 steps converge and lose nothing. With the copies ignored 485
  fail, with S1's applied rule 488, without the tie-break 364, and with applied ops handed back
  under the watermark 174.
- **Cost** (150k ops from three devices, median of 9): decode unchanged (1,054 against 1,066 ms,
  noise), sort 22 to 40 ms, replay 92 to 89 ms. About 2% on an open, inside the 5% bar. No copies:
  nothing extra is read at open or in a pull.
- **Known limits.** (1) Boxes only (above). (2) A device's log replaced by a different one under
  the same id: its old ops stay in this device's replay, and a device that opens later never sees
  them. That was so before; both versions are now listed where they touch a box this device still
  holds. (3) A copy of a drawing kept in a blob goes beside it at the same place (its strokes are
  not decoded to move them). (4) Each read op keeps its line (about 7% more memory on a 150,000-op
  replay; same time). Two ops with one stamp and one in-process string hash count as one in the
  applied record, as before.

### S4: other devices' changes land in place in the editor (D5), fixes I; #66

Branch `sync-s4` off v1.0.4 (after S0 to S3 and the conflict copies). Functions this step changes
in `app_state.dart`: the pull's `receiveOpen` callback in `_syncPullLocked`, `_receivePage`'s
callers on the pull path only, `selectPage` and `_leaveOpenPage` (#66), `setDragging`, `select`,
`_onEditorChanged`, the save's base move in `_flushSaveOnce`, and `docRevision` (becomes a
getter/setter beside a new `contentRevision`). New code in `lib/sync/remote_apply.dart`.

**Design, written before the code:**

- **Cause of I as found:** the pull hands the open page to the editor with `_receivePage` and
  `docRevision++`. Every block widget is keyed `id#docRevision`, so every one is rebuilt: the text
  session is disposed, the caret jumps to the end, IME composition is lost, and widgets with their
  own state (equation, code cell, a focused table cell) are reseeded.
- **What S3 already gives us:** the pull records the editor's unsaved edits *before* it rewrites
  the page, in the same turn. So the copy the editor is handed already holds the user's edits,
  merged with the other device's. Taking it into a block loses nothing, as long as the widget keeps
  no state outside the `Block`. That narrows the work to: do not rebuild, keep the caret, and hold
  back blocks whose widget does keep state outside the block.
- **`AppState.applyRemote(pageId, PageData)`** replaces `_receivePage` + `docRevision++` on the pull
  path. `docRevision` is not bumped, so block widgets keep their elements. Blocks are updated **in
  place** (`Block.takeFrom`): the text session, its closures and `activeEditor` hold the `Block`
  object, so replacing the instance would leave them writing into a dead one. A block whose
  `type` (final) changed is replaced, with a `docRevision` bump (rare, and then a rebuild is right).
  New blocks are inserted, removed ones dropped, and the list takes the incoming order.
- **The open text box:** `OnoteEditSession.takeRemoteText(text)` sets the controller's *value*
  (never `text`, which resets the selection), with selection mapped through the one splice between
  the old and new text (`mapThroughSplice`, in `op.dart` beside `spliceBetween`, so the rune
  snapping is shared): before the splice stays, after it shifts, inside it goes to the end of the
  inserted text. Text inserted exactly at the caret goes after it (the caret stays put). It returns false when it cannot be done now (a
  word is being composed, or something inside the box has the keyboard: inline maths, a table cell,
  a card side). Engines that do not implement it return false.
- **Held blocks (deferred):** the block being edited when the session cannot take it now, or when
  its editor is not the text session (equation, code cell); the blocks being dragged; the block
  being resized. For each, the editor keeps its copy, `editorBase` gets the editor's own copy for
  that block (exactly what the pull just recorded, so the next save records only newer typing), and
  the incoming copy is parked. Released on explicit events only (owner: explicit, not inferred):
  the editor's controller changing (composition end, focus moving), `select` (editing ends), drag
  end, resize end. Release does `mergeJson(parkedBase, current, incoming)` into the block and moves
  the base entry to the incoming copy. A save that moves `editorBase` drops the parked copies: the
  recorder has then merged them into the log and marked the page behind, so the next pull brings
  them back in through the normal path.
- **Removed remotely while being edited:** kept in the editor, left out of `editorBase`, page marked
  dirty, so the next save re-adds it as a `block.set`. (The plan's "flag a conflict" needs a notice
  with new strings; not in this step, see Owner questions.)
- **Ink:** the stroke cache is keyed by `updatedAt`, and another device's ink op need not change it
  here. Bumping `updatedAt` locally would be recorded as an edit (a phantom write), so instead
  `remoteRevisionOf(blockId)` is added to the canvas cache's key.
- **`contentRevision`**: bumped by `applyRemote` and by every `docRevision` bump. The caches that
  listened to `docRevision` (study deck, planner agenda, tags, outline, links, writing review) move
  to it, so they still see a remote change that no longer bumps `docRevision`.
- **Selection:** ids of removed blocks are pruned from the selection.
- **Graph followers are not re-run** on a remote equation change: the other device ran them and
  recorded their result, so the graph blocks arrive with the same pull. Re-running them here could
  only record a duplicate.
- **#66 (owner's recommended option, plan §6 q6):** leaving a page or notebook is refused while the
  page is unsaved and its save failed; the status bar already says why. `selectPage` and
  `selectNotebook` (through `_leaveOpenPage`) check the outcome of `flushSave` instead of ignoring it.

- **As built.** `lib/sync/remote_apply.dart` (`reconcileBlocks`: in place, added, removed, held,
  kept); `Block.takeFrom`; `PageSnapshot.withBlocks`; `mapThroughSplice` in `op.dart`;
  `OnoteEditSession.canTakeRemote`/`takeRemoteText` (the live markdown session implements them; any
  other engine holds). `AppState`: `_applyRemote` (the pull's `receiveOpen`), `_holdsRemote`,
  `_parkedRemote`, `_releaseHeldRemote` (from `_onEditorChanged` after the frame, `select`,
  `setDragging(false)`, `setResizing(null)`), `contentRevision`, `remoteRevisionOf`, #66 in
  `_savedForLeaving`. `BlockView` reports resizes. Widgets that seeded a controller once and relied
  on the rebuild to reseed now follow the block when nobody is typing in them: `CodeCell`
  (`didUpdateWidget`), the substitute block's fields, and a slide's page in `ImageBlockView`.
  Equations need nothing: their editor exists only while editing, which holds the block.
- **Tests.** `live_remote_apply_test.dart` (desktop override, the real shell): a change to another
  box keeps the field, selection and focus; a change to the box being typed in keeps the typing
  and the caret after it; an IME composition is not disturbed and the change lands when it
  commits, with only the person's characters recorded; a box removed over there while being typed
  in is kept and saved back; #66. All five fail on the old code (field rebuilt, composition
  overwritten, box dropped, page left). `live_two_devices_test.dart`: two real `AppState`s on one
  shared folder, each typing into its box through the `Block` object it holds (as the editing
  session does), adding boxes, pulling and saving, a tick every 100 ms, three seeds: nothing typed
  is lost, both editors and both containers end the same. On the old code every seed loses most of
  the typing (the pull replaced the block objects). `remote_apply_test.dart`: the caret mapping
  (emoji included), `reconcileBlocks`, and a drag that holds the block (fails with the drag hold
  taken out).
- **Not changed by S4, and found on the way:** two devices editing the *same* box before either
  has seen the other still go through the replay's rules: a `block.set` ordered later replaces the
  box, and a patch made against a text the other device has already changed is refused. The
  editor shows whatever the replay holds, caret kept. That is D7.2 (phase 2), not the editor; the
  tests use patches made on the text each device had seen, which is what a real device records.

### S5: undo takes back my changes, not another device's (D6), fixes F, #61

Branch `claude/project-thread-2raaja` off v1.0.4 (after S4). Functions this step changes in
`app_state.dart`, listed before any edit: `_snapshot`, `_restore`, `pushUndo` (unchanged body),
`undo` and `redo` (only the page-step lines), `_keepTreeStepsOnly`, `_treeStep` (list types),
the entry readers `_nodeOf`, `_createdOf`, `_swapOf`, `_mergeOf`, `_placesOf`, `_notebookStepOf`,
`_isTreeStep` (take `Object`), `_volatileMediaText` (the undo lines), and one added call each in
`_applyRemote` and `_releaseHeldRemote` (S4's). New: `_rebaseSteps`, `_pageTexts`, the `_PageTexts`
typedef. New code in `lib/sync/undo_rebase.dart`. Nothing on S6's or S7's paths.

- **Cause of F as found:** a page undo step is the whole page as it was before the action, and undo
  put it back as it was. After a pull that took back the other device's new boxes and its typing.
  Since S2 the save no longer records that as a removal in every case, but the editor and the
  container still lost the other device's work (the old test passed on replay alone; it now also
  checks the editor and the container, and fails on the old code).
- **Design (D6, done more simply than the plan's per-block before/after entries):** the step stays
  "the page before my action", but every page step on both stacks takes each change another device
  makes to the open page, at the moment the editor takes it. So a step always means "the page as it
  is now, minus what I did since", and undo and redo stay a plain "put the step back". The plan's
  version (entries record a block's value the first time a remote apply touches it, then undo
  merges) needs the same merge and more bookkeeping; with the rebase, steps deeper in the stack are
  right too, including after earlier undos. Rules per block (`PageStep.rebase`): unchanged by me
  since the step, take theirs; changed by me too, `mergeJson` (text spliced, ink by stroke id, a
  field both changed keeps the step's value, which is what undo is asked for); added by them, added
  after the block it follows; removed by them, removed (S6 owns delete and restore); added by me
  since the step, stays out (undo still takes my box away). Order: theirs when I have not reordered
  since the step, mine otherwise. Page props as a block.
- **Where a change is taken:** `_applyRemote` (the pull's in-place apply) and `_releaseHeldRemote`
  (a held copy taken when the gesture ends). The change is worked out from the editor's own blocks
  before and after, so a box kept because it is being typed in, or a held copy, is not taken until
  the editor takes it. The page is encoded only when a page step exists, and on release only once a
  copy is actually taken (it runs on every keystroke while a copy waits).
- **Cost:** a page step is a `PageStep` (props and one JSON string per block), not one string;
  consecutive steps share the strings of unchanged blocks. A remote change decodes only the blocks it
  touched, per step. The stacks hold `Object`: tree steps are still JSON strings.
- **Deviation from the plan, not owner-confirmed:** the plan says a block that cannot be merged is
  "left alone and reported". `mergeJson` always gives an answer (a field changed on both sides keeps
  the undo's value), so nothing is reported and no new strings were needed.
- **Not changed:** the two `_receivePage` reloads that are not pulls (the manual ink conversion and
  `rebuildContainerFromLog`) run only while the page is clean and replace the page with the same
  content; they do not rebase steps. `selectPage` still clears page steps.
- **Tests:** `undo_after_pull_test.dart` (real `AppState`, `syncPull`): typing merged in one box;
  another box left alone; a removed box stays removed through undo and redo; my added box goes,
  theirs stays; a deeper step; a redo step; a change held during a resize then taken. All seven fail
  on the old code, and the last fails with the `_releaseHeldRemote` call taken out.
  `undo_rebase_test.dart`: the rules one by one. Finding F un-skipped and made stricter.
- **Found on the way, then fixed (coordinator asked, 3 Dec):** deleting a box that another device
  wrote with fewer fields than `Block.toJson` writes (an older build, a hand-made op) was not
  recorded. `recordEdit` keeps a removal only when the replay's copy equals the editor base, and the
  base is the stored form (every field, defaults such as a fresh `createdAt` filled in), so the
  plain text compare never matched. The box went from this container and came back on every other
  device. Fix (`SyncRecorder._sameBlock`, only `recordEdit`'s removal loop): each field the other
  device wrote is compared as `Block` reads it; a field it did not write cannot have been changed
  by it. A copy changed over there since is still kept. Test: `delete_short_form_block_test.dart`
  (the delete fails on the old code; the "changed since" case passes on both).

### S8: the phase 2 format ADR (accepted by the owner, 3 December)

- [ADR-0009](../adr/ADR-0009-op-format-phase-2.md), docs only, branch `sync-s8-adr`. Finding that
  shaped it: every 1.0.x build ignores unknown keys in `d` (checked at the `v1.0.0` tag), and S2 and
  the conflict-copy work already merge at the writer and record the result as ordinary ops. So the
  recommendation is to spend no envelope change: a base stamp `b` as an extra data field, and the
  device whose edit was hidden writes the merge. A gate in `devices/<id>.json` (`reads`) covers what
  1.0.x truly cannot read (an `OIS2` ink blob, encryption).
- Found while reading: `Op.fingerprint` is `String.hashCode`, not promised stable across Dart SDKs and
  not reproducible in TypeScript. ADR §7 proposes sha256 of the line, before conflict-copy merging
  ships in a release.

### The same-stamp fingerprint (ADR-0009 §7, 3 December)

- Found: the order of two different ops under one stamp was already the SHA-256 of their lines
  (`Op.digest`, commit c826998, pinned in `op_order_pin_test.dart`). What still used
  `String.hashCode` was the in-process test "are these the same op". Sets of ops (`stampOf`, used by
  the pull, the slow path and the late-copy scan) now hold and compare the line itself, so no hash
  decides it. `op_source`'s duplicate check compares lines too.
- Kept on `line.hashCode`: the materialiser's applied record (two ints per op). SHA-256 of every
  line measured 530 ms per 150,000 ops against about 900 ms for a whole open, far over the 5% bar,
  and the record only compares ops already under one `(device, seq, lamport)`. It is never written
  anywhere, so no release depends on it. The ADR text is updated.
- Test: `op_order_pin_test.dart` "two ops under one stamp are two entries in a set of stamps".

### S7: ink on two devices (J; #65 and #72 were done in batches 1 and 4)

No `app_state.dart` function is changed by this step. Files: new `lib/sync/ink_merge.dart`,
`SyncRecorder.recordEdit` (its merge branch), `mergeJson` in `op.dart`.

- **Root cause as found:** a drawing in the log is a reference to a blob (`content.ink.base`), not
  strokes, so `_diffInk` never applies to it and the S2 three-way merge saw two different
  references. `mergeJson` then merged the two hashes **as text**: the result named a blob that does
  not exist, and the drawing went blank on every device (the strokes stayed in the history). Found
  by the new AppState test; it fails on the old code with the page showing no strokes at all.
- **Fix:** `mergeInk` opens base, mine and theirs and merges stroke by stroke into a new blob,
  recorded as a `blob.put` and a `block.set`. Strokes are matched by their bytes in the blob format,
  not by id, because a decoded stroke's id is derived from the blob it came out of. Mine minus base
  is what I drew, base minus mine what I rubbed out, both applied to theirs with duplicates counted.
  Everything else in the block merges field by field; a loose block is fitted to its strokes.
  **Fail safe:** if a version cannot be opened (its blob has not arrived, the bytes do not match
  the name, an overlay this build does not merge), nothing is guessed: mine is recorded as a second
  box at the same place, over theirs (`debugInkKeptBeside`).
- **Also:** `mergeJson` no longer splices two content hashes as text anywhere (a picture's `blob`
  replaced on both devices); mine wins, theirs stays in the history.
- **Where this applies, and where it does not:** it is the S2 merge, so it covers a save or pull
  that meets another device's change the editor had not received (a restart with their lines in
  the log, an edit landing while a pull writes). Two devices changing **the same drawing** before
  either has seen the other (both saved, then both pulled) still resolve by the total order: the
  later reference wins and the other change is hidden. Same as text in one box: that is D7 / S9
  (ADR-0009 option B, the hidden device writes the merge), and `mergeInk` is the merge it will call.
  New strokes do not meet this: each device's new strokes go into a block named after its own first
  stroke (`InkStorage._gatherLoose`), so two people drawing on one page never write the same block.
- **Not done, and why:** the plan said two-device ink goes into the harness. The harness's devices
  have no blob store and no `InkStorage`, so instead the two-device test drives two real `AppState`s
  on one shared folder.
- **Tests.** `ink_merge_test.dart` (7): strokes drawn on both sides kept, a stroke rubbed out over
  there stays out, duplicates counted, the loose block refitted, an unarrived blob and bytes that do
  not match kept beside, an inline side read. Six fail with the ink branch taken out.
  `ink_two_devices_test.dart`: the restart case through the real `AppState` (fails on the old code:
  the page shows nothing), and three seeds of two devices taking turns drawing and rubbing out each
  other's strokes on one page, converging with nothing lost or brought back. `record_edit_test`:
  two hashes are not spliced.

### S6: delete, restore and purge reach other devices (G, #67)

Functions this step changes in `app_state.dart` (listed before any edit; the S5 thread confirmed
none are its own): `_syncPullLocked` (a repair step after the fold, the tree phase, and restores
and purges before the deletion phase), `restoreDeleted`, `purgeDeleted`, and a new
`deletedAfterPurgeElsewhere` beside `deletedNodes`. Elsewhere: `Repository.restoreNode` and
`purgeNode` (return what they changed), new `Repository` helpers for the pull, `SyncRecorder`
(`nodePurged` with `seen`, the purge repair), `MatNode` (`afterPurge`), the recycle bin row in
`sidebar.dart`. Added while building it: `syncPull` (one call, to retry a purge that waited for an
open page), `applyRestore` and `_restoreNodeIn` (they restore from the bin too, so they record the
same way).

- **Root causes as found.** (1) *Restore:* the pull wrote only live nodes with `upsertNode`, which
  never clears `deleted_at`, so a restore never left another device's bin. And a restore recorded
  `node.restore` for the one node named while the container also restored its ancestors and
  subtree, so a section brought back by restoring one of its pages stayed deleted elsewhere. (2)
  *Purge:* nothing in the pull purged anything, and the purge recorded only the node named while
  the container cascaded to its subtree, so the pages of a purged section stayed in the log, live,
  under a parent that no longer existed. (3) *#67:* a live page under a section the log has deleted
  was written only where the section still had a row; elsewhere (a git join, a bin the thirty days
  emptied, which the log is not told about) it was an orphan, in the log and on no screen. (4)
  *Late edit after a purge:* a page purged on A and edited on B came back live and partial, or was
  simply gone.
- **Fix.** Restores: the pull takes out of the bin exactly the rows the log has live (the node and
  every node above it present and not deleted), and a local restore records every id it took out,
  then records as deleted anything still in the bin that the log now has live (a page that went in
  with its section, when only its neighbour was restored). Purges: a local purge records every id
  it took; the pull purges what another device purged, except a node with something under it the
  log still holds (the cascade would take that too; it stays in the bin) and except while the page
  it takes is open (it waits for the next pull). #67: deleted nodes that a live node hangs from are
  written too, into the bin in the same statement, so the page goes into the bin with its section.
  Late edits (owner, ADR-0009 §4): a purge now carries `seen` (the last seq applied from each
  device). On a pull, `SyncRecorder.hiddenByPurge` names the nodes and pages under a purged node
  that this device changed after that; "changed" means what a person sees differs (node name and
  place, each box's kind and content), worked out by replaying that node's own ops with and without
  mine, because opening a page re-records it and that is not work. Each is recorded again from this
  container with the nodes above it the log lost (`afterPurge: true` on the upsert, which 1.0.x
  ignores), and the top is deleted. So it is in the bin on every device, the bin row says
  *kept because it changed after it was deleted* (seven languages, word list updated; the row's
  existing second line, so the design board is unchanged), and purging it again stands, because
  that purge has seen it. A purge from an older build has no `seen`; then only my ops at or above
  its Lamport count as unseen, and the rest is assumed seen (the old meaning).
- **Choices made without asking (overnight), for the owner to object to:** the open page is never
  purged from under the person; a node with something the log still holds under it is left in the
  bin rather than purged; the bin's thirty-day sweep still does not tell the log (unchanged; the
  pull now copes with the missing row).
- **Tests.** `delete_restore_sync_test.dart` (8, two real `AppState`s on one shared folder):
  restore reaches the other device; restoring a page brings its section back there too; a purge
  reaches the other device; purging a section records its pages; a page added under a section the
  other device deleted goes to the bin with it, and reaches a container without the section's row;
  an edit to a page purged elsewhere comes back in the bin, marked, on both devices, and a second
  purge stands; a purge stands where the other device changed nothing; a purge waits for the open
  page. All eight fail on the code before S6.

### S9: phase 2 per ADR-0009 (writer repairs, no format bump)

Functions this step changes in `app_state.dart` (listed before any edit; the undo thread's open
work is `recordEdit`'s removal loop in `sync_recorder.dart`, none of these): `_syncPullLocked` (one
call, the author's repair after the fold). Elsewhere: `Materializer._applyTo` and `MatPage` (who
last touched and changed each box), `SyncRecorder._commit` (the base stamp `b`),
`_applyForeignOps` (the page as it was before the fold), new `SyncRecorder.repairHidden`,
`mergeJson` (an optional clash callback), device files (`reads`, `retired`), the ink codec (`OIS2`).
Added while building it: `_catchUpHistory` (announces `reads` beside the device name), `_writePage`,
`_storedForm` and the ink conversion's `persistAll` call (pass the ink layout the gate allows),
`SyncRecorder.recordEdit` (one call at the top, see below), `mergeText` (several edits per side).

- **Base stamp.** Every op on a box (`block.set`, `block.patch`, `ink.strokes`, `block.remove`) gets
  `"b": [lamport, device, seq]` in `_commit`: the last op that changed that box here, or `null` for a
  box with no op yet. 1.0.x ignores it (corpus case `base_stamp_ignored`, and a test that the same
  ops without `b` replay to the same state).
- **Noticing.** `MatPage.marks` keeps, per box, each device's last op and the last op that changed
  it; `MatPage.hidden` keeps, per device, an edit the replay no longer shows and the op that hid it.
  An op hides device D's last edit when it changes the box, sorts after it and its `b` is older
  (it had not seen it); a patch the replay refused is hidden too. D's own next change clears it.
  A later op from the hiding device that names the hiding op as its base does not clear it: that
  device still had not seen D's edit (found by the harness; checking only the final winner missed it).
  An op without `b` (1.0.x) never counts as hiding anything: today's behaviour. Not in any digest.
- **Repair** (`SyncRecorder.repairHidden`, called in `_syncPullLocked` after the fold and before any
  page is written; and `repairHiddenOn(page)` at the top of `recordEdit`, because a cold start
  replays other devices' ops at open with no pull, and a save merged against a hidden box read my
  own words as removed by the other person). Mine, theirs and base come from the box's own history
  through `b` (`box_history.dart`): mine is my op applied to the box it was made on, base is the op
  both branches grew from. The sorted log is not used: an op from the other branch can sort before
  mine without this device having seen it (found by the harness: a base taken as "the log up to a
  stamp" deleted my words). Text merges three ways; a field both changed that cannot be merged keeps
  theirs and mine goes beside it (`besideCopy`); a box they removed is put back with my edit; a box I
  removed that they edited stays theirs; ink merges stroke by stroke (S7's `mergeInk`), or mine goes
  beside when a version cannot be opened. Each repair is one ordinary `block.set` whose `b` names
  the op it was made on, so it settles: the other device sees it as having seen theirs.
- **Text merge, word by word.** `mergeText` reduced each side to one splice, so two edits on one
  side (a word at the start and one at the end) became one big change and the overlap rule doubled
  the text between them. Now each side's changes are found word by word (longest common
  subsequence, after trimming the shared start and end; one splice above about a million cells),
  changes that do not touch all apply, and only a stretch both changed falls back to the old
  character rule (both kept, theirs first). This is used by every merge, not only repairs.
- **Gate** (`format_gate.dart`). Each device writes `"reads": {"op": 2, "ink": 2}` into its own
  device file (beside its name, at the history catch-up); no record means `op 2, ink 1`. The
  notebook writes ink layout 2 only when every device with a log says it reads it, checked once
  and again after each pull. `retire` exists without UI: **deviation**, `retired` is a map
  `{id: its last seq then}` rather than ADR-0009's list, so a device retired by mistake that writes
  again counts again (fail safe: it could be an old build).
- **Ink layout 2.** `Stroke.fields` keeps per-stroke fields (`by`, the device that drew it; `at`, when
  it was added) and any key it does not know, in JSON and in the blob. In the blob they follow the
  columns as (tag, length, bytes) per stroke; an unknown tag is kept as `#<tag>` and written back
  byte for byte. **Deviation:** the magic stays `OIS1` and the version byte says 2 (1.0.x already
  refuses any other version byte, which is what the gate is for). Layout 2 is written only when the
  gate allows it AND a stroke has a field; otherwise the bytes are exactly layout 1, so no drawing
  changes its name for nothing. Nothing sets `by` or `at` yet: who drew what is later UI work.
- **Corpus.** New cases `base_stamp_ignored`, `repair_text`, `repair_beside`, `repair_removed`,
  `late_edit_after_purge`, `same_stamp_order`, `holes_and_copies`; and `test/fixtures/ink_layout/`
  (layout 1, layout 2 with fields, layout 2 with a tag no build knows) for a web viewer.
- **Tests.** `repair_hidden_test.dart` (11; six fail with the repair taken out), harness token mode
  (two devices typing only between words, never rubbing out: 1,000 seeds, every word typed is on the
  page at the end, over a hundred repairs; with the repair taken out 292 of the 1,000 seeds lose words),
  `same_box_two_devices_test.dart` (two real `AppState`s typing in one box: both edits on both
  screens; fails without the repair), `format_gate_test.dart` (5), `ink_fields_test.dart` (8).
- **Choices made without asking (overnight):** the box someone removed while I typed comes back
  without a visible mark (S4's status-bar note already covers the case where it is on screen); a
  clash copy sits 24 px down and right like *Keep both*; geometry clashes (both moved a box) keep
  theirs with no copy, since a copy of the same words in another place helps nobody.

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
- S8: `Op.fingerprint` (the same-stamp tie-break) is the Dart VM's `String.hashCode`. A TypeScript
  materialiser cannot reproduce it. ADR-0009 §7 proposes sha256 of the line.
- S8: a server stores batches `{device, firstSeq, lastSeq, keyId, nonce, bytes}`; only device and seq
  range are readable, which is all opsAfter, gap checks and compare-and-append need.
- Conflict copies (3 Dec): every file is history now, in the pull as at open, so a folder-synced
  device and a server-synced one agree once the server holds every op. A server must keep two
  different ops under one `(device, seq)` as two records (identity is the stamp and the op's
  content, the line), and refuse neither, or the person loses the choice. It orders two such ops by
  the SHA-256 of their lines, byte by byte (`Op.compare`), and must keep each line byte for byte.
- S4: taking another device's change in place is safe only because the pull records the editor's
  unsaved edits first, in the same turn (`PageWriteThrough`). A server transport must deliver into
  the open page through that same pipeline, never by writing the container and reloading.
- S4: changes are held while a gesture keeps state outside the block (composition, drag, resize,
  an equation or code cell being edited). At a 2-second cadence a long hold just means that box
  catches up when the gesture ends; nothing queues per op, only the latest copy is parked.
- S4 follow-up (owner asked, 4 Dec): with a server, share live presence (who is in which box) so a
  delete of a box someone is editing can warn first. Ephemeral, not an op. The keep-and-re-add rule
  stays as the safety net, since two people can still act in the same second.

## Owner questions

1. **The replay pin on your notebooks** (plan §6 question 5). Copy the `.onotebook` folders of a
   few real notebooks (not the live ones, and not inside Drive) into one folder, then run
   `ONOTE_REPLAY_LOGS=<that folder> flutter test test/replay_pin_test.dart` from `app/` on the
   v1.0.4 code (to write the pin), and again on `sync-core` (to compare). The logs are only read.
2. ~~Holes in existing logs.~~ Answered 3 Dec: debug log only.
3. ~~Conflict copies at open.~~ Answered 3 Dec: merge them, in the pull and at open, and let the
   person choose where they can't be put together. Done; see "Conflict copies are merged".
4. ~~A notice for a box deleted elsewhere while being typed in.~~ Answered 4 Dec: yes, a short
   notice. Built: the status bar says *Kept a box deleted on another device* (seven languages,
   `keptDeletedBox`) while the person is still in that box; leaving it ends the note. Test: the
   removal test in `live_remote_apply_test.dart` (fails with the line taken out). Style guide word
   list updated; it uses the housekeeping note's existing look, so the design board is unchanged.
5. **S4: two devices typing in the same box at once** (see the S4 log). Phase 2 (D7.2) is where
   this is fixed; nothing in S4 depends on it.


4. ~~ADR-0009's four questions~~ Answered 3 Dec, all as recommended (§8): approach (writer repairs, recommended), purge against a late
   edit (recycle bin, recommended; S6 waits on it), the gate for formats 1.0.x cannot read, and `OIS2`.

## Skipped
