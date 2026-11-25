# The notebook manager, reworked (S10)

Written 25 November 2026 on the owner's request: *"it is currently quite obtuse to be able to start syncing a notebook with a cloud folder, edit stuff about it and all that. That menu is also just busy down the bottom and needs work."* Drawn on the design canvas: **Notebook manager: list and details, with the cloud** (interactive), **Notebook manager on a narrow screen**, and, for the record, **three options**. Nothing is built.

## Decided (25 November, owner)

- **List and details** (option B), with the **cloud-aware list** (C's found-notebooks list and one-click put-in-Drive) built in. Not "tidy in place".
- **Rethink the content, not only the layout.** What goes, what moves in, what folds away: see the audit below.
- **Move a notebook to another folder on this computer**, under *Where the files are*.
- **Remove from list** for a notebook that lives in the cloud, clear that it does not delete anything.
- **Several clouds** (two Google accounts, OneDrive, Dropbox, a NAS) have to work.
- **One delete, one wording: "Move to recycle bin", for every notebook.** (Second round, 25 Nov.) Permanent deletion, including from the cloud, happens only from the recycle bin, never as a first button. This is a **change** from today, where *Delete everywhere* is immediate from the manager.
- **Remove from list asks first, in a popup.** Its button uses a list icon, not a chevron (the chevron read as a fold-out).
- **Where Openote looks** is a tick box per folder, not "forget" or "hide".
- **Export a copy of the whole notebook** is in the details: an Openote file, a PDF, or Markdown in a zip.
- **Every word is translated, with a guard** (below), not by good intentions.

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
| Move to recycle bin | **Stay, and is the only delete**, for every notebook, at the foot of the details, in a popup that says what it does *to that notebook* (a synced one: "it stays in Google Drive and on your other devices until you delete it for good, everywhere, from the recycle bin") | Owner: consistent wording. |
| Remove from this computer (shared) | **Becomes *Remove from list***: no bin, nothing deleted, the notebook reappears under *Found in your cloud*; popup first | Owner's request. |
| Delete everywhere (shared; immediate today) | **Moves into the recycle bin**: a bin entry for a synced notebook offers *Delete for good…*, which asks whether to delete it from the cloud too, and asks twice for that | The permanent step stops being a first button; the 30 days protect against a slip. Needs the owner's yes: it changes the C12 behaviour. |
| *Export a copy* (new) | **In the details**, beside the name: whole notebook as an Openote file, a PDF, or Markdown in a zip. A frozen copy, no device history, safe to email; each choice says what it leaves out | Owner. See *Export a copy* below. |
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

*Where Openote looks…*: every detected and every picked folder with a **tick box** (ticked = look for notebooks here), its path and whether it answered, and *Add a folder…*. Unticking only stops the looking and hides that folder's notebooks from *Found*; nothing in the folder changes, and the folder still appears in a notebook's *Put it in a cloud folder* choices. (Forgetting and hiding would have been the same thing; a tick says it in one control.)

## Export a copy (new, in the details)

Today only a single page can be exported. This adds the whole notebook, as a copy as it is at that moment, and is the notebook-level half of *Hand a copy of something to somebody* (below in this file's neighbour, `v1.0.3.md`), which already designs the share file. Three choices in one popup:

| Choice | What it is | Left out |
|---|---|---|
| **Openote file** (default) | One file; double-click opens it as a **new** notebook with fresh ids. Not a `.onotebook` (no device registry, no op logs), so it is safe to email. | Nothing. |
| **PDF** | The whole notebook as one document, pages in order. | Anything that has no printed form (audio, video, live blocks): the popup says so. |
| **Markdown** | Text and pictures as plain files in a zip. | Handwriting and drawings (no text form): the popup says so. |

What exists: `export/pdf_export.dart`, `pdf_vector_export.dart`, `markdown_export.dart` and `open_export.dart` (which already walks a section's pages and the blobs they use and writes them to a folder), and `save_where.dart` for the save dialog. **Not yet checked:** that the PDF and Markdown exporters can run over a whole notebook rather than a page. What is missing, as the existing plan says: the single-file container and the import that reads it. Fail safe: export only reads, never changes the notebook; a failed export leaves no half-written file at the destination.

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

1. **Localise the Sync dialog first**, as it stands (all seven languages), so nothing built after is on English-only text. Mechanical, large, and independently shippable. Tests: every string key exists in every language; a German screenshot of the dialog. **And a guard so it cannot come back:** a ratchet test in the style of the colour one, counting hard-coded English strings (`Text('…')`, `title: '…'`, `content: Text('…')`) per file under `lib/ui` and `lib/editor`, which may only go down; new UI text goes through `L.of(context)`. The count starts from today's real number and the same pass lists the other files that still have English literals (the owner's rule is that nothing in the app is tied to English).
2. **Extract** its cards, folds and actions into `ui/notebook_details.dart` taking a notebook id (no behaviour change). The Sync dialog becomes a thin shell around it. Existing sync tests pass unchanged.
3. **The manager shell**: list pane, details pane, `LayoutBuilder` wide/narrow switch, back handling. The list's sync lines are read lazily. Tests: both layouts at 320, 400, 620 and 900 widths; back and Esc; every old action still reachable, each by name.
4. **Move to another folder** with the verify-before-delete step. Tests with a real temp directory: copy complete → old removed; a file missing at the destination → old kept and an error shown; a registry write failure → undone (already covered, extend to the new button).
5. **One delete:** *Move to recycle bin* for every notebook with the popup wording; the bin gains *Delete for good…* with the two-step cloud question; *Delete everywhere* leaves the details. Tests: a synced notebook moved to the bin leaves its cloud files untouched; delete-for-good-everywhere removes them only after the second confirmation; restore brings back the notebook and its content.
5b. **Export a copy:** the popup and the three outputs. Tests: each output opens or reads back (the Openote file imports as a new notebook with the same pages and fresh ids; the PDF has every page; the zip holds every text box and picture); a failed write leaves nothing at the destination.
5c. **Remove from list** and the found-in-cloud list. Tests: remove keeps every file and the cloud copy; the notebook shows under *Found*; *Open* brings it back with its content; two Google accounts and a folder that does not answer.
6. **Entry points** (status chip, Settings, notebook bar, onboarding). Tests: each opens the right notebook.
7. **Retire** the old Sync dialog window, the foot buttons and *Get started* from the manager.

## Risks

- **Step 1 is large**: the Sync dialog is 2,600 lines of English. Doing it first keeps everything after it honest, but it is most of the work.
- **The found-notebooks scan** on a slow drive. Mitigated by one level, per-folder time limits, and showing nothing on failure.
- **Moving a notebook** is the one operation here that deletes something. Hence the verify step, and that the old copy is only removed after the new place is recorded and checked.
- **Two Google accounts** are told apart only by the drive's volume label, which Windows truncates to 32 characters; where the platform gives nothing, the folders are listed by path.

## Still open

Nothing in the manager itself is open any more. Open items are now elsewhere:

1. **When the sidebar holds several notebooks** the manager gains the **eye** next to a notebook's name (hide or show in the sidebar; drawn), replacing the switch row first drawn. A hidden notebook is a subtly greyed row with an eye-off mark, still fully editable; the list is in the sidebar's order, and dragging rows there reorders the sidebar too. The manager's icon for a notebook is the new notebook icon (a book with the open ring on its cover). Details in `several-notebooks.md`.
2. The recycle bin's *Delete for good…* on a notebook that is also in the cloud: the two-step wording needs the same translation care as the rest.

**Settled (owner, 25 November, third round):**

- **Delete everywhere leaves the manager and lives only in the recycle bin.** Yes. (This changes C12, which the owner asked for on 12 November.)
- **Export covers a page, section, group or notebook**, from the manager, from right-click menus and from the ribbon, through one rebuilt export dialog: see `export.md`. The manager's *Export a copy…* opens that dialog with *Notebook* chosen.
- **One recycle bin for notebooks, sections, groups and pages.** Only the thing that was deleted is listed, not the pages inside a deleted section or group; restoring it brings everything inside back. The node bin already behaves this way: `Repository.loadDeletedNodes` leaves out a child deleted at the same moment as its parent. What is new is putting trashed **notebooks** in the same list (today they are a separate section of the manager) and having the navigator's bin and the manager's bin open the one panel. With several notebooks open, deletions from all of them show, each marked with its notebook.
- Answered earlier: Forget versus hide (a tick box); *Remove from list* asks (a popup); export sits in the details.

## Clutter pass and decisions, 25 November (owner), fourth round

**Three ways a notebook leaves, three different things:**

| | What it does | Who gets it |
|---|---|---|
| **Hide** (the eye) | Keeps it loaded and syncing; only keeps it out of the sidebar list. | Every notebook. |
| **Remove from this computer** | Takes it out of the active list and **stops tracking it** on this computer. Before it goes, Openote **saves every pending change and finishes any sync in flight, silently**; if that cannot finish, it does not remove (fail safe) and says why. It then appears under *Found in your cloud*, from where *Open* brings it back. Replaces the ambiguous *Remove from list*. | **Cloud notebooks only.** |
| **Move to recycle bin** | Marks it to be deleted for good after 30 days. | Every notebook. |

**One layout for every notebook's details**, so nothing moves between cloud and local notebooks:

- The **name is the heading**, click to rename (the separate *Name* field is gone). Beside it, the eye and **Export…** (no ⋯ menu; its only item, Duplicate, joins the actions).
- The colour swatches, with no sentence.
- *Synced with Google Drive · account · updated …* for a synced notebook (no "nothing waiting"); *Only on this computer* plus the cloud folders to use for a local one.
- Two folds: **Where the files are** (path, size, *Move to another folder…*, *Show in folder*, and **backup copies** inside it) and **Advanced** (*Pull changes automatically*, git, your own server, tidying). The size shows only when the fold is open. The reassurance about how moving works goes into the move's own confirmation.
- **One row of actions, always in this order:** *Duplicate*, *Remove from this computer* (cloud only), then **Move to recycle bin, always last on the right**. The paragraph that explained them is gone (the confirmations do that).
- The line about what this computer is called moves wholly to Settings > Connections.

**The list:** no count after *ON THIS COMPUTER*; rows say only where a notebook lives (*Google Drive*, *This computer only*); the foot is *Recycle bin* and *Check notebooks* (which now also reports possible duplicates; the separate duplicates line is gone); *Where Openote looks…* is a gear on the *Found in your cloud* heading. **A found notebook has no details page**: its *Open* pill (or the row) opens it, and the pill stays because it says that it can be opened.

**Export:** *Export…* everywhere (not *Export a copy…*); the dialog keeps the counts (*14 sections, 18 pages*) because they tell you what you are about to save, loses the *Change* link (the scope tabs do that) and the *FORMAT* label, and its intro is "A copy as it is now."

**Appearance:** the hint under *Match my computer* and the "your computer is dark right now" line are gone; the captions and the ringed card say it.

## Fifth round, 25 November (owner)

- **Remove from this computer** stays as worded. Known limit: if the person has told their cloud app to always keep the files on this device, the files stay on the disk; Openote only stops tracking the notebook and cannot change the cloud app's setting. The confirmation does not claim the files leave the disk.
- **The folds are independent**: *Where the files are* and *Advanced* can be open together, and stay as they were left.

## Building it: decisions on the way (25 November, owner)

- **Git and automatic pulling, for a notebook you are not working in.** Git runs only for the notebook you are working in, and *Pull changes automatically* is one switch for the whole app. So: *Sync with git* shows in **Advanced** only on the notebook you are in; on any other notebook, Advanced says *Open this notebook to set up git*. **Pull changes automatically moves to Settings ▸ Connections**, beside this computer's name, because it covers every notebook. Making git run for every notebook at once was the alternative, and is not in v1.0.3.

## Built (25 November)

- **State** (`app_state.dart`): a notebook's colour (in its manifest so it reaches other devices, else this workspace, else from its place in the list; new and duplicated notebooks take the next colour), hidden or shown, one order shared by the sidebar and the manager, and `removeNotebookFromThisComputer`, which readies the change log, saves and sends first, and refuses (`RemoveRefusal`) rather than remove the only copy of an edit. `notebook_looks_test.dart`.
- **Found while building, fixed:** moving a notebook into a cloud folder while its change log was still opening left the log writer on the old folder, so later edits went to a local log nobody reads. The move now waits for it and reopens it at the new place.
- **The manager** (`notebook_manager.dart`): list and details side by side from 620 wide, one at a time below that with back (arrow, system back, Esc); *On this computer* in your order with each notebook's colour, icon and where it lives (hidden ones greyed with the eye-off mark); *Found in your cloud* grouped by folder, each with Open (the row opens it too), and the gear for *Where Openote looks* (a tick per folder, *Add a folder…*); the foot is *Recycle bin* (the one bin, the same panel as the sidebar's) and *Check notebooks* (mend pages, then list repeated imports), and *Add a notebook* is one menu.
- **The details** (`notebook_details.dart`, the Sync dialog's code in one layout for every notebook): the name as the heading (click to rename), the eye, the colours, where it lives (a synced card, or *Only on this computer* with the cloud folders and *A different folder…*), two independent folds (*Where the files are*: paths, sizes, *Move to another folder…*, backup copies; *Advanced*: git for the open notebook only, your own server, the tidying tools), and one row of actions: Duplicate, Remove from this computer (cloud only), then Move to recycle bin always last on the right. Both confirmations go through one shared `confirmAction`.
- **Moved to Settings ▸ Connections:** this computer's name (one name, written into every notebook) and *Pull changes automatically* with whether it is watching. The Connections row is now *Notebooks and sync* and opens the manager on the open notebook, as do the status-bar sync chip and the welcome flow's sync step. The Sync dialog window is gone.
- **Not yet:** *Export…* in the details (comes with S12), the sidebar's own use of colour, hiding and order (S11), and *Move to another folder* checking every file arrived before the old copy goes (step 4 of the build order above).

## Files and space (25 November, owner)

The fold that was *Where the files are* is **Files and space**.

- **What the notebook takes, by kind, not by file** (`NotebookStorage`): pictures, PDFs and files; videos and recordings; every change, for history and sync; pages, ready to open. A total, a bar, a legend with each size, and one line under it: all of it is part of the notebook, and deleting any of it by hand would lose notes. The old *sync log* figure is gone: it read as waste to clear, when most of it was the notebook's pictures.
- **Colours are the app's own, not the section palette:** ink for pictures and files, brass (the accent) for videos, a pale tint of ink for the changes, slate for the notebook's own file. Colour is never the only cue: every part has its name and size beside it.
- **The bar is drawn with a height.** Its segments were childless `ColoredBox`es in a centred `Row`, which are as tall as the least they are allowed: nothing. The figures under it hid that (the owner saw the legend and no bar). The row now stretches, and `dialog_smoke_test.dart` checks each segment is 6 points tall.
- **Ready before it is opened.** The size is measured in the background 300 ms after a notebook's details appear, and again when another notebook is shown in them, kept for five minutes and measured afresh after anything that changes it (`AppState.storageFor`, `storageIfReady`, `preloadStorage`; `storage_preload_test.dart`). Nothing waits for it.
- **One tidy-up button, *Free up space*.** It asks first (a short, plain paragraph: it packs the file smaller, shrinks older handwriting, removes the extra copy of each picture kept inside the notebook file; every picture stays in the notebook's own folder; nothing on a page changes), then runs the three steps in order, and a refusal from any step is shown in full without stopping the others. Afterwards it looks for videos and files nothing uses and lists them, each list with its own delete: the two jobs that need a person's say-so stay a choice. The old button *Stop keeping pictures twice…* made people think every picture was kept twice; only a notebook made by an older Openote has the second copy, and a notebook without it just reports nothing to free.
