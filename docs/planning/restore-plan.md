# Backups and restore: the plan

Planning only. Nothing here is built. Wanted in this release (owner, 27 November
2026), after the wording sweep unless noted. The owner's requirements are in the
[backlog](backlog.md#the-sync-dialog-backups-and-restore).

Two things have to work:

1. Put a notebook, or part of it, back to an earlier point.
2. Bring back a notebook that no longer shows up at all.

## What there is today

Read from the code on 27 November, not tried.

| | |
|---|---|
| Restore screen | None. The recycle bin is the only way to get anything back |
| Change log | Every edit, with its time and the device that made it. Never shortened. Pictures are never deleted. Videos nothing uses can be removed after 30 days |
| Replaying the log | Exists (`rebuildContainerFromLog`), with checks that refuse when the log cannot reproduce the notebook. No screen calls it |
| Backups | Only if a folder was chosen. A full copy, at most once a minute while saving, the last ten kept (`_prune` in `mirrors.dart`). While someone works, the oldest is about ten minutes old |
| Backup cost | Every copy holds every picture and file, so the folder is about ten times the notebook, and a whole notebook is written each minute of work |
| Open from folder | Lists dated backups, then fails to open them |
| Putting back a deletion | `restoreDeletion` has had no screen since commit `5d14083` |

## Two sources, one restore

| What went wrong | Source |
|---|---|
| Something was deleted or changed by mistake | The change log. Any moment, with no backup needed |
| The notebook's folder is lost or damaged | A backup |
| The notebook left the list but its folder is fine | *Open from folder* and *Check notebooks*, as today |
| The working file is damaged but the folder is fine | Replay the log |

## The steps

### A. Space out the backups (built 27 November, not committed)

Owner, 27 November: the spread follows how often copies are taken ("if we are
taking a backup every say 6 hours, having one from 3 months ago is useless"),
more of them recent, "anything over a month is generally fairly useless", and
both how often and how many can be changed.

- Each backup row has two dropdowns. **How often**: every hour, 6 hours, day
  (the default), 2 days, week or 2 weeks. **How many**: 1, 2, 3, 5 (the
  default), 10 or 20. The defaults were every 2 days and 10 copies until the
  owner's 1 December change (below).
- A copy is taken on a save once the newest copy is at least that old. *Copy
  now* takes one whatever its age.
- **How far back**: four times how often × how many, at most a month, but never
  less than the copies end to end (fortnightly × 5 can't fit in a month).
- **Which go** (`backupsToRemove` in `mirrors.dart`), only while there are more
  than the number chosen:
  1. copies older than how far back, oldest first;
  2. then the copy whose removal leaves the smallest gap, measured as a ratio
     of ages, so the gaps widen evenly with age. Never the newest, and never the
     oldest (it sets how far back the copies reach).
- Nothing is removed while there are no more copies than chosen, so a notebook
  left alone for months keeps the copies from before the break until newer ones
  replace them.
- A copy is written under a `.partial` name and renamed when complete. Only
  then is anything older removed. A `.partial` left over a day is removed.
- Ages come from the dated folder names, so restarting the app does not take
  another copy at once. A folder dated in the future, or with a name Openote
  did not write, is never counted and never removed.
- Wording, in all seven languages: the tip is now **Dated copies, closer
  together for recent ones**, and *Backup · keeps 10* is now **Backup**, as the
  number is in the dropdown.
- Backups set up before this keep their number of copies and take the 2-day
  default.

A simulated year of use, copies taken 9 to 6 each day used. The ages are from
a model of the rule; `backup_spread_test.dart` runs the same year against the
real code and checks the counts, how far back, the newest kept and the
break:

| How often, how many, used | Copies kept, by age |
|---|---|
| 1 hour, 10, every day | now, 1, 2, 3, 4, 5, 6 and 8 hours, 1 day, 1⅓ days |
| 6 hours, 10, every day | now, 6 hours, 1 day, 1¼, 2, 3, 4, 5, 7 and 9 days |
| 1 day, 10, every day | now, 1, 2, 3, 5, 7, 9, 13, 21 and 29 days |
| 2 days, 10, every day | now, 2, 4, 6, 8, 10, 12, 16, 20 and 28 days |
| 2 days, 3, every day | now, 2 and 4 days |
| 6 hours, 10, then a 4-month break | now, 6 hours, and 8 copies from the week before the break |

Step C keeps the same rule. Step A stops the harm until then.

### What can be restored (owner, 27 November)

- **A page, a section or a group**, back to an earlier time. Not a whole
  notebook in place: a notebook goes to the recycle bin, and that is how it
  comes back.
- **All of it, or just one thing** (owner, 27 November: "by default it should
  do everything, but i want to be able to click on stuff to specifically
  restore just it"). **Restore all** is the main button. Every page or section
  that differs in a section or group, and every box that differs on a page,
  also has its own small **Restore**, as rows in the recycle bin do. One click
  restores that thing only, without asking; it then reads *Restored* with
  *Undo*, and the window stays open for the next. No ticks to untick. A box can
  also be restored from its right-click menu.
  - Possible because every box has its own identity in the history, so one
    box's past can be replayed without the rest of the page.
  - The smallest part is a box. Writing comes back as the whole text box, not a
    paragraph. A page's drawing is one box, so it comes back whole; single
    strokes can't be picked.
- **Shown like the recycle bin**: one row for a section, and one row for a page
  with its subpages, never a row for every page inside.

### Deleting, and what happens to backups (owner, 27 November)

- **Moved to the recycle bin**: nothing is lost. The notebook's backups stay,
  as it can still be restored.
- **Deleted permanently** (by hand, by *Empty*, or when its 30 days in the bin
  run out): gone, backups included. Earlier versions never show it again.
- **A notebook in a cloud folder** has two choices, as today:
  - *Remove from this device*: it stays in the cloud folder and on other
    devices. This device's backups of it stay too, and the question says where.
  - *Delete everywhere*: everything goes at once, the backups included.
- **No hidden copy is kept after deleting permanently.** A copy kept for 48
  hours would contradict *You can't undo this*, and no screen could show it.
  The recycle bin and two questions are the safety net.
- **Not yet true, and needs the compaction work:** the text of a page deleted
  permanently still sits inside the history files, on this device and the
  others, until the history is compacted. Openote never shows it, but it can
  be read from the files. The question in the bin should not claim more than
  that until compaction removes it.

### B. Earlier versions, restored as a copy (medium)

The safe half first. It never changes what is there now.

- **Earlier versions** on the menu of a page, section or group opens a window
  with a list of times on the left and the thing as it was on the right.
- From the history: replay each device's changes up to that moment, keeping each
  device's own order. Backups are used only when the history can't do it.
- **Restore as a copy** puts it beside the original, named with the date.
- **Refuse rather than guess.** If the history can't reproduce the thing as it
  is now, or holds changes from a newer Openote, say so and offer the backups
  that hold it.
- A video that has since been removed is named as missing, not silently dropped.
- **A notebook folder that is lost or damaged**: *Open from folder* on a backup
  folder lists its dated copies, and opens one as a new notebook. This also
  fixes *Open from folder* failing on a dated copy today.

### C. Backups that keep themselves (large)

The owner's requirements:

- A default folder that just works, outside the notebook and outside any cloud
  folder. More places can be added.
- How often and how many, and the spread, are step A's. Still to do: nothing
  changed means no copy (today a save is what triggers one), and a missed one is
  taken at the next start.
- Each picture and file stored once, shared by the backups, with the rest
  compressed.
- A shared file is removed only when no kept backup lists it. If any list can't
  be read, nothing is removed.
- Each backup is checked after it is written.

### D. Restore in place (medium)

- **Restore all**, or one thing at a time with its own **Restore**, from the
  same window.
- Written as ordinary edits, so it reaches other devices, the history is kept,
  and the way things are now stays in the list. Undo reverses it.
- Pages and sections added since go to the recycle bin. Boxes added since are
  deleted, and Undo brings them back. A page moved to another section since
  stays where it is and has no Restore.
- Only **Restore all** on a section or group asks first, as it changes several
  pages at once. Everything else restores straight away, with Undo.

### E. Backups leave with their notebook (small)

- Deleting a notebook permanently, or everywhere, also removes its dated copies
  from each backup folder it had. Only folders with names Openote wrote, under
  that notebook's own folder, are removed; anything else is left.
- The question says so, and names where they are.

### After the owner's look, 1 December

The owner found 250 MB of backups across their notebooks, 30 MB a copy for a
2 MB notebook, and no way to restore one. What was found and done:

- **The 30 MB was the Git history.** A notebook that ever had Git switched on
  keeps a `.git` folder, and `_writeCopy` compressed it into every dated copy,
  where it doesn't compress. Each copy is about 2 MB without it (notebook file
  0.5 MB, change log 1.7 MB). Backups now leave it out, and
  `dropGitFromBackups` removes it from existing copies once, in the
  background, 20 seconds after start (`AppState._dropGitFromBackups`). Only a
  `.git` directly inside a folder named as a date Openote wrote is removed; it
  is marked done only when every backup folder was reached.
- **Off until turned on, then 5 copies, once a day** (owner, 1 December:
  "backups should be off by default as most people wont want them, although
  they should be super easy to turn on and off"). One switch, **On this
  device**, under *Backups* in the notebook's *Files and space*; its two
  dropdowns and **Restore** sit under it. Turning it off keeps the copies
  already made, and **Restore** stays while there are any. Default backups
  were never in a release, so nobody is switched off: a notebook that has one
  keeps it. One still at the old ten copies every two days was never changed by
  anyone and moves to five a day (`isUntouchedOldDefault`); one someone changed
  keeps its numbers.
- **Restore** is on each backup row in the notebook's *Files and space*, when
  that backup has copies, and **Restore a backup** is in *Add notebook* (which
  notebook first, skipped when there is only one, and notebooks deleted for
  good are listed by their backups). Both open *Restore "name"*: one line,
  *It comes back as a new notebook. Nothing else changes.*, then each date with
  its own **Restore** (owner: "Open" read as if it would restore over the
  notebook). Before this it was only reachable by choosing the backup folder in
  *Open from folder*, which still works.
- **Compaction on close.** On the way out, any notebook opened this run whose
  file is at least 2 MB and a quarter empty space is compacted
  (`Repository.notebooksWorthCompacting`).
- Backups of a notebook in the recycle bin stay until it leaves the bin, so
  restoring it from the bin keeps them. That is as designed.
- Not done: storing unchanged change-log files once, like pictures. With the
  Git history gone a copy is about 2 MB, and the change log's own size is for
  the server work.

**Order: A (done), E, B, C, D.** E is small and stops backups of deleted
notebooks piling up. B gives a working restore soonest, and C and D build on it.

**Built, 27 and 28 November:** A, B, C, D and E. Where it lives:

- `sync/earlier_versions.dart`: the stretches of work, the comparison, the
  check that the history reproduces the notebook, and the plans. Off the UI
  thread.
- `AppState.applyRestore`, `undoRestore` and `restoreVersionAsCopy`: carrying
  a plan out through the ordinary save path.
- `ui/earlier_versions_dialog.dart` (the window and its states),
  `ui/version_page_view.dart` (a page as it was, with each box's *Restore* and
  the right-click *Copy* and *Restore box*), `ui/version_rows_view.dart` (the
  rows of a section or group), `l10n/version_words.dart` (when, in words) and
  `ui/backups_dialog.dart` (screen 8). The sidebar menu has *Earlier
  versions*.
- Deleting with backups: `AppState.purgeNotebook`, `purgeNotebookEverywhere`
  and `purgeExpiredTrash`, through `deleteBackupsOf` in `sync/backups.dart`.
- Tests: `earlier_versions_test.dart`, `version_page_view_test.dart`, `backup_store_test.dart`. Screenshots: `versions-page`,
  `versions-section`.
- Step C, in `sync/backups.dart` (which `mirrors.dart` exports): `_backUp` and `_writeCopy` (pictures and files
  into a shared `store/`, the rest compressed, each file read back and
  checked), `backupDue` (not before its time, and not when nothing changed),
  `_collectStore` (a stored file goes only when no copy lists it, never while a
  list can't be read, never within a day of being stored) and `unpackBackup`.
  The backup on this device is `AppState.setBackupOnThisDevice`, into
  `<workspace>/.backups`. The background tidy of old backups is off for the
  test suite (`test/flutter_test_config.dart`). A missed copy is taken when
  the notebook is next opened.

Differences from the board, and why:

- **Labels and outlines are ink, not amber and green.** The colour table
  (style guide §3.9) has no colour for "changed" or "removed", and says to ask
  before adding one. Solid ink is *Changed since*, dashed is *Removed since*,
  and the label always says which. The board is updated to match.
- **Backups don't appear in the list of times.** The history reaches back to
  when each page was made, so it is only offered when the history can't
  rebuild something (screen 6, "Couldn't rebuild").

## Screens

Drawn on the board, under *Restore*. All are proposals. Text in the screens
follows the writing rules (§11.3); the notes beside them explain the design and
are not app text.

| # | Screen | What is on it |
|---|---|---|
| 1 | **Menus** | *Earlier versions* on the sidebar menu of a page, a section and a group, above *Move to recycle bin*. In an earlier version, a box's right-click menu has *Copy* and *Restore box* |
| 2 | **Earlier versions of a page** | Left: times, newest first, under day headings (*Today*, *Yesterday*, then dates), each with the device it was made on. *Now* at the top. *Backups* at the foot, only when the history can't reach back. Right: the page as it was, read-only, with *Show changes*. Each box that differs has a label (*Changed since* or *Removed since*) with its own *Restore*. Foot: *Close*, *Restore as a copy*, *Restore all* |
| 3 | **Earlier versions of a section** | Same window. Right: a line such as *6 pages are different now*, then one row for each, with a label (*Changed since*, *Removed since*, *Added since*, *Moved since*) and its own *Restore* (none for *Moved since*). The arrow on a row shows that page as it was |
| 4 | **A group, and the question** | Rows are sections, each with *Restore*. The question, from *Restore all* only: *Restore “Semester 1” to 10 March, 5:25 pm?* with one line for each kind of change, and *You can undo this.* |
| 5 | **Done** | *Restored “Week 3” to yesterday, 3:00 pm.* with *Undo* |
| 6 | **States** | *Reading the history…*; *No earlier versions yet*; locked, with *Unlock*; *Couldn't rebuild this from its history*, with the backups that hold it |
| 7 | **Deleting** | The recycle bin with a notebook in it. *Delete “Biology” permanently?* and *Delete “Biology” everywhere?*, each naming its backups. *Remove “Biology” from this device?* saying its backups stay |
| 8 | **Open a backup** | *Open from folder* on a backup folder: its dated copies (*Tuesday 11 March, 6:00 pm*), each with *Open as a new notebook*. Opens as *Biology (11 March)* |

New names for the word list: **Earlier version** (a page, section or group as
it was at an earlier time), **Restore as a copy**, **Restore box**.

On a narrow window the list of times and the preview stack: the list first, and
choosing a time shows the preview with a back arrow.

## Several people at once (owner, 28 November: "we will have a bit of that with the class notebook")

How restore behaves when two devices edit the same notebook at once, as built:

- **A version is a change, not a place in a list.** Each one is named by its
  last change (Lamport clock, device, sequence), and the notebook *as of* it is
  every change that orders at or before it. A device that was offline and
  syncs late can add changes to a version that is already listed; that is what
  was true at that point in the shared order. Positions in the merged history
  shift whenever logs arrive, so they are never used.
- **One stretch for everyone working at once.** A stretch ends after half an
  hour with no changes, or once it has run an hour; another device joining
  does not end it. Each stretch lists every device that worked in it.
- **A restore is ordinary edits**, box by box. A classmate's edit to a
  different box survives it. An edit to the same box, made at the same moment,
  is decided as every edit is: the one later in the shared order wins. A page
  or section moved to the recycle bin by a restore stays there even if someone
  edits it meanwhile (delete wins), and can come back from the bin.
- **Undo refuses if anyone has changed the same things since.** It checks
  the restored rows or boxes against how the restore left them; if they
  differ, nothing is done and it says *Couldn't undo, as it has changed
  since*. Otherwise Undo would take a classmate's later edit away too.
- **The check before anything is offered** (the history reproduces what the
  notebook holds) waits for the other devices' changes to be read in. While a
  sync is half done it may refuse; trying again once it finishes works.

For the class notebook, still to decide with that design:

- **Who may restore what.** A student restoring a section would rewrite the
  teacher's pages in it. Restore should only offer what the person may edit,
  using the same rule the class notebook's permissions use.
- **Whose changes a version shows.** Devices are named today. In a class, a
  person's name is what matters, so the stretch should say whose work it was.
- **Busy notebooks.** With thirty people, an hour's stretch may hold a lot.
  Filtering the list to one person's work would help.

## Compacting the log, later

Not now (owner, 27 November: with the server work). It removes the history that B
and D read, so the two are settled together: whatever compaction keeps decides how
far back a restore can go. It is also what finally removes the text of things
deleted permanently. Read the
[rejected designs](v0.13-op-log-compaction-review.md) first.

## Testing

Copies of notebooks only. Each step needs tests for: a restore that matches the
notebook as it was, two devices editing around the chosen moment, a damaged or
half-written log or backup, a full disk, and removing old backups never taking a
file a kept one needs. Restoring one box must leave every other box untouched, and restoring one page every other page.
Step A also needs the simulated year above as a test, checking which copies
remain after each new one, that the newest is never removed, and that a copy
with an unreadable or future date is left alone.

## To decide

1. *You can't undo this* is true of what Openote shows, but the text of a page
   deleted permanently stays in the history files until compaction. Bring
   compaction forward, or leave it with the server work? Recommendation: leave
   it, and add removing it to the compaction plan.
