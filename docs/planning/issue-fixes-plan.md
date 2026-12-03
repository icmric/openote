# Issue fixes: noxy229's reports outside the sync core

> **Status:** planned, **not started**. Written 2026-12-03 on branch v1.0.4.
> **Evidence:** [issue sweep](../reviews/2026-12-issue-sweep.md). It has the cause of every issue at a
> file and line, the siblings found, and the test for each. This plan is the order and the rules; read the
> sweep section for a batch before starting it.
> **Not here:** sync data loss (#60, #61, #62, #66, #67, #69, and the in-place apply), which is the
> [sync core rework](sync-core-rework.md). Its "before S1" list is four small sync fixes that can go with
> batch 1 below.

## 1. The shape of the work

52 issues, eight root causes. Most fixes are small, and the value of the sweep is that each cluster is
fixed **once, by one helper or rule**, with its unreported siblings, instead of issue by issue. The
helpers that already exist are named in the sweep; use them, do not write a second one (CLAUDE.md: no
duplicate implementations).

## 2. Batches, in order

Each batch is one branch off the release branch, or one commit series, with its tests. Sizes: S under an
hour, M a few hours, L a day or more. Batches 1 and 2 first, because they lose data or leak files; the rest
in any order.

### Batch 1: data loss and file leaks (do first)

| Item | Issues | Size |
|---|---|---|
| Import resume must not delete the notebook it resumes into: an explicit `purgeStarter` parameter and an "owns the notebook" flag in the job | #58, #59 | S |
| One `validBlobHash` at the `OpLogStore` choke point; export keeps only valid hashes | #78, #109 legacy blob | S-M |
| Backup restore accepts only leaf names (`MediaStore.isValidName`) | #70 | S |
| A failed container snapshot fails the backup instead of copying a live WAL file | #88 | S |
| Backup prune and due-check per notebook (`_notebookIdOf`), or the id in the holder name | #109 backups | S-M |
| Eraser removes only ink blocks it emptied, never one whose picture has not arrived | #65 | S |
| Grading prunes card history only for live, unlocked pages; one card per line for question and definition | #68, #102 | S-M |
| Purge rechecks the item is still in the bin; one `_routeOnTop` gate in `_onKey` for every shortcut | #105, #106, #107 (root) | S |
| `.part` staging folder is always new; never delete one that exists | #109 `.part` | S |
| Container move checks the WAL checkpoint succeeded (or copies the sidecars) | #109 WAL | M |

### Batch 2: security

| Item | Issues | Size |
|---|---|---|
| Git credential helper scoped to `https://github.com`; `--` before clone URLs | #63 | S |
| Updater version string restricted to `[0-9A-Za-z.+-]`; download and connect timeouts | #90, cluster 3 sibling | S |
| Updater verifies `SHA256SUMS.sig` with the keys in `packaging/signing/` (scheme exists, never wired up) | #89 | L, **owner decision** on an Ed25519 dependency, and a new message in 7 languages |
| Rust: clamp declared table columns and the four raw `u32` loops; folder extent capped by the total budget | #99, #81 | S-M |
| Dart: ink codec and zip imports check sizes against bytes remaining before allocating | cluster 3 siblings | S |

### Batch 3: stale state across awaits (cluster 4)

The `openKey` / `stillOpen` helper on `AppState` (exact id comparison, the inline pattern at
`app_state.dart:10815` promoted), then: sidebar page rows keyed by id (#84), planner refresh by
`_calendarRevision` (#87), `mounted` checks in the OneNote dialog (#108), `runLinkFlow` liveness (#107),
file drop and pickers and paste (#109 drop and siblings), notebook switch flushes before changing
`notebookId` and `_flushSaveOnce` refuses while a page is loading, block menu looks blocks up by id, and
"Restore all" takes its undo baseline at apply time (#109). Size M overall; the notebook-switch ordering is
the most sensitive and gets the most tests.

### Batch 4: lossy round-trips (cluster 5)

Raw-preserving `NoteTag` with one `updateWhere` for every writer and `rebase` (#101, M); ink merge keyed by a
metadata signature (#72, S-M); undo pushed before atom reconcile, and payload recall on restore (#64, S-M);
`duplicateBlock` through `toJson`/`fromJson`, page copy relinks graphs (siblings, S); Markdown export
rewrites `sha256:` links to `assets/` and JSON Canvas writes its assets, sharing one helper (#80 then #98,
M; #98 needs an owner decision for Android). One guard test: every model survives load, edit, save with a
future key and a future kind.

### Batch 5: one markdown block lexer (cluster 6)

First the local fixes: #77, #76 (including the new `\frac{{123}}{a+2^3}` trigger), #96, #82, #95, #94, #91
(S each). Then promote the fence and block-start rules from `md_blocks.dart` into one lexer and move every
parser in the sweep's table onto it (M), then #100, #92, #93. One shared `escapeHtml`. A table-driven fence
corpus is run against every call site.

### Batch 6: UI-thread work (cluster 7)

#75 closed-form caps in `evaluate.dart` (S); #97 single-pass exponent projection (S); `sameBytes` and the
folder bridge's hashing through `offThread` (M); the hanging-indent pass (M); PDF thumbnail `cacheHeight`
(S).

### Batch 7: atomic writes (cluster 8)

One `atomicWriteBytes` / `atomicWriteString` in `store/`, replacing the six hand-written copies, then
adopted for MCP client configs, `device_seq`, `open_target` and user-chosen export paths (M). Per-launcher
request files for the single-instance hand-off (#104, S-M), then #86 re-claims the lock after a workspace
move (S-M). The #71 size check is in the sync rework's "before S1" list.

### Batch 8: the rest

#73 eraser `sublist` helper (S), #74 second finger becomes a pinch (M, desktop-override widget test),
#79 keep image indexes stable (S), #83 hide cancelled events (S), #85 recycle bin anchor on phone (S, UI
check), #103 weekly rule across daylight saving (S-M), #109 graph linearity samples (S), #109 `.one` repeated
boxes (M, **owner decision** and a fixture notebook first).

## 3. Rules for whoever builds this

- Read [CLAUDE.md](../../CLAUDE.md) and the sweep section for the batch first.
- **Every fix starts with a failing test**, proven to fail by reverting the fix
  (`docs/writing-tests.md`; widget tests default to Android here, so desktop behaviour needs
  `debugDefaultTargetPlatformOverride`). Tests use temp copies, never real notebooks or cloud folders.
- **UI changes** (#85, a Cancel button in #90 if added, any new message): style guide §3.9, §7a.2b, §11;
  every new string in all seven languages; run the guard tests named in CLAUDE.md and look at the
  screenshots.
- **Branch:** one feature branch per batch off the current release branch, merged into it. Never push to
  `master`; never a PR against `main`; push only when asked. No Co-Authored-By trailer (the owner's rule).
- **Progress:** one line per finished item in `docs/planning/issue-fixes-progress.md` (create it): issue,
  commit, test name. Close nothing on GitHub; the owner does.
- **If the sweep is wrong** about a cause, say so in the progress file and fix what the code actually does.

## 4. Questions for the owner

1. **#89:** which Ed25519 package (for example `cryptography` or `pinenacl`), and what the updater does
   for a release with no signature.
2. **#98:** on Android, a zip or a note when JSON Canvas export has pictures.
3. **#102:** when a line has both question and definition tags, which card wins (recommended: question).
4. **#109 `.one` dedupe:** accept some duplicated boxes to never drop one (recommended), after checking
   against a fixture.
5. **#83:** hide cancelled events (recommended) or show them struck through (UI work).
