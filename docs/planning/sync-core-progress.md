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

## Server concerns

## Owner questions

## Skipped
