# The notebook manager, reworked (S10)

Written 25 November 2026 on the owner's request: *"it is currently quite obtuse to be able to start syncing a notebook with a cloud folder, edit stuff about it and all that. That menu is also just busy down the bottom and needs work."* Options are drawn on the design canvas (board **Notebook manager: three options**). Nothing is built.

## What is wrong, from the code

| Problem | Where it comes from |
|---|---|
| **A notebook's row says nothing about sync.** You cannot tell which notebooks are on this computer only and which share a folder. | `notebook_manager.dart` `_row`: title, counts, three icon buttons (rename, duplicate, delete). No sync state. |
| **Sync is a different dialog, for the *current* notebook only.** To sync notebook B you open B, find the cloud chip in the status bar (or Settings, Connections), and only then see the choices. | `showSyncDialog` is called from `app_shell.dart` (status bar), `settings_dialog.dart` and `onboarding.dart`. It is a 2,600-line dialog with no notebook argument. |
| **Everything else you can change about a notebook is in a third place.** Name and delete are on the row; folder, extra copies, git, storage and tidy-ups are in the Sync dialog; the right-click on the notebook bar has its own short list. | Three surfaces, three vocabularies. |
| **Six buttons across the foot:** New, Open, Import (which expands a row of four more), Repair, Get started, Done. Most are things you do once. | `notebook_manager.dart` `actions:`. On a phone they wrap. |
| **Two ways to meet a notebook that is already in the cloud:** *Open* here, and *Get started* (the tour). | Added so a second computer is not stranded. Neither finds the notebook for you. |

## What it has to keep

Fail safe, nothing lost: delete still asks, still separates *remove from this computer* from *delete everywhere* for a shared notebook, and the recycle bin stays. Repair and duplicate-finding stay, but as health, not as everyday buttons. No second copy of any piece: whatever the manager shows for sync is the **same widgets** the Sync dialog uses today (extracted once), so there is one implementation to maintain. Every word is in all seven languages. Works on a phone and a narrow window. No mention of a phone version in user-facing text.

## Three options (drawn)

**A. Tidy in place.** Same dialog. Each row gets a plain sync line ("This computer only", "Google Drive, 2 minutes ago") and a **⋯** menu holding Rename, Duplicate, Sync and storage, Delete. The six foot buttons become **+ New notebook ▾** (New, Open from a folder, Import, Get started) and **Done**; Repair and duplicates move under a quiet *Health* line. *Smallest change; sync is still its own dialog, now one click from the row.*

**B. List and details.** One dialog in the shape of Settings: the list on the left, the selected notebook's details on the right (name, where it lives, **Sync**, extra copies, storage, bin). The Sync dialog's content becomes that right-hand pane. The status-bar chip and Settings open this dialog at the current notebook. *One place for everything about a notebook; the biggest change, and the Sync dialog has to be split into a reusable pane first.*

**C. Cloud-aware list.** A's list and menu, plus the manager looks in the cloud folders it already recognises and shows **notebooks found there that this computer has not opened**, each with one *Open* button; a local-only notebook gets a one-click **Put in Google Drive** (the Sync dialog already has that action). *Fixes the second-computer case directly; needs a light folder scan that must never block the window (v1.0.2 bug 5).*

**Recommendation: A first, then C's two additions** (the Drive button and the found-notebooks list) on top of it, and keep B as the direction if A proves too small. A is mostly moving existing actions, can ship in v1.0.3, and every piece of it survives into B and C. B is the better end state but rebuilds the Sync dialog's frame; it is not a pre-release change.

## How it joins the other menus (all options)

| Surface | Today | After |
|---|---|---|
| Navigator notebook bar | Click opens the manager; right-click gives that notebook's actions | Same, and the right-click gains **Sync and storage…** |
| Status-bar cloud chip | Opens the Sync dialog | Opens the manager at the current notebook's sync (A, C: the Sync dialog from the row; B: the details pane) |
| Settings, Connections | A row that opens the Sync dialog | Reads *Notebooks and sync*, and opens the manager at the current notebook |
| Welcome tour (*Get started*) | A button in the manager | An item in **+ New notebook ▾**; the tour's own last step opens the manager |
| Recycle bin, duplicates, Repair | Sections and buttons in the manager | A *Health* line at the foot: bin count, duplicates found, Repair |
| Phone | The manager from the drawer | The same list; the row menu and the + menu are sheets |

## Build order (for A, then C)

1. **Extract** the Sync dialog's cards (Drive card, linked card, folder tile) into `ui/sync_panels.dart` taking a notebook; the dialog becomes a thin shell around them. Existing sync tests must pass unchanged.
2. **Row sync line** from `SyncStatus` for each notebook (read lazily, never on the paint path), with the ⋯ menu. Tests: each state's wording, in two languages.
3. **The + menu** replacing the foot buttons, then *Health*. Tests: every old action is still reachable, each by name.
4. **Entry points** (status chip, Settings, notebook bar) pointed at the manager. Tests: each opens with the right notebook.
5. **C:** Put-in-Drive on a local row; found-notebooks list behind a size and time limit; "nothing found" is silent.
6. **Narrow:** the row menu and + menu as sheets; widths from 320.

## Decisions for the owner

1. A then C, or straight to B?
2. Should a notebook's row show its folder path, or only the service name ("Google Drive")? Paths are useful to the technical and noise to everyone else; the plan says the service only, with the path under *Sync and storage*.
3. Is **Get started** (the tour) worth keeping once it is a menu item, or does the welcome screen on a new computer make it redundant?
