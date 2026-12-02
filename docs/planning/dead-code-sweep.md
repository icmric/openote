# Dead-code sweep, 30 Nov 2026

The owner asked (28 Nov) for code, words and settings that nothing reaches to
be removed, along with the tests that only tested them. Done on branch
`dead-code-sweep`, cut from `canvas-selection-and-pan-6w5p0b` (the branch that
holds 64a989d and 5d14083).

How candidates were found: every ARB key against every identifier in `lib`
(outside `lib/l10n/gen`); every declared member with exactly one occurrence in
`lib` once comments were stripped; then `flutter analyze`, which has no
`unused_*` warnings left. Public members used only from `test` were looked at
one by one.

## Removed

| Name | File | Kind | Evidence | Decision |
|---|---|---|---|---|
| `makeCardAtCaret`, `blankOutSelection` | `state/app_state.dart` | methods | no caller since the Home card button went (64a989d; revive from `64a989d^`) | removed, with their tests |
| 7 `bar*` words (BlankOut, BlankOutNeedsSelection, DefinitionCard, MakeCardFromLine, NewCard, OpenStudyPanel, QuestionCard) and 4 card words (cardMakeEmptyLine, cardMade, cardTaggedQuestion, cardTaggedDefinition) | ARB x7 | words | no use in `lib` | removed from all seven languages |
| `restoreDeletion`, `_beforeDeletion`, `_restoreRemovedBlock`, `_restoreDeletedNode`, `_depthOf`, `pageAuthors` | `state/app_state.dart` | methods | no caller since 5d14083; the Earlier versions restore does not use them | removed, with two tests of the put-back |
| `NotableDeletion.isNode`, `.opKey`, `NotebookHistory.forget` | `model/history.dart` | members | no caller | removed |
| `VideoSweep.sources` | `store/media_gc.dart` | const | nothing read it; the list stays as a comment | removed |
| `openText`, `isOperand`, `blockSchemaFor`, `throttledFor`, `encodeSections`, `canUndoTree`, `isLocalFile`, `canComplete`, `dueCards`, `resetCard`, `unpushedCount`, `gitFor`, `kBulletChars`, `sqliteLibraryIsSelectable` (+ `platformSqliteLibraryIsSelectable`), `mirrorOkAt` (+ `_mirrorOkAt`, written, never read) | various | members | zero uses in `lib` and `test` | removed |
| `toggleTagsPanel`, `toggleTocPanel`, `toggleLinksPanel` | `state/app_state.dart` | methods | only listed in a test allow-list | removed |

## Unsure, kept

| Name | Why kept |
|---|---|
| `AppState.rebuildContainerFromLog`, `Repository.rebuildContainerFromLog`, `ContainerRebuild` | No screen calls it, but it reads every op log and rewrites the notebook's working file. It shares helpers and the interrupted-rebuild recovery (`_settleInterruptedRebuild`, which must stay for a notebook killed part-way by an older build) with code that stays, and its 926-line test also guards `openOnote` not inventing a notebook. Needs a machine where the SQLite tests run. Its words are plain English in code, not ARB keys. **Owner, 30 Nov: keep it for now**; look again with the change-log compaction work. |
| `isLegacyForm` (ink), `legacyCardCount` (card upgrade), `materialisedDeletedIds` (sync) | Readers of old formats or sync state. Harmless predicates, but they sit in the data paths the rule says to leave. |
| `importedTextPadding` | Zero constant, but several comments point at it to explain the OneNote import offset. |
| `recentDeletions`, `historyOf`, `historyTroubleFor` | Only tests call them, but those tests check the deletions index that pins media from being freed. |
| Test-only members: `pageStats`, `renumberOrderedLists`, `toggleCheckboxAt`, `freeVariables`, `substituteInto`, `openJsonCanvasOf`, `slideHeightOf`, `writeExportedMedia`, `altText`, `lockAll`, `clearAlerts`, `examPlanFor`, `kInsertItemsAndExtras`, `allPresent`, `holdsLock`, `isFollowingCaret`, `opsWritten`, `verifyPage`, `highestLamport`, `deleteNotebookEverywhere`, `livePosition`, `syncMissingBlobs`, `syncBackfillBlobs`, `awaitMirrorRun`, and all `debug*` / `*ForTest` hooks | Real functions with their own unit tests, or test seams. Removing them would mean deleting working tests, so left for the owner to decide. |
| `memory_fs.dart` members (`accessed`, `isDirectory`, `positionSync`, `writeFrom`...) | They mimic the `dart:io` surface; a missing one breaks the in-memory file system for the next caller. |
| Colour and spacing tokens (`ink50`, `ink100`, `ink900`, `brass100`, `x9`, `selectedStrong`, `borderOnTint`, `railWidth`) | Part of named scales in the style guide. |
| Settings keys | Every written key is read. Five are read but no longer written, on purpose: `templates` (keeps a saved template's videos from being freed), `reviewPanelW` and `reviewSheetShare` (old-name fallbacks that carry a saved width across), and `penProximity` (read to discard an old value); `appearanceLight` and `appearanceDark` are written through one ternary. |

## Not done

The SQLite tests are skipped on the machine this was run on (`sqlite
unavailable`), so tests that need it (including `container_rebuild_test`,
`simplified_history_test`, `card_writing_tools_test`) were only compiled and
analysed here, not run. The full suite should be run where SQLite loads.
