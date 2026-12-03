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

## Server concerns

- Device names now live in `devices/<id>.json`. A server transport needs a way to carry them (or a
  per-device metadata record); they are not ops.

## Owner questions

## Skipped
