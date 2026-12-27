# What Openote does that OneNote doesn't

A running list of the things that make Openote its own app and not only an open-source copy of
OneNote. Use it for demos, the README, the site and release posts. **Add a row whenever something
lands that OneNote has no answer to.** Keep each row short and true. Before a claim goes public, check it against
the current OneNote. Anything not yet checked is marked *(check)*.

Started 1 December 2026 (owner: *"it's actually its own thing and has features OneNote doesn't"*).

## Things OneNote has no version of

| | What | Where it lives | A ten-second demo |
|---|---|---|---|
| 1 | **See a page as it was, and restore just the parts you want.** The earlier version is drawn as a page, beside today's, with what changed marked. Bring back one box, a few changes, or the whole page. OneNote's page versions are a whole old copy: restore all of it, or copy bits across by hand. | `ui/earlier_versions_dialog.dart`, `version_page_view.dart`, `version_rows_view.dart` | Delete a paragraph and draw over a diagram. Open Earlier versions and bring back only the paragraph. |
| 2 | **Code that runs.** JavaScript and SQL cells run in a sandbox on the page, with the output under them. | `lib/code/` | A SQL cell over a small table, then change a value and run it again. |
| 3 | **A code editor in the page**: syntax colours, a monospaced box, and indentation that behaves. OneNote only has pasted text or add-ins. | code block | Paste a function and see it coloured. |
| 4 | **Live windows onto another page.** A region of one page shown on another, always current, and a click goes to the source. OneNote's nearest thing is a link. | `embed` block | Put a formula sheet's corner on every revision page. Edit the source and see every window follow. |
| 5 | **Flashcards from your own notes**, with spaced repetition, a study panel, a badge only when a review is due, and Anki export. | `lib/study/`, `flashcard` block | Make three cards inline in a lecture page, then study them. |
| 6 | **A task board** (columns of cards you drag) as a box on any page. | `board` block | Put a board for assignments on the subject's front page. |
| 6b | **Diagrams that stay joined.** Flowcharts, mind maps, databases and more, as boxes on the page: press + for the next step, and arrows follow when a shape moves. Step through one, tidy it, or open one from Visio, draw.io, Excalidraw, Obsidian or Mermaid. OneNote has loose lines and shapes. | `shape`, `connector` blocks | Draw three steps with + and drag the middle one. |
| 6c | **Charts that follow a table.** Fourteen kinds, from a table on the page or their own numbers. Delete the table and the chart stays. | `chart` block | Right-click a table, Diagram, Bar, then change a number. |
| 7 | **Graphs and plugged-in values from an equation**, offline, as boxes that stay live when the equation changes. *(check against OneNote's Math Assistant, which graphs online.)* | `graph`, `substitute` blocks | Graph y = x² − 3, then change the 3. |
| 8 | **A planner with exam dates and reminders**, calendars from .ics links, beside the notes. | `lib/planner/` | Add an exam date and see the countdown. |
| 9 | **AI helpers that you choose.** A built-in MCP server lets any assistant (Claude, a local model) read and write your notebooks on your own machine. OneNote's Copilot is Microsoft's only, and paid. | `lib/api/` | Ask an assistant to turn a page into flashcards. |
| 10 | **Sync through any folder, with no account and no server.** Any folder your cloud already keeps in step will do (Drive, Dropbox, OneDrive, a USB stick). Each device writes only its own log, so two devices never fight over a file. | `lib/sync/`, ADRs | Edit on two devices and watch both arrive. |
| 11 | **Merge two notebooks into one**, and import several OneNote notebooks at once, kept separate or merged. *(check: OneNote can move sections, but has no merge.)* | `ui/merge_dialog.dart` | Merge "Biology" and "Bio notes". |
| 12 | **Backups on this device, with Restore**: a switch per notebook and five copies a day, shown on the same restore screen. | `sync/mirrors.dart`, `ui/backups_dialog.dart` | Turn backups on, then restore yesterday's copy. |
| 13 | **Hold the pen still to erase.** No button and no flipping the pen. | `page_canvas.dart` `kHoldToEraseDelay` | Write a word, hold the pen on it, rub it out. |
| 13b | **Draw a shape and hold still: it is neat, and part of the diagram.** A rough box beside a diagram becomes the next shape in it, in the pen's colour, and a rough arrow joins two. OneNote neatens shapes, but they stay loose. | `ink/sketch.dart`, `state/sketch_ops.dart` | Draw a box under a diagram's shape, hold, then draw an arrow between them. |
| 14 | **Review writing**: every spelling, grammar and punctuation suggestion on the page in one panel, with Fix all as one undo step. The marks are safe for colour-blindness by default, and every kind also has its own line style. | `spell/writing_review.dart`, `ui/review_panel.dart` | Paste a rough paragraph and fix it all with one click. |
| 15 | **A marker under a word the app corrected.** One click puts back what you typed. | `editor/fix_notice.dart` | Type "teh" and put it back. |

## Things OneNote has, done differently

| | What | How Openote differs |
|---|---|---|
| 16 | **Infinite canvas *or* a set page size** | Each page can be an endless canvas or a fixed paper size. *(check: OneNote has a Paper Size setting under View. The difference to claim is probably how the two are mixed in one notebook and printed. Confirm before advertising.)* |
| 17 | **Maths** | Typed in a line (`sum_(i=1)^n`) and shown in 2-D as you type. Solved offline, for free, with no account. |
| 18 | **Markdown as you type** | `**bold**`, `# heading`, lists and tables become formatted where you type them, with no raw asterisks left behind. OneNote has no Markdown. |
| 19 | **Export** | PDF, a folder of Markdown files, or one Openote file that opens as a new notebook, for a page, section, group or notebook. Your notes are never locked in. |
| 20 | **Open format** | A notebook is a documented folder of files that you can read without the app. |
| 21 | **Linux, and older Macs** | A native Linux app, and macOS back to 10.15 (Catalina) on Intel. OneNote has no Linux app. On the Mac, Microsoft 365 supports only the three newest macOS versions, which in December 2026 means **macOS 15 (Sequoia) and later**. That still covers Intel Macs from about 2018 to 2020, but nothing older: a 2014 to 2017 Mac is stuck on an old OneNote, and since July 2026 those versions run with reduced functionality. Claim *"runs on Macs OneNote no longer supports"*, not *"OneNote doesn't support Intel"*. Re-check each September, when Microsoft drops a version. |
| 22 | **Themes and interface size** | A theme catalogue (True Black, two high-contrast palettes, and others) and the whole window scaled from 75 to 200 per cent. |
| 23 | **Tables inside sentences** | A table sits in the flow of text, not only as its own box. |
| 24 | **Free and open source** | Every feature, with no subscription tiers. |

## Don't claim these

Things that sound like differences but aren't, so they never end up in an advert:

- Several notebooks in one sidebar, and moving sections between notebooks: OneNote does both.
- Password-protected sections: OneNote has them, and Openote's lock is not encryption (beta).
- Spell check on its own: OneNote has Microsoft Editor. Claim the review panel and its colour-blind-safe marks (rows 14 and 15), not spelling.
- PDF printouts you write on: OneNote does this too. The difference is only in details.
