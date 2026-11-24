# The notebook manager, reworked (S10)

Written 25 November 2026 on the owner's request: *"it is currently quite obtuse to be able to start syncing a notebook with a cloud folder, edit stuff about it and all that. That menu is also just busy down the bottom and needs work."* Drawn on the design canvas: **Notebook manager: list and details, with the cloud** (interactive), **Notebook manager on a narrow screen**, and, for the record, **three options**. Nothing is built.

## Decided (25 November, owner)

- **List and details** (option B), with the **cloud-aware list** (C's found-notebooks list and one-click put-in-Drive) built in. Not "tidy in place".
- **Rethink the content, not only the layout.** What goes, what moves in, what folds away: see the audit below.
- **Move a notebook to another folder on this computer**, under *Where the files are*.
- **Remove from list** for a notebook that lives in the cloud, clear that it does not delete anything.
- **Several clouds** (two Google accounts, OneDrive, Dropbox, a NAS) have to work.

## What is wrong, from the code

| Problem | Source |
|---|---|
| A notebook's row says nothing about sync. | `notebook_manager.dart` `_row`: title, counts, rename, duplicate, delete. |
| Sync is a different dialog, for the *current* notebook only. | `showSyncDialog` (status bar, Settings, onboarding) takes no notebook. |
| Everything you can change about a notebook is spread over three places. | Row icons, the Sync dialog, the notebook bar's right-click. |
| Six buttons across the foot (New, Open, Import with four more behind it, Repair, Get started, Done). | `notebook_manager.dart` `actions:`. |
| **The Sync dialog's text is all English.** `sync_dialog.dart` has no `L.of(context)` at all: every title, hint, toast and error is a literal. | grep: 0 uses. This breaks the rule that every word is in every language, and it is the biggest hidden cost of this work. |

## What already exists and is reused

- **A safe move to any folder.** `AppState.moveNotebookToFolder` → `Repository.moveNotebookTo` copies the notebook, records the new place durably, and only then deletes the old copy; if the registry write fails it undoes the copy. It is what *Use* on a cloud card calls today. The rework gives it a *Move to another folder…* button for any folder, plus one new safeguard: **check that every file arrived (names and sizes) before the old copy is removed.** If anything differs, keep the original and say so.
- **Several clouds.** `detectCloudFolders()` returns a `CloudFolder` per provider (`CloudKind`: Google Drive, OneDrive, iCloud, Dropbox, Syncthing, Nextcloud, other) with an `account` (Google Drive mounts one drive letter per signed-in account, so two accounts are two folders, told apart by their address). `AppState.rememberSyncRoot` stores a folder the person picked (a NAS, say). The list below uses these as they are.
- **Delete scopes.** `PurgeScope` (`thisComputerOnly`, `everywhere`) and the two-step *Delete everywhere* already exist (C12). *Remove from list* is `thisComputerOnly` under the owner's wording.

## The content audit: what stays, moves, folds, goes

| Item (today) | Decision | Why |
|---|---|---|
| Notebook name, rename | **Stay**, as a field at the top of the details | The most common edit. |
| Open this notebook | **Stay**: the row is the button; found ones get *Open* | |
| Duplicate | **Stay**, in the details' ⋯ menu | Occasional. |
| Move to recycle bin (local) | **Stay**, at the foot of the details, with "kept 30 days" | |
| Remove from this computer / Delete everywhere (shared) | **Stay, reworded**: *Remove from list* first, with a sentence; *Delete everywhere…* in red, asks twice | Owner's request. |
| The recycle bin of notebooks, duplicates, Repair | **Fold into one quiet line** (*Recycle bin · 2 · 1 possible duplicate · Check notebooks*), counts only when there is something | They are real but are not everyday. |
| New, Open, Import (OneNote export, one file, Markdown folder, git) | **One menu**: *Add a notebook* | Things you do once. |
| **Get started** (the welcome tour) | **Goes from here** | *Settings ▸ Help* already has the tour (`settings_dialog.dart` `settingsWelcomeTourHint`); keeping a third door is the clutter. |
| Sync: the Drive, OneDrive and folder cards; *Choose a folder* | **Stay**, in the details of a notebook that is only here, one row per folder and account | The pain point. |
| Sync status, *Pull changes automatically* | **Stay**, in the details of a synced notebook | |
| *What should other people call this computer?* | **Moves to Settings ▸ Connections**; the details show one line and a link | It names the computer, not the notebook; it is asked once. |
| Where the files are: path, size | **Stay**, a fold, now with **Move to another folder…** and **Show in folder** | Owner's request. |
| Extra copies (mirrors, backups) | **Stay**, a fold called *Backup copies* | The word the owner and the docs use. |
| Sync with git; your own server (Syncthing, Nextcloud, rsync) | **Fold away** under *More ways to sync, and tidying up* | Real and wanted by a few; noise to everyone else. |
| Tidy pictures, videos list, leftover files, storage upgrade | **Fold away**, same place | Maintenance. |
| *Add a notebook…* at the foot of the Sync dialog | **Goes**: it duplicated the manager | |
| The Sync dialog itself | **Becomes the details pane**; the dialog as a separate window goes | One implementation. |

## The list

*On this computer*: each notebook with its sync line (service, and *updated 2 minutes ago*; or *This computer only*). *Found in your cloud*: one heading per folder, with its account when there is one (Google Drive · work@school.edu (H:), OneDrive, Dropbox, NAS · Z:\Notebooks), listing notebooks in that folder this computer has not opened, each with **Open**. A notebook you remove from the list reappears there, marked *Removed from your list*.

**How found notebooks are found.** The app's own folder inside each known cloud folder (`<root>/Openote/*`), one level deep, one folder at a time, off the paint path, each with a time limit. A folder that does not answer (a NAS that is off) is skipped quietly and listed in *Where Openote looks…* as "not reachable", never as an error over the list. No scan runs until the dialog opens. **Fail safe:** if nothing is found or a scan fails, the section is simply absent and nothing else changes (v1.0.2 bug 5 is why).

*Where Openote looks…*: every detected and every picked folder, with *Add a folder…* and *Forget* (forgetting never touches the folder).

## Narrow screens (investigated)

Below about **620 points** of dialog width the list and details cannot sit side by side (the list needs 290, the details about 340). The dialog then fills the window and shows **one at a time**: the list; a tap opens the details with a back arrow in the bar. Back is the arrow, the system back button, and Esc; Esc on the list closes the dialog. Targets are 44 points; the foot's *Add a notebook* is full width; the row's ⋯ and the Add menu are sheets from the bottom; the cloud cards stack as full-width rows. It is the same two panes in a different arrangement, selected by a `LayoutBuilder`, so there is one set of code and one set of words. (Settings already does the same kind of switch: a strip of groups below 560.) Drawn in four screens on the narrow board.

Rejected for narrow: expanding the details under the row (long, and the list loses its place); tabs (hides which notebook you are on).

## How it joins the other menus

| Surface | Today | After |
|---|---|---|
| Navigator notebook bar | Click opens the manager; right-click gives that notebook's actions | Same; right-click gains **Sync and storage…** which opens the manager on that notebook's details |
| Status-bar cloud chip | Opens the Sync dialog | Opens the manager on the current notebook |
| Settings ▸ Connections | A row that opens the Sync dialog | *Notebooks and sync*, opens the manager on the current notebook; also holds *this computer's name* |
| Onboarding's sync step | Opens the Sync dialog | Opens the manager on the new notebook |
| Phone | The manager from the drawer | Same, narrow layout |

## Build order

1. **Localise the Sync dialog first**, as it stands (all seven languages), so nothing built after is on English-only text. Mechanical, large, and independently shippable. Tests: every string key exists in every language; a German screenshot of the dialog.
2. **Extract** its cards, folds and actions into `ui/notebook_details.dart` taking a notebook id (no behaviour change). The Sync dialog becomes a thin shell around it. Existing sync tests pass unchanged.
3. **The manager shell**: list pane, details pane, `LayoutBuilder` wide/narrow switch, back handling. The list's sync lines are read lazily. Tests: both layouts at 320, 400, 620 and 900 widths; back and Esc; every old action still reachable, each by name.
4. **Move to another folder** with the verify-before-delete step. Tests with a real temp directory: copy complete → old removed; a file missing at the destination → old kept and an error shown; a registry write failure → undone (already covered, extend to the new button).
5. **Remove from list** and the found-in-cloud list. Tests: remove keeps every file and the cloud copy; the notebook shows under *Found*; *Open* brings it back with its content; two Google accounts and a folder that does not answer.
6. **Entry points** (status chip, Settings, notebook bar, onboarding). Tests: each opens the right notebook.
7. **Retire** the old Sync dialog window, the foot buttons and *Get started* from the manager.

## Risks

- **Step 1 is large**: the Sync dialog is 2,600 lines of English. Doing it first keeps everything after it honest, but it is most of the work.
- **The found-notebooks scan** on a slow drive. Mitigated by one level, per-folder time limits, and showing nothing on failure.
- **Moving a notebook** is the one operation here that deletes something. Hence the verify step, and that the old copy is only removed after the new place is recorded and checked.
- **Two Google accounts** are told apart only by the drive's volume label, which Windows truncates to 32 characters; where the platform gives nothing, the folders are listed by path.

## Still open

1. The *Where Openote looks…* dialog: is *Forget* enough, or should a folder also be hideable without forgetting it?
2. Should *Remove from list* ask before acting? Drawn with a confirmation (it is recoverable and it says so); it could be a one-click with an *Undo* toast instead.
3. Export a copy of a notebook is not in the manager today; if it lives elsewhere, it could move into the details' ⋯ menu. Not checked yet.
