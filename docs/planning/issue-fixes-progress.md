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
- #89 (updater signature): done, see "#89 signed updates" below.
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

# Batch 5: one Markdown block lexer (workstream E)

Branch `fix/batch5-markdown`, off `v1.0.4` with batches 1 and 4 merged. Evidence: [issue sweep](../reviews/2026-12-issue-sweep.md), cluster 6.

## app_state.dart functions this branch changes

None. Every change is in `lib/markdown/`, `lib/math/`, `lib/code/`, `lib/study/`, `lib/editor/`, `lib/export/`, `lib/model/`, `lib/update/`, `lib/onenote/` and one new `lib/core/escape_html.dart`.

## The design

The cause was not eleven bugs but one missing thing: every reader of Markdown carried its own idea of where code starts and ends and what ends a table. The sweep's table of nine fence readers is replaced by one file, `lib/markdown/md_lex.dart`, promoted from `md_blocks.dart` and made CommonMark-correct: `openFence`, `closesFence`, `fenceEnd`, `splitFences`, `fencedLines`, `startsNewBlock`, `mapOutsideFences`, `mapOutsideCode`. A backtick fence's info string cannot hold a backtick (that line is inline code), a closer is the same character at least as long with nothing after it, and an unclosed fence runs to the end. One `escapeHtml` in `lib/core/escape_html.dart` replaces five hand-written copies.

Readers moved onto it: `md_blocks` (import, `atomizePipeTables`), `md_cards` (`atomizeDetailsCards`), `md_table` (table end), `md_render`, `md_to_html` (fences, tables, paragraph end), `card_upgrade` (`findLegacyCards`), `block_metrics`, `pdf_vector_export` (`_flowParts`, which also now sees `~~~`), `wrap_selection` (Enter-on-fence parity), `app_update` (`_reflow`, `_acceptsContinuation`). Writers: `markdown_export` and `open_export` now call `codeToMarkdown`. `markdownInline` leaves fenced code and inline code spans alone.

## Done

| Issue | Root cause as found | Fix | Test |
|---|---|---|---|
| #77 maths parser throws on a half-typed equation | `_peekCmd` read `s[i]` with no end check; any `\left(`, `\begin{x}` or `^` followed by a lone `\` reached it | `_peekCmd` returns '' at the end; `parseLatex` also turns a `RangeError`/`StateError` into "unsupported" (the file's own promise). `rest` clamps `i` | `math_parse_robust_test.dart`, every prefix of seven equations (fails before) |
| #76 group marker leaks between rows | `_groupFrom`/`_groupEnd` were parser-wide, so a `{…}` in a fraction numerator made the denominator's `2^3` take `a+2` as its base | the marker also records its row, and is only trusted for that row | same file, the new `\frac{{123}}{a+2^3}` trigger and a matrix-cell variant (fail before) |
| #96 table alias `T2` collides with positional `t2` | aliases were not checked against `t1…tn` | `_aliasOf` returns no alias for a name shaped `t<digits>` (SQL, the name list in the error, and the JS path, which also de-duplicates repeated names) | `code_runner_test.dart` "a header shaped like t2 never shadows the real t2 (#96)" (fails before). The JS half cannot run here (no QuickJS under the test VM), so the JS path is reviewed, not run |
| #82 Anki export writes fields unescaped under `#html:true` | `field()` only replaced tabs and newlines | `&`, `<`, `>` escaped first (`escapeHtml(quotes: false)`, so apostrophes stay readable) | `study_test.dart` #82 (fails before) |
| #95 clipboard HTML splits cells on `\|` | `md_to_html` had its own row splitter | `markdownToHtml` takes tables from `parsePipeTable`, the one table parser | `md_to_html_test.dart` (fails before) |
| #94 escaped closing tag not reversible | `</details>` was written as `&lt;/details>` and read back, so a literal `&lt;/details>` came back as `</details>` | writing adds one `amp;` to any `&…lt;/summary\|details>` already in the text; reading takes one off. A card exported before this reads exactly as it did (zero `amp;` means the tag) | `card_markdown_test.dart` (fails before), plus an old-export test |
| #93 card with a fenced answer cut in three | `markdownToBlocks` split at fences before cards were read | cards are read over the whole document first (each leaves a one-line reference), then the text is split at fences; each card's atom goes to the text block holding its reference. `parseDetailsCard` stays not fence-aware on purpose: the writer escapes both closing tags everywhere, so the real `</details>` line is the only one | `card_markdown_test.dart` two #93 tests (one fails before) |
| #92 heading after a table becomes a row; extra cells cut | `parsePipeTable` stopped only at a blank or pipeless line, and trimmed long rows | stops at `startsNewBlock` (heading, quote, rule, list item, fence). **A decision changed:** the old test pinned "trims overlong rows to the header width". A long row whose extra cell holds writing now widens the table (header padded with empty cells) because CLAUDE.md says nothing typed is lost on import; trailing empty extras are still trimmed. The test is rewritten to say so | `md_table_test.dart` (fails before) |
| #100 silent write into code | `findLegacyCards` toggled "in code" on every line starting with a fence-ish prefix, so a ``` inside a longer fence flipped it and a card-shaped line in code was rewritten and saved | uses `fencedLines` | `card_upgrade_test.dart` two #100 tests (fail before) |
| #91 `_guardObjects` eats a `!` | every reference starts with `!`, so removing one beside a `!` made the common prefix run into the object and the "whole object" widening took the neighbour | a deletion that is exactly whole objects (some start up to the length back) is returned unchanged | `live_markdown_guard_test.dart` (four fail before) |
| fence readers disagree (the table) | see above | one lexer; the corpus `md_fence_lex_test.dart` runs 14 fence shapes through the lexer, import, card reader, legacy cards and clipboard HTML, and has separate checks for Enter-on-fence, release notes and the height estimate | the corpus (11 tests fail with the old `md_to_html`, `block_metrics`, `app_update` and `wrap_selection` put back; the other readers' old code cannot be compiled against it) |
| `markdownInline` rewrites inside code (carried from batch 4) | applied to the whole text | `mapOutsideCode` | `markdown_export_test.dart` three tests (fail before) |
| two code writers duplicated `codeToMarkdown` | hand-written three-backtick fences in `markdown_export` and `open_export` | both call `codeToMarkdown`, so code holding a fence gets a longer one | `markdown_export_test.dart` |
| four copies of HTML escaping | `md_to_html`, `open_export._xml`, `graph_auth._escape`, `mathml_latex`, none in the Anki export | `core/escape_html.dart` | existing tests, unchanged |

## Not done, and why

- **Inline grammar copies.** `md_to_html.inline` and `md_common.plainLine` (`md_common.dart:157-172`) still have their own emphasis regexes beside `md_syntax.dart`. Folding them into the one grammar changes what the clipboard HTML and the planner summaries produce for odd inputs, and wants its own golden corpus first. Not started.
- **Maths delimiters.** `md_syntax`, `md_render` (single-line `$$`) and `md_to_html` (multi-line) still disagree. The exporters write the multi-line form, which the renderer may not draw. Needs a decision on which one is the grammar.
- **`plainTextOf` (word counts)** still strips `#` and bullets inside fenced code. Cosmetic; changing it moves every page's word count.
- **`expandAtoms`** still expands an atom reference typed inside a fence. Atoms are never inserted there by the app.
- **Rust.** The spell checker still feeds harper its own Markdown parse (`rust/onote_text/src/lib.rs:260`): a known divergence, nothing to unify.
- **Closer indentation** is now CommonMark's (up to three spaces). `md_blocks` used to accept any indent on a closer, so a fence closed by a line indented four or more spaces is now read as unclosed and runs to the end. I did not find that in any export Openote writes.

## Server concerns

- None found in this batch. The lexer is pure and has no I/O. One point for a server transport that renders or searches Markdown: it should use the same fence rules (CommonMark, as in `md_lex.dart`), or a card with code in its answer will be cut differently on the server than on a device.

## Owner questions

- #92: a table row with writing past the header's width now adds a column instead of dropping the text. If you would rather keep the GFM rule (ignore the excess), say so and it is a two-line change.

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
| Lower siblings: `_inheritShape`, `repairWholeNotebook`, `rebuildContainerFromLog` tail, `_treeStep` | `addPage`/`addSubpage` wrote the new page's shape and then opened it in whichever notebook was open after the await (confirmed: an FK error from `page_mirror`); `repairWholeNotebook` read pages through the *open* notebook for every chunk (`readPage` uses `notebookId`), so a switch mid-repair healed one notebook with the other's pages; the rebuild's tail reloaded the open page from before its await; `_treeStep`, if the step threw,, never restored them | `_inheritShape` uses the notebook captured before the wait and `addPage`/`addSubpage` stop if the notebook changed; `repairWholeNotebook` stops when `notebookId != nb`; the rebuild tail uses `stillOpen`; `_treeStep` restores its stacks on error too (then reports it); it deliberately does not check the notebook, since an undo may open one | `notebook_switch_stale_page_test.dart` "a page added while another notebook is chosen ..." (fails before). **No test** for `repairWholeNotebook` (needs the native core, absent here) or `_treeStep`'s error path (no step that can be made to throw from outside); each is a one-line guard |

## Skipped

- Nothing from batch 3. The `_syncPullLocked` tail and the pull loading another notebook's page were workstream A's (done there).

## Server concerns

- **Remote changes while a dialog or picker is open.** Every fix here assumes the page can change under an await, which a server delivering changes every two seconds makes the normal case. The `openKey` / `stillOpen` pair is the one way to say "still the page I started on"; a pull that applies in place (D4) keeps the same page id, so these checks do not reject a paste or drop just because a remote edit arrived. Anything that holds a `Block` object across an await (the block menu now looks it up by id) will be holding a stale one after an in-place apply; the many callers that mutate and call `updateBlock` in one synchronous step are safe, but a future one that awaits between must look the block up again.
- **Restore against a moving history.** `applyRestore(plannedAt:)` refuses when the folded history tip moved. Under a live server the tip moves every few seconds, so "Restore all" on a busy shared notebook will often be told to look again. The comparison already re-reads; if that proves annoying, the restore should be planned and applied in one step inside a lock rather than the check loosened.
- **`copyVideoIntoNotebook`** leaves the copied file in the notebook's media folder when the page changed before the copy finished. A reclaim sweep for unreferenced media does not exist; with a server the file would also have to be uploaded for nothing.

## Owner questions

- A restore that finds the history moved on now shows the comparison again without a message (no new string, to keep to the word list). Do you want a line saying the page changed since?
- Not done: the OneNote import (`importFromOneNoteCloud`) still runs with the `GraphAuth` the dialog owns after the dialog closes; `cancelSignIn` on dispose does not touch it once the browser step is over, which is the intent, but it was not exercised by a test.

---

# Batch 6: UI-thread work (workstream F, branch `fix/batch6-ui-thread`)

## app_state.dart functions this branch changes

None. Everything is in `math/`, `editor/`, `store/repository.dart` and `sync/folder_bridge.dart`.
# Batch 8: the rest (workstream G, `fix/batch8-misc`)

## app_state.dart functions this branch changes

None. Every fix is in `canvas/`, `onenote/`, `planner/`, `math/` and `ui/phone_shell.dart`.

## Done

| Issue | Root cause as found | Fix | Test |
|---|---|---|---|
| #75 `nCr`/`nPr` loop to `r` | `_choose` and `_permute` counted to the typed `r`, so `nPr(1e12, 1e11)` ran 10^11 steps on the UI isolate | both stop at the first infinity (a double overflows within a few hundred factors); `nCr` walks the shorter side for a whole `n` (a fractional `n` has no such symmetry and keeps its walk); NaN is refused up front. The sweep's "closed form" was not needed: stopping at overflow bounds the loop at about a thousand steps | `math_ui_thread_test.dart` "a huge r returns at once" (hung with the fix reverted) |
| #97 exponent projection exponential in depth | a script asked for its exponent's text in up to five places, and each ask walked the whole exponent | `rowToLinear` keeps the first answer per row until the outermost call returns (an identity memo), rather than threading the string through five call sites. Same output | `math_ui_thread_test.dart` "a 12-deep tower ..." counts nodes visited: 27,962,026 before, under 144 after |
| `Repository.sameBytes` on the UI isolate | read and hashed both whole containers synchronously, in four move and copy paths | `sameBytes` is async and hashes in `offThread`; the four callers await it | `sqlite_out_of_cloud_test.dart` "A LENGTH CHECK IS NOT A COPY CHECK" also asserts it ran off `main` (new `debugSameBytesIsolate`; did not compile before) |
| folder bridge pushes on the UI isolate | `push` read the whole log and every missing picture synchronously and hashed each; `_fetch` hashed each download | log read with `readAsBytes`; picture read and hash in one `offThread` call (`_readIfNamed`); `_fetch` hashes in `offThread` | existing `folder_bridge` tests pass. No new test: the isolate hop has no visible effect to assert on |
| #109 hanging-indent pass quadratic | per list item: `firstPass.any` over every line, a `_slice` that walked the whole block, and `_applyHangs` scanning every gutter key per span | one `_SpanIndex` (leaves with offsets) binary-searched by `_slice`; `_anyIn` on the sorted line starts; `_SortedKeys.within` in `_applyHangs`. Output unchanged | `hanging_indent_cost_test.dart`: steps for 400 items over 100 items under 7x (was 15x), counted not timed; `hanging_indent_test.dart` unchanged and passing |
| #109 PDF thumbnails at full scale | `Image.memory` with no `cacheHeight` on a 2x page | `pdfThumbnailImage(bytes, dpr)` with `cacheHeight: 160 * dpr` | `pdf_thumbnail_decode_test.dart` (three densities; fails without `cacheHeight`) |

## Not done

- The indent pass is still a full pass per keystroke for a block that wraps; it is now linear in the block, not memoised across keystrokes. A cache keyed on text and width would remove the rest but needs the span tree to be stable, which it is not (atoms rebuild on offset change).
- `folder_publish.dart:193,219` (one-off) and the export/PDF building hitches are not touched: the sweep marks them one-off or a separate investigation. `SyncRecorder.verifyPage` replays per call; not on a per-keystroke path that I found (its callers are the sync pull and the page-open check).

## Server concerns

- None new. A server transport should hash and read blobs off the UI isolate the same way `_readIfNamed` does.

## Owner questions

- None.


## Test notes (batch 6)

- Flutter 3.44.8 (the CI version) is required: the newer stable cannot compile the pinned `pdfrx_engine`.
| #73 eraser RangeError | as the sweep said: the area eraser cut `x`, `y` and `t` with a bare `sublist`, and `t` (or `p`, `tx`, `ty`) can be empty or short | one `strokeRun` in `canvas/ink_ops.dart`; every channel goes through `_cut`, which drops a channel that does not cover the run rather than guessing | `ink_stroke_run_test.dart` (fails with a bare `sublist`: RangeError). I tested the helper rather than the widget so it needs no database |
| #79 failed image shifts later ones | `attachImageBytes` compacted the list with `removeWhere`; the importer keys `onote-img://N` by position | the `removeWhere` is gone (the importer already skips an image with no bytes). `attachFileBytes` is left as it is: files are not referenced by index, so compacting them is harmless | `graph_pages_test.dart` "a picture that failed leaves the others at their own index (#79)". The old test pinned the compaction and is replaced |
| #83 cancelled events shown | no `STATUS` handling | `_buildOccurrences` returns for `STATUS:CANCELLED` (case-insensitive). Overrides are collected earlier, so a cancelled override still hides the series' slot it replaces. Hidden, not struck through (the sweep's recommendation) | `ics_test.dart` two #83 tests |
| #103 weekly rule shifts at DST | as the sweep said: the week start carried DTSTART's clock time through date arithmetic, so a week start in the spring-forward gap became 03:30 for every occurrence | the week is anchored on a date (midnight) and each occurrence takes DTSTART's time once (`_atTimeOf`) | `ics_test.dart` "keeps its time when its week starts in the DST gap (#103)". It finds the local zone's gap itself, so it needs a zone with daylight saving and skips in UTC. It fails on the old code under `TZ=Australia/Sydney` and `TZ=America/New_York`. `_wallClockEnd` was looked at: its day arithmetic only moves an end into a gap that really exists, so it is left alone |
| #85 recycle bin off-screen on phone | `_footButton` anchored the panel to the whole drawer's box, and the panel opens above its anchor | `_footButton` is a `Builder` and hands its own context to the callback | `phone_layout_test.dart` "the recycle bin opens on the screen, above its button (#85)" (top was -163 before). Not a visual change, so no new string or style |
| #109 graph treats a non-linear left as linear | **the sweep's example is wrong.** `floor(y)=x` was already refused, because `_solvedForLeft` accepts one single-letter name only and `floor` adds letters. The real hole is the same: the check sampled 0, 1, 2 and -1, so a left equal to a line at those four points only (`y+y*(y-1)*(y-2)*(y+1)`, `y+sin(180y)`) was drawn as a line | three more samples, not whole numbers (0.37, -1.61, 3.5) | `graph_plot_test.dart` "a left that only looks linear at whole numbers is refused (#109)" (fails before). `floor`/`round` stay in it as pins |
| #74 second finger draws | as the sweep said: the drawing finger never entered `_touches`, so the second finger saw no touches and drew too | `_inkPointer` records which pointer owns the stroke. A second touch cancels the stroke, moves the first finger into `_touches` at its last position and starts the pinch; move and up from any other pointer are ignored. Cleared on up, cancel and when the tool is not an ink tool | `second_finger_pinch_test.dart` (desktop override; the zoom test fails before, the two controls pass both ways) |

## Skipped

- **#109 `.one` repeated boxes**: owner decision, as briefed.
- **#109 PDF thumbnails at full scale**: it is in batch 6 (workstream F), not here.
- The other #109 items listed in the sweep's standalone row (backups, `.part` folder, WAL move) were done in batch 1.

## Server concerns

- None found. #74 is about local input only. #79 and #83 are import paths. A server that serves calendar feeds should apply the same `STATUS:CANCELLED` rule, or one device will show an event another hides.

## Owner questions

- #83: cancelled events are hidden. If you would rather see them struck through, that is UI work and a new string in seven languages.

## Batch 2 follow-up: output limit on inflation (branch `fix/ink-inflate-cap`)

Eric's answer: he does not know typical blob sizes and wants the cap generous.

- Chosen: **ink payload may inflate to at most 256 MiB** (`InkCodec.maxPayloadBytes`). Scale: the owner's 324-page notebook has 221 deflated ink blobs totalling 3.35 MB, so a single honest blob is a few MB at most; the cap is about two orders of magnitude above that.
- New `lib/core/limited_inflate.dart` (`_native` / `_web`, like the other platform files): natively the limit is enforced chunk by chunk while inflating, so a bomb never grows past it. In the browser demo the platform inflate cannot be stopped, so the limit is checked after the fact there.
- Zip entries: new `zipEntryBytes` inflates an entry with its own declared size as the ceiling (an entry that declares ten bytes and holds megabytes is refused). Used by `readXlsxRows` and the three reads in `importOpenoteCopy`. Together with `zipClaimsFit` (declared size believable) this closes the zip side. No magic number: the ceiling is what the entry says it holds.
- Tests: `limited_inflate_test.dart` (the ink case fails with the ceiling raised), `zip_claims_test.dart` entry tests. The `board_and_xlsx_test.dart` fixture declared character counts as byte sizes; it now uses `ArchiveFile.bytes`.
- Server concern still open: a server must also cap blob size on upload; this is the client-side half.

## Ink: the 256 MiB cap, and recovering from duplicated ink (branch `fix/ink-duplicates`)

### The cap is per blob and fails safe
`InkCodec.maxPayloadBytes` applies to one blob's inflated payload, per decode call. It is not cumulative over a page or a notebook. When a blob goes over, `toWorking` blanks that block in memory only (`_blank` keeps the `ink` descriptor), `toPersisted` writes the reference back untouched (`keepWhatIsThere`), and the page and every other block open normally. A line is logged (`[openote/ink]`). Tests: `ink_duplicates_test.dart`.

### What caused the demo notebook's duplicated ink
Not sync. Commit `8cb6bc7` (already in v1.0.4): the bulk save of a page that is not open wrote per-stroke blocks that each still referenced the whole drawing, so 20 strokes became 400 then 8,000. Fixed at the source there, with `ink_off_screen_save_test.dart`. Sync (including the S1-S3 rework) is not involved: the multiplication happened in a local save, then travelled as ordinary blocks.

### Design: recovery for any cause
- **Cause of the remaining gap.** `workingAll` only repairs one shape (a single loose stroke still carrying the whole drawing's reference). An exact repeat of any other kind (a pasted page, an older build, another device still on 1.0.2 saving the same blocks twice) is shown as is, thousands of stacked strokes, and that is what makes a page crawl.
- **Option A:** repair on open, in `workingAll`, in memory; stored data is rewritten only by the next ordinary save. **Option B:** a separate repair command with its own undo step and a new dialog string in seven languages.
- **Chosen: A.** It fixes every consumer at once (editor, exports, search), needs no new text, and never touches the stored copy until the page is next edited, so the earlier version in the page history is the undo. B adds UI for a case the user cannot see or act on.
- **Rule:** an ink block is dropped only when it is identical to an earlier ink block on the same page in every field except its id and its timestamps, strokes' ids included in the "not compared" set. Anything that differs in a coordinate, a pressure, a time, a colour or a size is a distinct stroke and stays. Only whole blocks go, never a stroke out of a group.
- **Guard against recurrence:** `ink_duplicates_test.dart` saves a closed page through the bulk path ten times and requires the stroke count to stay fixed, for loose strokes, groups and a mixed page. New code lives in `lib/ink/ink_repair.dart`.

---

## Batch 3 follow-up (owner answers, 3 Dec)

- **Restore when the history moved on:** the Earlier versions window now says "This changed since you opened it. The comparison is up to date now." (`versionsChangedSinceOpen`, all seven languages) and shows the new comparison. Test: `restore_changed_since_open_test.dart` (fails without the toast).
- **Closing while a video copies in:** `AppState.holdExit(ExitHold)`; `requestExit` asks first ("Still copying a video": Keep copying, the default, or Stop and close). Stop cancels the copy, waits for `MediaStore.add` to delete its `.part` file, then closes; the progress window closes too. A copy that fails or is cancelled already removed its partial file (`local_video_test.dart` "a cancelled copy leaves nothing behind"). The copy runs inside a modal progress window with its own Cancel, so leaving the page is already blocked; closing the window was the one way out. Tests: `exit_never_traps_test.dart` (three, new API), `copy_leave_prompt_test.dart`.
- The earlier "media copied but page changed" case now only arises from remote changes, which the `stillOpen` check already says out loud.

# #89 signed updates (branch `fix/signed-updates`)

**Cause.** `parseLatestRelease` took the installer and its `.sha256` from the same release, so anyone able to edit a release could swap both. The scheme (Ed25519, `SHA256SUMS.sig`, keys in `packaging/signing/`) existed but nothing checked it.

**Dependency (owner chose `cryptography` unless much bigger).** `cryptography` 2.9.0 is 23k lines (Apache-2.0), against `pinenacl` 0.6.0 at 4.8k lines (MIT, no dependencies). Neither adds a new transitive package to the tree, but `cryptography` is about five times the code for the one function we need (verify). Used `pinenacl`.

**Fix.** New `lib/update/release_signature.dart` (keys built in, `verifyReleaseSignature`, `digestListedFor`, `verifiedInstallerDigest`). `UpdateInfo` now carries `windowsSetupName`, `sumsUrl`, `sumsSigUrl` (the `.sha256` field is gone). `fetchVerifiedInstallerSha256` fetches both small files (64 KiB cap) and returns the installer's digest only if the signature is valid under the main or spare key and the installer is listed; otherwise null and nothing is run. `update_dialog.dart` shows the new `updateNotVerified` message (7 languages) for that, `updateDownloadBroken` for a damaged download. A release lacking either asset gets no auto-update (download-page path, as on other platforms). The release workflow now fails without the signing key, and still publishes the old `.sha256` so 1.0.3 installs can update.

**Tests** (`app_update_test.dart`, group "release signature (#89)"): refuses bad signature, edited sums, other key, wrong length, installer not listed, missing or unreachable sums; accepts a real OpenSSL signature; built-in keys equal the PEM files. With verification stubbed to always true, 4 of these fail; restored, all pass.

**Owner questions / concerns.** A validly signed older release would pass the signature check; the version comparison against GitHub's "latest" is the only downgrade guard (a server transport should sign a version and a time). Key rotation is documented in the signing README but the app has no code to swap keys yet: a rotation today means a normal release signed by the spare that carries new built-in keys.

# #109 `.one` import dedupe (not changed: no sample files to measure with)

**Question (owner, 3 Dec).** Does the conversion ever produce accidental duplicate boxes? If never, add position to the dedupe key; if it does, leave it.

**Finding.** The repository has no `.one` files (no fixtures, no samples), and the real reference notebook is only on the owner's device, so the conversion could not be measured here. What the code itself records points the other way: the dedupe at `onenote.rs` (`seen_content`) exists because "reaching a paragraph through two container paths can yield two CompactIDs that don't canonicalise to the same id", and the live-container filter notes "five duplicated bullet boxes on the Euler page". Those are accidental duplicates at the same position, which a position key would let through again.

**Decision.** No behaviour change. The dedupe still only compares boxes of 20 or more non-space characters, so short repeated labels already survive.

**To finish it.** Run the converter on copies of the reference notebook with the dedupe's drop count logged, per page, with the drop's position and its twin's. If every drop is a same-position twin from the double path, the current rule is right. If some drops are at different positions, key on position. Needs the owner's device (copies only).

# #109 `.one` import dedupe (done, owner decision 5 Dec)

Boxes byte-for-byte identical and at the exact same position are one bug: the first is kept, the rest dropped (`drop_identical_boxes` in `onenote.rs`). The same content at a different position is kept. The old 20-character floor is gone because position now guards short labels. Boxes with no content are never compared. Not measured on the real notebook (the owner can no longer test from the laptop); covered by `identical_boxes_dedupe_only_at_the_same_position`, and `cargo test onenote` passes (70).

# #117 sidebar wishlist: icons, colours, wider search, Manage (branch `claude/sidebar-icons-search`)

**Built (owner approved the design 23 Dec).** Icon and colour for notebooks, sections and pages; a *Sidebar icons* switch; search over every shown notebook, including tags, equations, code and file names; *Manage* in the notebook menu. Style guide §7b-4.

**Format.** `node.upsert` and the manifest gain an optional `icon`, and `nodes` a nullable `icon` column. Not a format bump: a notebook where nobody picks an icon writes exactly the bytes it did before. An older build ignores the key, and an op without it leaves the icon as it was, so a rename on an older build does not drop it.

**Search.** The old one matched the page's stored JSON, so it could find words nobody wrote. The new one takes the words out first, off the main isolate, and keeps them per page until the page changes.

**Not built.** Dividers, file links, the tray, and pages that are Word files (waits for the Word editing branch).

**Fixed after.** A notebook's own colour and icon live in its manifest, which a server does not carry. On a server notebook they now also go in the log as `notebook.meta` (an op that already existed, two more keys). One picked before that is written once, by a device whose person manages the notebook.

# One file too big for the server stopped the whole notebook (branch `claude/server-file-gaps`)

**Cause.** Files go up before the changes that name them, and any refusal stopped sending altogether, so one file over the largest size (or over the room left) held back every word typed after it.

**Fix.** The bridge holds just that file (`ServerNotebookState.held`, kept in `server.json`), sends the rest, and tries it again every half hour and at each start. The sync dot goes amber and its tooltip names the page. A notebook with such a file cannot be removed from the device or binned as "sent", because this is the only copy. Moving a notebook to a server still refuses as a whole, as before.

**Tests.** `server_bridge_test` (two), `server_e2e_test` "set up, join" and "my other device" against a real server.

# Old versions of an edited file filled a person's limit (branch `claude/server-old-file-versions`)

**Owner decision (23 Dec).** Versions replaced over 30 days ago are deleted; the current file always stays (ADR-0007, last section).

**Built: the server's half** (server 1.1.1, spec 15 §9.4). `POST …/files/let-go` moves a file's row to `file_let_go` (notebook migration 4), so it no longer counts. Any push whose `refs` list it takes it back, on every version of the app. The alarm removes its bytes 30 days later. No change to the op format.

**Not built: the app's half**, with Word pages. No file can be edited in place yet, so nothing makes old versions today. It must: keep each version's hash and replaced time with the page; ask only after applying everything up to `pos`, and never for a hash another page or the recycle bin still uses; and make fewer versions (one when editing stops, not one per save).

**Tests.** `core/test/let-go.test.ts`. With each guard removed in turn (unseen edits, whose file, taking back, sending again during removal), a test fails.

# Fewer words in the Server updates window (branch `claude/shorter-server-window`)

The window explained copies kept elsewhere in full paragraphs (owner's rule: as few words as possible, how-to in tooltips). The window now says one line for each kind of copy. Which services fit moved to the choice in Copy to another place, the sync-folder advice to the button's tooltip, and how to restore to that window. Screenshot: `server-go-back` in `ui_screenshots_test`.

# Moving a notebook with a file too big for the server, and renames (branch `claude/server-move-and-rename`)

**Move.** One file over the server's largest size refused the whole move. Now the notebook moves, that file stays on this device (`held`, as when syncing), and the message names its page. A server without enough room still refuses the move, so it is never half there.

**Renames.** A rename was written to the log and read by no device, and the server's list was never told. Now the server holds a server notebook's name: someone who manages it changes it there (`PATCH /notebooks/<id>`), and other devices take it over when it changes, at once if they are connected and otherwise at the next sign-in. A rename made offline is kept and sent later. Someone who may only view or edit renames it on their own device, as before.

**Why not the title in the log.** Each device writes the name it knows there at every start (`seedTitle`), so an older app would bring an old name back. A changed title in the log is only a sign to ask the server. This app no longer seeds it on a server notebook, which also wrote to a reader's log that can never be sent.

**Tests.** `server_import_test`, and `server_e2e_test` "my other device" (renamed both ways, and an old name in the log ignored).

# "A gap in the history" stopped a move to a server (branch `claude/server-move-and-rename`)

**Cause.** The move sent this device's own log as a live log, which must hold every seq from 1, and refused the notebook when it did not. Every log an app before 1.0.4 wrote has holes (`sync-core-progress.md`, S3), so an older notebook could never move. A second version of a seq stopped it too.

**Fix, in the app only.** A log with holes goes up as an imported one, where holes are allowed, with ranges that meet, so the server lets this device carry it on (`carriesOn`, on servers from 1.0.0). A second version of a seq goes up as a numbered copy, as it already did for other devices. A device that takes its own log back from the server accepts seqs missing inside a batch; a gap between batches still stops it. The message is gone from all seven languages: nothing raises it now.

**Found on the way: Remove from this device, then adding the notebook again.**
- What this device had written was missing from the notebook, also for one in a cloud folder. A new working file was taken to hold this device's own edits already. `ownLogUnread:` now says it does not, until a pull has written them in. Nothing was lost from the log.
- A notebook moved to a server keeps its own folder, and adding it again looked in another one, so it could no longer send. The folder is now remembered.

**Tests.** `server_e2e_test` "old log with holes" (moves, syncs both ways, removed and added again), `remove_and_open_again_test`, `server_import_test`, `server_bridge_test`.

# Dividers, file links and keeping running (issue #117, branch `claude/links-tray-dividers`)

**Owner decisions (23 Dec).** File links yes, asked before opening, programs refused. Keep running off by default, Windows first. Dividers with an optional label.

**Dividers.** One between pages is the optional key `divider` on the page below it (spec 10 §3.3, handled like `icon`), so an older app ignores it instead of showing an empty page. A write without the key, from an older app or an import, leaves it alone. It stays put when pages around it move, are sorted or deleted. Between notebooks it is an entry in this device's own notebook order.

**File links.** `[words](file:///…)`. `core/file_link.dart` takes only plain local paths: a network path is refused before the disk is touched, because only looking at one makes Windows sign in to that server. Extensions that run something are refused by name, by what a shortcut points to, and by the program mark on macOS and Linux. The list of those extensions grew, which also makes the question on attached files cover `.py`, `.chm` and others.

**Found on the way.** An address pasted into the Link window with `%20` in it was written as `%2520`, so the link was broken. Fixed.

**Keep running.** `windows/runner/background_run.cpp` hides the window and draws the icon; `core/background_run.dart` decides. Leaving always goes through the ordinary close. If Dart does not answer a close, the next one is the ordinary close. The Windows file was run under Wine against a stand-in for Dart: hide, icon click, quit, a refused quit, shutdown and Explorer restarting. **Not yet tried in the real app on Windows.** macOS and Linux later.

**Tests.** `sidebar_dividers_test`, `file_link_test`, `background_run_test`. Screenshots: `sidebar dividers`, `link`, `link-file`, `link-file-open`, `first-close`.
