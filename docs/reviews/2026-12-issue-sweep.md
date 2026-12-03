# Issue sweep: root causes, siblings and fix plans for noxy229's issues (#58 to #109)

> **Status:** read-only sweep, 2026-12-03, branch v1.0.4. Nothing was changed or run. Every cause is
> from reading the code at the line given, so every fix starts with a failing test, proven to fail by
> reverting the fix (`docs/writing-tests.md`). Line numbers drift; search for the named function.
> **Plans built on this:** [sync core rework](../planning/sync-core-rework.md) (clusters 1 and 2,
> transports, editor) and [issue fixes plan](../planning/issue-fixes-plan.md) (everything else).
> Paths are under `app/lib/` unless they start with `rust/`, `test/` or `.github/`.

## Why a sweep

The 52 issues were not 52 separate bugs. They group into eight root causes, and the same flawed pattern
usually exists in places nobody reported yet. Each cluster below lists the issues confirmed, the
siblings found, one fix shape for the whole cluster, and the tests.

| # | Cluster | Issues | Where planned |
|---|---|---|---|
| 1 | A save diffs against the replayed log, not what the user did | #60 #61 #62 #66, #109 pull/restore items | sync core rework |
| 2 | The replay's result depends on arrival order | #67 #69 | sync core rework |
| 3 | Untrusted strings used as paths, URLs or sizes | #63 #70 #78 #81 #99, #109 blob path | issue fixes plan |
| 4 | Values captured before an `await` and written after it; shortcuts behind dialogs | #84 #87 #105 #106 #107 #108, #109 drop/pull/restore-all | issue fixes plan |
| 5 | Lossy round-trips (export, import, copy) | #64 #65 #72 #80 #98 #101, #109 `.one` dedupe | issue fixes plan |
| 6 | Several hand-written markdown parsers | #76 #77 #82 #91 to #96 #100 | issue fixes plan |
| 7 | Unbounded work on the UI thread | #75 #97 #99, #109 indent and PDF thumbnail | issue fixes plan |
| 8 | Non-atomic or unsafe file writes | #71 #88 #104, #109 WAL move and `.part` clear | issue fixes plan |
| — | Standalone | #58 #59 #68 #73 #74 #79 #83 #85 #86 #89 #90 #102 #103, #109 backups and graph | issue fixes plan |

## Cluster 4: stale state across an `await`, and shortcuts that fire behind dialogs

### Issues confirmed

- **#84 (rename lands on the wrong page).** `ui/sidebar.dart:79` builds `_PageTile` with no key. Sections
  (`:649`), groups (`:666`) and notebooks (`:711`) are keyed by id, which is why only pages are hit.
  `_PageTileState._renaming` (`:2537`) and `_InlineRenameState._c` (`:2416`) stay with the row position;
  `onSubmit` (`:2724`) renames the newest widget's `page`. **Fix:** `key: ValueKey('page-${p.id}')`, and
  capture `page.id` when rename starts.
- **#87 (calendar refresh resurrects a removed subscription).** `state/planner_state.dart:299-325`
  snapshots `_calendar`, awaits `fetchCalendar`, then writes it back on success (`:315`) and in the catch
  (`:322`) and persists (`:325`). `subscribeCalendar` (`:274`) calls `refreshCalendar`, which returns at
  once while one is running, so a new URL is never fetched. **Fix:** capture `_calendarRevision` (it
  exists and both subscribe and unsubscribe bump it); drop a stale result, skip the persist, and re-run if
  a new subscription is waiting.
- **#105 (Ctrl+Z behind "Delete permanently").** `ui/app_shell.dart:756-763` runs undo/redo with no
  `_routeOnTop` check; a confirm dialog has no text field, so the key reaches it. `sidebar.dart:2269`
  awaits `_sure` then calls `app.purgeDeleted(it.id)` with no recheck; "Empty bin" (`:2168`) the same.
  `purgeDeleted` (`state/app_state.dart:12355`) ends in an unconditional `DELETE` (`notebook_writer.dart:110`).
  **Fix:** the shortcut gate below, and `purgeDeleted` returns unless the id is still in
  `loadDeletedNodes(nb)`. Do not put the check in `NotebookWriter.purgeNode`: the importer purges live
  seeded nodes through it (`app_state.dart:5322`).
- **#106 (Delete removes the block behind a menu).** `app_shell.dart:822-827` checks only
  `editingBlockId` and `selectedIds`; `showBlockMenu` selects the block first. Tool letters V/T/P/H/E
  (`:815-821`) have the same hole.
- **#107 (link dialog writes into a disposed controller).** Ctrl+PageDown/PageUp/Tab
  (`app_shell.dart:616-618`) sit before the editable return with no `_routeOnTop` check, so they switch
  page from inside the dialog. `editor/link_dialog.dart:296-317` (`runLinkFlow`) writes `ctl.value` after
  the await with no liveness check. Callers: `live_markdown_engine.dart:1568` and `:2176`,
  `inline_table.dart:968`, `insert_catalog.dart:734`. **Fix:** after the await, bail unless
  `context.mounted` and `linkSiteAt(ctl.text, ctl.selection)` still equals the site captured.
- **#108 (sign-in completes after cancel).** `ui/onenote_cloud_dialog.dart:111-123` awaits
  `_auth.signIn()` then calls `_load()`, which starts with `setState`. Cancel (`:271`) is always enabled.
  The lint misses it because `_load` itself has no await. **Fix:** `if (!mounted) return;` after the
  await and at the top of `_load`. Unverified sibling: the loopback listener stays open up to five
  minutes after cancel (`graph_auth.dart:203`).
- **#109 file drop.** `canvas/media_drop.dart:485-` awaits `readAsBytes()` per file (`:492`) and inserts
  into whatever page is open; the caller (`page_canvas.dart:2322`) checks `mounted` only after the loop.
- **#109 pull reloads the wrong notebook's page.** `_syncPullLocked` tail (`app_state.dart:3236-3242`)
  tests `pageId` but not `notebookId == nb`. With a duplicated notebook (same page ids) the other
  notebook's page is loaded and later saved into the open one. Part of the sync rework, but the one-line
  guard should land first.
- **#109 "Restore all" overwrites cards synced meanwhile.** `ui/earlier_versions_dialog.dart:215` takes
  the undo baseline `v.nowCut` from when the preview loaded, then `applyRestore` (`:218`) writes whole
  pages. `:181` (single restore) is the same. **Fix:** take the cut immediately before applying, or have
  `applyRestore` return its real before-cut.

### Siblings found

- **Notebook switch with the old page still dirty (likely).** `selectNotebook` (`app_state.dart:9795`)
  and `deleteNotebook` (`:10291`) set `notebookId` and then reach `selectPage`, whose
  `_dropEmptyBoxBeingEdited` (`:10780`) can mark the old page dirty before `flushSave` (`:10782`). The save
  then writes `(new notebook, old page id)`: a foreign-key failure at best, the old page written into a
  duplicated notebook at worst. **Fix:** flush before changing `notebookId`, or clear `pageId` and
  `blocks` with it.
- **Save during page load (possible).** `selectPage` sets `pageId` (`:10789`) before the content arrives;
  `blocks` is `[]` with `pageLoading` true. `_flushSaveOnce` has no `pageLoading` check, so a stray
  `markDirty` would write an empty page. **Fix:** `if (pageLoading) return;` in `_flushSaveOnce`.
- **Possible, lower:** `repairWholeNotebook` (`:4930-4975`) reads the live page each iteration with no
  `notebookId != nb` stop; `_inheritShape` (`:11801`); `_treeStep` (`:13005`) restores stacks captured at
  its start and has no error handler.
- **Picker or dialog result written to whatever is open afterwards (possible, low):**
  `ui/insert_catalog.dart` `insertPickedImage` (`:524`), `insertPickedFile` (`:547`),
  `insertTableFromPickedFile` (`:566`), `insertVideoOrLink` (`:586`), `copyVideoIntoNotebook`
  (`:635-695`, a copy lasting minutes); `media_drop.dart:297-340` `pasteOntoCanvas` and
  `app_shell.dart:1461-1487` `_pasteFromSystemOrBlocks` (also `Theme.of(context)` after an await at `:1469`).
- **Block menu holds a `Block` across a pull (possible).** `ui/context_menus.dart:272-` mutates `b.content`
  for lock and background and calls `updateBlock(b)`, which does not look the block up by id
  (`app_state.dart:13691`). After a pull the edit lands on a detached object and is lost silently.
- **Shortcuts with no modal check, beyond the issues:** Ctrl+\ (`:620`), Ctrl+N and Ctrl+Shift+N
  (`:631-639`, they add pages behind a dialog), Ctrl+C/X/V/F/P/Z/Y/D/G/+/-/0 (`:~730-797`), and the
  formatting chords (`:643-720`): with focus in a dialog's text field `editable` is true and
  `canFormatText` is still true, so Ctrl+B in the link dialog's address field probably formats the
  paragraph behind it (read, not reproduced).
- Checked and safe: `exam_date.dart:128/140`, `insert_portal_dialog.dart:121`, `update_dialog.dart:267`,
  `study_panel.dart:515/664`, and the `notebookId == nb` checks at `:4188 :4408 :4577 :4677 :4828`.

### Fix shape

1. **One shortcut gate.** In `_onKey` (registered once at `app_shell.dart:91`), after the Escape ladder and
   the F1 and Ctrl+/ overlay toggles: `if (_routeOnTop) return false;`. Today `_routeOnTop` (`:1179`) is
   applied key by key, which is why this keeps recurring. Check first that no non-modal route is pushed
   over the shell in normal use (not fully grepped).
2. **One identity check across awaits.** `({String? nb, String? page}) get openKey` and
   `bool stillOpen(was) => !_disposed && was == openKey` on `AppState`, the pattern already written inline
   at `app_state.dart:10815`. Apply to the drop, picker, paste and pull-tail sites. Exact id comparison,
   no timing.
3. `mounted` / liveness checks for #108 and #107; `_calendarRevision` for #87; the purge recheck; the
   sidebar key.

### Tests

- Extend `test/keyboard_regions_test.dart` ("does nothing behind a dialog" at `:230`, `pumpShell` at
  `:94`) with `debugDefaultTargetPlatformOverride = TargetPlatform.windows`: with a dialog open, Delete,
  Ctrl+PageDown, Ctrl+N, Ctrl+Z, Ctrl+V and V change nothing; Ctrl+B in a dialog text field leaves the
  block text alone; Ctrl+K then Ctrl+PageDown then confirm throws nothing.
- `AppState` over a temp copy: delete, restore, then `purgeDeleted` the id; the page survives.
- `test/sidebar_rename_menu_test.dart`: insert a page above mid-rename; the rename goes to the original id.
- `test/planner_state_test.dart`: a `Completer`-backed fetch, unsubscribe (and subscribe-other) mid-fetch.
- The OneNote dialog with a `Completer` sign-in, popped before it completes: `tester.takeException()` is null.
- Drop with a page switch mid-read; pull for `nb1` while duplicate `nb2` is open; notebook switch with an
  empty box being edited.

### Size and order

Gate (S, first), purge recheck (S), sidebar key (S), planner (S), `mounted` and link checks (S), pull-tail
guard (S), `openKey` helper and call sites (M), notebook-switch ordering and `pageLoading` guard (M, most
tests), block menu by id (S, low).

## Editor: what a pull does to the open page, and undo {#editor}

### What happens today

- `_syncPullLocked` replaces the open page wholesale (`app_state.dart:3237-3242`: `blocks = data.blocks;
  docRevision++`) with **no `_dirty` check**. A similar reload at `:4676` has one; the rebuild-from-log
  reload at `:4829-4833` does not.
- Every block widget is keyed `ValueKey('${b.id}#${app.docRevision}')` (`canvas/page_canvas.dart:1992`),
  so a bump unmounts and rebuilds every block. The editing text box disposes its session
  (`editor/text_block_view.dart:408-419`; `editor/live_markdown_engine.dart:2381-2399` disposes the
  controller and three focus nodes and closes inline maths first). `editingBlockId` survives on
  `AppState`, so a new session opens at once with no selection: **the caret jumps to the end of the block
  and IME composition is lost** (`live_markdown_engine.dart:1706-1713`).
- Equations (`math/equation_editor.dart:148`) and code cells (`editor/code_cell.dart:130`) seed once in
  `initState` and have no `didUpdateWidget`; board and substitute views lose controllers the same way.
- `app.autoFixUndo` (`app_state.dart:13026`) is a closure on the old session; whether it checks the
  session's `_disposed` flag is unverified.
- **Ink is not hit:** ink is drawn by `InkPainter` from `app.blocks`, not as `BlockView`s, and the wet
  stroke lives in `_PageCanvasState`, keyed by page id (`ui/app_shell.dart:1666`). The decoded-stroke cache
  is keyed `(block.id, updatedAt)` (`page_canvas.dart:491-501`), so an in-place ink change must change
  `updatedAt`.
- **Edits typed while the pull yields are discarded:** only the first line of the pull flushes; the
  chunked writes yield (`:2960-2967`); then `blocks = data.blocks` overwrites them, and nothing records
  them. This is the editor side of review finding C.
- Other consumers of `docRevision`: `state/study_state.dart:277, 318`, `state/planner_state.dart:391`,
  `app_state.dart:6168, 12378, 12410`, `spell/writing_review.dart:167, 260`. Bump-free precedents
  already exist at `app_state.dart:6009-6016` and `6655-6737`, written to avoid the caret loss.

### Block identity, and what a per-block apply needs

- `Block.id` is final (`model/models.dart:351`). Editors write into `widget.block.content` on every
  keystroke (`text_block_view.dart:399-403`, `math_block_view.dart:72-81`), so the live `Block` already
  holds unsaved text.
- A remote change to another block works today if `docRevision` is not bumped: non-editing views rebuild
  from `widget.block`. For the block being edited, `text_block_view.dart:452` sets
  `session.text = deserialize(...)` on every build, and `_LiveMarkdownSession.set text`
  (`live_markdown_engine.dart:1696`) does `controller.text = value`, which resets selection and composing
  (Flutter `editable_text.dart:276-282`). That is too blunt: the edited block needs a three-way rebase
  through `LiveMarkdownController.set value` (`live_markdown_controller.dart:470`), which keeps the atom
  guards.
- Precedent: `InlineTable._external()` (`editor/inline_table.dart:608-639`) updates cells in place from a
  revision listenable and never overwrites a focused cell.

### Undo today (#61)

- `_undo` / `_redo` are `List<String>` of whole-page JSON snapshots (`app_state.dart:9368`, `pushUndo`
  `:12722`, `_snapshot` `:12640`, cap 100). Typing coalesces at 700 ms. Tree steps share the lists with a
  key prefix (`:12951-12972`).
- `undo` (`:13028`) ends in `_restore` (`:12645-12698`), which replaces `blocks`, bumps `docRevision` and
  marks dirty. **Nothing clears or adjusts the stack on a pull**, so #61 is confirmed: an undo after a
  pull restores a page without the other person's blocks, and the next save removes them everywhere.
- Page switch keeps only tree steps (`_keepTreeStepsOnly`, `:12987`).

### Unsaved edits on page switch (#66)

`selectPage` awaits `flushSave()` (`:10782`) and ignores the outcome; a failed save returns normally. It
then sets `pageId` (`:10789`), clears page undo (`:10791`) and replaces `blocks` (`:10818`). `_dirty` stays
true with `_pageSaveError` set, and the next successful save (of the new page) clears the error and shows
"Saved". `selectNotebook` (`:9795`) has the same flaw; about 25 other `await flushSave()` sites were not
read individually. `shutdown` and `requestExit` already refuse once on a failed save (`:14597-14629`).

### Other state a two-second stream of updates would fight

Drag and resize in progress (`draggingBlock` `:7061`, `_resizing` `block_view.dart:138`; a commit would
overwrite a remote move); the area eraser re-reading `app.blocks` per sample (`page_canvas.dart:939`,
`:1021`); selection ids not pruned when a remote op removes a block; equation-to-graph followers
(`math_block_view.dart:87-88`) that a remote equation change must also run; spell findings re-run per bump
(`writing_review.dart:260`); and `RustEngine`'s per-page content hash (`core/engine.dart:95-102`), which
must stay in step with any container write made outside `savePage`.

### Design adopted in the sync rework (D5, D6)

- `applyForeign` returns, per page, the block ids upserted and removed and whether props changed, plus
  each touched block's value **before** the batch (the rebase base).
- `AppState.applyRemote(RemotePageChange)` replaces `blocks = …; docRevision++` for the open page. It
  bumps a new `contentRevision` for study, planner, review and caches, and does not mark dirty or push
  undo.
- Per widget type:

  | Widget | Behaviour |
  |---|---|
  | Not being edited (text, image, file, video, graph, card, board, substitute) | Replace in place and rebuild from the block |
  | Text being edited | `session.applyRemote`: three-way rebase (base, local controller text, remote); selection and composing mapped through the splice; overlapping edits keep both |
  | Text mid-composition | Defer until composition ends |
  | Maths | Add `didUpdateWidget`; reseed when not editing; defer while editing; run the graph followers |
  | Code cell | Add `didUpdateWidget`; set text when unfocused; rebase when focused |
  | Inline table | Extend the existing `_external()` path; keep skipping a focused cell |
  | Ink | Replace strokes, bump `updatedAt`; never touch `_wet`; defer during an erase over that block |
  | Being moved or resized | Defer to gesture end; local rect wins |
  | Removed remotely while being edited | Keep it and flag a conflict; the next save re-adds it by `block.set` |

  Deferred changes queue per block and apply on explicit events (composition end, pointer up, focus loss,
  drag end), not on a timer.
- Undo: entries carry the remote serial at push time; when a remote apply first touches block X, every
  live entry records X's value before that change (its "after" for my step). Undo restores a block
  directly if nobody touched it, three-way merges if they did, and leaves remotely added or removed blocks
  alone, with a one-line notice when something could not be merged.
- #66, independent and small: `selectPage` and `selectNotebook` refuse to switch while `_dirty` and
  `_pageSaveError` are both set (the status bar already says why). Alternative: park the dirty page in a
  map and write it first. Owner to choose; refusal is the stricter "never lose content".

## Standalone issues

| Issue | Cause (confirmed) | Fix | First failing test | Size |
|---|---|---|---|---|
| #58 resume deletes sections | `onenote/graph_import.dart:274` snapshots `sink.nodes()` (the whole tree on resume, `export/import_sink.dart:76`) and purges them at `:390-393` | explicit `purgeStarter` (or `starterIds`) parameter, false from `resumeOneNoteImport` (`app_state.dart:5495`); explicit, not inferred from skip ids | `test/graph_import_test.dart`: fake sink with two sections, no purge | S |
| #59 failed resume deletes the notebook | `export/import_job.dart:420` tears down on `GraphAuthException` if `nb` is set; `:426/:454` guard on this run's page count only; `_teardown` (`:684`) purges | `_ownsNotebook = intoNotebook == null`; `_teardown` no-ops otherwise; reload nodes on the auth branch | `test/import_job_test.dart`: resume into an existing notebook, runner throws | S |
| #63 token sent to any host | `sync/git_sync.dart:166-176` helper answers every `get`; used for clone (`:455`) and all commands (`:245`) | scope as `credential.https://github.com.helper` after the empty reset; join passes a token only for `https://github.com/` | `test/github_publish_test.dart`: `fill` for `http://evil.example` returns no password | S |
| #68 grading drops locked pages' history | `state/study_state.dart:309` builds the id set from every mirror row (`store/repository.dart:3959`), but `deck()` skips locked (`:296`) and binned pages; prune at `:512-517` | prune only ids found on live, unlocked pages | `test/study_state_test.dart`: locked page A survives grading on B; same for a binned page | S-M |
| #73 eraser RangeError | `canvas/page_canvas.dart:1006` `s.t.sublist(i, j)` unguarded; import writes empty `t` | one local `cut()` helper for all four channels | ink with `t: []`, area erase, two strokes survive | S |
| #74 second finger draws | drawing finger never enters `_touches` (`page_canvas.dart:695`), so `touchShouldDraw` (`canvas/ink_ops.dart:133`) sees 0 touches; `_inkMove` ignores pointer ownership | track `_drawingTouch`; second touch cancels the wet stroke and starts a pinch; move/up ignore other pointers | desktop override, two `TestPointer`s: no wet stroke, scale changes | M |
| #79 failed image shifts later ones | `onenote/graph_pages.dart:1038` `removeWhere` compacts; `export/onenote_import.dart:986` keys by compacted index | delete the `removeWhere` (later code already skips missing bytes); same shape at `:1014`, owner to confirm | `test/graph_pages_test.dart`: `[A, null, C]` resolve to A, nothing, C | S |
| #83 cancelled events shown | no `STATUS` handling in `planner/ics.dart`; override VEVENT emitted at `:996-1002` | skip `STATUS:CANCELLED` in `_buildOccurrences` after the override check (hide; strike-through would be a UI decision) | `test/ics_test.dart` with the issue's feed | S |
| #85 recycle bin off-screen on phone | `ui/phone_shell.dart:338` anchors to the whole drawer; `sidebar.dart:2089` positions from it | give `_footButton` its own context via `Builder` (as `TabletRail` does at `:842`); optionally clamp | `test/phone_layout_test.dart`: panel rect inside screen | S |
| #86 lock left on the old workspace | `main.dart:77` claims at startup; `_moveWorkspace` (`:208-217`) never re-claims | mutable instance; after copy, dispose and `SingleInstance.claimAt(new)`; reuse the existing error | `test/single_instance_test.dart` | S-M, after #104 |
| #89 updater trusts one release for both file and hash | `update/app_update.dart:86-96`; `ui/update_dialog.dart:216-264` runs it silently | verify `SHA256SUMS.sig` (Ed25519, keys already in `packaging/signing/`, scheme in its README, never wired up) and require the installer's hash to be listed | `test/app_update_test.dart` with a test keypair | L; needs a dependency (owner) and a 7-language message |
| #90 stalled download hangs | `app_update.dart:270` `HttpClient()` without timeout; bare `await for` at `:281`; dialog unclosable while busy | connection timeout plus per-chunk `res.timeout(30 s)`, as `planner/calendar_fetch.dart:241` does | loopback server that stalls mid-body | S |
| #102 question and definition share an id | `study/flashcards.dart:68` id is `blockId:line` with no kind | one card per line (question wins, or owner's choice). A `:d` suffix breaks `remapCardStates` and the prune's `lastIndexOf(':')` parse | `test/study_test.dart`: unique ids; grading one leaves the other | S |
| #103 weekly rule shifts at DST | `planner/ics.dart:802` `_addDays` carries the hour; a week anchor in the spring-forward gap normalises to 03:30 and spreads (`:1062`, `:1166`) | anchor on dates; apply `dtstart`'s time once per occurrence; sibling `_wallClockEnd` (`:820`) | `test/ics_test.dart`; needs a deterministic zone or a test of the date helper | S-M |
| #109 backups pruned across notebooks | holder is `basename(sourceDir)` (`sync/backups.dart:122`, `:561`); `_prune` and `_backupDue` (`:119`) see every notebook's copies, so B can be judged "not due" | filter by `_notebookIdOf` (`:485`, already used by `deleteBackupsOf`) in both | `test/backup_store_test.dart` | S-M |
| #109 graph treats `floor(y)=x` as linear | `math/graph_plot.dart:494-504` samples only integers | add non-integer samples | `floor` and `round` fail; `2y+1=x` still solves | S |
| #109 PDF thumbnails at full scale | `editor/file_block_view.dart:433` no `cacheHeight` on 2x renders (`media/pdf_pages.dart:25`) | `cacheHeight: (160 * dpr).round()` | widget test on `ResizeImage` | S |
| #109 `.one` import drops repeated boxes | `rust/onote_core/src/onenote.rs:1041-1050` dedupes on content only | add rounded position to the key (accept some duplicates: fails safe). Needs a fixture notebook first; the dedupe exists for a reason | Rust unit test with two identical boxes | M; owner decision |
| #109 export clears an existing `.part` folder | `export/export_request.dart:421-430` deletes `<dest>.part` recursively | a staging name guaranteed new, never delete an existing one | marker file in `dest.part` survives | S |
| #109 move drops WAL content | `store/database.dart:322-329` `checkpointAndClose` swallows errors and the busy flag; `store/repository.dart:1310` copies the main file only | return success; abort or copy `-wal`/`-shm` on failure. Other callers at `:2391 :2411 :2448 :2471 :2745 :2783` not all read | a second connection holding a read transaction | M |

Also confirmed for the other clusters: #109 legacy blob path (`sync/op_log.dart` `_bareName` joins an
unchecked name; reject unless `^[0-9a-f]{64}$`), #109 hanging-indent pass is O(items × lines)
(`editor/live_markdown_controller.dart:1247`; sort once and binary-search), #80 and #98 (cluster 5,
below).

## Cluster 3: untrusted strings used as paths, and untrusted sizes

### Issues confirmed

- **#70 backup restore paths.** `sync/backups.dart:349-354` (`unpackBackup`) joins `blobs`/`media` names
  from `files.json` into both the source and destination path unchecked; `..` or an absolute name
  escapes both. `.cast<String>()` on a wrongly typed list also throws outside the try.
- **#78 and the #109 legacy blob path: one bug.** `sync/op_log.dart:107` `blobFileLegacy` joins
  `_bareName(hash)` with no check, and `blobFile` falls back to it. `sha256:../../../x` therefore reads
  any file through `Repository.getBlob` (`store/repository.dart:4106`), from rendering
  (`image_block_view:184`, `file_block_view:261/338`, `pdf_pages:121`, `block_clipboard:47`, context
  menus, study panel, tables) and from export, which writes it into the zip as `blobs/$h`
  (`export/export_request.dart:697`), so the file leaves the machine. Writes and deletes are not
  reachable (they require `sha256Hex(bytes) == hash`). Probe-only paths take the same unchecked string,
  including `blob.put` ops from other devices (`app_state.dart:2918-2931`, `sync_recorder.dart:555-630`).
- **#109 `.part` folder clear.** `export_request.dart:417-431` deletes any existing `<dest>.part` folder
  recursively before writing, and again on cancel and error. It may be someone else's data.
- **#99 declared table columns.** `rust/onote_core/src/onenote.rs:3548` reads a `u32` column count and
  pads every row to it (`:3615-3620`): about four billion strings per row, an allocation abort that
  `catch_unwind` (`:397`) cannot catch. Clamp the pad width and rows.
- **#81 `.onepkg` folder extent.** `onepkg.rs:114-119` clamps the folder to `MAX_SECTION_BYTES`
  (256 MiB); the right cap is the remaining total budget (`MAX_TOTAL_BYTES`), since sections are checked
  one by one later (`:136`).
- **#63** (token sent to any host) is in the standalone table above.

### Siblings found

- `sync/folder_bridge.dart:119` (possible): `p.join(logDir, 'ops', e.name)` with `e.name` from the
  Android folder listing, checked only for the `.oplog` suffix. Guard with `p.basename(e.name) == e.name`.
- Notebook file names from titles (`repository.dart:3158`, `:3173`): no traversal, but `CON`, `NUL` or
  `AUX` make invalid Windows names. `safeFilename` (`export/md_common.dart:28`) already handles that.
- Updater: `info.version` is the release's unvalidated `tag_name` (`update/app_update.dart:83`), joined
  into the installer file name (`ui/update_dialog.dart:224`). Restrict to `[0-9A-Za-z.+-]`.
- `git_sync.dart:~455`: `git clone url dir` with no `--`; a URL starting with `-` is read as an option.
- Rust count loops (likely, CPU hang): `onenote.rs:4531`, `4547`, `5031`, `5051` loop to a raw `u32`.
  Memory is bounded by `max_oids`; the loop is not. `prop_span` (`:5120`) could overflow on 32-bit only.
- Dart ink codec (possible): `ink/ink_codec.dart:485-569` allocates `Uint8List(n)` and `List.filled(n)`
  from varints in the blob. A real out-of-memory is not catchable; check `n` against bytes remaining.
- Zip bombs (possible): `export_request.dart:741` and `xlsx_import.dart:26` inflate whole archives with
  no size cap.
- Already safe, so not false alarms: device ids (they are directory entries), media names
  (`MediaStore.isValidName`, `media_store.dart:53`), the export folder writer `_at()`
  (`export_request.dart:345`), ids from `newId()`.

### Fix shape

1. `String? validBlobHash(String ref)` in `op_log.dart` (strip `sha256:`, lowercase, require
   `^[0-9a-f]{64}$`), replacing the three private `_hex64` copies (`op_log.dart:221`,
   `folder_bridge.dart:157`, `folder_publish.dart:80`). `OpLogStore`'s blob functions treat anything else as
   "no such blob". One choke point protects every caller.
2. `_blobsOf` in export keeps only valid hashes.
3. Leaf names from files (backups) pass `MediaStore.isValidName` or the whole restore returns null.
4. Notebook file names through `safeFilename`. The version string restricted. `--` before git URLs.
5. Rust: one `clamp_count(n, remaining_bytes)` for the four loops, the table pad clamp and the extent fix.

### Tests

Backups with `../../x`, an absolute name and a non-string entry return null and write nothing outside the
scratch folder; `readBlob`/`hasBlob` reject a traversal and never read a decoy beside `blobs/`; export
with `blob: '../../decoy'` has no such zip entry; a pre-existing `.part` with a sentinel survives; Rust
unit tests with `0xFFFF_FFFF` counts (make the size caps parameters so a test does not need 256 MiB).

## Cluster 5: lossy round-trips

The passthrough patterns to reuse already exist: `Block.unknownFields` and `Block.rawType`
(`model/models.dart:393`, `:410`), `PageProps.unknownFields` (`:243`), `Op.rawTag`, the merge-back
`{...live.content, ...next.toContent()}` (`editor/inline_atom_view.dart:312`), and serde
`#[serde(flatten)] rest` in Rust (`rust/onote_core/src/mirror.rs:38`). Copies go through
`Block.fromJson(b.toJson())`. `NoteTag` has no passthrough.

### Issues confirmed

- **#101 tags lose unknown kinds and fields, and it is wider than reported.** `TagKind.parse`
  (`tags.dart:50`) maps unknown kinds to `custom`; `fromJson` (`:151`) drops entries with no `line` and
  reads five keys; `toJson` (`:143`) writes only those; `writeInto` (`:297`) replaces the whole list.
  Every tag edit (`app_state.dart:5999`, `:6024`, `:6055-6086`) and, worse, **`NoteTag.rebase`
  (`tags.dart:238`), which runs whenever a keystroke changes the line count**, rewrites the list. Pressing
  Enter in a block with a newer build's tag kind destroys it. Unknown kinds all collapsing to `custom` also
  makes `_updateTag` (matching on line and kind) change two tags at once.
- **#72 saving merges ink strokes regardless of group.** `ink/ink_storage.dart:467` keys loose strokes by
  id prefix, so every UUID stroke shares the key `''`; `:474` merges any group of two or more; `_merge`
  (`:517`) builds from the first block, dropping the others' `groupId`, `access`, `frameId`, `rotation`,
  `placement`, `unknownFields` and other content keys. **Fix:** bucket by a metadata signature as well;
  merge only identical signatures; leave grouped UUID strokes alone.
- **#65 erasing deletes ink whose picture has not arrived.** `canvas/page_canvas.dart:1020-1022` removes
  every ink block with no strokes whenever any erase happened; a missing or undecodable blob gives an empty
  working list (`ink_storage.dart:337`, `:348`, `:384`). **Fix:** remove only blocks this erase emptied,
  and never one that still has an ink reference with strokes. The save path already protects this case
  (`ink_storage.dart:223-253`); only the cleanup breaks it.
- **#64 undo cannot bring back a deleted table's data.** `editor/live_markdown_engine.dart:148` prunes
  inline atom payloads into an in-memory morgue before `onChanged`, and the undo snapshot is taken after
  (`text_block_view.dart:385`). `_restore` (`app_state.dart:12644`) never recalls payloads. **Fix:** push
  undo before reconciling, and recall payloads in `_restore` (which also covers redo).
- **#80 and #98** are in the standalone table: Markdown export leaves `sha256:` links for pictures in text
  boxes; JSON Canvas export links images it never writes.
- **#109 `.one` import dedupe** is in the standalone table (needs a fixture and an owner decision).

### Siblings found

- **`duplicateBlock` (`app_state.dart:13777`, confirmed)** builds a fresh `Block` from six fields, dropping
  `rawType` (a newer block type is written back as `unknown`), `unknownFields`, `rotation`, `z`, `access`
  and `frameId`. Use the `fromJson(toJson)` route `pasteBlocks` and `duplicatePage` use.
- **`duplicatePage` (`:11936`, likely)** gives blocks new ids but does not relink graph and substitute
  `content['from']`; `_relinkGraphs` (`:9313`) is used only by paste. Copied graphs point at the source page.
- Code blocks exported with a hand-written three-backtick fence (`markdown_export.dart:95`,
  `open_export.dart:138`): code containing a fence breaks the export. Use `codeToMarkdown`
  (`md_common.dart:188`). See cluster 6.
- `markdownInline` (`md_common.dart:80`, likely) rewrites `{{#..}}` and `[[..]]` inside code spans and
  fences too, altering code on export.
- Device-local settings models (`Reminder`, `CardState`, `CalendarSubscription`, `EventAlertRules`,
  `MirrorTarget`, `ProtectionRecord`) drop unknown keys on rewrite; `CloudKind` unknown maps to `other`
  (`app_state.dart:3925`). Low: not note content.
- Safe: unknown block types, table atoms (one stale `colWidths` when all widths are cleared), undo
  snapshots, notebook move and merge (`notebook_move.dart:364`, the model of a safe copy), MCP
  `update_block`.

### Fix shape

A raw-preserving `NoteTag` (keep the raw map and raw kind; `toJson` is `{...raw, known fields}`; keep
unparseable entries as opaque items) with one `NoteTag.updateWhere(content, test, change)` that every
writer and `rebase` go through; signature-keyed ink merge; eraser cleanup limited to blocks it emptied;
undo before reconcile plus recall on restore; `duplicateBlock` through `toJson`; relink on page copy. Plus
one guard test that loads, edits and saves every model with a future key and kind and checks they survive.

### Tests

`tags_unknown_survive_test.dart` (a `deadline` tag survives a todo toggle and a `rebase`); ink grouping
survives `persistAll` then `workingAll`; two ink blocks, one with a missing blob, erase the other, the
first survives (extract the cleanup as a pure function, or a widget test with the desktop override);
delete a table reference, undo, payload is back; `duplicateBlock` keeps `rawType`; page copy relinks graphs.

Order: #65, #72, #101, #64 (independent; S to M each).

## Cluster 6: several hand-written markdown parsers

### Issues confirmed

- **#92** `markdown/md_table.dart:103` ends a table only at a blank line or a line with no pipe, so a
  following `## Notes | misc` becomes a row, and extra cells are cut (`:111-113`): source text lost on
  import. Stop at headings, quotes, fences, rules and list markers using the existing `mdHeadingRe`,
  `mdQuoteRe`, `mdDividerRe`.
- **#93** `md_blocks.dart:142-148` splits at fences before cards are recognised (`:117`, `:128`), so a card
  whose answer holds code is cut in three; `parseDetailsCard` (`md_cards.dart:71-124`) is not fence-aware.
  Recognise cards over the whole document first.
- **#94** `md_cards.dart:45-55` escaping is not reversible. Narrow fix: escape `&lt;/` as `&amp;lt;/` and
  reverse it first (a general `&amp;` change would re-import old exports differently).
- **#95** `md_to_html.dart:52-57` splits cells on every `|`, ignoring `\|`, which the writer
  (`md_common.dart:97`) produces. `md_table.dart:45` `splitRow` already does it right; use it.
- **#100** `card_upgrade.dart:85` toggles "in code" on any line starting with three backticks or tildes,
  then writes the result back and marks the page dirty (`app_state.dart:4314`): a silent write into code.
- **#91** `live_markdown_controller.dart:703` `_guardObjects` widens a deletion over an extra `!` when the
  character after a picture reference is also `!` (`:753-754`). If removing whole objects gives exactly the
  new text, return it unchanged.
- **#96** `code_runner.dart:280-282` table aliases can collide with positional names `t1`, `t2` (`:270`);
  same in `_mountedNames` (`:388-397`) and the JS path (`:430`). Skip aliases matching `^t\d+$`.
- **#82** `study/flashcards.dart:437-440` writes Anki fields unescaped under `#html:true` (`:445`).
- **#77** `math/math_parse.dart:231` `_peekCmd` reads past the end; callers at `:219 :251 :435 :473 :488
  :532 :574`. Return early at end, and wrap `parseLatex` (`:111`) to return "unsupported" on any throw.
- **#76** `_groupFrom`/`_groupEnd` (`math_parse.dart:604`) are parser-wide and leak between rows. **New
  trigger found:** `\frac{{123}}{a+2^3}` takes `a+2` as the base of `^3`. Make the marker row-scoped.

### The parsers found, and how they disagree

| Where | Fences | Notes |
|---|---|---|
| `md_blocks.dart:40-50` | CommonMark (indent, backtick or tilde, length, closer has no info) | best; accepts backticks in the info string |
| `md_cards.dart:39`, `:141-155` | same char and length | closer not checked for trailing text |
| `block_metrics.dart:47`, `:137` | toggles on any fence line | height estimate only |
| `card_upgrade.dart:85` | any char, any length, toggle | writes data (#100) |
| `md_render.dart:305` | backticks only, toggle | `~~~` not code; a ```` ```js ```` line inside closes it |
| `md_to_html.dart:65-69`, `:143` | backticks only | closes a longer fence at an inner ``` (clipboard HTML cut short) |
| `pdf_vector_export.dart:870-908` | backticks only, toggle | possible cut code in PDF |
| `wrap_selection.dart:50`, `:115` | counts backtick lines only | Enter-on-fence parity |
| `update/app_update.dart:190`, `:211` | backtick toggle | release notes, cosmetic |
| `markdown_export.dart:95`, `open_export.dart:138` | always write three backticks | duplicates `codeToMarkdown` |

Tables: `md_table.dart` (escape-aware) and `md_to_html.dart:51-117` (no escapes, different start and end
rules) disagree; `tableToMarkdown` flattens multi-line cells to a space (possibly lossy). Maths delimiters:
`md_syntax.dart:196-219`, `md_render.dart:47` (single-line `$$` only), `md_to_html.dart:76` (multi-line),
and the exporters write a multi-line form the renderer may not draw. Inline: `md_syntax.dart` is the one
grammar, but `md_to_html.dart:23-49` and `md_common.dart:157-172` have their own regexes. HTML escaping has
four copies (`md_to_html.dart:10`, `open_export.dart:229`, `onenote/graph_auth.dart:458`,
`onenote/mathml_latex.dart:59`) and the Anki export has none. Rust has no fence or table tokenizer to unify;
the spell checker feeds text to harper's own markdown parser (`rust/onote_text/src/lib.rs:260`), a known
divergence.

### Fix shape

One block lexer, promoted from `md_blocks.dart:40-50`: `openFence`, `closesFence`, `splitFences(lines)`
and `startsNewBlock(line)`, beside `md_syntax.dart`'s block regexes; `splitRow` and `parsePipeTable` stay
in `md_table.dart`. Move every row of the table above onto it; route the two code writers through
`codeToMarkdown`; make `markdownInline` and every in-place rewriter skip fenced regions; one `escapeHtml`
(or `dart:convert`'s `HtmlEscape`). The maths fixes stay local to `math_parse.dart`.

### Tests

`md_fence_lex_test.dart`: one table-driven corpus (nested fences, ``` inside `~~~`, longer outer fences,
unclosed fence, backticks in the info string) asserted against every call site. Plus one test per issue:
#92 heading after a table, #95 `a\|b`, #93 card with a fenced answer, #94 a literal `&lt;/details>` round
trip, #100, #96 header `T2`, #82, #77 (every prefix of a corpus parses without throwing), #76 including
the new trigger, #91 at the controller level.

Order: #77, #76, #96, #82, #95, #94 (S each) first; then the lexer (M); then #100, #92, #93 and the moves.

## Cluster 7: unbounded work on the UI thread

The pattern to copy: `offThread()` (`core/off_thread.dart`), already used by `repository._hashFiles`,
`sync_recorder._replayInIsolate` and `earlier_versions`.

- **#75** `math/evaluate.dart:846-863` `_choose`/`_permute` loop to `r` with no cap, synchronously from the
  equation editor, graphs (up to 4,000 samples) and substitution. Closed-form caps: `nPr` is infinite past
  k = 170; `nCr` uses `min(k, n-k)` and is infinite past about 1,100; break on infinity. No isolate needed.
- **#97** `math/math_linear_projection.dart` projects an exponent two to five times per level (`:52`,
  `:71`, `:82`, `:233`, `:248`), exponential in nesting. Project once and pass it down.
- **#109 hanging indent** `live_markdown_controller.dart:1247`, per keystroke in long lists. Sort once and
  binary-search; one prefix index for `_slice`.
- **#109 PDF thumbnails**: standalone table.
- Siblings: `Repository.sameBytes` (`repository.dart:1214`, confirmed) reads and hashes whole containers on
  the UI isolate during moves and copies (`:1238`, `:1317`, `:2753`, `:2905`); the folder bridge's
  periodic push reads the whole own log and hashes pictures on the UI isolate
  (`folder_bridge.dart:205`, `:229`, `:309`); `folder_publish.dart:193`, `:219` (one-off);
  `SyncRecorder.verifyPage` replays the whole log per call (check it is not on a hot path); large exports
  and PDF building (`export_request.dart:262-720`) hitch.
- Tests: `nCr(1e12, 1e11)` returns within 100 ms with a timeout (and `nCr(5,2) = 10`); a 12-deep exponent
  projection with a call counter, not a timing; the indent pass at 500 versus 2,000 items (widget test,
  desktop override).

Order: #75 and #97 (S each) first; `sameBytes` and bridge hashing to `offThread` (M); indent pass (M).

## Cluster 8: non-atomic and unsafe file writes

- **#71 (Android)** `MainActivity.kt:149-165` writes in place under the final name; an interruption leaves
  a truncated file, and the bridge and publisher skip by name (`folder_bridge.dart:228`,
  `folder_publish.dart:192`, `:218`), while readers reject it and retry every 30 s for ever (`:303-308`).
  **Fix:** compare sizes (`SafEntry.size` is already in the index) and re-send on mismatch, which also
  repairs damaged files. A temp name and `renameDocument` is optional: many providers cannot rename over a
  file, and a visible temp file replicates.
- **#88** `backups.dart:195` falls back to a plain copy of a WAL-mode container when `snapshotContainer`
  (`repository.dart:1044`) returns false; it is then checked against itself, promoted, and older copies are
  pruned. **Fix:** throw when a snapshot function exists and fails; plain copy only when there is none. Fix
  the stale comment at `mirrors.dart:148`.
- **#104** `core/single_instance.dart:74`, `:134-141`: one fixed request file and temp file for all
  launchers; one launcher's request is taken as another's acknowledgement and it exits. **Fix:** one
  request file per launcher (`.open-request-<pid>-<rand>`), acknowledged by its own removal; the holder
  handles every request file, oldest first.
- **#109 WAL move** and **`.part` clear**: standalone table and cluster 3.
- **No shared atomic-write helper.** Temp-plus-rename is hand-written at least six times: `op_log.dart:163`
  and `:391`, `folder_bridge.dart:162`, `repository.dart:886-908` (with `.bak`) and `:1703`,
  `single_instance.dart:134`, plus `backups._copyChecked`.
- Unprotected writes that matter: `api/mcp_connect.dart:279`, `:307`, `:356`, `:462` (likely) write another
  tool's config in place on every start; `sync/device_seq.dart:67` (a torn read is handled safely);
  `core/open_target.dart:165` (pointer file in the synced folder); `export_request.dart:387` deletes the
  destination before renaming the new file in; direct writes to user-chosen paths
  (`open_export.dart:37`, `:57`, `pdf_export.dart:78`, `save_picture.dart:84`, `file_block_view.dart:349`,
  `video_block_view.dart:279`, which also leaves a partial file on error). Safe: the `.part` folder
  exports, `files.json` in a `.partial` folder, the update download, `media_store.dart:84-115`.
- **Fix shape:** one `atomicWriteBytes` / `atomicWriteString` in `store/` (temp with a random suffix,
  flush, rename, clean up on error, optional backup copy), replacing the six copies and adopted at the
  sites above.
- **Tests:** a failing snapshot makes `backUp` throw and prune nothing; two simultaneous hand-offs both
  arrive; a truncated blob in the fake folder is replaced on push; the helper leaves the original intact on
  failure; `mcp_connect` against a temp home.

Order: #88 and the helper first, then #104, then #71's size check.

## Transports {#transports}

The part of the sync review marked "not covered": `git_sync`, `github_api`, `folder_publish`,
`folder_bridge`, `saf_folder`, `cloud_folders`, `notebook_scan`, `mirrors`, `backups`,
`earlier_versions`, `device_seq`, and blobs under several writers (ADR-0007). No P0 data loss was found in
these files; the P0 paths are in the diff and pull logic (sync review A to E). But three ways to lose,
duplicate or wedge were found, and none is detected today.

### P1

- **A. Seq reuse is caught only at open, and only one way round.** `device_identity.dart:85` forks the
  device id only when the log on disk is ahead of the remembered seq, at recorder open. Two cases slip
  through: a restored or cloned install that appends before the original's longer log arrives (its
  `devseq` file came with it), and **two processes on one workspace** (#86, #104), whose recorders each
  hold `_seq` and both append seq N+1 to one file. Receivers skip any `op.seq <= seen`
  (`sync_recorder.dart:831`) and compare nothing else, so the second writer's ops are skipped by every
  other device, for ever, silently. **Fix:** compare-and-append (remember the log's length and last seq
  after each append; stat before appending and fork if it moved) and an OS lock on the own log for the
  recorder's lifetime. That is also the server's contract: `append(ops, expectAfterSeq)`.
- **B. Conflict copies of logs (`X (1).oplog`) are read as devices.** `op_log.dart:420-428` `deviceIds`
  takes every `*.oplog`. A copy of the own log is re-ingested as foreign. Watermarks are **read** keyed by
  file name but **written** keyed by `op.device` (`app_state.dart:3228-3233`), so for a copy the watermark
  never advances: every pull re-reads, re-applies and rewrites its pages, and `pending` is never empty. A
  diverged copy carries colliding `(device, seq)` with different content, which `Materializer` does not
  dedupe and whose equal sort keys order arbitrarily, so replicas can diverge. The code already records
  cloud clients making `blobs/<hash> (1)` copies on the owner's Drive (`op_log.dart:75-91`); nothing handles
  log copies. **Fix:** accept only `^<id>\.oplog$` with a strict id pattern and report others; key every
  watermark by `op.device`; refuse a duplicate `(device, seq)` with different content.
- **C. Git: two devices announcing at once wedge sync permanently. Reproduced** in a scratch repo:
  `announceDevice` (`op_log.dart:397-407`) is a read-modify-write of `manifest.json`; two clones adding
  different entries give `CONFLICT`, `UU manifest.json` with markers, and a rejected push. `syncOnce`
  (`git_sync.dart:405-420`) returns the failure, and every later pull fails on unmerged paths. No recovery
  exists, and `git_sync_test.dart:158-191` never writes a manifest. **Fix:** stop writing `devices` into
  the shared manifest (`deviceIds()` is the real registry), or one file per device
  (`devices/<id>.json`, one writer each); a `.gitattributes` `merge=ours` and abort-and-retry as a backstop.
- **D. #63** (token to any host), **E. #71** (truncated blob never repaired; the own-log push at
  `folder_bridge.dart:206` truncates in place too, recoverable while the device lives) and **F. #109
  backups** (with the `_backupDue` sibling): see the standalone table and cluster 8. Better fix for F: put
  the notebook id in the backup holder's name.

### P2

- **The own writer makes seq gaps.** `_op` (`sync_recorder.dart:322-332`) increments `_seq` and `_lamport`
  when the op is built; `_commit` can then return early (`logIsAhead`) or `append` can throw after `onSeq`
  advanced. Readers tolerate gaps today; a contiguous-ack contract (server, and the gap check in the
  rework) cannot work until seq is allocated at append time or rolled back on failure.
- **A complete but corrupt line is dropped silently** (`op_log.dart:621-625`), and the offset and
  watermark move past it. A torn tail is safe; a garbled complete line is lost with no signal. Record and
  report seq gaps per device.
- **Byte offsets are trusted as identity of the prefix** (`op_log.dart:582`, `sync_recorder.dart:827`,
  `history_store.dart:196`). Only a shrunk file is noticed; a replaced, longer file is read from mid-line
  and that op is lost. Store the seq and Lamport of the last op consumed beside the offset and verify on
  resume; on mismatch, restart and flag a fork.
- **Folder push is whole-file and blind to equal length** (`folder_bridge.dart:196-208`): a remote of equal
  length and different content (two installs, one id) is overwritten; and it is O(log size) per push.
- **Git runs every 60 s** (`app_state.dart:1780-1783`): safe, not live.
- **Earlier versions refuse during collaboration** (`earlier_versions.dart:507-560`): `_compare` demands
  every container page equal a replay to "now", so it refuses whenever foreign ops are in the replay but not
  the container, which at a two-second cadence is almost always. Compare against what the container has
  folded (`opsAfter(..., through:)`).

### P3

Mirrors copy non-atomically (harmless; never a source). Backups snapshot logs and container at slightly
different moments (needs a test if a restored backup can return to the original shared folder).
`writeBlob` skips on name existence, so a half-synced file can shadow good pasted bytes until repaired.
`folder_watch.dart:85` matches the own device as a substring of the whole path; parse the file name.

### Blobs (ADR-0007) under several writers

Several devices writing one picture is safe (content names, temp then rename, bytes before the op). A
reference whose bytes have not arrived is handled by the held register (`app_state.dart:2912-2938`). Gap: the
check looks only at `blob.put` ops, so a hash referenced in page content with no `blob.put` (pasted from
another notebook, a crash between write and op) is covered by neither `proveBlobs` nor `missingBlobs()`.
Reachability must come from page content, as ADR-0007 says. Nothing deletes blobs yet (GC unbuilt). For the
server: with end-to-end encryption it cannot compute reachability, so retirement must be client-driven;
the folder-only repairs drop out; verification becomes "hash of the plaintext after decrypting";
`FolderBridge.want/_fetch/_queued/_retryAfter` (`folder_bridge.dart:263-311`) is already the on-demand
fetcher shape.

### What assumes files and offsets

`readAll()` at `sync_recorder.dart:199, 311, 1264`, `repository.dart:2146, 2672`,
`earlier_versions.dart:293`; offset ingesters at `sync_recorder.dart:829` and `history_store.dart:196`;
`deviceIds()` at `app_state.dart:4821, 11059`. The interface that replaces them, and the mapping of existing
code onto it, is D4 in the [sync core rework](../planning/sync-core-rework.md). The server plan's
"offsets recorded by the server" (server-plan.md:256, 317) should become `(device, seq)` with the offset as
a hint.

## Not checked by any part of this sweep

No test was run; every finding is by reading. Not covered: search and indexing (FTS, MCP search) for their
own fence handling; the live editor's list and quote parsing in full; about 100 of `AppState`'s async
methods (sync, backup, container move, import, MCP and git ones were not classified); dialogs in `lib/ui`
one by one; the Rust crates outside the property-set and table code; Android Kotlin outside `write`; the
xlsx, PDF and HTML importers beyond the points named; whether a global `_routeOnTop` gate would block a
non-modal route that should still take shortcuts; Windows reserved-name behaviour on a real file system.
