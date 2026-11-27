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

- Each backup row has two dropdowns. **How often**: every hour, 6 hours, day,
  2 days (the default), week or 2 weeks. **How many**: 1, 2, 3, 5, 10 (the
  default) or 20.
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
- **A notebook's backups stay while it is in the recycle bin.** When it is
  deleted permanently (by hand, by *Empty*, or when its days in the bin run
  out), its backups go with it.
- A section or group is shown the way the recycle bin shows things: one row for
  the section, not a row for every page in it.

### B. Earlier versions, restored as a copy (medium)

The safe half first. It never changes what is there now.

- **Earlier versions** on the menu of a page, section or group opens a window
  with a list of times on the left and the thing as it was on the right.
- From the history: replay each device's changes up to that moment, keeping each
  device's own order. Backups are used only when the history cannot do it.
- **Restore as a copy** puts it beside the original, named with the date.
- **Refuse rather than guess.** If the history cannot reproduce the thing as it
  is now, or holds changes from a newer Openote, say so and offer the backup
  copies that hold it.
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
- A shared file is removed only when no kept backup lists it. If any list cannot
  be read, nothing is removed.
- Each backup is checked after it is written.

### D. Restore in place (medium)

- A page, section or group back to the chosen time, from the same window
  (**Restore**, beside *Restore as a copy*).
- Written as ordinary edits, so it reaches other devices, the history is kept,
  and the way things are now stays in the list as a version. Undo reverses it.
- Pages and sections made since go to the recycle bin, not away. One moved to
  another section since stays where it is.
- A page restores without asking (Undo is on the notice). A section or group
  asks first, because it changes several pages at once.

### E. Backups leave with their notebook (small)

- Deleting a notebook permanently also removes its dated copies from each
  backup folder it had. Only folders with names Openote wrote, under that
  notebook's own folder, are removed; anything else is left.
- The confirmation says so, and names where they are.

**Order: A (done), E, B, C, D.** E is small and stops backups of deleted
notebooks piling up. B gives a working restore soonest, and C and D build on it.

## Screens

Designed on the board, under *Restore: earlier versions*. All are proposals.

| # | Screen | What is on it |
|---|---|---|
| 1 | **Menus** | *Earlier versions* on the sidebar menu of a page, a section and a group, above *Move to recycle bin*. Also on a notebook's menu, where it lists only what was removed from the notebook (see 4) |
| 2 | **Earlier versions of a page** | A window. Left: times, newest first, under day headings (*Today*, *Yesterday*, then dates). Each is one stretch of work: its time, the device it was made on, and *Backup* if it came from one. The top row is *Now*. Right: the page as it was, read-only, with a *Show changes* switch that outlines boxes that differ from now. Foot: *Restore as a copy* (Standard), *Restore* (Primary), *Close* |
| 3 | **Earlier versions of a section or group** | Same window. Right: what differs from now, one row per page (a page with its subpages is one row) or per section, like the recycle bin: icon, title, and a line such as *Changed since*, *Not here now*, *New since: goes to the recycle bin*, *Moved to Week notes since: stays there*. Clicking a page row shows that page as it was, with a back arrow. Above the rows: a one-line count |
| 4 | **Removed from this notebook** | From the notebook's menu. The same list as 3, of sections, groups and pages removed from the notebook at any time and no longer in the recycle bin, newest first. Each row: *Restore* (puts it back where it was, or at the end if that place is gone) |
| 5 | **Confirm** (section or group) | *Restore Week notes to 2:15 pm, 12 March?* with what will happen in counts, and *You can undo this.* Buttons: *Cancel* (Quiet), *Restore* (Primary) |
| 6 | **Done** | A notice: *Restored Week 3 to 2:15 pm, 12 March.* with *Undo* |
| 7 | **States in the window** | Reading the history (a spinner where the list goes); nothing earlier (*No earlier versions yet.*); locked (*Unlock this page to see its earlier versions.* and *Unlock*); can't rebuild (*Openote couldn't rebuild this from its history.* then the backup copies that hold it, each with *Restore as a copy*) |
| 8 | **Delete a notebook permanently** | The existing confirmation, plus *Its 7 backup copies in D:\Backups go too.* |
| 9 | **Open a backup** | *Open from folder* on a backup folder: the notebook's name, and its dated copies in plain words (*Tuesday 12 March, 2:15 pm*), each with *Open as a new notebook*. A copy opens as *Biology (12 March)* |

Wording follows the word list. New names to add to it: **Earlier version** (a
page, section or group as it was at an earlier time), and **Restore as a copy**.

On a narrow window the list of times and the preview stack: the list first, and
choosing a time shows the preview with a back arrow.

## Compacting the log, later

Not now (owner, 27 November: with the server work). It removes the history that B
and D read, so the two are settled together: whatever compaction keeps decides how
far back a restore can go. Read the
[rejected designs](v0.13-op-log-compaction-review.md) first.

## Testing

Copies of notebooks only. Each step needs tests for: a restore that matches the
notebook as it was, two devices editing around the chosen moment, a damaged or
half-written log or backup, a full disk, and removing old backups never taking a
file a kept one needs. Step A also needs the simulated year above as a test,
checking which copies remain after each new one, that the newest is never
removed, and that a copy with an unreadable or future date is left alone.

## To decide

1. **What "deleted permanently" means once earlier versions exist.** The history
   is never shortened, so screens 3 and 4 could bring back anything ever
   deleted. Recommendation, as drawn on the board:
   - Deleted permanently *by hand* (the cross, or *Empty*): never shown again in
     earlier versions, so the bin's *You can't undo this* stays true. Its bytes
     stay in the history until compaction, as today.
   - *Ran out of days* in the bin: still restorable from *Removed from this
     notebook* (screen 4). The bin's line changes from *Items are deleted
     permanently after 30 days* to *Items leave after 30 days, and a notebook's
     backups go with it. A page, section or group can still be restored from
     its notebook's menu.*
   - If running out of days should stay permanent instead, screen 4 is dropped.
2. Should deleting a notebook permanently also take its backups when it is
   removed from this device only (a notebook in a cloud folder)? Recommendation:
   yes, the backups belong to this device's settings.
