# Backlog

> Everything open that is not already planned into a release document, plus
> everything that has been **decided against** — recorded so it is not
> re-proposed every round.
>
> [CHANGELOG.md](../../CHANGELOG.md) is what shipped. [PLANNING.md](../../PLANNING.md)
> is Eric's raw asks in his own words. When an item here grows a plan it moves
> to a release document in this folder.
>
> Sizes: **S** ≈ hours · **M** ≈ 1–3 days · **L** ≈ ~a week · **XL** ≈ multi-week.
>
> The bar every item is judged against: *does this help a student the week
> before an exam?* Secondary, always: does it keep working for someone who
> switched from OneNote and judges us on whether their daily habits survived.

---

## Next

Ranked by value ÷ effort, which is not the order things were thought of.

| # | Item | Size | Why here |
|---|---|---|---|
| 1 | **Use the macOS and Linux builds** | S | Windows is the only platform a human has used end to end. Linux has now been opened and updated on a Fedora VM, but import, draw and sync there are unchecked, and macOS has never been run by a person. CI proves both compile. §1.1 |
| 2 | **Split `AppState`** | M | It holds most of the app's state and keeps growing, because every feature since the last split landed in it. This is the tax on everything below. §1.2 |
| 3 | **Blob garbage collection** | M | Nothing has ever deleted a blob. Unblocked now there is one store rather than two. §1.3 |
| 4 | **The spell checker knows mitochondria and not Monday** | M | Four reports in one: the bundled list is a Scrabble lexicon, so every name and most of this decade is underlined. §1.16 |
| 5 | Dark slides | S | Annotating a white 2× raster at night is a flashlight. |
| 6 | Page thumbnails for slide sections | S–M | A 60-slide deck is navigated by eye; the outline is text only. |
| 7 | HTML export | M | The only export a phone reads losslessly, and it is linkable. |
| 8 | The spreadsheet engine | L | Eric's long-standing second ask. Blocked on a design decision, not on effort. §2.1 |
| 9 | Audio pinned to notes | L–XL | Arguably bigger than flashcards for lecture-goers. Wants #3 done first. |
| 10 | OCR on images | L | Additive — search already indexes a hidden text layer. |
| 11 | The structured `nodes` text model | XL | Gates paragraph collapse and real co-editing. Not per-run styling any more — two styles on one word work in the Markdown the blocks already hold. §2.2 |

---

## Raised on GitHub, not yet placed

Read 8 November. Each is waiting for a decision on which release, if any; the
sizes are first guesses. When one is placed it moves to that release's document. Rows
marked **→** were placed on 8 November and are kept here, with their reasoning in
[v1.0.3](v1.0.3.md#raised-since-6-november), until the release is cut, so the issue
numbers stay findable.

| Issue | Item | Size | Notes |
|---|---|---|---|
| [#20](https://github.com/icmric/openote/issues/20) | **Configurable pan and zoom chords** | M–L | The rest of #20 is diagnosed and planned in [v1.0.2](archive/v1.0.2.md#14-selecting-and-moving-over-pictures-and-pdfs). What stays here is the asked-for Alt-drag pan and Shift+Alt-drag zoom for tablet users, and Alt-drag already moves a text box. **Space-drag pan done 17 Nov** (§1.15); the configurable chords are what is left |
| [#20](https://github.com/icmric/openote/issues/20) | **Split ink that has already merged** | M | Strokes written within two seconds of each other became one object wherever they were (v1.0.2 fixes the cause). Existing merged ink can be split with the lasso; a "separate the pieces" command that splits by the gaps between strokes is the discoverable version |
| [#15](https://github.com/icmric/openote/issues/15) | **An interface scale** | M | One multiplier for the app's chrome, leaving note text alone. Do it beside the text-scaling bug ([carried into v1.0.3](v1.0.3.md#carried-over-from-v102)), which is the same widths measured without a scale |
| [#14](https://github.com/icmric/openote/issues/14) | **An all-notebooks navigator** | L | Every notebook as a top-level row, expandable. Navigation only — the issue rules out several editors. The smaller cousin of v1.0.3's [several notebooks open at once](v1.0.3.md#several-notebooks-open-at-once) |
| [#18](https://github.com/icmric/openote/issues/18), [#43](https://github.com/icmric/openote/issues/43) | **Navigator suggestions** (the right-click "new" menu from #43 is [placed in v1.0.3](v1.0.3.md#from-github), and should take the add buttons with it) | S each | Put "add section", "add group" and "add page" below the last item, where people look; show the recycle bin as a summary ("3 pages · 1 goes in 5 days") rather than a button that looks like delete; the section name repeated above its pages, where right-click does nothing; "Move to group" offering a new group; "exam date" as a general countdown; shorter menu labels; choosing a section's or page's icon |
| [#7](https://github.com/icmric/openote/issues/7) | **Custom colours** | S–M | Saved palettes and an eyedropper for ink and text |
| [#7](https://github.com/icmric/openote/issues/7) | **Self-hosted sync, explained** | S | Plain instructions for keeping a notebook on your own server (Nextcloud, WebDAV) with the folder sync that exists |
| [#7](https://github.com/icmric/openote/issues/7) | **German handwriting recognition and spelling** | XL | Recognition is the surface ink-to-math is waiting for (decided against, below); spelling may be smaller on its own |
| [#13](https://github.com/icmric/openote/issues/13) | **A pinned second side panel** | M | Tagged for v1.0.2 and did not ship; the issue has had no reply. The design is settled in [v1.0.2 addition 26](archive/v1.0.2.md): one panel by default, a pin keeps it open beside the next, at most two, and on a narrow window the pinned one becomes a drawer |
| [#34](https://github.com/icmric/openote/issues/34) | **Hold the stylus still to erase** (**built 30 Nov**, v1.0.3 C7) | S–M | Asked for by a OneNote-on-Android user: hold the pen in place for a moment and it becomes the eraser, lift it and the pen you had comes back. The pen's side button already switches tools (v1.0.2); what is new is a dwell detector that cannot fire on a deliberate dot or the pause between two words |
| [#36](https://github.com/icmric/openote/issues/36) | **Import a OneNote notebook from a share link** | M | **Investigated; a way exists, the route is not chosen. Not in v1.0.3.** For an "Anyone with the link" share the link opens an anonymous session and the notebook is a folder of real `.one` files, so nothing about the *person* needs signing in. What does is the *app*: a plain client is refused and **impersonating a browser is ruled out**. Two routes are left — Microsoft Graph signed in as any Microsoft account (documented, stable, one sign-in, probably a broader permission), and an embedded browser (no sign-in, heavy, leans on endpoints that are not a contract) — and three yes/no questions decide between them. All of it, with the order to answer them in, is in [onenote-share-link.md](onenote-share-link.md). The reply on the issue said "the next update"; that is owed a correction |
| [#38](https://github.com/icmric/openote/issues/38) | **→ v1.0.3 M6.** **Coded on the branch 10 Nov; hand test owed.** The "Deleted … Undo" toast never goes away | S | Cause found: Flutter keeps any toast that has a button, and this is the only one. `persist: false` and a duration. Also hide it when Ctrl+Z has already undone the delete |
| [#39](https://github.com/icmric/openote/issues/39) | **→ v1.0.3 S4.** **Coded on the branch 10 Nov (text on the clipboard; hand test owed). Still open: handwriting- or graph-only copies, which an older image can beat.** Ctrl+V pastes the wrong clipboard | S–M | Not reproduced. Copying a box never touches the system clipboard, so an image or file already there always wins. Write the boxes to the real clipboard on copy; copy-to-another-app and paste-after-restart come with it |
| [#40](https://github.com/icmric/openote/issues/40) | **→ v1.0.3 M7.** **Coded on the branch 10 Nov (pastes at the pointer; hand test owed).** A pasted box lands on top of the last one | S | Every paste goes to the source's position plus 28 px, so repeats stack; and right-click → Paste puts every copied box on one point. Ask the reporter where they expected it to land |
| [#41](https://github.com/icmric/openote/issues/41) | **→ v1.0.3 S5, done 17 Nov** (themed buttons drawn at 28 px; ribbon and custom controls not yet). Buttons are too small to hit | S–M | Measured: dialog buttons are *drawn* 20 px tall (compact density takes 8 off a 28 px minimum) with a 40 px clickable box. One theme change plus a look at every dialog. Which reading the reporter means is open |
| [#42](https://github.com/icmric/openote/issues/42) | **→ v1.0.3 S5, done 17 Nov.** The Sync dialog is cramped | S | A 480 × 460 box with the 8 px scrollbar drawn over its controls. Wider, taller as a share of the window, a gutter for the scrollbar — in one shared place, since seven dialogs scroll |
| [#43](https://github.com/icmric/openote/issues/43) | **→ v1.0.3 C8, done 17 Nov** (right-click the empty part of either list). A context menu to create things | S–M | Right-click on empty space does nothing today. One menu: section, group, page, notebook, open a notebook. The buttons stay — folding them into a menu adds a click. Same code as #18's *add below the last item* |
| — (found on #39) | **→ v1.0.3, with S4. Confirmed and fixed 17 Nov.** Does a picture survive being pasted into another notebook? | S | It did not: the box named bytes only the first notebook held. Paste now copies each blob the boxes name (pictures, PDFs, ink, `sha256:` references in text) from the source notebook when this one lacks it. `paste_across_notebooks_test`, which fails without the change |
| — (found on #41) | **→ v1.0.4.** *Comfortable / Compact* buttons, and comfortable by default for a pen or touch | S–M | The tablet people. Build it with [#15](https://github.com/icmric/openote/issues/15)'s interface scale, which is the same question about text. S5 fixes the default first |
| — (found on #43) | **→ v1.0.4.** Ctrl+T for a new section | S | OneNote's chord, and Ctrl+N (a new page) is already bound. Belongs with the button-size setting |

## Found in the 16 November trial, to fix before release

Done the same day (and the three that followed, 16 Nov: the reviewed word is lit in the page, `markdown/word_mark.dart`; a section dropped on a row of a group lands just below that row; undo and redo cover making a page, section or group, and redo is there after the autocorrect undo too; and, 17 Nov, tree steps now survive opening another page: a page switch drops only page snapshots, a notebook switch clears everything, `undo_create_test`): a new section goes below the active one and into its group; "section group" is now "group"; popup-menu rows get the click pointer from the theme (`click_cursor_test.dart` fails if a control family is left out); the shortcut text is gone from the status bar; the review panel glides to a suggestion (`CanvasController.glideTo`); an empty text box is dropped when the person leaves the page by clicking another (`_dropEmptyBoxBeingEdited`; the box was only cleaned up when its editor closed on the same page).

| Item | Size | Notes |
|---|---|---|
| **Boxes that make room for each other** | L, needs a design | Typing in a box that grows into the box below should nudge that box down to keep a gap, cascading down the page. **Rules to settle first:** only boxes that are *stacked* (overlapping horizontally, below, close by), never a box off to the side or a drawing; keep a gap rather than snapping to a grid; never move anything that was not touched by the growth; one undo step for the whole nudge; and an **undo pill in the same style as the autocorrect marker** (`fix_notice.dart`), so it is plain that the app moved something and one click puts it back. Mock the cascade on the design canvas before building |
| **Review writing reads raw Markdown, and does not mark punctuation** (owner, 17 Nov) | M, **done 17 Nov** | **The table source was not the cause** — Harper reads pipe tables, lists, quotes and fences without complaint (probed). The dialect's own references were: every box with an inline table carries `![update Openote to see the table](onote://atom/…)` for older builds, and that alt was checked, which is where "Openote" came from; a picture's alt and a link's target likewise. In the other direction a coloured run `{{#RRGGBB text}}` was skipped whole and a word before a colon was taken for a URL. `_skipRegionEnd` now gives up only the punctuation of a construct whose inside is drawn as text, and skips whole one drawn as something else; Openote is in `kBuiltInWords`. Punctuation findings are lit by `markTarget`, which widens `" ,"` to the word it is glued to. `review_prose_test`. *Original note:* (1) It checks the raw text, so table source (pipes, dashes, cell text) and other syntax are checked as if they were prose, and "Openote" is flagged as misspelt. Fix generally: check only the prose the page shows (the editor already blanks code, links and equations with `SpellChecker.proseOnly`; extend it to table source and other Markdown syntax, and use it for the page-wide pass too), **and** add Openote to the built-in dictionary for everyone (not only as a learned word). (2) The reviewed-word highlight does not show for punctuation findings. Likely the finding is a gap or a single character (`its` / `Its`, a space before a comma), so the word is empty or does not match as a whole word in `WordMark`; mark the character or the neighbouring word instead |
| **Bring the design canvas up to date and keep it organised** | M | The review boards still show the old red/amber/blue colours (now orange, blue and reddish purple, with a wavy, double or dotted line: `spell/review_marks.dart`), the old text chip, no grip on the sheet, no autocorrect marker. Keep the per-menu and planning boards, but give the canvas a fixed order (shell, navigator, panels, menus, dialogs, planning) and a short "what changed" note per release, so a change starts from a current board |

## The owner's UI notes, 11 November

From going through the [design recreation](design-mockups.md) next to the real app. **None is placed in a
release**: they were noted to be thought through, not fixed now. Sizes are first guesses.

| Note | Size | What was said, and what is already known |
|---|---|---|
| **A default text style for new boxes** (owner, 13 Nov) | S–M; bullets and the rest later | Settings: the font, size and colour a NEW text box starts with. Today these are set per box (`fontSize`, `font` and colour live in each box) and there is no global default, so a new box always starts in the app default. **Recommended shape:** stamp the chosen values into a box when it is created, rather than changing what an unstyled box looks like, so no existing page changes under anyone. The work is finding every place a text box is made (a click, type-through, paste, import) and giving them one creation path. **Flagged, not started:** default bullet style, numbering style, line spacing and heading sizes, which want the same one path plus a place in Settings that does not become a wall of options. Pairs with S8 (interface size) and the comfort pass S5 |
| **Offer to turn pasted Markdown into real objects** (owner, 15 Nov) | M, not placed | When Markdown is pasted (a table from an AI agent, a fenced code block, and the like), **do not convert it silently**: the owner wants nothing in a note changed without permission. Instead, while editing, **highlight it and offer a one-click "make this a table" (or code block, and so on)**. Out of edit mode it should still *render* as a table, as it does now. **Plain styling stays automatic**: headings, bullets, bold and italic are already what Markdown means in a text box and keep converting as they are typed. **Also asked:** Ctrl+Shift+V as a *plain paste* (text without source formatting), as in other apps; **unchecked** whether paste already carries formatting from other apps, which decides whether this is needed. The same offer pattern as the marker under an autocorrected word (`editor/fix_notice.dart`: show what happened, one click to choose, gone after a few more words). Wants a look at how `MathPasteFormatter` and the table and code importers already recognise pasted text, so the offer and the importers share one detector |
| **An icon per section, on top of the colour** (owner and dad, 13 Nov) | M, v1.0.4 | Pick a glyph for a section; the colour stays and tints it, and an unset section keeps the open ring. **Recommended scope:** a curated set of 100 to 150 Material icons in groups (school, science, work, life, shapes) with a search box, compiled in as constants so Flutter keeps only the glyphs used (a few KB, not the 1.5 MB font). **Store the icon by name, not by code point**, so it survives a Flutter upgrade and syncs between versions. A new optional field on a section, handled like its colour (format spec and sync rule updated; older notebooks stay valid). **Every Material icon** is a second step and the owner asked for it to be cheap on space: either ship the full font (about 1.5 MB), or fetch it once on request from our own release assets the way the video engine already is (checksummed, one line added to PRIVACY.md), **not** from Google Fonts at run time, which would add an unpinned connection and break the offline promise. A device without the full set shows a plain placeholder for an icon it does not have. Mock it on the design canvas first |
| **New sections cycle through colours** | S, plus design time | Today every section defaults to the same colour. **Decided:** cycle through a palette as sections are *made*; **existing sections are never touched**. The palette is the real work — it is the same for everyone unless they change it — and the owner finds today's look generic, too close to OneNote's tabs. **Explored on 11 November** on the design canvas ("Exploration: section colours"): eight colours with a dark and a light value each, warm and cool alternating, and three ways of marking a section — **A** the thin stripe (as today), **B** a chip with the selected row tinted in the section's own colour, **C** an open ring echoing the app icon. **Chosen (11 November): C, the open ring**, because it is the logo used somewhere it does some work, with a soft tint of the section's own colour on the *selected* row. **Hover** gets a matching but quieter wash: neutral rather than coloured, so selected and hovered never read alike (drawn in the sketch). *The palette values are still a first pass, not checked for colour-blindness.* **Quick picker:** offer the same eight the app cycles through, plus a custom colour, so any colour a section was given can always be chosen back. **Order:** the eight run round the colour wheel (Coral, Brass, Lime, Fern, Sky, Ink, Orchid, Rose), not alternating warm and cool, so a run of sections flows down the list and the eighth meets the first. **Group colour:** by default a group takes its first section's colour softened towards slate (no extra palette is needed, since it is computed), so it flows into its sections; the picker still lists only the eight. Both are tried on the Workspace artboard, where sections can be clicked, in dark and light. **Built on this branch, 11 November** (`theme/section_palette.dart`, `ui/sidebar.dart`; hand test owed): ring, tinted selection, quiet hover, group dot and rail, the eight in the picker, new sections cycling through the eight. Sections from earlier versions keep their colours exactly (tested), and a section wearing one shows it, chosen, in the picker. The light Ink is the app's own accent (`#5B5BE6`), not the sketch's first guess. **Still open:** the *custom colour* in the picker (it needs a picker that is not a hex box), colour-blind checking, and whether the collapsed strip should use the ring |
| **"New section" does not make sense beside a bare "+"** | S | The footer says *Section* with a folder icon while the new-page button, up in the pages header, is a plain plus. Two buttons that make a thing, said two ways. Settle it together with [#43 and #18](v1.0.3.md#43--one-menu-to-create-things): one way of saying "new", used for page, section and group |
| **Hide the Home tab** | S | Home (favourites and recents) has never earned its place for the owner. At minimum an option to hide it; whether it should exist at all is the larger question |
| **Drop "· open" and "1 open" from the notebook list** | S | The open notebook is already highlighted, so both say it twice |
| **More themes, and how to choose one** | M–L | Already [#12 and PR #22](v1.0.3.md#the-theme-catalogue-12). New here: the default stays *follow the computer*, and how a person *picks* one is undecided — a short list, swatches, or a gallery. Settle the picker before the themes |
| **One phrase for "follow the system"** | S, **done 17 Nov** (the language setting now says *System default* in all seven languages; the theme switch keeps the short *System*) | Theme says *System*, Language right under it says *Same as my computer*. **Decided:** *System default* (or *System*) for both, because a mobile version is intended and some people dislike a phone being called a computer. Use the same words wherever the app follows the device — theme, language, and any later setting |
| **The Sync dialog does too much** | M | See below. **Git stays in it, and stays visible**: it is not how most people would sync, nor the best way, but the owner wants the option, so it is *not* folded behind Advanced |
| **A popup animation from the lab project** | — | The one meant is the **"voice note uploaded" confirmation in the advent editor**. To be looked at for how it moves, **not** copied in style: that one is informational, and the undo toast has a real job (a button that works). **It was not found** in `C:\src\lab` on `main` (clean tree): the only animations in the source are a pulsing recording dot and a blinking cursor. It may be uncommitted elsewhere or live only on the deployed site; the owner will say where. The toast fix ([#38](https://github.com/icmric/openote/issues/38)) has not yet been tried by hand |
| **Bring notebooks over from other apps** | M–L, later | Obsidian first, as it is popular. **A Markdown-folder importer already exists** (`export/md_import.dart`, in the notebook list as *Markdown folder*): the chosen folder becomes a section, files become pages, nested folders become pages with subpages, `[[wiki-links]]` render, and YAML front matter is stripped. What it does **not** do is the list that makes an Obsidian vault feel moved: **pictures** (`![[img.png]]` stays literal text — the biggest gap), tags and front matter (dropped), the vault as a *notebook* with its folders as groups rather than one section, and `.canvas` files (Openote *exports* Canvas; it does not read it). It is a very different way of working — links and folders, not a page you place things on — so expect it to need decisions, not just code. Flagged for later. The same importer is the likely base for Notion, Joplin and Evernote exports, which are mostly Markdown or HTML; unchecked |

### The Sync dialog, backups and restore

**The dialog is three things at once.** *Where this notebook syncs* is one. *Backups* and *extra
copies* are another. Git is a third, for a few people. A great deal of the text on it explains what
the controls are rather than helping to use them. It was already capped and folded once, because
stacked open it was four screens (see `sync_dialog.dart`); it is still too much.

**Mirror and backup are the same mechanism with one number.** In `sync/mirrors.dart` a target with
`keepVersions` of 0 is a *mirror*: one copy, overwritten each time. One above 0 is a *backup*: that
many dated copies, oldest dropped first. The person never meant to choose a number, and the two words
mean nothing to someone who has not read the code. The fix is the vocabulary: **one thing, "Backups"**,
with *how many to keep* hidden away. (The first two parts of [v1.0.3's C2](v1.0.3.md#could--in-order-cut-from-the-bottom),
which make the label match what the code does, are the cheap start.)

**There is no way to restore, and that is the real gap.** Taking copies nobody can read back is not a
backup. v1.0.3's C2 calls restore L.
The owner's requirements, as stated:

1. **A default place that just works.** Nobody is made to pick a folder. They can change it, and add
   more than one (a local copy *and* one in a cloud folder).
2. **Somewhere the notebook being deleted or corrupted cannot reach.** Not inside the notebook's own
   folder, and a synced folder is a poor home for the only copy, because a sync *replicates* a delete.
3. **Restore inside the app, in two cases:** put an existing notebook back to an earlier point, or
   bring back a notebook that has since been deleted, which means making a new one and filling it in.

**Where to keep them — a view, not a decision.**

| | Beside each notebook | One place for everything |
|---|---|---|
| Survives the notebook being deleted | **No** | Yes |
| Survives its folder being corrupted or synced-away | No | Yes |
| Finds a *deleted* notebook's backups | Cannot | One list holds them all |
| Cost | None | A new default folder the person did not choose |

One place wins on the owner's own test. A sensible default is a folder in the person's own documents,
outside any cloud folder, with *add another place* for the cloud copy.

**Size, and how to keep it down.** Settled by the owner: most pages and pictures do not change between
backups, so storing each backup in full would be wasteful, and they should be stored as little as
possible. Two ideas were raised — compress, or store only the differences — and they are not the same:

| | What it saves | Where it falls short |
|---|---|---|
| **Compress each copy** | Text and the op log shrink well | Pictures, PDFs and video are already compressed and barely move. The bulk of a student's notebook is exactly those |
| **Store each thing once, and let backups point to it** | Everything that did not change costs nothing, pictures and PDFs included | Needs the bookkeeping below |
| **Store differences, rebuild on request** | The same saving for text | More machinery, and a restore has to replay a chain; one damaged link spoils everything after it |

**Recommend the middle row, with compression on top.** Openote already stores pictures and files **by
their hash**, so a backup can be a small list ("this page at this version, these pictures") over one
shared store, and a restore is just reading the list. If the op log is append-only a backup of it may be
no more than *how far it had got*, which would make it nearly free; that needs confirming in the store
format. This is also how deduplicating backup tools work. **The price is the one hazard this
project already knows:** once backups share files, deleting an old backup means deciding which shared
files nothing else uses, which is the same unsettled question as [blob collection](#13-blob-garbage-collection--m),
and a wrong delete costs a backup somebody was counting on. Do that bookkeeping once, and test it hardest.

**When, and how many are kept.** *Set by the user.* The default is **every two days**, with choices from
about every hour to about every two weeks. Keep the typical thinning: the few latest copies, then one
from about two weeks ago, one from a month ago, two months, and so on, spacing out as they age. The
numbers are the owner's to tune; the shape is the standard one. Two cases to decide: a backup that finds
nothing changed (skip it, and say so), and a computer that was off when one was due (take it at the next
start, not never).

**Still to measure:** the real size of a stack of backups of a real notebook, once the shape above is
chosen. The owner's old OneNote one is 184 MB.

**Restore, in two verbs.** *Restore as a new notebook* is always safe: nothing is overwritten, and it is the
only route for a notebook that no longer exists. *Put this notebook back to then* replaces what is there,
so it should take a fresh backup of the present first, and be the second choice, never the first button.
The list shows dates in plain words, grouped by notebook, with a *Notebooks no longer in Openote* group.

**The dialog after that.** *Sync* keeps the folder choice and the computer name, and loses its prose.
*Backups* becomes its own place — a list, a *Back up now* button, a place to add destinations, and
restore. Git stays visible in Sync, as its own labelled choice. Each question has one home, which is the design rule the
rest of the app follows.

## Raised on 19 November (owner)

None is placed in a release. Sizes are first guesses.

| Item | Size | Notes |
|---|---|---|
| **Esc leaves the box, everywhere** | S–M | Esc should jump you out of whatever box or field you are in and take the caret off the screen, exactly as if you had clicked elsewhere in Openote, and it should do the same in every kind of box (text, code, table, a card's side, a dialog's field). Today each editor handles Esc its own way. Build it once, in the shared focus code (`core/focus_claim.dart` is the place to start), and test it per box type with a real mouse and keyboard, since focus bugs hide from `tap` and `enterText`. Flashcards will rely on it: Esc closes the editing of a card's side |
| **A study-tools overhaul** | L, a release of its own | The owner wants flashcards fixed first (v1.0.3) and the rest of studying done together afterwards, so the question and answer sides, the planner and the scheduler are designed once: **cloze** (hide words inside a sentence; several blanks make several cards; `==highlight==` on a tagged line is the basic version that exists), **image occlusion** (hide labelled regions of a picture, a PDF slide or inked diagram, which fits the app because students import lecture decks), **the calendar and planner reworked**, **FSRS** as an alternative to the SM-2 scheduler (SM-2 stays for now), **review schedules following you between devices** (today they are per computer on purpose, so a shared notebook does not share your review dates), **ink on a card** (mainly annotations over typed text, possibly a drawing on its own; not in v1.0.3), **Anki import and export** (the flashcard format is being designed so a card maps onto Anki's note model: two Markdown fields and pictures by hash), and **reverse cards** (decided against: start from the answer side and flip, or copy and swap) |
| **Show off that SQL can query the tables on a page** | S | A SQL box can read every table on its page by the name in the table's first header cell, or as `t1`, `t2`, and it is not obvious. Ideas: a faint *Tables on this page: student, unit* line under the box, a starter example in the Insert menu, a page in the demo notebook, a line in the release notes and the post |

---

## Raised on 27 November (owner)

| Item | Size | Notes |
|---|---|---|
| **Restore from a backup, wanted in this release** | L | Without it backups are no use. Two cases: put a notebook back to a point in time, and bring back a notebook that no longer shows up at all. The requirements are under [backups and restore](#the-sync-dialog-backups-and-restore). **What exists on 27 November** (read from the code): the recycle bin; no restore anywhere; *Open from folder* lists a dated backup and then fails to open it; the code that puts back one of the last ten deletions (`restoreDeletion`) has had no screen since commit `5d14083`. **A backup runs after a save, at most once a minute, and ten are kept** (`runMirrors`, `keepVersions: 10`), so while someone is working the oldest is only about ten minutes old. Fix that with, or before, restore. The change log holds every edit with its time, so a point in time can be rebuilt from it while it is whole; backups are for when it is lost or damaged. Draft: [restore plan](restore-plan.md) |
| ~~**Recovering the notebook list is silent**~~ | S | **Done 28 November.** A toast after start-up says *Your notebook list was automatically repaired* (`Repository.workspaceRepaired`, `AppState.takeListRepaired`) |
| **Offline access, and the slow first open from a cloud folder** | M | Opening a notebook for the first time has to read its whole structure, which is very slow when the cloud app downloads each file as it is asked for. With offline access on, pages also load much faster. Openote only says where the setting is today. To look into: how to detect it, ask for it, and need fewer files on a first open |
| ~~**Connect GitHub can't be reached once a notebook has an address**~~ | S | **Done 27 November.** *Advanced* offers the account whether git is on or off, with Sign out when connected, and Connect again after GitHub refuses the token |
| **Compact the change log** | L | The log is never shortened. Take it up with the server work, which may change what is needed with many users. Read [v0.13](v0.13-op-log-compaction-review.md) first, and settle it together with restore, which would lose its history |

## Raised on 28 November (owner)

| Item | Size | Notes |
|---|---|---|
| **The modern print window on Windows** (owner, 29 November) | M | *"the print popup on windows looks incredibly old, like something from windows 98 old."* `printing` opens Win32's old PrintDlg there. Windows 10 and 11 have the modern print window with a live preview (the one Edge uses), open to desktop apps through `IPrintManagerInterop` with pages fed as an `IPrintDocumentSource`, which is native C++ in the Windows runner. macOS (NSPrintPanel) and Linux (GTK) already get their native dialogs, so it is Windows only. Prefer the system window to a dialog of our own, which would have to rebuild printer, paper and duplex choice per platform |
| **A dead-code sweep before the next release** | M | *"If they arent being used should we not just remove them and tidy up that code rather than keep in a bunch of unused stuff?"* Find code, messages and settings nothing reaches, and remove them with their tests. Known so far: *Rebuild from history* (`rebuildContainerFromLog` in `Repository` and `AppState`, about twenty messages, no screen calls it); `MediaGc.sources`, a list nothing reads; `restoreDeletion`, without a screen since `5d14083` (check it against Earlier versions first). Use the analyzer and a search for callers; nothing that a test alone calls counts as used. **First pass, 29 November** (wording sweep, sections 1–7): every translation key is used; the English copies kept only for tests (`formatDelay`, `formatCountdown`, `formatExamDate`, `previewInterval`, `Grade.label`, `TagKind.englishLabel`, `deviceDisplayName`) are removed. **Second pass, 29 November** (sections 8–15): the planner's English copies (`relativeWhen`, `plannerWhen`, `formatDayFull`, `formatDayCompact`, `monthName`, `AgendaBucket.title`, `EventKind.label`), the four export functions the export dialog replaced (`exportPageMarkdown`, `exportPagePdfVector`, `exportSectionPdfVector`, `materializeNotebook`, with *Export here*) and `MathItem.searchTerms` (the symbol search scores the same fields itself) are removed. The picture-of-the-page fallback, which lived only in the removed page export, is now in the export dialog's PDF, page by page (owner, 29 November). Still to go, nothing calls them at all: `isLegacyForm`, `blockSchemaFor`, `legacyCardCount`, `GraphClient.throttledFor`, `encodeSections`, `AppState.mirrorOkAt`, `canUndoTree`, `pageAuthors`, `PlannerState.isLocalFile`, `canComplete`, `StudyState.dueCards`, `resetCard`, `GitSync.unpushedCount`, `gitFor`, `materialisedDeletedIds`, `isOperand`. Only tests call: the deletions list (`recentDeletions`, `restoreDeletion`, `NotableDeletion`, and its English kind names in `history.dart`), `toggleTagsPanel` / `toggleTocPanel` / `toggleLinksPanel`, `deleteNotebookEverywhere`, `historyOf`, `historyTroubleFor`, `syncMissingBlobs`, `syncBackfillBlobs`, `lockAll`, `pageStats`. The script is a rough identifier count, so check each by hand |
| ~~**The video player: bundle it, or make it smaller**~~ (owner, 30 November) | **Done 30 Nov: bundled as it is** (the owner: a couple of MB is worth a better and more stable app; no slimming, which risked video failing on machines without a graphics driver). The download, its window, `split_video_engine.dart` and their words are gone; an old downloaded copy in the app folder is deleted at start-up. | *"Should we just be bundling the video player with the app? It does feel a bit weird to have it split separately."* Windows only (macOS bundles it; Linux uses the system's libmpv). Today it is 48 MB on disk in seven files (`VideoEngine.pinnedFiles`): libmpv 29.8 MB, the ANGLE graphics layer 12.8 MB (libGLESv2, libEGL, d3dcompiler_47), a software Vulkan fallback 5.7 MB (vk_swiftshader, vulkan-1) and zlib. Bundling it as is roughly doubles the Windows download for everyone, which is why it was split (v0.7.1). Three ways to look at: **(a) a slimmer libmpv** built with only the formats lectures come in (MP4/H.264, HEVC, WebM/VP9, AV1, AAC, Opus, MP3), likely a third of the size, then bundled; **(b) drop what Windows already has** (`d3dcompiler_47.dll` ships with Windows 10 and 11) and check whether the software Vulkan fallback is ever used; **(c) play through Windows' own media engine** (Media Foundation) instead of libmpv on Windows, so nothing is downloaded or bundled at all, at the cost of a second player to keep working and fewer odd formats (*Open in your usual player* still covers those). Measure (a) and (b) first; (c) is the larger change |
| **Merge notebooks** (owner, 30 November) | M, **built 1 Dec** ([notebook-merge.md](notebook-merge.md)); still open: several `.onepkg` files at once, and *Ungroup* on a group's menu. (owner, 30 Nov: "for sure"). **Also at OneNote import** (owner, 30 Nov): tick several notebooks in the list rather than one at a time, then choose to bring them in as separate notebooks or merged into one. **The UI is to be discussed with the owner before anything is built.** | *"I know several people who create a new notebook for every subject, and after a while … there is no way to easily sort it out."* Bring one notebook into another: its sections (and groups) arrive as sections of the target, nothing is lost, and the source is left untouched until the person chooses to remove it. Questions to settle first: (1) the source arrives as **one group** named after it, or as loose sections (recommend a group, which they can then dissolve); (2) the source is kept, moved to the bin or offered for removal afterwards (recommend kept, with a one-click *Remove the old notebook* afterwards, never automatic); (3) what happens to locked sections (they keep their passcode), flashcard schedules (they come too, by card id) and links between pages (rewritten to the new page ids, the same work the OneNote import already does with `intoNotebook` in `export/import_job.dart`); (4) a section with the same name gets *(2)*, never merged page by page. Undo is the original notebook, so the copy must be complete before anything is offered for removal. Moving a single section or page between notebooks is the same machinery and could come with it |
| **Several equations on one graph** (owner, 29 November) | M, **a future release** (owner, 30 Nov) | *"it would be nice to be able to graph multiple equations on the same graph thing so we can see how they interact with each other."* Not now. Today a graph box holds one equation (`content.latex`) and follows at most one (`content.from`, `editor/graph_block_view.dart`). The shape: a list of curves, each with its own latex, optional `from` and colour, an older single-equation graph read as a list of one (format spec and sync rule updated, older notebooks stay valid). Wanted with it: a colour per curve that is never the only cue (a label at the curve's end), *Add to graph* from an equation's menu when a graph is selected, and where the curves cross shown on hover, which `HoverPoint` in `math/graph_plot.dart` is the start of. Fit the view to all curves together |
| **Review large files** (→ v1.0.4, moved by the owner 1 Dec; asked 30 Nov: from about 5 to 10 MB up, and only a few on screen at once) | M | In *Files and space*, list everything over about 50 MB (videos, files, pictures) with its size, a way to jump to the page and ideally straight to the item, and Delete. Raised with the [storage wording](wording/04-storage.md), rows 21 to 29 |

## For v1.0.4: the AI connector (owner, 1 December)

Found setting up the demo notebook through it. *"Note the limitations you found in MCP … that should
be fixed, this will come in the next version."* The tools are in `app/lib/api/mcp_tools.dart`.

| Item | Size | Notes |
|---|---|---|
| **Make and arrange sections** | S–M | No tool creates a section or section group, or moves or reorders one (`rename_page` renames a section, `move_page` moves pages only). Pages for a new subject had nowhere to go until the owner made the sections by hand |
| **Add pictures, PDFs and files** | M | A picture or slide block needs a `blob` already in the notebook, and no tool takes the bytes |
| **Check every block that is written** | S–M | Types outside the schema (ink, frame, embed, file, video) are accepted as sent, and `describe_block_types` does not give their keys. A window written with `width` and `height` for `w` and `h` was accepted, then showed *Update Openote* |
| **Read a large page in parts** | S | `read_page` has no paging. A page with thousands of strokes came back as 1.3 million characters, even as `layout`: one entry per stroke |

## Pages open slower than wanted (1 December, not placed)

Owner, 1 Dec: *"Pages are still a bit slower to load than id like, but thats a seperate issue not
for now."* Heavy handwriting is the worst case measured.

Every loose stroke is its own object, and opening a page also writes the whole of it out as text to
take its fingerprint (`RustEngine.loadPage`). Measured on a debug build under test: 1,000 strokes
open in about 0.2 s, 4,000 in 0.9 s, 8,000 in 1.4 s. A release build should be quicker; measure one
before deciding.

## SQL over the tables on a page (owner, 1 December, not placed)

The owner's aim, not to be said on the site: a teacher can teach SQL in Openote, and anyone can do
quick sums over a table. Today every table on a page is mounted as a real SQLite table, named by its
first column heading (`editor/code_cell.dart`, `code/code_runner.dart`).

| Item | Size | Notes |
|---|---|---|
| **Name a table by the heading above it** | S–M | The first column heading is an odd name to teach with: a results table whose first column is `student` is queried as `FROM student`. Keep today's name working, so existing pages still run |
| **Let a query change the table on the page** | M–L | `INSERT`, `UPDATE`, `DELETE` and `ORDER BY` only change a scratch copy now. Writing back needs a clear, undoable step (and a guard for cells holding formatting), never a silent rewrite |

## For v1.0.4: search and tags (owner, 1 December)

*"Search will be done properly probably in the next version. We will also improve the tag system then
too, it works fine now though."* Search is off the site and README until then.

| Item | Size | Notes |
|---|---|---|
| **Search every notebook, and land on the match** | M | Today the sidebar box searches the open notebook only (titles, then page text with a snippet, from three characters; `Repository.searchPageContent`). A result opens the page but does not scroll to or highlight the hit. Handwriting is not searched |
| **Tags, improved** | M | Works today. Scope to be agreed with the owner |

## CI: compile the web demo on every push (1 December)

The web build broke on 27 November and nobody knew until the demo was packed on 1 December, because
only `demo.yml`, run by hand, builds it. Add `flutter build web` (or a `dart compile js` check) to
`ci.yml`'s Linux job. Not placed.

## The Openote Server and what it brought up (2 December, planning only)

The server is planned for the next release. Its design, decisions and open questions are in
[server-plan.md](server-plan.md), with the research in [server-research.md](server-research.md).
Ideas raised while planning it that are **not** in its first version, so they are not lost:

| Item | Size | Notes |
|---|---|---|
| **A fuller web version** | XL | Later, by the owner's choice. Must load page by page (school laptops have little memory) and keep files in the browser between visits. Plan §10 |
| **Android on Google Play, and so Chromebooks** | L | Sooner rather than later, but not tied to the server release. Fix the known Android bugs first ([android.md](android.md)); test with Android Studio's Desktop emulator. Plan §10 |
| **Students seeing each other's pointers** | M | Not now (cost and privacy). The live channel is built with a server-side rule so it can be switched on, say within a group. Plan §5.8 |
| **Linked scaffolds across classes, "Compare with scaffold"** | L | After scaffolds exist. Plan §5.9 |
| **Shortening old history (compaction) with a coarse timeline kept** | L | Must keep the writing history (§5.10). Joins the existing "Compact the change log" item above |
| **Signed releases for the app's updater** | S | The release workflow signs `SHA256SUMS` from 2 December (`packaging/signing/`); what is left is the updater checking it. The updater checks a SHA-256 from the same release, which proves the download is whole, not who made it. Same key as the server (plan §2a) |
| **A one-file server for Windows Server without Docker** | M | Bun or Node can build one `.exe`. Plan §3 |
| **Server-side page reading via `onote_core` as WebAssembly** | L | Only if a web version or server-made share links need it. Plan §10 |
| **"Pasted from" source link when pasting from the web** | S–M | Not committed to; off by default if built; may come after the server, whose change log leaves room for a paste source. As OneNote's option; wanted by researchers to track sources. Browsers put the page's address on the clipboard (Windows `SourceURL`, Chrome/Edge and Firefox formats); check each platform. Not tied to the server. Plan §5.10 |
| **Several Node processes for very large schools** | M | Only past roughly 1,500 to 2,000 students writing at once on one Docker server. The design keeps each notebook in one process so it stays possible. Plan §3c |
| **Keeping a page's comments when their text is deleted** | S | Part of comments, noted so it is tested: a comment is never dropped. Plan §5.5a |

## A pencil beside the notebook's name (owner, 2 December, not placed)

In a notebook's details in the manager, the name at the top is renamed by clicking it
(`_NameHeading` in `ui/notebook_details.dart`), but nothing says so: the only hint is the text
cursor on hover, which a touch screen never shows. Put a small pencil icon beside the name, as
the flashcard does for editing, so it reads as editable at a glance. The pencil starts renaming
too, with the click cursor, and goes while the name is being typed. Check the style guide for
icon size and colour, and add the look there first if it has none for this.
