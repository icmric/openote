# Several notebooks in the sidebar

Written 25 November 2026 after the owner's question: *"There was a request to be able to select notebooks in the main window, so multiple notebooks could be open at once. How doable is that? OneNote manages this within the sections tab: the notebook name, then sections/groups as child items, which can be folded away … This makes managing large numbers of notebooks difficult as that list could become very long."* The request is on GitHub (see `v1.0.3.md`, *Several notebooks open at once*). Drawn on the canvas: **Sidebar with several notebooks: three options**. Nothing is built. Primary design is for a wide window; narrow is accounted for.

## Doability, from the code

The earlier scoping sketch (in `v1.0.3.md`) stands, and is sharpened here. What is already per notebook, and what is not:

| | State |
|---|---|
| Sync recorders (`_recorders`), keyed by notebook id | Per notebook. |
| Storage handles (`Repository._db(notebookId)`), `loadNodes(id)`, `loadDeletedNodes(id)` | Per notebook; a notebook's tree can be read without making it current. |
| Paste between notebooks (blocks, pictures with their bytes) | Works, with fresh ids. |
| **`AppState.notebookId` and `AppState.nodes`** | **One of each.** The word `notebookId` appears about 620 times in `lib/` (`repository.dart` ~190, `app_state.dart` ~180, the rest in sync, the API, study, the engine). The canvas, search, planner, study deck and the sidebar all read "the current notebook". |

So the cheap half and the costly half are cleanly separable:

1. **Show them, switch on click (size M).** The sidebar draws every *open* notebook as a folding row with its sections inside; the notebook that holds the selected section is the current one. Clicking a section in another notebook switches to it through the **existing** open-notebook path, so `notebookId` stays a single value and nothing under the canvas changes. This is OneNote's look and answers "see my notebooks together". It needs: a per-notebook tree cache (read with `loadNodes(id)`, refreshed when that notebook changes or a sync brings something), fold and open state remembered, and the switch kept inside the style guide's notebook-switch budget (< 250 ms). **To check first:** whether a notebook that is open but not current keeps pulling sync changes. The recorders are per notebook, so it should; if not, a folded notebook would go quietly stale, which must be fixed or shown.
2. **Move or copy a page or section between notebooks by dragging (size M to L).** Copy-with-fresh-ids exists for paste, and the export-to-file path (`open_export.dart`, and the Openote file in `export.md`) already walks a subtree plus the files it uses. A move is copy, then verify, then delete (never delete first); undo spans two notebooks, which needs care. Shares most of its code with *Export a copy*.
3. **Two notebooks on screen side by side (size XL).** Making "the current notebook" a property of the view rather than of the app. Not proposed.

**Recommendation:** build 1 (after the manager), then 2 when export has landed. Not 3.

## Many notebooks: what keeps the list short

The honest cost of a tree is length. The design relies on four things, none of which is a limit on how many notebooks you may have:

- **Hide and show.** A notebook can be *hidden* from the sidebar (an eye with a line through it) and shown again. Hiding changes nothing else: it keeps syncing and stays in the manager. *Remove from list* (manager) is a different act: it takes the notebook out of the manager too, and deletes nothing. Wording decided 25 Nov: **Hide notebook** / **Show**, with the eye, because *Close notebook* needed a sentence to explain it.
- **Fold.** Only the current notebook is unfolded by default. A folded row shows its section count. Fold state is remembered. *Fold all others* is one button on the header.
- **Your order.** Notebooks stay where you put them; drag a row to reorder (a line shows where it will land). **No pins**: nothing moves on its own. The manager's list is in the same order, hidden notebooks in their own place, and dragging there reorders the sidebar too (one stored order).
- **Search.** *Search or jump to…* already exists. It would also find hidden notebooks and show them.

**Icons (acceptance, not decoration).** Sections keep the app's own mark: the **open ring with a dot** (`SectionRingPainter` in `theme/section_palette.dart`, used by `_SectionRing` in `sidebar.dart`), not a plain circle; the design boards had drifted to a plain circle in a mock and are fixed. Notebooks get their own, more distinctive icon: a book with binding tabs and the same open ring on its cover, in the notebook's colour, replacing the stock book glyph in the sidebar and the manager. A widget test on the sidebar and the manager looks for the ring painter on every section row and for the notebook icon (not `Icons.menu_book_outlined`) on every notebook row, so it cannot silently drift.

At about eight shown notebooks the tree works as drawn. Past that, fold, hide, your own order and search carry it. B and C stay drawn as alternatives that were not chosen.

## The three options

**A, tree (chosen).** The OneNote shape. Notebook rows fold; the right-click menu is *New section, New section group, Sync and storage…, Export…, Hide notebook*. **B, rail of tiles**: one tile per open notebook down the far left, the sections column unchanged; scales best, not the OneNote shape. **C, switcher**: the notebook bar opens a searchable popover of open notebooks; smallest change, does not give the all-notebooks view.

## How it joins the rest

| Surface | Change |
|---|---|
| Manager | The eye by a notebook's name hides or shows it; a hidden notebook is a greyed row with the eye-off mark; the list follows the sidebar's order; *Open* on a found notebook adds it to the sidebar. |
| Recycle bin | One panel for notebooks, sections, groups and pages (see `notebook-manager.md`); the sidebar's bin opens the same one. With several notebooks open it lists deletions from all of them, each marked with its notebook. |
| Export | A notebook row's *Export…* opens the export dialog on that notebook (`export.md`). |
| Navigator right-click | New items per kind of row; the notebook row's menu is drawn. |
| Narrow screens | The drill-in gets one more level at the front: notebooks, then sections, then pages. B does not fit a phone; C becomes a sheet. |
| MCP and the API (`api/mcp_tools.dart`) | `list_notebooks` already names the open page; it would name every open notebook. Not a blocker. |

## Dragging a section or group to another notebook (stage 2)

**Possible, and it follows from stage 1.** Within a notebook, sections and groups already reorder and join groups by dragging. Across notebooks it is a different operation, because the two notebooks have separate ids, files and sync logs:

- **What travels:** the section, its pages, and every file those pages use (pictures, PDFs, ink). A group takes its sections with it. Ids are minted fresh on arrival (the rule paste already follows); links between pages inside what moved are rewritten, links to pages left behind show as missing rather than being dropped. A card's schedule travels with it.
- **Move is copy, verify, delete.** Copy into the target notebook, check everything arrived (counts and files), only then remove the original, as one step the undo can reverse; if anything fails the original stays and nothing half-arrives. **Hold Ctrl to copy** and keep the original.
- **Drop targets:** on a notebook row (it goes to the end of that notebook), or between its sections (it goes there). Only sidebar-visible notebooks can be targets; a hidden one is not.
- **Both notebooks sync it normally:** the target records new content, the source records the deletion; another device sees a delete in one notebook and an add in the other, which is what it is.
- **Shares its code** with *Export a copy* and the Openote file (`export.md`): the same subtree walker and the same id minting. So it should be built after them.
- **On a narrow screen** the same thing is *Move to…* in the row menu, since dragging between two columns is awkward.

## Settled (owner, 25 November)

- **Option A, the tree.** B (a rail of tiles) takes too much width; A also keeps several notebooks open and a click apart. B and C stay drawn, marked *not chosen*.
- **Hide only; keep syncing.** Hiding never stops sync.
- **Manual order, no pins**, drag to reorder, one order shared by the sidebar and the manager.
- **Hide / Show with an eye**, not *Close*. In the manager a hidden notebook is a subtly greyed row (still fully editable, with the eye-off mark); the eye next to the name in the details shows it again.
- **Primary design is the wide window**; narrow is accounted for and drawn, not led by.
- **Dragging sections and groups between notebooks is wanted** (above).

- **In v1.0.3** (owner, 25 Nov: "a pretty major update"). Build order and cut line are in `v1.0.3.md` (*Scope as of 25 November*): stage 1 follows the manager, one bin and export; the drag between notebooks is the first thing to move to v1.0.4 if the freeze arrives first.
- **Each notebook has its own colour.** A new notebook takes the next colour on the eight-colour wheel (the same wheel sections use); it can be changed from the notebook's details. The notebook's icon and its row in the sidebar and the manager use it, and **its sections' colours flow on from it** (a notebook in Fern starts its sections at Fern and runs round the wheel). Colours are stored with the notebook, so they survive reordering, hiding and sync, and every theme has a light and a dark value for each.
- **The full workspace is redrawn** on the first canvas board (*Workspace with the new sidebar*): the tree with its colours and icons, the notebook's ⋯ menu (Rename, New section, New section group, Sync and storage…, Export…, Hide notebook), **groups that fold** (a caret, and a count of sections when folded), a plain **Notebooks…** row under the tree (the notebook icon and the word, no counts) that opens the manager, with a small eye-off and a number beside it **only while something is hidden**, which opens the manager too (a third place in the footer row did not fit, so the footer stays Recent and the recycle bin; and "N of M shown" was dropped as noise), and the one recycle bin with each item's kind. The December hat is a Tweak, on the first shown notebook's icon.

## Still open

1. Where the notebook colour is changed: in the details pane next to the name (drawn as the eye is), or from the sidebar menu. Plan: details pane only, to keep the menu short.

**Settled 25 Nov (owner):** a new notebook **picks its own colour**, the next on the wheel, exactly as a new section does; it does not ask. The plus menu shows the colour it will take beside *New notebook*, as it does for *New section*.

**A rule for the sidebar footer, from a mistake in the first drawing:** the footer row is only as wide as the navigator (316 points in the board, less when the navigator is narrowed), so it holds at most two places with labels. A new place goes in the tree's own header or footer line, not in that row; the test for it is a widget test that pumps the sidebar at its narrowest width and fails on any overflow.

## Clutter pass and decisions, 25 November (owner)

The owner's rule, recorded so it holds in the build: **no counts on buttons** (sections in a group, items in the bin, hidden notebooks). A number earns a place only where it is the content (the export dialog's *4 pages*, which stays).

- **The eye beside *Notebooks…*** appears only while a notebook is hidden, with no number. **Clicking it shows the hidden notebooks** in the tree (dimmed, with a small eye-off mark), clicking again tucks the same ones away. A hidden notebook's ⋯ menu says **Show notebook** instead of *Hide notebook*.
- **Folding the navigator, one step at a time.** The two header buttons (*hide the section list*, *collapse the navigator*) become one arrow that closes a step (sections first, then pages), and a second arrow, pointing the other way, that appears once something is closed and opens one step. Fully closed, the navigator is a thin strip with the open arrow and the current notebook's section rings. More clicks, fewer controls.
- **Gone:** *fold all other notebooks*; *Manage notebooks…* in the plus menu (the *Notebooks…* row is the way in); the notebook name repeated under the section heading; the computer mark on local notebooks (only synced ones show a cloud); the recycle-bin count (the icon shows full or empty instead).
- **The spell-check pill and the word count swap places.** The pill (the app's `ReviewChip`, today at the far right of the status bar) moves to the top bar where the word count was; the **word count stays** and moves to the right of the status bar. The shortcut strip in the status bar goes. The pill was missing from the design board and is now on it: **the board must always match the app**, so any change to the shell updates the workspace board in the same piece of work.
- **Not changed, flagged:** the real app's top bar shows small counts on the Study and Planner icons (cards due, items today). By the rule above they are clutter; not removed yet because the owner has not said so.

## Fifth round, 25 November (owner)

- **The eye on a hidden notebook unhides it.** While hidden notebooks are shown (the eye beside *Notebooks…*), each one's eye-off mark is a button that does what *Show notebook* in its menu does. Unhiding the last one tucks the reveal away again, so the next hide starts hidden.
- **The step arrows are larger** (a 20 point arrow in a 34 by 32 target), since the header has room for them.
- **The navigator's header rows line up with the top bar.** The search row is the top bar's height (36), and the *NOTEBOOKS* and section-name headers are the command row's height, with their line at the same place as the line under the command row. Today the search row is taller and the headers end a few points lower. A widget test compares the bottom edges.
- **The spell-check pill is green when there is nothing to fix and orange with suggestions**, and its icon changes as well (a tick, or a wavy line), so colour is not the only cue. It keeps no number.
- **Folds never close each other.** Anywhere the app has folds (the manager's *Where the files are* and *Advanced*, notebooks and groups in the sidebar), opening one leaves the others as they are: no movement the person did not ask for.
- **Badges:** the Study and Planner badges stay, as notification dots with a purpose. Study's changes meaning (`v1.0.3.md`, S15): only cards you have studied whose review time has come, never new cards.

## Built: stage 2, sections and groups between notebooks (25 November, later)

- **Drag a section or a group onto another notebook** (its row, anything folded under it, or one of its groups, which a section joins). A pill follows the pointer (*Move to Beta*) and the notebook's block is outlined. Sections of a notebook that is not open can be dragged too. Only sections and groups, not pages.
- **Copy, check, then delete** (`export/notebook_move.dart`, `moveNodeToNotebook`): the pages, every picture, drawing, video and file are read first, and a single one that cannot be read stops the move before anything is written. The copy is written in one transaction and read back from the other notebook's own file; only then is the original sent to *its* notebook's recycle bin (recoverable for thirty days). A failed check takes the copy back out. A toast says what happened, in words, whichever way it went. **Ids are kept**, so a flashcard keeps the days it has been learned for and a link between two moved pages still works; a link to a page left behind shows as missing. Refused, in words: the other notebook holds the same ids already, either is shown read-only, or something could not be read.
- **Deleting a notebook from the navigator** (owner, 25 Nov): click its row and press Delete, or right-click ▸ Delete. It goes to the bin with an **Undo** notice, as a section does, with no question; a notebook that lives in a shared folder asks first (the other devices keep theirs). Ctrl+Z brings it back (and opens it again if it was the open one); redo bins it again (`pushNotebookUndo`, kept across notebook switches). The last notebook cannot go. The row now holds keyboard focus (`NavRowFocus`) so Delete is aimed at it and not at the open page (`moveNotebookToBin`).
- **Ctrl+Z undoes a move, and redo does it again** (`AppState.pushMoveUndo`): the original comes back from its recycle bin and the copy goes into the other notebook's. An edit made to the copy since stays in that recycle bin.
- **A specific spot:** a section dropped on a section row of any notebook, open or not, lands above or below it by the half it is dropped on (a line shows which), and joins that section's group if it sits in one. When there is no room between two neighbours' positions the siblings are spaced out in the same transaction.
- **A section dropped on the notebook it is already in** leaves its group and goes last, as a drop below the last section does. (The owner reported that dragging "a section I am currently in" did nothing; with the open section and its page selected the drag and the move both worked in tests, so this is the reading that could be reproduced. If it was something else, it needs the exact steps.)
- **Not done:** Ctrl-drag to copy instead of move.
- **The notebook drag behaves like a page's or a section's.** A notebook can be dragged far down and dropped below the last one to go last; the insertion line is drawn above or below the whole notebook, folded or not, so it never looks like moving *into* it; and the list redraws at once (the order change did not bump the navigator's revision, so it waited for a click).
- **Groups in a notebook that is not open fold** like the open one's, from the same record: switching notebook no longer throws every group open with no way back, and a group can be folded or opened from another notebook.

## Built: stage 1 (25 November)

- **The tree.** The navigator's left column is headed *NOTEBOOKS* and lists every shown notebook in the person's order as a folding row: a caret, the notebook mark (`NotebookIcon`: the book with the open ring, in the notebook's colour; the December hat sits on the first), the name, a small cloud only when synced, and a ⋯ menu (Rename, New section, New section group, Sync and storage…, Hide or Show notebook; right-click gives the same). The open notebook's sections are the full rows they were (drag, group, rename, menus); another notebook's are read from its own file (`AppState.treeOf`, kept until a switch or a pull) and a click opens that notebook at that section (`openSectionIn`). Fold state is remembered (`nbTreeOpen`). The plus menu gains *New notebook* with the colour it will take, and a new section starts from its notebook's colour.
- **Hidden notebooks.** Out of the tree; under it, *Notebooks…* opens the manager, and an eye appears only while something is hidden: it shows the hidden ones dimmed for a look (this session only) and tucks them away again; a hidden row's own eye-off mark shows it again, and unhiding the last ends the look.
- **One-step folding.** The search row carries one arrow that folds a step (the sections column, then the whole navigator) and, once something is folded, one that opens a step. Folded all the way, the navigator is a strip with the open arrow and the open notebook's section rings.
- **Aligned with the top bar.** The search row is the tab row's 32 points and the column headers are the command row's 44, with their line where the command row's is.
- **No counts:** the recycle bin's number is gone (its icon is full or empty). The spell-check pill moved to the top bar (green with a tick when there is nothing to fix, orange with a dot when there are suggestions, no number) and the word count to the right of the status bar, its thousands separated the reader's way.
- Tests: `notebook_tree_test.dart` (the marks, opening a section in another notebook, hiding and the look, the steps, the narrowest navigator), and the navigator, review and command-bar tests brought up to date.
- **Not yet:** stage 2 (sections and groups between notebooks). Export's Openote file now has the subtree walker and the fresh-id import it needs.

**Later the same day (owner's notes):** the NOTEBOOKS heading opens the manager; every fold in the tree (a notebook, a section group, a page with subpages) slides open and shut and pushes the rows below with it, its caret turning with it, and with reduce-motion on it folds at once; and **a notebook row can be dragged onto another to take its place**, in the one order the manager shares (a line shows which side it lands). Tests in `notebook_tree_test.dart` and `shell_edges_test.dart`.
