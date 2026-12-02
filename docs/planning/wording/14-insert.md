# 14. Insert: review sheet

**Agreed and applied, 30 November.** Q1: each thing is named itself (video,
file, PDF, link), on the Insert menu and on the page. Q2: a new board's
columns are written in the maker's language and never translated again (they
were already editable: click a column's title). Q3 and Q4: the video player
download is translated while it stays separate; whether to bundle it is on the
backlog. Rows 8 and 9 say **the PDF**, and *Couldn't add the video* likewise.
Row 42 ends at **a one-time download of about {size}.** Errors shown in a
notice carry a **Details** button that opens the system's words under
Details (advanced) (`showProblemToast`). A code box's output labels
(*Output*, *Error*) and *Done. Nothing was printed.* were translated with it.

Covers the Insert menu and the boxes it makes: files and PDFs, video (and the
video player download), the link window, code and boards. About 120 English
messages; the Insert menu itself is already translated.

*merge* means two entries become one. *Details* means the system's own error
goes under **Details (advanced)**, as agreed for sections 10 and 12.

## Questions

**Q1. What a video, file or PDF box is called.** The word list says *card* is
only a board item, but these boxes call themselves cards today (*This card has
no file*, *As a card — open in a popup*, *A link gets a card*).
Recommendation: no new word. Name the thing itself: *video*, *file*, *PDF*,
*link* (rows 6, 38, 57).

**Q2. A new board's columns.** *To do*, *Doing* and *Done* are written into
the notebook when a board is made. Recommendation: write them in the language
of whoever makes the board. After that they are the person's own words, like a
page title, and someone reading the notebook in another language sees them as
written.

**Q3. Errors from the video player download and from running code.** The
technical reasons (*the download server answered 404*, *archive is missing
…*) stay in English under Details (advanced), since they are for a bug
report. The sentence above each is translated.

**Q4. The Linux video message** (*Playing here needs one more package*) holds
install commands. Recommendation: translate the sentences, leave the commands
as typed.

## Insert menu (translated today)

| # | Now | Proposed |
|---|---|---|
| 1 | Write · Bring in · Link up (group headings) | Write · Bring in · **Links** |
| 2 | Link… | **Link** |
| 3 | Window | Same |
| 4 | Columns of cards you move along · A lecture recording, or any web link · CSV or Excel | Same |
| 5 | One page per slide · Printout on this page | Same |
| 6 | As a card — open in a popup | **As a file to open** (Q1) |
| 7 | Imported {count} slides onto this page — pick the pen and write on them. The slide text is searchable. | **Imported {count} slides onto this page. Write on them with the pen, and search their text.** |
| 8 | PDF import failed: {reason} | **Couldn’t import that PDF.** (*Details*) |
| 9 | That PDF couldn't be read. | **Couldn’t read that PDF.** |

## Insert errors (English only)

| # | Now | Proposed |
|---|---|---|
| 10 | Couldn't open the file picker: {error} | **Couldn’t open the file picker.** (*Details*) |
| 11 | That file has no rows in it. | Same |
| 12 | That video couldn't be copied in: {error} | **Couldn’t add that video.** (*Details*) |
| 13 | No other pages to link to yet. | **No other pages yet.** |
| 14 | Opening PDF… · Importing page {n} of {total}… | **Opening the PDF…** · Same |

## Files and PDFs (English only)

| # | Now | Proposed |
|---|---|---|
| 15 | Open with the default app | **Open in your usual app** (matches the video's *Open in your usual player*) |
| 16 | Save a copy… (file, PDF and video) | **Save a copy** (*merge*) |
| 17 | Open — text is selectable (a PDF whose pages aren't counted yet) | **Open to read and copy** |
| 18 | {n} pages — open to read and copy | **{n} pages. Open to read and copy.** |
| 19 | Not a link this can open | **Openote can’t open this link** |
| 20 | That link couldn't be opened. | **Couldn’t open that link.** |
| 21 | That attachment is missing. (twice) | **That file is missing.** (*merge*) |
| 22 | No app is registered for that file type — use “Save a copy…”. / No app on this device opens that kind of file. (video) | **No app on this device opens this kind of file. Save a copy instead.** (*merge*) |
| 23 | Couldn't open that attachment: {error} | **Couldn’t open that file.** (*Details*) |
| 24 | Run this file? | Same |
| 25 | This attachment is a program, not a document — opening it runs it. If the notebook came from someone else or was imported, only continue if you know what this is. | **This file is a program, so opening it runs it. Only run it if you know what it is and where it came from.** |
| 26 | Cancel · Save a copy instead · Run it | Same |
| 27 | That copy didn't save: {error} (twice) / That copy didn't finish: {error} (video) | **Couldn’t save the copy.** (*merge*, *Details*) |
| 28 | Saved to {path} (file and video) | Same (*merge*) |
| 29 | PDF not here yet — still syncing? | **Not here yet. It may still be syncing.** |
| 30 | Missing image | **Picture missing** |

## Video (English only)

| # | Now | Proposed |
|---|---|---|
| 31 | Recording (a new recording's name) | Same |
| 32 | Close the player · Play here · Open in your usual player | Same |
| 33 | Play here — gets the video player first | **Play here. Gets the video player first.** |
| 34 | Why can this not play here? | **Why can’t this play here?** |
| 35 | This card has no file | **This video has no file** (Q1) |
| 36 | The file is not in this copy of the notebook | **This video isn’t in this copy of the notebook** |
| 37 | That would not play: {reason} | **Couldn’t play this video.** The reason goes in the *Why can’t this play here?* window |
| 38 | {size} · saved on this device · needs the video player once · {size} · plays in your usual player | Same |
| 39 | Playing here needs one more package (Linux), and its install steps | Same (Q4) |

## The video player download (English only)

| # | Now | Proposed |
|---|---|---|
| 40 | Play videos inside Openote | **Play videos in Openote** |
| 41 | That did not download | **Couldn’t download it** |
| 42 | Your video is already saved on this device, inside this notebook. To show it here in the page rather than in another window, Openote needs its video player — a one-off download of about {size} that then works for every video, on every notebook, for good. | **Your video is saved in this notebook, on this device. To play it in the page, Openote needs its video player: a one-time download of about {size}, for every video and notebook.** |
| 43 | You can skip this. "Open in your usual player" and "Save a copy…" work either way, and nothing about your video changes. | **You can skip this. Open in your usual player and Save a copy still work.** |
| 44 | Not now · Close · Get it · Try again | Same |
| 45 | Starting · Getting the video player · Checking the download · Finishing · Done | Same |
| 46 | Openote could not find anywhere on this device to keep the video player. | **Couldn’t find a place on this device for the video player.** |
| 47 | The video player did not finish downloading. Check your connection and try again — nothing on this device was changed. | **The download didn’t finish. Check your internet and try again. Nothing was changed.** |
| 48 | The video player that arrived is not the one Openote expected. … / The video player that arrived did not check out, so Openote has not installed it. … | **The download was damaged, so nothing was installed. Try again.** (*merge*) |
| 49 | Openote could not save the video player. There may not be enough room on this device. Nothing else was changed. | **Couldn’t save the video player. This device may be out of space. Nothing else was changed.** |
| 50 | Details (advanced) (its own copy) | The shared fold from section 12 |

## The link window (English only)

| # | Now | Proposed |
|---|---|---|
| 51 | Embed a video or link | **Add a video or link** |
| 52 | A link gets a card that opens in your browser — right for a lecture on Panopto or YouTube, which is a web page rather than a file anything here can play. | **A link opens in your browser. Use it for a lecture on Panopto or YouTube.** (Q1) |
| 53 | That needs to be an http or https link. | **Use a web address that starts with http or https.** |
| 54 | Link · https://… | Same |
| 55 | Label (optional) | **Name (optional)** |
| 56 | Lecture 7 — Truth Tables (example in the field) | **Lecture 7: Truth tables** |
| 57 | Use a file on this device… | **Choose a file** |
| 58 | Cancel · Add link | Same |
| 59 | Copying into the notebook · {percent}% of {size} · Cancel | Same |

## Code (English only)

| # | Now | Proposed |
|---|---|---|
| 60 | Run  (Ctrl+Enter) | **Run (Ctrl+Enter)**, with each language's key name (section 11) |
| 61 | Copy code · Language · Run · Showing the first {n} rows. | Same |
| 62 | Clear the output | **Clear output** |
| 63 | Runs on this device · C family · Common languages · Web pages · Data files · Terminal · Plain · Plain text (the language list's groups) | Same. Language names (Python, C++) stay |
| 64 | Could not start the run: {error} | **Couldn’t run this code.** The error follows on the next line of the output (Q3) |
| 65 | The run produced nothing readable. | **The code didn’t print anything readable.** |
| 66 | Stopped — the run was still going after {n} s. | **Stopped after {n} seconds.** |
| 67 | No runner for {language}. | **{language} can’t run on this device.** |
| 68 | SQL could not be run safely on this device, so it was not run. | **SQL can’t run safely on this device, so it didn’t run.** |
| 69 | Done. | Same |
| 70 | Tables on this page: {names} · (none — put a table block on the page) | Same · **None yet. Add a table to this page.** |
| 71 | Running code is not available in this build. | **This copy of Openote can’t run code.** (as sheet 13, row 10) |
| 72 | … output truncated at {n} KB. | **Output cut off at {n} KB.** |
| 73 | Run this code? · Code runs on your device, and Openote can’t fully contain it. Only run code you trust. · Run · Don't run · Don't show this again | Same (translated today) |

## Boards (English only)

| # | Now | Proposed |
|---|---|---|
| 74 | To do · Doing · Done (a new board's columns) | Same, in the maker's language (Q2) |
| 75 | Edit card · Delete card · Add a column · New column | Same |
| 76 | Remove this empty column | **Delete this empty column** (word list: *Delete* inside a page) |

## Also in the same change

- *Save a copy* and the file-is-missing lines are one message each instead of
  two or three.
- The video player window's *Details (advanced)* becomes the shared fold.
