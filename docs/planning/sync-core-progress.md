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

## Server concerns

- Device names now live in `devices/<id>.json`. A server transport needs a way to carry them (or a
  per-device metadata record); they are not ops.

## Owner questions

1. **The replay pin on your notebooks** (plan §6 question 5). Copy the `.onotebook` folders of a
   few real notebooks (not the live ones, and not inside Drive) into one folder, then run
   `ONOTE_REPLAY_LOGS=<that folder> flutter test test/replay_pin_test.dart` from `app/` on the
   v1.0.4 code (to write the pin), and again on `sync-core` (to compare). The logs are only read.

## Skipped
