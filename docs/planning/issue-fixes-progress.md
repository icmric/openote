# Issue fixes: progress

Branch `fix/batch1-data-loss` (workstream B, batch 1 of [issue-fixes-plan.md](issue-fixes-plan.md)).
Evidence: [issue sweep](../reviews/2026-12-issue-sweep.md).

## app_state.dart functions this branch changes

`resumeOneNoteImport` (#58, one argument), `purgeDeleted` (#105 recheck). Nothing on workstream A's list
(syncPull, _syncPullLocked, _rejectBadForeignBlobs, _flushSaveOnce, _drainSaves, selectPage/selectNotebook
blocks lines, rebuildContainerFromLog, convertTablesToInline, upgradeCardsInNotebook, convertInkToBinary,
findUnusedVideos, _writePage, importPage, _restore). Everything else lives in other files.

## Done

| Issue | Root cause as found | Fix | Test |
|---|---|---|---|
| #58 resume deletes sections | `importNotebookFromGraph` treated `sink.nodes()` as the starter section; on a resume that is the whole tree | explicit `purgeStarter` parameter (default true), false from `resumeOneNoteImport` | `graph_import_test.dart` "resuming into an existing notebook never purges its sections (#58)" (fails with the flag ignored) |
| #59 failed resume deletes the notebook | `ImportJob._teardown` deleted `notebookId` whatever its origin; the auth branch tore down whenever `nb` was set | `_teardown` only refreshes when `intoNotebook != null` (job does not own the notebook) | `import_job_test.dart` "a failed resume never deletes the notebook it resumes into (#59)" (fails before the fix) |

## Skipped

- validBlobHash / #78 and the `#109` legacy blob path: owned by workstream A (sync-core).

## Server concerns

(none yet)

## Owner questions

- #102: when a line has both question and definition tags, the plan recommends question wins; implemented that way unless told otherwise.
