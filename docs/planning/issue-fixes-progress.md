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

# Batch 2: security (workstream C, branch `fix/batch2-security`)

**app_state.dart functions changed: none.** Every fix is in its own file (`git_sync.dart`, `app_update.dart`, `ink_codec.dart`, `folder_bridge.dart`, `xlsx_import.dart`, `export_request.dart` `importOpenoteCopy`, new `export/zip_claims.dart`, Rust `onenote.rs`, `onepkg.rs`). No overlap with workstream A.

| Issue | Root cause as found | Fix | Test |
|---|---|---|---|
| #63 token sent to any host | the credential helper answered every `get`, for the clone and every later command | helper and its reset are scoped to `credential.https://github.com.helper`; `GitSync.clone` passes the token only for an `https://github.com/` URL; clone URL goes after `--` | `github_publish_test.dart` three #63 tests (`credential fill` for other hosts returns no password; fails with the helper unscoped) |
| #90 stalled download hangs, hostile version string | `HttpClient()` with no timeout, bare `await for`; the tag became a file name and a dialog line unchecked | tag must match `[0-9A-Za-z.+-]{1,64}` or there is no offer; connect timeout 10 s, per-chunk and reply timeout 30 s on the release check, checksum fetch and download; a stalled download deletes its partial file | `app_update_test.dart` "a hostile release (#90)" (both fail with the fix reverted) |
| #99 declared table columns, id array loops | column count padded every row to a `u32`; the four id-array loops (`0x09`, `0x0B`, in `read_propset` and `read_nested_propset`) iterated a declared `u32` count | `padded_cols` clamps to 256 (`MAX_TABLE_COLS`); one `take_ids` helper replaces the four loops, reads only the ids present, moves the cursor by the declared count with saturating add | `onenote.rs` tests `a_huge_declared_id_count_is_not_a_loop_bound` (fails: times out with the old loop), `take_ids_...`, `a_declared_table_width_is_clamped` |
| #81 `.onepkg` folder extent | extent capped at one section (256 MiB), but a folder holds several sections | `folder_extent(files, budget)`: capped by the remaining total budget | `onepkg.rs` `a_folder_may_hold_several_sections` |
| Ink codec sizes (cluster 3) | stroke, brush, colour-name and point counts came from the blob and went straight to `List.filled` and `Uint8List` | `_Reader.count(each)` refuses a count larger than the bytes left could hold; point totals and brush indexes checked before any column is made | `ink_codec_hostile_test.dart` (3 of 5 fail before the fix with a `RangeError` or an attempted allocation; the other two were already refused by truncation) |
| Zip imports (cluster 3) | an entry's declared size is the sender's claim and is what inflating allocates | new `zipClaimsFit` (declared size can't exceed 1032 times the entry's own bytes, plus absolute caps for xlsx) before any entry is read, for `.xlsx` and `importOpenoteCopy` | `zip_claims_test.dart` (the xlsx case fails with the check removed) |
| `folder_bridge` sibling | `p.join(logDir, 'ops', e.name)` with the cloud's name | a name that is not its own basename is skipped | `folder_bridge_names_test.dart` (fails with the guard removed) |

## Skipped
- #89 (updater signature): owner decision on the Ed25519 dependency.
- The `importOpenoteCopy` refusal path has no test of its own; it uses the same `zipClaimsFit` as the xlsx path, which does.

## Server concerns
- Ink blobs and zips both inflate with `archive`'s decoder, which has no output limit. The ratio check bounds a zip entry by 1032 times its own bytes, but an ink blob (deflate payload, method 1) is inflated whole: a hostile 1 MB blob can still expand to about 1 GB before the new count checks run. A server must cap blob size on upload, and the client should cap `rest.length` for ink once a maximum blob size is decided (owner).
- Git token scoping only covers the git transport. A server transport must send its credential only to its own origin in the same way.

## Owner questions
- Is there a maximum blob size we can state? It would let `InkCodec` refuse oversize deflate payloads outright.

## Test notes (batch 2)
- `capabilities_test` ("a desktop build can do everything") fails on a clean v1.0.4 in the cloud container too: the native onote_core library is not built there. Not a regression of this batch.

---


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

# Batch 7: atomic writes (workstream I, branch `fix/batch7-atomic-writes`)

**app_state.dart functions changed: none.** Everything is in `store/atomic_write.dart` (new), `core/single_instance.dart`, `main.dart` and the files named below. #71 was done by the sync rework; #88 was done in batch 1.

| Item | Root cause as found | Fix | Test |
|---|---|---|---|
| No shared atomic-write helper | temp-plus-rename hand-written in `op_log.dart` (blob, manifest, device file), `folder_bridge.dart`, `repository.dart` (workspace file with `.bak`, reclaim marker) and `single_instance.dart`, each with its own differences; a fixed `.tmp` name shared by every writer | `store/atomic_write.dart`: `atomicWriteBytes/String` (async) and `...Sync`, temp `<name>.<random>.tmp`, flush, rename, temp removed on any failure, optional `.bak`, `beforeRename` (async: the repository's disposed check) and `onTemp` (carry something over before the name changes). The six copies now call it | `atomic_write_test.dart` (original intact and no temp after a failed rename, distinct temp names, abandoned write, backup) |
| Unprotected writes: another tool's config | `mcp_connect.dart` wrote four places in place (`writeAsStringSync`) on every start; a crash left Claude, Gemini or ChatGPT a truncated config | `_writeConfig`: atomic, keeps a symbolic link a link (writes to its target), and copies the old file's permissions to the temp before the rename (the file holds a token, and a new file would have gained the default mode) | `mcp_connect_test.dart` "the config is replaced atomically": three tests (the first fails with the change reverted: a reader holding the old file sees it overwritten) |
| `device_seq`, `open_target` pointer | in-place `writeAsStringSync` | atomic helper | covered by their existing tests; no new failing test (a torn read of the sequence file was already handled, the pointer is best-effort) |
| Export destination | `export_request.dart` deleted the existing file before renaming the new one in | removed the delete: renaming a file over a file replaces it on every platform, so a failed rename leaves the old export | **no test failed first**: a rename cannot be made to fail portably in a test |
| User-chosen save paths | `open_export.dart` (JSON Canvas, InkML), `pdf_export.dart`, `save_picture.dart`, `file_block_view.dart` wrote in place; `video_block_view.dart` streamed straight into the chosen name and deleted it on error (which also deleted a file the person had chosen to overwrite) | atomic helper; video writes to a temp beside the name and promotes it (`atomicPromote`) | helper tests; the UI paths need a file picker and are not driven by a test |
| #104 two launches at once | one fixed `.open-request` for every launcher: a request taken for one launch removed the other's file, which the other read as its acknowledgement and exited unheard (and the second rename could fail, starting a second instance) | one request file per launch, `.open-request-<pid>-<random>`, acknowledged by its own removal; `takeRequests` takes every pending file, oldest first, and still takes the old fixed name so 1.0.x launchers keep working; a `.tmp` is not yet a request. `takeRequest` is replaced by `takeRequests` (no duplicate) | `single_instance_test.dart` "simultaneous hand-offs all arrive" (fails before: 5 of 6 launchers reported not answered), the old-name test, the `.tmp` test |
| #86 lock stays on the old workspace | `main` claims once; `_moveWorkspace` copies to a safer folder and `_open` then runs in that folder, but the claim stayed on the old one for the session | `SingleInstance.reclaimAt(current, path)`; `_open` reclaims on the folder it resolved (no-op when unchanged). `dispose` now clears `_lock`, so `holdsLock` is false afterwards | `single_instance_test.dart` two #86 tests (new API: they do not compile before the fix); the `main.dart` wiring itself is not driven by a test |

## Skipped / left

- #71's Android write (`MainActivity.kt`, in place under the final name): the sync rework's size check repairs a truncated file; a temp name and rename is optional per the sweep (many providers cannot rename over a file) and was not done.
- `backups._copyChecked` keeps its `.partial` name on purpose: the backup sweep finds and removes leftover `.partial` files by that name, and the copy is hash-checked before it is renamed, so it is already safe. It is not routed through the helper.
- `store/repository.dart` `file.renameSync(asidePath)` pairs in the rebuild swap are two renames that replace nothing; not file writes.

## Server concerns

- A server transport receiving a batch writes it locally first; the same helper applies to any local spool. The temp files are `*.tmp`, which the op log reader and the folder watcher already ignore, but a cloud-folder client will upload one if it syncs mid-write. Only the pointer file (`open_target`) sits in a synced folder and it is written once, so this is the same exposure the log files already had.

## Owner questions

- None.
