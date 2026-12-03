# Issue fixes: progress

Branch `fix/batch1-data-loss` (workstream B, batch 1 of [issue-fixes-plan.md](issue-fixes-plan.md)).
Evidence: [issue sweep](../reviews/2026-12-issue-sweep.md).

## app_state.dart functions this branch changes

`resumeOneNoteImport` (#58, one argument), `purgeDeleted` (#105 recheck), `allBlockIds` (#68, one optional parameter). Nothing on workstream A's list
(syncPull, _syncPullLocked, _rejectBadForeignBlobs, _flushSaveOnce, _drainSaves, selectPage/selectNotebook
blocks lines, rebuildContainerFromLog, convertTablesToInline, upgradeCardsInNotebook, convertInkToBinary,
findUnusedVideos, _writePage, importPage, _restore). Everything else lives in other files.

## Done

| Issue | Root cause as found | Fix | Test |
|---|---|---|---|
| #58 resume deletes sections | `importNotebookFromGraph` treated `sink.nodes()` as the starter section; on a resume that is the whole tree | explicit `purgeStarter` parameter (default true), false from `resumeOneNoteImport` | `graph_import_test.dart` "resuming into an existing notebook never purges its sections (#58)" (fails with the flag ignored) |
| #59 failed resume deletes the notebook | `ImportJob._teardown` deleted `notebookId` whatever its origin; the auth branch tore down whenever `nb` was set | `_teardown` only refreshes when `intoNotebook != null` (job does not own the notebook) | `import_job_test.dart` "a failed resume never deletes the notebook it resumes into (#59)" (fails before the fix) |
| #70 backup restore paths | `unpackBackup` joined unchecked `files.json` names into source and destination | every name must be a string passing `MediaStore.isValidName`, a non-list is rejected, all before anything is written | `backup_store_test.dart` "a copy whose list names a path outside the store opens nothing (#70)" |
| #88 failed snapshot falls back to a live WAL copy | `_writeCopy` copied the container when the snapshot function returned false | a failing snapshot throws; a plain copy only when no snapshot function is given; stale comment in `mirrors.dart` fixed | `backup_store_test.dart` "a failed container snapshot fails the backup and prunes nothing (#88)" |
| #109 backups pruned across notebooks | holder is the folder's basename, so same-named notebooks share it; `_prune` and `_backupDue` saw every copy | both filter by the manifest `notebookId` (`_datedCopies(..., notebookId:)`); copies with no readable id are neither counted nor removed. Sibling: two notebooks backing up in the same second deleted each other's copy as "the same notebook", so the second takes the next free second | `backup_store_test.dart` three #109 tests |
| #65 eraser deletes ink whose picture has not arrived | `_eraseAt` removed every stroke-less ink block after any erase | removes only the blocks this erase emptied | `eraser_unarrived_ink_test.dart` (fails before the fix) |
| #68 grading drops locked and binned pages' history | `StudyState` counted every `page_mirror` row's block ids as "ours" for the prune, but the deck skips locked and binned pages | `allBlockIds(onPages:)` with the live, unlocked pages only | `study_state_test.dart` two #68 tests (locked, binned) |
| #102 question and definition share an id | two tags on one line made two cards under one `blockId:line` | one card per line, question first, definition only if the question makes no card | `study_test.dart` "one card per line (#102)" |
| #105 Ctrl+Z / purge behind "Delete permanently" | `purgeDeleted` ended in an unconditional DELETE | returns unless the id is still in `loadDeletedNodes`. (Not in `NotebookWriter.purgeNode`: the importer purges live nodes through it.) `simplified_history_test` was purging a live page; it now bins it first | `purge_recheck_test.dart` |
| #105 #106 #107 shortcuts behind dialogs | `_onKey` applied `_routeOnTop` key by key | one gate in `_onKey` after Escape, F1 and the Ctrl+/ overlay toggle. No pushed (non-dialog) routes exist in `lib/`, so this only affects dialogs, menus and viewers. The `runLinkFlow` liveness part of #107 is batch 3, not done here | `keyboard_regions_test.dart` "shortcuts stand down behind a dialog" (fails before the fix) |
| #109 `.part` staging | export deleted any `<dest>.part` (folder, recursively; file too) first and again on cancel or error | `_newStagingPath` picks a path that does not exist (`.part`, `.part-2`, ...); only that is ever deleted | `export_request_test.dart` "an existing .part ... is never deleted (#109)" |
| #109 move drops WAL content | `checkpointAndClose` swallowed errors and the busy flag; the movers copied the main file then deleted the original | returns whether the WAL was folded in (reads the pragma's busy column); the three copy-then-delete movers (`moveContainerOutOfSyncFolder`, demote, undemote) throw before copying. The other callers only close, so they ignore it | `container_move_wal_test.dart` |

## Skipped

- validBlobHash / #78 and the `#109` legacy blob path: owned by workstream A (sync-core).

## Server concerns

- Backup holders are per folder name, not per notebook: two notebooks with the same folder name share one holder and one blob store. Fixed for prune and due-checks here; a server transport must key backups by notebook id.
- `purgeDeleted` is a local DELETE recorded as a `nodePurged` op: a purge that races a restore from another device still resolves by op order, not by the recheck (the recheck only covers this device's view).
- Staging paths (`.part`) assume a local folder; a server export would stream.

## Owner questions

- #102: when a line has both question and definition tags, the plan recommends question wins; implemented that way unless told otherwise.
