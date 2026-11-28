# 4. Storage: review sheet

**Agreed and applied, 28 November 2026.** Every row as proposed. The owner's
answers:

- **Q1:** show it, worded **Your notebook list was automatically repaired.** Shown
  once as a toast after start-up.
- **Q2:** left in English, marked as having no screen. The owner asked why unused
  messages are kept at all: a dead-code sweep before the next release decides
  whether *Rebuild from history* goes, with its messages.
- **Q3:** no change to what it does.
- Rows 21 to 29: the owner wants a way to review large files later (everything
  over about 50 MB, with a jump to the page and the item). On the backlog.

Not on this sheet and left as they were: the four "can't save into this folder"
messages (Windows Defender among them) in `store/repository.dart`.

*merge* means two entries become one. *cut* means it goes. Numbers in braces are
filled in by Openote.

## Questions

**Q1.** Four messages about recovering a damaged notebook list are written but
never shown: nothing on screen reads them. Recommendation: show one notice,
**Your notebook list was damaged, so Openote rebuilt it.** It is a fix as well
as wording, so it would go on the backlog.

**Q2.** *Rebuild from history* has about twenty messages and no screen. The
restore work (28 November) did not need it: Earlier versions reads the history
another way, and nothing on screen calls the rebuild. Recommendation: leave its
messages in English, marked as having no screen, and write their words if a
screen is ever made.

**Q3.** *Update storage* (under Advanced) deletes the old ten-minute copies of
each page for good. It stays as it is here. Only its words change.

## Save problems

The status bar shows the short line. Pressing it shows the rest.

| # | Now | Proposed |
|---|---|---|
| 1 | That didn't get added | **Couldn’t add that** |
| 2 | Openote could not save the picture or file you just added, so it is not in your notebook. / Check that the disk is not full and that the notebook's folder is not set to read-only, then paste or drop it again. | **Couldn’t save that picture or file, so it isn’t in your notebook. Check the disk isn’t full or read-only, then add it again.** |
| 3 | Saved, but not recorded | **Saved, but not synced** |
| 4 | Openote saved your notes on this device, but it could not add the change to this notebook's history. / The history is the copy your other devices, your backups and your shared folders read from, so those may fall behind until this works again. Nothing you have written has been lost. / Check that the disk is not full, that the notebook's folder is not set to read-only, and that a cloud app such as OneDrive or Google Drive has finished with it. Openote tries again every time you save. | **Your notes are saved, but other devices and backups may fall behind. Nothing is lost.** / **Check the disk isn’t full or read-only, and that your cloud app has finished. Openote tries again each time you save.** |
| 5 | Couldn't save — changes kept in memory | **Couldn’t save this page** |
| 6 | Openote could not save this page to your device. / Your changes are still on screen and Openote will try again the next time you type or close the window. The first time you close the window it stays open so you can fix this; if you close the window again, Openote leaves without these changes. / Check that the disk is not full and that the notebook is not open in another program. | **Your changes are still on screen. Check the disk isn’t full and no other program has the notebook open. Openote tries again when you type.** / **If you close Openote, it stays open once. Close it again and these changes are lost.** |
| 7 | Some pictures may be missing | Same |
| 8 | Openote keeps a second copy of every picture and drawing inside this notebook's own folder … For {count} of them, Openote could not find good bytes anywhere on this device … Until they turn up (from another device, a backup, or by adding the picture again), it will show blank … | **{count} pictures or drawings can’t be found on this device, so they show blank. They return if another device syncs them, or if you add them again.** / **Check the disk isn’t full or read-only, then reopen the notebook.** (*“a backup” is cut until restore exists*) |
| 9 | Your notebook list is locked | **Notebook list is read-only** (*Lock* means a passcode) |
| 10 | This list of notebooks was last used by a newer version of Openote, so Openote is only reading it, not changing it. Notebooks you add, rename or delete now will be forgotten when you next start up. Updating Openote to the latest version fixes this. Nothing already in the list can be lost in the meantime. (English only) | **A newer Openote last used your notebook list. Notebooks you add, rename or delete now are forgotten at the next start.** / **Update Openote to fix this.** |
| 11 | Read-only — made by a newer Openote | **Read-only. Update Openote** |
| 12 | This notebook has changes in it that were made by a newer version of Openote … anything you type now will not be kept. / Updating Openote to the latest version lets you edit it again. | **A newer Openote changed this notebook. Your notes are safe, but anything you type now isn’t kept.** / **Update Openote to edit it.** |
| 13 | Couldn't save the notebook list | **Couldn’t save your notebook list** |
| 14 | Openote could not save your notebook list and settings. The window will stay open the first time you close it. Check the disk and try again, or close the window again to leave anyway. | **Your notebook list and settings aren’t saved. Check the disk. If you close Openote, it stays open once.** |

## Free up space

| # | Now | Proposed |
|---|---|---|
| 15 | Openote will pack this notebook's working file smaller, shrink older handwriting, and remove the extra copy of each picture that is kept inside the working file. / Every picture and drawing stays in the notebook's own folder, which is the copy your pages, your other devices and your backups use. Nothing on your pages changes. Openote checks every picture first, and stops without changing anything if one is not safely in that folder. / Afterwards it looks for videos and files nothing uses, and lists them so you can choose. | **This makes the working file smaller. Nothing on your pages changes.** / **Openote first checks every picture is safe in the notebook folder.** / **It then lists unused videos and files for you to choose.** |
| 16 | Done. {size} freed. / Freed {size} / Reclaimed {size} | **Freed {size}.** (*merge*) |
| 17 | Done. There was nothing to free up. | **Nothing to free up.** |
| 18 | Could not tidy up | **Couldn’t free up space.** |
| 19 | Looking through your notes… | **Checking videos…** |
| 20 | Looking… | **Checking files…** |

## Unused videos and files

| # | Now | Proposed |
|---|---|---|
| 21 | Every video in this notebook is still used somewhere. Nothing to free up. | **No unused videos.** |
| 22 | {count} videos nothing points at | **{count} unused videos** |
| 23 | A video still on a page, in your deleted items, in an earlier version of a page, or in use on another one of your devices is left alone. So are videos added in the last month. Deleting these cannot be undone. | **Videos still in use anywhere are kept, as are ones added in the last month. You can’t undo this.** |
| 24 | Delete {count} videos ({size}) | **Delete videos** (the line above already counts them) |
| 25 | No leftover notebook files found. | **No unused files.** |
| 26 | {count} leftover files nothing points at | **{count} unused files** |
| 27 | shared folder | **cloud folder** |
| 28 | Files in a shared folder are left alone — they may belong to another device. Open the folder to review those yourself. | **Files in a cloud folder are kept, as another device may use them.** (*“review those yourself” is cut: elsewhere we say not to delete these by hand*) |
| 29 | Delete {count} on this device ({size}) | **Delete files** |

## Update storage

| # | Now | Proposed |
|---|---|---|
| 30 | Update storage… | **Update storage** |
| 31 | Undo storage update… | **Undo storage update** |
| 32 | Update how this notebook is stored? | **Update storage?** |
| 33 | Openote keeps two things for every notebook … This tucks the working file away where it belongs … What stays the same: … What you lose: the automatic copies of each page that Openote used to take every ten minutes … You can put this back from this same panel afterwards, except for those automatic copies — those are gone for good. | **The working file moves to a hidden place on this device. If the notebook folder doesn’t hold everything, nothing changes.** / **Your pages, files, recycle bin, sync, backups and earlier versions stay as they are.** / **The old ten-minute copies of each page are deleted for good. You can undo the rest here.** (*earlier versions added 28 November: they come from the history, not those copies, and without saying so this reads as losing them*) |
| 34 | Not now | **Cancel** (*merge*) |
| 35 | Update it | **Update** |
| 36 | Go back to the old way? | **Undo storage update?** (*merge* with 31) |
| 37 | This puts the notebook's working file back where an older Openote looks for it, and puts its own copy of every picture and drawing back inside it. / Your notes are not changed. The automatic copies of each page that the update removed cannot come back — they were deleted then, not now. | **The working file goes back where older versions of Openote look for it. Your notes don’t change.** / **The deleted page copies can’t come back.** |
| 38 | Put it back | **Undo update** |
| 39 | Done. This notebook now keeps its working file tucked away on this device, and your notes are in the folder beside them as before. | **Storage updated.** |
| 40 | Done. This notebook is stored the old way again. | **Storage update undone.** |

## When one of these can't run

All written only in English today. Each is shown under the button that was
pressed.

| # | Now | Proposed |
|---|---|---|
| 41 | This notebook was written by a newer version of Openote, so this one is only showing it to you. Nothing will be changed. / Part of this notebook was written by a newer version … / Your list of notebooks was last used by a newer version … | **Update Openote first. Nothing has changed.** (*merge*) |
| 42 | Openote could not open this notebook's own folder … / Openote cannot find this notebook at the moment … / Openote cannot tell where this notebook's own folder is … | **Couldn’t open the notebook folder. Nothing has changed.** (*merge*) |
| 43 | Openote will not do this yet. {count} of this notebook's pictures and drawings are missing or damaged in the notebook's own folder … | **{count} pictures or drawings aren’t safe in the notebook folder yet. Keep the notebook open for a minute, then try again.** (*merge*) |
| 44 | Openote is still reading some of this notebook’s pictures out of the notes file … / This notebook needs to be opened once by this version of Openote before it can be tidied up … | **Close the notebook, open it again, then try again.** (*merge*) |
| 45 | That notebook is not open, so there is nothing to tidy / to change. | **Open the notebook first.** |
| 46 | Openote is already tidying up a notebook. Let that finish first. | **Openote is busy with a notebook. Try again when it finishes.** |
| 47 | Openote could not check how much room is left on this disk … | **Couldn’t check the free space, so nothing has changed.** (*merge*) |
| 48 | There is not enough free space to do this safely. It needs {needed} free for a moment while it works, and this disk has {free}. Nothing has been changed — free up some room and try again. | **This needs {needed} free, and the disk has {free}. Nothing has changed.** (*merge*) |
| 49 | Something else is using this notebook at the moment. Close any other Openote window and try again. | **Something else is using this notebook. Close it, then try again.** |
| 50 | Openote could not finish tidying up this notebook. Your pictures and drawings are safe … | **Couldn’t finish freeing up space. Your pictures and drawings are safe.** |
| 51 | This notebook is already stored the new way / the old way. Nothing has been changed. | **Already updated.** / **Already undone.** |
| 52 | Openote could not read this notebook's history. Nothing has been changed. | **Couldn’t read the notebook’s history. Nothing has changed.** |
| 53 | This notebook's folder has no history in it yet, so the notes file is still the only copy … | **There’s no history yet. Change something, then try again.** |
| 54 | Openote will not do this. This notebook has things in it that its saved history does not describe — {count} page(s) or section(s) … | **The history is missing {count} pages or sections, so nothing has changed.** |
| 55 | Openote could not change how this notebook is stored / could not put this notebook back the old way. Your notes have not been changed … | **Couldn’t update storage. Your notes haven’t changed.** / **Couldn’t undo the update. Your notes haven’t changed.** |
| 56 | Some of this notebook could not be read just now, so nothing was removed. Try again in a moment. | **Couldn’t read part of this notebook, so nothing was removed. Try again shortly.** |
| 57 | This notebook is still saving. Try again in a moment. | **Still saving. Try again shortly.** |
| 58 | There are changes from another device still to fold in. Try again in a moment. | **Changes are still arriving. Try again shortly.** |
| 59 | Openote couldn't read this notebook's list of recent deletions, so it cannot tell which videos "Put it back" still needs. Nothing has been removed. | **Couldn’t check recent deletions, so no videos were removed.** |
| 60 | Could not shrink any of the {count} pages — {reason} | **Couldn’t shrink handwriting.** The reason goes under *Details (advanced)* |

## In the status bar while Openote tidies by itself

| # | Now | Proposed |
|---|---|---|
| 61 | Updating tables on {count} pages… | **Updating tables…** |
| 62 | Making handwriting smaller on {count} pages… | **Shrinking handwriting…** |
| 63 | Handwriting made smaller on {count} pages. | **Handwriting shrunk.** |

## Also in the same change

- A notebook with no name is called by the translated default name, not
  *Notebook*.
- Messages that can't reach the screen are marked as staying in English, or
  removed where nothing uses them.
- The long technical note about the working file (under Advanced) goes back to
  English only, as technical detail.

## Staying as they are

Free up space · Freeing up space… · Free up space? · Tidy up · Storage ·
Details (advanced) · this device · Measuring… · Working… · OK
