# Export, from the ground up

Written 25 November 2026 on the owner's request: export a section or group as well as a notebook, tied into the right-click menus, and *"maybe we rework the whole export menu from the ground up since the current one is pretty lackluster"*. Drawn on the canvas: **Export: one dialog from every entry point** (interactive). Nothing is built.

## What exists, from the code

| Today | Where |
|---|---|
| **The Export menu** (ribbon): *Markdown (.md)*, *PDF (.pdf)*, *Print…*, *PDF: picture of the page*, *For Obsidian Canvas (.canvas)*, *Just the drawing (.inkml)*. All act on the open page. | `command_bar.dart` `_exportMenuItemsFor`; `export/markdown_export.dart`, `pdf_export.dart`, `pdf_vector_export.dart`, `print_page.dart` |
| **One whole-notebook item**: *Save the whole notebook as folders and files…* (a folder tree, with a progress line). | `open_export.dart` |
| A section as a PDF: `exportSectionPdfVector(app, sectionId)` exists in `pdf_vector_export.dart`; I did not find it reachable from a menu. | |
| Where to save: `save_where.dart`. | |
| **No single shareable file.** The design for one (an *Openote file* the recipient double-clicks to get a new notebook) is in `v1.0.3.md`, *Hand a copy of something to somebody*: a container of pages plus the files they use, not a `.onotebook` (no device registry or op logs), fresh ids on arrival. Not built. | |

So "a section or group" is mostly present in pieces: `open_export.dart` already walks a subtree and the files it uses; a group is a subtree of sections. The missing parts are the single-file container with its import, a whole-notebook or section PDF and Markdown-in-a-zip behind one entry point, and the entry points themselves.

## The design

**One dialog, opened with the selection already chosen.** Scope: **Page, Section, Group, Notebook** (a segmented control, with *Change…* to pick another). Format, **in this order, and PDF is the default** because it is what most people want: **PDF**, **Markdown (zip, or a folder)**, **Openote file**. Each has **one short line**, not a paragraph (owner, 25 Nov): *PDF: One document, pages in order. Markdown: Plain files in a zip. No handwriting or drawings. Openote file: Opens as a new notebook in Openote. Nothing left out.* The fuller explanation of what a format leaves out stays out of the dialog; the short line is the whole of it. For a single page, *More formats for one page* holds PDF-as-a-picture, Obsidian Canvas and the drawing-only file. *Print…* stays beside the buttons, for a page or section.

| | Page | Section | Group | Notebook |
|---|---|---|---|---|
| Openote file | yes | yes | yes | yes |
| PDF | yes | yes (pages in order) | yes (sections in order, each a bookmark) | yes |
| Markdown | yes | yes | yes | yes (replaces *folders and files*) |
| PDF picture, Canvas, drawing only | yes | no | no | no |

**Where it opens from:** the ribbon's Share/Export button; a right-click on a page, section, group or notebook row (*Export…*); a notebook's details in the manager (*Export a copy…*, Notebook). Later: a selection of boxes, a page window.

**What every export promises:** a copy as it is at that moment, not linked to the original; export only reads and never changes the notebook; a failed export leaves no half-written file at the destination; and the dialog says what the format leaves out (Markdown: handwriting and drawings; PDF: audio, video and live blocks; Openote file: nothing).

## Build order

1. **The container and its import (Openote file).** Shared with *Hand a copy of something to somebody* and, later, cross-notebook drag. Tests: round-trip a notebook, a section with a group, and a page with ink, pictures and a card; fresh ids on arrival; links inside the selection rewritten, links outside shown as missing, not dropped.
2. **One `ExportRequest` (scope, node, format, options)** in front of the existing exporters, so the dialog, the menus and the manager all call one thing. Tests: each scope × format cell above produces output, or says clearly that it cannot.
3. **The dialog**, replacing the Export menu; **right-click items**; the manager's button.
4. **Whole-notebook and section PDF and Markdown-in-a-zip** where the page-level exporters are looped; progress line and cancel; a failure leaves nothing behind.
5. **Retire the old menu items** once every one is reachable from the dialog (a test lists the old items by name and finds each).

All text is translated; the dialog is also checked at narrow widths (it becomes a sheet).

## Built (25 November)

- **`export/export_request.dart`**: `ExportScope` (page, **page group**, section, group, notebook), `ExportFormat` (PDF, Markdown, Openote file), `planExport` (the pages in navigator order and the folders they sit in) and `runExport`, which every entry point calls. It writes to `<name>.part` and renames into place only when whole; a cancel or a failure deletes the part file. The open page's last keystrokes are saved first. **A page behind a passcode that is not unlocked now is left out**, and the dialog and the message after say how many.
- **The page group** (owner, 25 Nov): on a page that has subpages or is one, the dialog offers *The whole page group, N pages*, stitched into one document like a section (backlog 1.26, done here).
- **PDF** of any scope: `buildPagesPdf` loops the page exporter. No bookmarks yet.
- **Markdown** is always a zip: one `.md` per page in folders for its groups and section, pictures and videos in one `assets/` at the top, links rewritten for the depth. The *folder instead of a zip* tick box on the design is not built; the old *Save the whole notebook as folders and files* is retired from the menus (its function, `materializeNotebook`, is still there).
- **The Openote file** (`.openote`): a zip of `copy.json` (format `openote-copy/1`, the structure and every page as Openote stores it, original ids), `blobs/<hash>` and `media/<name>`. No device registry, no history. **Opening one** (*Add a notebook ▸ Open an Openote file…*) reads and checks the whole file first, then makes a new notebook named after what was exported, mints a new id for every node and block, rewrites references inside the copy to them (links to pages outside it are left, so they show as missing), brings videos in under new names, and opens it. A damaged file or one from a newer format makes nothing and says so. Double-clicking an `.openote` in the file manager needs the installers to register the extension: **not done**.
- **The dialog** (`ui/export_dialog.dart`): scope as a segmented control (only the scopes the node has), the name and page count, PDF / Markdown / Openote file with one line each, *More formats for one page* (PDF as a picture, Obsidian Canvas, just the drawing), Print for a page or section, a progress bar with Cancel.
- **Entry points**: the ribbon's Export button and the phone's Export tile open the dialog (the old menu is gone); **Export…** on every page, section and group right-click menu (replacing *Share as PDF…* and *Export section as PDF…*) and on a notebook row's menu (which opens that notebook first, as *New section* does); **Export…** in a notebook's details in the manager, for the working notebook.
- Tests: `export_request_test.dart` (each scope's pages; an Openote file round trip with fresh ids, a link inside followed and one outside left, the picture carried; the Markdown zip's layout and link depth; a page-group PDF; a cancel leaving nothing; a damaged and a newer file making nothing) and `export_dialog_test.dart` (the starting choices, the page group, every old menu item reachable, a phone width).
- **Built later the same day (owner's list):**
  - **Size before saving:** Markdown and the Openote file say *About N MB when saved* under the formats, worked out in the background (`estimateExportBytes`: the pages' text, every picture and drawing, every video and file) and restarted when the choice changes; the line's place is kept while it works. A PDF's size cannot be told without making it, so it has no line.
  - **PDF bookmarks:** a section (and the groups above it) is bookmarked where its first page begins, each page under it, a subpage under its page (`planBookmarks`, `pw.Outline`). One page has none; a page group has its pages only.
  - **Markdown as a folder:** a tick box under Markdown. The folder is made under the notebook's name (or the next free `name (2)`), written as `<name>.part` and renamed when whole, never written into an existing folder; a cancel or failure removes it.
  - **The `.openote` association:** the Windows installer registers the extension (`Openote.File.1`, "Openote file", the same shape as the shortcut entries) and the Linux MIME package and desktop entry declare `application/x-openote-copy` (a zip subclass with no magic of its own). The app takes one as a launch argument or a later double-click (`AppState.pendingOpenoteFile`) and the shell opens it as a new notebook and says so in the reader's language. macOS has no installer in this repository, so it is not done there. **Not tried on a real machine:** it needs an installed build.
  - **Exporting a notebook that is not open:** from its row's menu or its details, it is opened for the length of the dialog and the notebook and page you were on are restored (`showExportDialogForNotebook`). The export code reads the open notebook throughout (pages, pictures, the PDF and Markdown renderers), so a true no-switch export would mean threading a notebook through all of them. A second `AppState` over the same repository was considered and rejected: `AppState.dispose()` disposes the repository, and a second recorder/timer set on the same files is the kind of thing that fails quietly. This is the safe version; revisit only if the export code is ever given a read-only notebook view of its own.
- **Not yet:** a true export that never opens the other notebook.

## The PDF's layout (25 November, owner's notes)

- **Writing fills the sheet.** A page of blocks stacked one under another (none overlapping or side by side, no background picture, not a paged page, not a slide) is *flowed* onto sheets with `pw.MultiPage` rather than sliced off a canvas. The sheet is as wide as the writing plus its margins; writing narrower than A4 is scaled up so it is exactly A4 wide (at most 1.5 times), wider writing keeps its size and the sheet grows. A typed 640 px box used to come out as small type beside an empty half sheet.
- **Nothing is cut through.** A code box, picture, card or equation moves whole to the next sheet when it does not fit; text breaks between two lines and a table between two rows. A piece taller than a sheet is drawn plain (code) or scaled to fit (a picture). The gap the writer left between blocks is kept up to 96 px.
- **Code looks like code.** A code block, or a fenced block inside writing, is the pale rounded box with the language's name above and the code in the app's monospace and syntax colours (the light ones, as paper is). `lib/export/pdf_vector_export.dart`: `_codeBox`.
- **Pages that cannot be flowed** (writing over a diagram, ink over text, a paged page, a slide) keep their exact layout; their sheets now end above a block that would be cut and only cut one taller than a sheet.
- A page that cannot be laid out cleanly is tried on a scratch document first and falls back to the exact layout rather than failing the export.
- **Not reproduced:** "a blank space above the code, about the height of the code block itself". It is what a block that did not fit leaves at the foot of the sheet before it, so it may now be that; if it still shows on a real page, the page is needed.
- Tests: `pdf_vector_export_test.dart` ("writing fills the sheet, and nothing is cut through").

## Risks and open points

- **PDF of a whole notebook** can be large and slow; it needs progress, cancel, and to run off the paint path. **Not yet checked:** that the page-level PDF exporters scale to hundreds of pages in memory.
- **Markdown cannot hold ink.** Said in the dialog; not fixable.
- **A group or notebook as an Openote file** with large PDFs or videos in it can be big; the dialog shows the size before saving.
- **Should exporting a selection of several sections be possible?** Scope as drawn is one section, one group or the whole notebook. A multi-select is a later extension.
