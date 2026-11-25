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

## Risks and open points

- **PDF of a whole notebook** can be large and slow; it needs progress, cancel, and to run off the paint path. **Not yet checked:** that the page-level PDF exporters scale to hundreds of pages in memory.
- **Markdown cannot hold ink.** Said in the dialog; not fixable.
- **A group or notebook as an Openote file** with large PDFs or videos in it can be big; the dialog shows the size before saving.
- **Should exporting a selection of several sections be possible?** Scope as drawn is one section, one group or the whole notebook. A multi-select is a later extension.
