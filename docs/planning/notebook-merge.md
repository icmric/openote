# Merging notebooks (v1.0.3)

The owner, 30 November: *"I know several people who create a new notebook for every subject, and
after a while … there is no way to easily sort it out."* And for the OneNote import: tick several
notebooks in the list rather than one at a time, then bring them in as separate notebooks or merged
into one. **The screens are to be agreed with the owner before anything is built.** This page is
the plan to agree them from. Backlog row: [Merge notebooks](backlog.md#raised-on-28-november-owner).

## What it is, in one line

Take every section and group out of one or more notebooks and put them into another, each old
notebook arriving as **one group named after it**. Nothing is lost, the old notebooks' pages wait
in their recycle bins, and one Ctrl+Z puts it all back.

## Most of it is already built

Dragging a section or group to another notebook (stage 2 of [several-notebooks.md](several-notebooks.md),
built 25 November) is a merge of one section. `moveNodeToNotebook` in `export/notebook_move.dart`
already:

- reads every page, picture, drawing, video and file first, and stops before writing anything if one
  cannot be read;
- writes the copy in one transaction, reads it back from the other notebook's own file, and takes it
  back out if it does not match;
- only then sends the original to **its own** notebook's recycle bin (thirty days);
- **keeps ids**, so flashcard progress (held by card id), passcodes (held by node id in
  `workspace.json`) and links between pages that moved together all keep working;
- refuses, in words, a read-only notebook, an id that is already there, or something unreadable;
- pushes an undo step (`pushMoveUndo`) that brings the original back and bins the copy.

A merge is that, run over every top-level section and group of the old notebook, into a new group.
What is new is the orchestration, one undo step for the lot, a check of the whole merge before any
of it starts, and the screens.

## Decision 1: move, not copy *(settled, owner, 1 Dec)*

> *"Yes move them, dont copy and then result with the combined one and all the individual
> notebooks."* So the emptied old notebooks do not stay behind either: once its sections have
> arrived, each old notebook goes to the recycle bin as part of the merge (thirty days), and the
> one Ctrl+Z brings the notebooks back with their sections. The paragraphs below are the reasoning
> as first written; the last of them is superseded.

The backlog proposed leaving the old notebook untouched and offering to remove it afterwards. **That
is not safe with kept ids.** Two notebooks holding the same section and page ids confuses everything
that finds a thing by id across notebooks (`notebookOfNode` returns whichever it meets first), so
a later drag, an undo or a link could act on the wrong copy. Minting fresh ids avoids that but loses
every flashcard's schedule and every passcode, unless both are remapped, which is new code in two
risky places.

So: **move**, exactly as a section drag does. The old pages sit in the old notebook's recycle bin for
thirty days, which is a stronger safety net than a kept notebook (it survives the person tidying up),
and Ctrl+Z undoes the whole merge. The old notebook is left **empty, not deleted**, and the
last screen offers *Remove the empty notebook* (never automatic; see Decision 4).

## Decision 2: each old notebook arrives as one group *(settled, owner, 1 Dec: "people can then super easily from there rearrange stuff if they want")*

Named after the old notebook, keeping its colour if it has one, placed last in the target.
**Alternative:** loose sections at the end. The group is better for the "one notebook per subject"
case (*School ▸ Biology ▸ its sections*), and keeps two sections with the same name apart.

- A **choice in the dialog** (*Each as a group* / *As loose sections*) costs one row. Recommend
  offering it, group first.
- **There is no "Ungroup" for a group in the sidebar today** (only for drawings), so loose
  sections chosen later means dragging them out one by one. Worth adding *Ungroup* to a group's
  menu at the same time (small: reparent its children to its parent, then delete the empty group).
- Groups can nest, so an old notebook that already had groups arrives as a group of groups. No
  depth limit is hit.
- Loose sections with a name already in the target get *(2)*. Sections are never merged page by page.

## Decision 3: where it lives *(recommend all three entry points below)*

| Where | What it does | Why |
|---|---|---|
| **Sidebar: right-click a notebook ▸ Merge into another notebook** | Opens the merge dialog with this notebook ticked as a source | Where people already go to change a notebook. Sits beside *Export*. |
| **Notebooks screen: the details of the chosen notebook** | The same, from a quiet *Merge into another notebook* row | The screen that manages notebooks should be able to do this. It is also the one place that lists every notebook, including hidden ones |
| **OneNote import: tick several** | *Separate notebooks* or *One notebook* (see below) | The owner's ask, and the moment most of these notebooks arrive |

**Not** a drag of one notebook onto another. That drag already reorders notebooks, and dropping
slightly wrong would merge two whole notebooks by accident. A merge is rare and large, so it should
be deliberate.

## The dialog *(the part to sketch on the board and agree)*

One dialog, two steps, sized like the export dialog.

**Step 1: what goes where.**

- **Bring in:** a list of the other notebooks with tick boxes, the one it was opened from already
  ticked. Each row shows its size (*12 pages, 40 MB*). Notebooks that cannot take part are shown
  greyed with the reason, not hidden (see "When it is not offered").
- **Into:** a drop-down of the notebooks not ticked, plus **A new notebook** (with a name field,
  empty until typed, *Create* disabled until it has a name).
- **Arrange:** *Each as a group* (default) / *As loose sections*.
- One sentence of state under it, only when it applies: *"Biology is in a cloud folder. Its sections
  will leave it on your other devices too."* or *"Everyone who shares School will see these
  sections."*
- Buttons: **Merge** (primary), Cancel.

**Step 2: working, then done.**

- A bar (*Biology, 3 of 5 sections*). Cancel is allowed between sections. Each section is all or
  nothing, so cancelling leaves some sections moved and the rest where they were, and the summary
  says which.
- Done: *"Merged Biology and Chemistry into School. The old notebooks are in the recycle bin for 30
  days."* **Open School** is the primary button. The emptied notebooks went to the recycle bin as
  part of the merge (Decision 1). The dialog says so **before** Merge is pressed, so it is never a
  surprise. A notebook in a cloud folder goes to the bin on this device only; its sections have
  already left it everywhere, so the other devices see it empty and can remove it themselves.

The word **Merge** is not in the word list (§11.2). Add it first: *Merge: put one notebook's
sections into another. Not combine, join.* No "…" on menus (§11.3), so the menu item is *Merge
into another notebook*.

## When it is not offered, and when it stops *(fail safe)*

| Situation | What happens |
|---|---|
| Only one notebook | The menu item is not shown |
| A notebook is shown read-only (written by a newer Openote) | Greyed in the list, with the reason. It cannot be a source or the target |
| An OneNote import into it has not finished (`UnfinishedImport`) | Greyed: *"Finish bringing it in from OneNote first."* Otherwise *Continue* would write into an emptied notebook |
| A picture, video or file cannot be read | Checked for **every** source before anything moves; the merge does not start and names the section |
| Not enough space on the device | Checked first (`free_space.dart`) against the size of what moves |
| The target is in a cloud folder | Allowed. The sentence above warns that it will upload, with the size |
| A source is in a cloud folder or a git notebook | Allowed, with the sentence above. The other devices see a delete in one notebook and an add in the other, which is what stage 2 already does |
| A locked section | Moves locked. Its passcode is kept by id, and the merge never shows its pages, so no unlock is asked for |
| The open page has unsaved typing | Saved first (`flushSave`), as a section move does |
| The person closes Openote mid-merge | Each section is one transaction. Whatever finished stays merged and the rest stay where they were. Nothing is half-moved |

**What does not come across**, said in the done screen's Advanced fold rather than in the main
text: each page's earlier versions stay with the old notebook's history (the moved page starts a
fresh history in the new one). This is the same as a section drag today. The old notebook's own
recycle bin stays with it, which is a reason to *offer* removal rather than do it.

## The OneNote import: tick several

Today the list in `ui/onenote_cloud_dialog.dart` imports the notebook you tap. Change it to:

- **Tick boxes** on each row, and a *Select all* when there are more than three.
- Under the list, once two or more are ticked: **Separate notebooks** / **One notebook** (radio, separate
  first, because it is what one tick means today). *One notebook* shows a name field, filled
  with nothing (*Name the new notebook*).
- **Import** (primary).
- One ticked row behaves exactly as today.

What changes underneath:

- **One at a time, never in parallel.** OneNote throttles by request count and a large notebook is
  already asked to slow down. The progress card says *Notebook 2 of 4: Biology*, then the existing
  section and page bar.
- *One notebook* creates one notebook and writes each OneNote notebook into a **group named after
  it**. `AppStateImportSink` needs a parent group to write under (today it writes sections at the top).
- **The unfinished-import record has to change.** It is kept one per Openote notebook
  (`recordUnfinishedImport(nb, …)`), so two OneNote notebooks stopping partway into the same
  merged notebook would overwrite each other's record, and *Continue* would then finish only one.
  Key it by Openote notebook **and** OneNote notebook, and read the old single-record form when
  loading. This is the riskiest change in the plan: it is the code that stops a half-import from
  being forgotten.
- **The file route (.onepkg)** gets the same choice if the file picker returns several files. It is
  smaller (no throttling, no resume), so it comes second.
- **Into an existing notebook** at import time is left out. Import into new notebooks, then use the
  merge if wanted. This keeps the import's failure cases where they are.

## Undo

One step for the whole merge: a list of the existing `swapNode` entries, applied in reverse, plus
removing the group(s) the merge made and bringing the old notebooks back from the bin. Redo does it again. Kept across notebook switches as a
notebook delete is. An edit made to a moved page afterwards stays in the recycle bin on undo, as
for a section drag today.

## Size and build order

| Step | What | Size |
|---|---|---|
| 1 | Word list, guide entry, board sketch of the dialog and the import list. **Owner agrees the look** | S |
| 2 | `mergeNotebooks()` beside `moveNodeToNotebook`: a check of every source first, a group per source, one undo step, cancel between sections, a summary of what moved | M |
| 3 | The dialog, the sidebar menu item, the Notebooks screen row, the emptied notebooks to the bin | M |
| 4 | *Ungroup* on a group's menu | S |
| 5 | OneNote import: tick boxes, queue, *One notebook* into groups, the unfinished-import key change | M |
| 6 | .onepkg multi-file, same choice | S |
| 7 | Seven languages, guard tests, screenshots, board marked as built | S |

Steps 2 to 4 stand alone and are what the "one notebook per subject" person needs. Step 5 is the
import half. **If the freeze comes first, cut 6, then 5.**

## Tests (on copies only)

- Two and three notebooks into one existing notebook, and into a new one. Every page, picture,
  drawing, video and file arrives, and the groups are named and ordered.
- A missing picture in the third source stops the merge **before the first source moves**.
- Flashcard progress, a passcode, and a link between two moved pages all survive.
- One Ctrl+Z brings every old notebook back from the bin with its sections. Redo merges again.
- Read-only and unfinished-import notebooks are refused with their reasons.
- Cancel after the second section: two moved, the rest untouched, and the summary says so.
- Import: two OneNote notebooks into one, the second stops partway, *Continue* finishes it and
  does not lose the first one's record.

## Settled (owner, 1 December)

1. **Move.** No copies, and no emptied notebooks left behind: each old notebook goes to the recycle
   bin once its sections have arrived. A notebook a cancelled merge only partly emptied stays where
   it is, with what is left in it.
2. **Each old notebook as a group**, by default. *As loose sections* stays as the other choice.
3. **The OneNote import can merge, but does not have to:** several ticked notebooks come in as
   separate notebooks unless *One notebook* is chosen, which then asks for the name.
4. Taken as agreed with the screens: the three entry points (no drag), the word *Merge*, and merged
   import only into a new notebook. **Next:** the board (*Merging notebooks*), then the build.

## Built (1 December)

- **The merge** (`export/notebook_merge.dart`, `mergeNotebooks`): every chosen notebook is read first (every picture, drawing, video and file) and the room on the device checked (64 MB plus the size of what moves, and a tenth again; *could not measure* is *no*, as `FreeSpace` requires), so a problem anywhere means nothing moved. Then each notebook's top-level sections and groups move in order through `moveNodeToNotebook` (now able to put a group into a group, to rename on arrival for *(2)*, and to leave the undo to its caller), under a group named after the notebook unless *As loose sections* was chosen. An emptied notebook goes to the recycle bin; a part-emptied one stays. A new notebook's starter section goes once something has arrived, and a new notebook nothing arrived in goes again. **One undo step** (`AppState.pushMergeUndo`, kept across notebook switches): the old notebooks back from the bin, every section back home, the groups and the made notebook gone; redo merges again. Tests: `notebook_merge_test.dart` (7).
- **The dialog** (`ui/merge_dialog.dart`), as on the board: from the sidebar (*Merge into another notebook*, only with two notebooks or more) and from a notebook's details (*Merge*). Tests: `merge_dialog_test.dart` (4). Screenshot: `dialog_merge_*.png`.
- **The OneNote list takes several** (`ui/onenote_cloud_dialog.dart`): tick boxes, *Select all* / *Clear* above more than three, and with two or more ticked *Separate notebooks* (the default) or *One notebook* with its name. Import is the primary button; one ticked behaves as before. Tests in `onenote_dialog_test.dart` (3 more). Screenshot: `dialog_onenote-several_*.png`.
- **The queue** (`export/onenote_queue.dart`): one notebook at a time, the card saying *Notebook 2 of 3: History*. **Changed from the plan above:** *One notebook* imports each as its own notebook and then runs the merge, rather than writing all of them into one. Writing straight in would have needed the importer changed where it clears a new notebook's starter section (it removes every section that was there before it began, which would wipe the first notebook's sections on the second), and the unfinished-import record re-keyed. This way neither changes. A notebook that does not finish (stopped, failed, or with a page still owed) stops the queue, and nothing is merged; a notice says so. Tests: `onenote_queue_test.dart` (3).
- **New token:** the warning colour (`context.surfaces.warning`, style guide §3.5), first used for the cloud-folder sentence.
- **Shared:** the choice card (`ui/choice_card.dart`), now used by Export too.
- **Not built, and why:** several `.onepkg` files at once (the cut line's first item; the file route is used far less) and *Ungroup* on a group's menu (the owner: groups can be rearranged easily as they are). Both are on the backlog.
- **Note for the bin:** after a merged OneNote import, the separate notebooks it came through are in the recycle bin with their pages for 30 days, so a large import takes its space twice until then.

## After the owner's first try (1 December)

- **A merge refused over a picture that never existed.** The owner's edge-case page *Old flashcards: every edge case* holds a text box with `![a picture](sha256:000…)`: a picture written into the text whose bytes never existed. Not the flashcards. Removing the picture boxes could not help, because it is inside a text box. Since there are no bytes anywhere to lose, refusing protected nothing. **Now** a picture with no file and no copy in the notebook file, in a notebook that is not in a cloud or shared folder, moves as the words naming it, and the notice says how many were already missing (`AppState.pictureGoneForGood`, used by the merge and by dragging a section to another notebook). A file that is there but cannot be read, or any missing picture in a cloud or shared folder (it may still be arriving from another device), still stops it. Checked against a copy of the owner's notebook: it merges, with one picture counted as already missing.
- **Overflow stripes during a merge.** Deleting the open notebook put it in the recycle bin before switching away from it; a frame drawn in between asked a notebook no longer listed for its flashcard counts, its tags and its recycle bin, each threw, and the error boxes overflowed. `deleteNotebook` now switches first, and a merge switches to the merged notebook. `merge_window_steady_test` runs a whole merge in the full window and fails on any error. The same gap was there when deleting the open notebook from the sidebar.
- **No screen after a merge** (owner: "just make that progress popup disapear, open the now merged notebook, and have a little notification"): the bar closes, the merged notebook opens, and *Merged into …* appears with **Undo** (which undoes only the merge, and only while it is the last thing done). The dialog stays only when nothing moved.

## After the owner's second try (1 December)

- **Groups vanished after a merge.** Each old notebook's own groups were put inside the group named after it, and the sidebar shows one level of groups, so they were in the file and on no screen (undo brought them back). Every check had passed because the checks looked at the file. **Now** (the owner's call): each old notebook's group holds its loose sections, and its own groups follow straight after it at the top, then the next notebook. A notebook with only groups gets no empty group. `moveNodeToNotebook` never puts a group inside a group again.
- **The check that missed it is fixed at the root**: `model/tree_shape.dart` (`hiddenInSidebar`) says what the sidebar cannot show. The merge refuses before anything moves if a chosen notebook already has hidden parts (naming it), and after moving it checks that everything that arrived can be seen, taking the whole merge back if not. Tests: `notebook_merge_test` (group order, a notebook of only groups, the take-back), `tree_shape_test`.
- **Alongside, in the sidebar** (owner, same message): *New section* and *New group* on a section's and a group's right-click menu, made where the click was (below that section, in that group, or below that group); a new section opens with its name ready to type, as a new group did; *Sort by name* and *Sort by last edit* moved from the section menu to a page's menu and the empty page list; groups can be dragged above or below each other. Test: `section_create_here_test` (whole window, mouse, the name typed through the keyboard). Board: *Right-click menus*.

## After the owner's third try (1 December)

- **"Couldn't be moved" on a group with a drawing.** Two faults, both found by running the merge on copies of the owner's own notebooks (Testing! into Cool stuff):
  - **Every stroke of a loose drawing arrived twice.** A page read for working has each loose stroke as its own block, each still naming the whole drawing; the move wrote those straight to disk, and each opened as the whole drawing again. The import already saves through `InkStorage.persistAll`; the move did not. It does now. The check at the end of the move (box count) is what caught it, and refused, so nothing was ever saved doubled. The check now compares the boxes by id and the strokes by count, in the form both sides are read in (`sameContent`).
  - **Merging again after an undo.** Undo leaves the copies in the target's recycle bin under the same ids; a second move wrote over rows still marked deleted, found nothing, and stopped. Now a copy in the bin that holds nothing the arriving version lacks (usually an older subset) is cleared first; one with boxes of its own, or a box that differs (videos and files compared by their bytes, not their stored names), stops the move, so changes made to the copy are never overwritten (`binnedCopyHoldsChanges`). The merge checks this for every page before anything moves.
- **Ctrl+Z after moving a group (and a section or page) within a notebook.** Reordering pushed a snapshot of the open page, which knows nothing about order, and Move up / Move down pushed nothing. One step now records where the moved thing and its neighbours were and went (`_kPlaces` in `AppState`), for dragging, Move up and down, dropping at the end of a list, and moving into a group.
- Tests: `move_between_notebooks_test` (a drawing of separate strokes arrives once), `notebook_merge_test` (merge, undo, merge again; a changed copy in the bin stops it first), `section_create_here_test` (Ctrl+Z and Ctrl+Shift+Z after a group drag; Move down undone).

