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


---

# Batch 4: lossy round-trips (workstream D)

Branch `fix/batch4-roundtrips`, off `v1.0.4` with batch 1 merged. Evidence: [issue sweep](../reviews/2026-12-issue-sweep.md), cluster 5.

## app_state.dart functions this branch changes

`toggleTagOnSelection`, `setTagChecked`, `_updateTag`, `setTagDue` (tags, #101); `duplicateBlock`; `duplicatePage` (graph relink only, no change to the write path); `_relinkGraphs` (now a thin call to a static `relinkGraphsIn`); `_blockAsText` (one line: an atom copy keeps its unread keys). None is on workstream A's list; `_restore` is **not** touched (see #64).

## Done

| Issue | Root cause as found | Fix | Test |
|---|---|---|---|
| #101 tags lose unknown kinds and fields | `NoteTag` rebuilt itself from five named fields; `TagKind.parse` folded unknown kinds into `custom` and `toJson` wrote that back; `writeInto` replaced the whole list, so every edit, and `rebase` on any keystroke that changed the line count, destroyed what a newer build wrote. Unparseable entries (no `line`, not a map) were dropped | `NoteTag` keeps `rawKind` (what `kind` held when it is not ours) and `extra` (every unread key, including an unreadable `due`). One `NoteTag.updateWhere(content, test, change)` that keeps every entry it does not change, and every entry it cannot read, exactly as stored; `append` for adding. Every writer (`toggleTagOnSelection`, `setTagChecked`, `_updateTag`) and `rebase` go through them. `writeInto` stays only for an importer writing a block's first tags. `setTagDue` takes an optional `kindKey` so two unknown kinds on one line are no longer both changed | `tags_unknown_survive_test.dart` (eight tests; the API-level ones do not compile before the fix, so they cannot be run against the old code) |
| #72 saving merges ink strokes regardless of group | `_gatherLoose` keyed loose strokes by id prefix only (all UUID strokes share the key `''`) and `_merge` built the block from the first stroke | group key is source plus a signature of the whole envelope and every content key but the strokes (taken from `toJson`, so a field added later is compared without anyone remembering to add it). Strokes with the same metadata still share a block. A second group from one source gets its first stroke's id, so no two blocks share an id | `ink_loose_blocks_test.dart` three #72 tests (two fail before the fix) |
| #64 undo cannot bring back a deleted table | the engine pruned the payload into the morgue before `onChanged`, and `_pushUndoOnce` ran inside `onChanged`, so the snapshot had a reference and no table | `openSession(beforeChange:)`, called by the engine before `reconcileBlockAtoms`; the text block passes `_pushUndoOnce`. The snapshot now holds the payload. **`_restore` is unchanged**: with the payload in the snapshot there is nothing for it to recall, and redo works because its snapshot is taken at undo time | `inline_table_in_block_test.dart` "deleting the table's reference and pressing Ctrl+Z brings the table back (#64)" (fails with the hook removed) |
| `duplicateBlock` drops fields (sibling) | built a `Block` from six fields: lost `rawType`, `unknownFields`, `rotation`, `z`, `access`, `frameId` | goes through `toJson`/`fromJson` like paste. New id, `groupId` cleared, offset 24, `createdAt` now. `z` still goes to the front, as `addBlock` always did | `duplicate_page_test.dart` "duplicating a block keeps everything it carries" |
| `duplicatePage` graphs point at the source (sibling) | `_relinkGraphs` ran only on paste | `relinkGraphsIn(copied, oldToNew)` on the copy's blocks before they are written | `duplicate_page_test.dart` "a copied page's graph follows the copied equation" |
| #80 Markdown export leaves `sha256:` links for pictures in text boxes | `pageMarkdownOf` only registered assets for image blocks | `_blobImagesToAssets` rewrites `![x](sha256:...)` in text boxes and card sides to `assets/<hash>.<ext>` and records the asset, so the exporter writes the file. Extension from the bytes (`Repository.sniffMime`), `bin` when the bytes are not here (the export then counts the file as missing) | `markdown_export_test.dart` two #80 tests |
| Inline objects (tables, code) drop unread keys (found by the guard) | `InlineAtom.fromJson` kept `id`, `type`, `content` only, and three writers rebuilt the atom from those | `InlineAtom.extra` and `copyWith`; the writers that rebuilt an atom (`block_atom_host`, `inline_atom_view`, `_blockAsText`) use `copyWith` | `future_keys_survive_test.dart` |
| Guard: every model survives load, edit, save with a future key and kind | none existed | `future_keys_survive_test.dart` covers `Block` (future type and key), `PageProps`, `NoteTag`, `InlineAtom`, and a page through the repository | itself |

## Skipped

- #98 JSON Canvas links images it never writes: owner decision (Android).
- #65 was done in batch 1 (workstream B).

## Not done, and why

- **`Stroke` drops unknown keys.** Strokes are stored in the binary `OIS1` ink blob, which has a fixed layout, so a future per-stroke field cannot ride along without a format change. That is the op/blob format, which is the owner's call. Ink blocks themselves keep their envelope and content keys.
- Device-local settings models (`Reminder`, `CardState`, `CalendarSubscription`, `EventAlertRules`, `MirrorTarget`, `ProtectionRecord`, `CloudKind`) still drop unknown keys on rewrite. The sweep rates this low: it is not note content and never leaves the device.
- `markdownInline` rewriting `{{#..}}` and `[[..]]` inside code spans and the hand-written code fence in the two exporters: batch 5 (the shared lexer).
- Planner `redate` still passes only a `TagKind`, so two unknown kinds on one line are both re-dated from there. The two UI call sites that hold the tag pass `kindKey`.

## Server concerns

- Tag and atom rewrites now keep everything they do not understand, which is what a server transport needs when clients on different versions edit one block. The tag list is still one array in the block's content, so two devices editing different tags on one block conflict at block level (last write wins), the same as any other content key.
- Markdown export for a picture whose bytes have not arrived (a folder bridge fetching on demand) now names a `.bin` file and counts it missing; a server-backed export must fetch first.

## Owner questions

- None new.


---

# Batch 3: stale state across awaits (workstream H)

Branch `claude/project-thread-t77uk8` (the plan's `fix/batch3-stale-state`), off `v1.0.4` with batches 1, 4 and the sync rework merged. Evidence: [issue sweep](../reviews/2026-12-issue-sweep.md), cluster 4. Workstream A already did the `_syncPullLocked` tail and the pull loading another notebook's page (#109); not redone.

## app_state.dart functions this branch changes

`selectNotebook`, `deleteNotebook` (flush and drop-empty before `notebookId` changes), `selectPage` (records which notebook the open page belongs to), `_flushSaveOnce` (refuses while a page loads or when the open page is another notebook's), `updateBlock` (looks the block up by id), plus a new `stillOpen` helper. Possibly `repairWholeNotebook`, `_inheritShape`, `_treeStep` (sweep "lower" items, decided per item below). Nothing else.

## Done

| Issue | Root cause as found | Fix | Test |
|---|---|---|---|
| #87 calendar refresh resurrects a removed subscription, a new URL is never fetched | as the sweep said, but `_calendarRevision` cannot be the guard: a successful refresh bumps it too (it is a cache key). A separate `_subscriptionEpoch` is bumped only by subscribe and unsubscribe. Refresh is one loop: a second ask joins it, a result from an older epoch is dropped (no write, no persist), and the loop runs again for the new feed | `refreshCalendar` / `_refreshLoop` / `_refreshOnce`; `calendarFetcher` test seam | `planner_state_test.dart` "a refresh that outlives its subscription (#87)" two tests (both fail before) |
| #84 rename lands on the wrong page | page rows had no key (sections, groups, notebooks do), so `_renaming` and the field's controller stayed with the row position while the pages moved under them | `_PageTile` keyed `page-<id>`; `_startRename` captures the page id and submit uses it (the double-tap path now goes through `_startRename` too) | `node_menu_rename_test.dart` "a row keeps its rename when another page appears above it (#84)" (fails before: the neighbour is renamed) |
| Notebook switch with the old page dirty (sibling, "likely") | `selectNotebook` and `deleteNotebook` flushed, set `notebookId`, and only then reached `selectPage`, whose `_dropEmptyBoxBeingEdited` dirtied the old page and flushed it as `(new notebook, old page)`. Confirmed: the empty box was lost from its own notebook | `_leaveOpenPage` (drop the empty box, remember the view, flush) runs first in both; `selectPage` records `_openPageNotebookId` and `_flushSaveOnce` will not write a page into any other notebook | `notebook_switch_stale_page_test.dart` three tests (first and second fail before) |
| Save during page load (sibling, "possible") | `selectPage` sets `pageId` with `blocks == []` and `pageLoading` true; `_flushSaveOnce` had no check. Confirmed with a stray `markDirty` | `_saveHeldBack` (page loading, or the page is another notebook's): `_flushSaveOnce` returns and `_drainSaves` stops looping on it (a bare return would have spun forever, since the page stays dirty) | same file |
| #108 sign-in completes after Cancel | `_signIn` awaited the browser sign-in then `_load`, whose first line is `setState`; Cancel is always enabled | `mounted` checks after the await and at the top of `_load`. Sibling (the sweep's "unverified" loopback listener) confirmed: it stayed bound up to five minutes after Cancel. `GraphAuth.cancelSignIn()` closes it, called from the dialog's `dispose`; a sign-in already past the browser (token exchange, or an import started from the dialog) is untouched | `onenote_dialog_test.dart` "a sign-in that finishes after Cancel ..." (fails before with `setState() called after dispose()`); `graph_auth_test.dart` "cancelSignIn ends a sign-in still waiting and frees its port" (does not compile before the fix) |
| #107 link dialog writes into a disposed controller (the `runLinkFlow` half; the shortcut half was batch 1) | `runLinkFlow` found the link site before the dialog and wrote at those offsets after it, whatever had happened to the editor or its text meanwhile. Four callers, one function, so one fix | after the await: bail unless `context.mounted` and `linkSiteAt(ctl.text, ctl.selection)` still equals the captured site (`LinkSite` gained `==`) | `link_flow_stale_test.dart`: text moved under the dialog, host gone (both fail before; the third test is the happy path) |
| #109 file drop, pickers and paste write into whatever page is open afterwards | `dropFilesOntoCanvas`, `pasteOntoCanvas`, `_pasteFromSystemOrBlocks`, the four pickers and the minutes-long `copyVideoIntoNotebook` all captured nothing before an await | `AppState.openKey` / `stillOpen(key)` (exact notebook and page id; the inline test in `selectPage` now uses it). Each path captures the key first and drops what it read if another page is open (paste returns the new `PasteResult.moved`; a video copy that finishes elsewhere says "Couldn't add the video" instead of vanishing). `selectPage` itself had the same hole: a page read late was applied over the page chosen after it | `notebook_switch_stale_page_test.dart` "a page read late ..." and "files read for a drop ... (#109)" (both fail with the check removed). The picker, paste and video paths are plugin or dialog bound and are not unit tested; they are the same two-line guard |
| Block menu holds a `Block` across a pull | `showBlockMenu` mutated the object it was opened on; a pull replaces every block with new objects | after the menu (and again after the colour picker) the block is looked up by id on the open page; gone means nothing is done. `updateBlock` itself is unchanged: its 20 callers mutate and call in one synchronous step | `block_menu_stale_block_test.dart` (the first fails before) |
| #109 "Restore all" overwrites cards synced meanwhile | the plan (`steps`) was made against the view's "now" and written as whole pages later; the undo baseline was the view's `nowCut`, so Undo would also have taken back everything that arrived in between | `applyRestore(steps, plannedAt:)` reads the real history tip after the flush, throws `RestoreStale` (nothing written) if it is not the tip the plan was made against, and returns `(before, after)`; the dialog re-reads the comparison and shows it again when stale, and undoes to the real `before`. `undoRestore` maps stale to "changed since" | `earlier_versions_test.dart` "a restore planned before something arrived ..." (new API, so it cannot run against the old code) |
| Lower siblings: `_inheritShape`, `repairWholeNotebook`, `rebuildContainerFromLog` tail, `_treeStep` | `addPage`/`addSubpage` wrote the new page's shape and then opened it in whichever notebook was open after the await (confirmed: an FK error from `page_mirror`); `repairWholeNotebook` read pages through the *open* notebook for every chunk (`readPage` uses `notebookId`), so a switch mid-repair healed one notebook with the other's pages; the rebuild's tail reloaded the open page from before its await; `_treeStep` restored its stacks into whatever notebook was open and, if the step threw, never restored them | `_inheritShape` uses the notebook captured before the wait and `addPage`/`addSubpage` stop if the notebook changed; `repairWholeNotebook` stops when `notebookId != nb`; the rebuild tail uses `stillOpen`; `_treeStep` restores only into the same notebook, and also on error (then reports it) | `notebook_switch_stale_page_test.dart` "a page added while another notebook is chosen ..." (fails before). **No test** for `repairWholeNotebook` (needs the native core, absent here) or `_treeStep`'s error path (no step that can be made to throw from outside); each is a one-line guard |
