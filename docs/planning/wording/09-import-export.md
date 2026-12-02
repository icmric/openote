# 9. Import and export: review sheet

**Agreed and applied, 29 November 2026.** Every row as proposed, Q1 yes
(lines written into exported files are in the reader's language), and row 1
as **This page and its {count} subpages** (owner: "is there a reason we repeat
pages?" — no; the count is now of the subpages alone, so it cannot be read as
pages plus subpages).

Notes from applying it:

- The OneNote problems (rows 49–64) are stored as a kind (`GraphProblem`) and
  said where they are shown, like the calendar's. Microsoft's own words, when
  it gives them, are carried through as **Microsoft said: {reason}**.
- The import card no longer keeps an English copy of what it says
  (`ImportJob.message` is gone); everything it reports is a stage, worded in
  the reader's language, and the welcome screen shows the same words. A
  failed file import keeps its technical reason under **Details (advanced)**
  on the card.
- The page the browser shows after signing in to Microsoft is in the
  reader's language too.
- What a file import brought (*332 pages, 40 pictures and 12 tags*) uses the
  reader's thousands separator and "and"; "ink strokes" became
  **handwriting strokes**.
- Names given to things that arrive with none (*Untitled notebook*,
  *Section*, *Imported page*, *File*) come from the reader's language, inside
  the import's own isolate too.
- Left in English, knowingly: the import writer's two technical lines (shown
  only under Details), and *(BETA)*.

## Changed since this sheet was drafted (checked 29 November)

- **Row 11** (*Saved to {path}*): section 6 already made **Saved to {path}**
  for *Save picture as*. The merge folds *Exported to {path}* into it and adds
  the full stop, so both say the same.
- **Row 12** (*Couldn’t save the file*): section 6 made *Couldn’t save the
  copy: {error}* for pictures. The merge makes all three one message.
- **Row 14**: *Export here* is gone. The folder export that used it was dead
  code and was removed. Only *Import this folder* is left to translate.
- **Row 65** (*That PDF hasn’t arrived yet*): already exists from section 6,
  so this just reuses it.
- **The date on an exported PDF page** is still English and 12-hour, and now
  differs from the screen, which since section 6 says *Mon 3 Nov 2026* in the
  reader's language and clock. This change makes it use the same helper as the
  screen.

## New rows

| # | Now | Proposed |
|---|---|---|
| 67 | Window onto: {title} / another page (a window, in a PDF, English only) | **Window: {title}** / **Window** |
| 68 | some pages are still to come (unfinished import, English only) | **Some pages are still to come.** |
| 69 | This page couldn’t be exported. Open it in Openote and export it on its own. (new on 29 November: the PDF’s stand-in for a page it could not draw) | Same |
| 70 | 1 page is in as a picture, as it couldn’t be drawn normally. (new, after an export) | Same |
| 71 | 1 page couldn’t be exported. Open it and export it on its own. (new, after an export) | Same |

**Q1 in detail.** The lines written into exported files today, all English:

| # | Now | Proposed |
|---|---|---|
| 72 | Column (a table's header in Markdown) | **Column**, in your language |
| 73 | Graph of {equation} (Markdown, and Obsidian Canvas) | Same, in your language |
| 74 | Window onto a page with a passcode (Markdown) | **Window onto a locked page** |
| 75 | Window onto [{title}] (Markdown) | **Window: [{title}]** |
| 76 | Markdown can't show the drawing on this page ({count} strokes). Export it as a PDF to see it. | **Markdown can’t show this page’s drawing. Export it as a PDF to see it.** |
| 77 | ~~This page also contains {count} ink strokes (see page.inkml …)~~ | *Gone: it was in a second Markdown builder that only the removed folder export used. Removed with it.* |

*merge* means two entries become one. *cut* means it goes. “English only” means
it has no translation today.

Throughout, from the word list: **import** (not *bring over*), **file** (not
*attachment*), **page and subpages** (not *page group*).

## Questions

**Q1.** A few lines are written into exported files (such as *Column* and a note
that Markdown can’t show a drawing). They are English only. Recommendation:
write them in your language.

## Export window

| # | Now | Proposed |
|---|---|---|
| 1 | The whole page group, {count} pages | **Page and subpages: {count} pages** |
| 2 | Choose where to save… | **Save as** |
| 3 | There is nothing to export here. | **Nothing to export.** |
| 4 | {count} pages with a passcode are left out, because they are locked. | **{count} locked pages are left out.** |
| 5 | Some pictures or files are still arriving from the cloud, so the copy does not have them. | **Some files haven’t arrived from the cloud, so the copy doesn’t have them.** |
| 6 | Exporting… page {done} of {total} | **Exporting page {done} of {total}…** |
| 7 | PDF — picture of the page | **PDF (as a picture)** |
| 8 | For Obsidian Canvas (.canvas) | **Obsidian Canvas (.canvas)** |
| 9 | Just the drawing (.inkml) | **Drawing only (.inkml)** |
| 10 | Print… | **Print** |
| 11 | Exported to {path} / Saved to {path} | **Saved to {path}.** (*merge*) |
| 12 | That couldn't be saved: {reason} / That copy didn't save: {reason} | **Couldn’t save the file. {reason}** (*merge*) |
| 13 | That folder already exists | **That folder already exists.** |
| 14 | Export here / Import this folder (the folder chooser’s button, English only) | Same, in your language |
| 15 | Openote page / Openote section (name of a print job) | **Page** / **Section**, in your language |

## Opening an Openote file

| # | Now | Proposed |
|---|---|---|
| 16 | That file has no pages in it. Nothing was added. | **That file has no pages. Nothing was added.** |

## OneNote window

| # | Now | Proposed |
|---|---|---|
| 17 | Use a file you exported | **Use an exported file** |
| 18 | No signing in, and the closest copy: tables keep their exact widths. You will need OneNote on Windows to export the notebook first. | **The closest copy, with no sign-in. First export it with OneNote on Windows.** |
| 19 | Pick a notebook and it comes straight over, with nothing to export first. Works on any device. | **Choose a notebook. There’s nothing to export first.** |
| 20 | Openote will read your notebooks from OneNote. It cannot change them. | **Openote only reads your notebooks. It can’t change them.** |
| 21 | Tables are fitted to the page rather than kept at their exact widths, and text colour and font are not carried over. | **Table widths, text colour and fonts may change.** |
| 22 | Use a different account | **Use another account** |
| 23 | No notebooks were found on this account. | **No notebooks on this account.** |

## While importing

| # | Now | Proposed |
|---|---|---|
| 24 | Bringing your notes over | **Importing notes** |
| 25 | Your notebook is empty until the first pages arrive. They show up in the sidebar … there is no need to wait here. | **Pages appear in the sidebar as they arrive. You can use them straight away.** |
| 26 | Hide this / Keep importing, hide this | **Hide** (*merge*) |
| 27 | Looking through your notebook… | **Checking notebook…** |
| 28 | Found {count} sections — seeing what is in them… | **Found {count} sections. Checking them…** |
| 29 | {count} pages to bring over. Starting now… | **{count} pages to import. Starting…** |
| 30 | Microsoft has asked Openote to slow down — carrying on in {seconds}s. Nothing already brought in is lost. | **Microsoft asked Openote to slow down. Continuing in {seconds}s.** |
| 31 | … carrying on in a moment … | **Microsoft asked Openote to slow down. Continuing soon.** |
| 32 | Bringing in "{name}" — {done} of {total} pages… | **Importing “{name}”: {done} of {total} pages…** |
| 33 | Stopped — kept the {count} pages already brought in. You can finish it whenever you like. | **Stopped. {count} pages were imported. You can finish later.** |
| 34 | That notebook had no pages in it. | **That notebook has no pages.** |
| 35 | Imported {count} pages, but could not bring {detail}. | **Imported {count} pages. Not imported: {detail}.** |
| 36 | {count} sections (Openote will go back for them) / {count} pages (Openote …) / handwriting on {count} pages / {count} pictures / {count} attachments (English only) | **{count} sections, to be retried** / **{count} pages, to be retried** / **handwriting on {count} pages** / **{count} pictures** / **{count} files** |
| 37 | {detail} The {count} pages already brought over are here. Openote will finish the rest on its own later, or you can start it again whenever you like. | **{detail} {count} pages are here. Openote will finish the rest later.** |
| 38 | Something went wrong partway through, but the {count} pages already brought over are here … | **Something went wrong. {count} pages are here, and Openote will finish the rest later.** |
| 39 | That notebook could not be brought over. | **Couldn’t import that notebook.** |
| 40 | Couldn't read that file — it has no location on disk. | **Couldn’t read that file.** |
| 41 | Imported {pages} — {count} sections could not be read. | **Imported {pages}. Couldn’t read {count} sections.** |
| 42 | Couldn't read any sections from that file. / the import produced nothing readable | **Couldn’t read anything in that file.** (*merge*) |
| 43 | Couldn't import: {reason} / The import failed: {reason} | **Couldn’t import the file.** with the reason under *Details (advanced)* (*merge*) |
| 44 | the import stopped unexpectedly | **The import stopped unexpectedly.** |
| 45 | Imported the first {count} rows — the file has {total} (a table block caps at {rows}×{columns} to keep the page fast). | **Imported {count} of {total} rows. A table holds up to {rows} × {columns}.** |

## An unfinished import (English only)

| # | Now | Proposed |
|---|---|---|
| 46 | You stopped this import with {count} pages still to come. | **Import stopped with {count} pages to go.** |
| 47 | This notebook is still arriving — {count} pages to go. Microsoft asked Openote to slow down. | **Still importing: {count} pages to go.** |
| 48 | Leave it | **Don’t finish** |

## OneNote problems (English only)

| # | Now | Proposed |
|---|---|---|
| 49 | You are not signed in to Microsoft any more … / Your Microsoft sign-in has expired … / That sign-in has expired. Please sign in again. | **Your Microsoft sign-in expired. Sign in again.** (*merge*) |
| 50 | This build of Openote has no Microsoft sign-in set up. | **This copy of Openote can’t sign in to Microsoft.** |
| 51 | Openote could not open your browser to sign you in. | **Couldn’t open your browser to sign in.** |
| 52 | The sign-in was not finished, so nothing was imported. / The sign-in window closed before it finished. | **Sign-in wasn’t finished, so nothing was imported.** (*merge*) |
| 53 | Openote could not sign you in (page in the browser) | **Sign-in failed** |
| 54 | You are signed in | **Signed in** |
| 55 | That sign-in did not match the one Openote started(, so it was refused). | **That sign-in didn’t match, so it was refused.** |
| 56 | Openote could not reach Microsoft … / Openote lost its connection to Microsoft … / Microsoft stopped responding partway through … | **Couldn’t reach Microsoft. Check your internet. Imported pages are safe.** (*merge*) |
| 57 | Microsoft sent something Openote could not read. | **Couldn’t read Microsoft’s reply.** |
| 58 | Your organisation has not approved Openote yet. A university or workplace account may need an administrator to allow it. | **Your organisation hasn’t approved Openote. An administrator may need to allow it.** |
| 59 | Microsoft would not accept this copy of Openote. This is a problem with the app rather than with your account — please report it. | **Microsoft refused this copy of Openote. It isn’t your account. Report this problem.** |
| 60 | Microsoft needs you to approve access before Openote can read your notebooks. / Openote was not given permission to read your notebooks. | **Openote needs your permission to read your notebooks.** (*merge*) |
| 61 | Microsoft would not complete the sign-in. | **Microsoft didn’t finish the sign-in.** |
| 62 | Microsoft is limiting how fast Openote can read this account … / Microsoft is asking Openote to slow down … / Microsoft is having trouble at the moment … | **Microsoft is busy. Try again later.** (*merge*) |
| 63 | A page could not be read from OneNote. / OneNote could not be read just now. | **Couldn’t read from OneNote.** (*merge*) |
| 64 | Microsoft would not allow Openote to read that notebook. | **Microsoft won’t let Openote read that notebook.** |

## PDF viewer (English only)

| # | Now | Proposed |
|---|---|---|
| 65 | The PDF isn't on this device yet — still syncing? | **That PDF hasn’t arrived yet. Try again after it syncs.** (*merge* with the Page sheet) |
| 66 | PgUp / PgDn turns pages · drag to select, Ctrl+C copies | **Page Up and Page Down turn pages. Drag to select, Ctrl+C to copy.** |

## Also in the same change

- Names given to things with none (*Untitled notebook*, *Section*, *Imported
  page*, *Attachment*) are translated, and *Attachment* becomes **File**.
- Month and day names in PDF export come from the shared place.
- The English copies of the import messages go. The screens use the translated
  ones.

## Staying as they are

Export · Page · Section · Group · Notebook · {count} pages · A copy as it is now.
· PDF · One document, pages in order. · Markdown · Plain files in a zip. No
handwriting or drawings. · Openote file · Opens as a new notebook in Openote.
Nothing left out. · More formats for one page · About {size} when saved · Save as
a folder of files instead of a zip · Opened “{title}” as a new notebook. · That
isn’t an Openote file, or it is damaged. Nothing was added. · That file was made
by a newer Openote. Update Openote to open it. · Which notebook? · Sign in to
Microsoft · Continue with Microsoft · (BETA) · Waiting for your browser… ·
Looking for your notebooks… · Reading the notebook… · Signing in to OneNote… ·
Reading the section… · Importing page {done} of {total}… · Importing {count}
pages… · Importing “{name}”… · Stopping… · Import cancelled. · Import failed ·
Notebook ready · Stop import · Cancel · Dismiss · Open notebook · Finish now ·
{done} of {total} pages · You can close this tab and go back to Openote. ·
Stopped. · That notebook is no longer in OneNote. · Close
