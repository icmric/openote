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

- **Open versus in your list.** A notebook is *open* (in the sidebar) or only *in your list* (in the manager). *Close notebook* takes it out of the sidebar and keeps it in the list; *Remove from list* (manager) takes it out of both and deletes nothing. The manager has a *Show in the sidebar* switch per notebook; *Open* on a found notebook adds it to the sidebar.
- **Fold.** Only the current notebook is unfolded by default. A folded row shows its section count. Fold state is remembered. *Fold all others* is one button on the header.
- **Pin and order.** Pinned notebooks sit first; the rest follow in the order you drag them, or most recently used (a setting).
- **Search.** *Search or jump to…* already exists. It would also list closed notebooks and open them.

At about eight open notebooks the tree works as drawn. Past that, these four carry it; if it is still long, B's rail of tiles (jump) can sit beside A's tree (structure). B and C stay drawn as alternatives; C (the notebook name becomes a switcher) is the cheapest first step if the tree has to wait.

## The three options

**A, tree (recommended).** The OneNote shape. Notebook rows fold; the right-click menu is *New section, New section group, Sync and storage…, Export…, Pin to the top, Close notebook*. **B, rail of tiles**: one tile per open notebook down the far left, the sections column unchanged; scales best, not the OneNote shape. **C, switcher**: the notebook bar opens a searchable popover of open notebooks; smallest change, does not give the all-notebooks view.

## How it joins the rest

| Surface | Change |
|---|---|
| Manager | *Show in the sidebar* switch per notebook; dimmed rows for notebooks not in the sidebar; *Open* adds to the sidebar. |
| Recycle bin | One panel for notebooks, sections, groups and pages (see `notebook-manager.md`); the sidebar's bin opens the same one. With several notebooks open it lists deletions from all of them, each marked with its notebook. |
| Export | A notebook row's *Export…* opens the export dialog on that notebook (`export.md`). |
| Navigator right-click | New items per kind of row; the notebook row's menu is drawn. |
| Narrow screens | The drill-in gets one more level at the front: notebooks, then sections, then pages. B does not fit a phone; C becomes a sheet. |
| MCP and the API (`api/mcp_tools.dart`) | `list_notebooks` already names the open page; it would name every open notebook. Not a blocker. |

## Decisions for the owner

1. **A, B or C**, and whether stage 1 goes in v1.0.3 or after it. The manager, the one-delete change, translating the Sync dialog and export are already a full release; this is the next step after them.
2. Should *closing* a notebook stop it syncing, or only hide it? Plan: hide only. Sync keeps running as long as it is in the list.
3. Ordering: manual with pins (plan), most recent, or both as a setting.
4. A colour per notebook (the drawn tiles and book icons use one)? Optional, defaulting to the section palette order; not needed for A.
