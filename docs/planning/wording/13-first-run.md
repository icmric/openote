# 13. First run and startup: review sheet

**Agreed and applied, 30 November.** Q1: the *Open this notebook* file stays
English, as file names usually do. Q2: the system's error goes under
**Details (advanced)** for rows 11, 19 and 24. The save check now returns a
kind of problem (`WriteProblem`) rather than an English sentence, worded on
the screen. Row 26 uses the menu names from Microsoft's own help article in
each language (read 30 November); where that article's link text and body
text differ, the step uses the shorter, on-screen form.

*merge* means two entries become one. *cut* means it goes. “English only” means
it has no translation today.

## Checked 29 November, against the app as it is now

The sheet matches the app row for row; nothing has been added or removed. Rows
1–15 are translated today; rows 16–29 are English only. The two startup
screens already load every language, so nothing stands in the way of
translating them.

**Q2. The raw error after rows 11, 19 and 24.** *Couldn't read that file*,
*Couldn't save here* and *Couldn't copy the notebooks* each put the system's
own error text after them, in English. Section 10 (a failed update) and
section 12 (AI helpers) put that under **Details (advanced)**. Recommendation:
the same here, so row 19 reads **Openote couldn’t save here.** with the reason
folded away.

**Note on row 28.** The *couldn't start* screen shows the error in full, not
folded. That screen exists only to be reported, so it stays visible. It now
says to include it in the report, rather than *Details below*.

**Note on row 29.** The sentence about left-out handwriting is added to the
message after a OneNote import (*Imported … from OneNote*), which is
translated; only this last sentence is English. The number goes, as proposed.

**How rows 17–19 are built.** They are chosen by the save check in the store,
which has no language. They will become a kind of problem, worded where they
are shown, as the calendar's and OneNote's were in sections 8 and 9.

**Row 26.** The Windows menu names (*Virus & threat protection*, *Controlled
folder access* and so on) will be the ones Windows uses in each language,
checked against Microsoft's help pages when this is applied.

## Questions

**Q1.** Each notebook folder holds a file named **Open this notebook**. Translating
it would leave two such files when the language changes. Recommendation: keep it
in English.

## Welcome screens

| # | Now | Proposed |
|---|---|---|
| 1 | Bring notes over from OneNote | **Import from OneNote** |
| 2 | Sign in to Microsoft and pick a notebook. Nothing to export first, and it works on any device. (the card’s main button chooses a file) | **Choose an exported file, or sign in to Microsoft.** |
| 3 | Choose file… | **Choose file** |
| 4 | Start a fresh notebook | **New notebook** |
| 5 | An empty notebook, ready to write in. You can always bring notes over later. | **An empty notebook. You can import notes later.** |
| 6 | Start fresh | **Create** |
| 7 | Drive, OneDrive, iCloud, Dropbox, Syncthing, a NAS — or a GitHub repository. | **Google Drive, OneDrive, iCloud, Dropbox, Syncthing or GitHub.** |
| 8 | Set up… | **Set up** |
| 9 | Keep going — this runs in the background, and the card in the corner will say when it's done. | **Carry on. The card in the corner shows when it’s done.** |
| 10 | OneNote import needs the native core, which this build does not include. | **This copy of Openote can’t import OneNote files.** |
| 11 | Couldn't read that file: {reason} | **Couldn’t read that file. {reason}** |

## Welcome tour

| # | Now | Proposed |
|---|---|---|
| 12 | The page is a canvas | **Write anywhere** |
| 13 | Click anywhere and start typing — a box appears where you clicked, and only once you type. Move one by the bar along its top, and drag pictures in from anywhere. | **Click anywhere and type. Move a box by its top bar, and drag pictures in.** |
| 14 | Maths and drawing, in with the words | **Maths and drawing** |
| 15 | Type 1/2 or press Alt+= and it builds up as real notation as you write, in a box of its own or mid-sentence. The Draw tab takes a pen, a finger or the mouse. | **Press Alt+= for an equation, and 1/2 becomes a fraction. Draw with a pen, finger or mouse from the Draw tab.** |

## When Openote can't save to its folder (English only)

| # | Now | Proposed |
|---|---|---|
| 16 | Openote cannot save to this folder | **Openote can’t save to this folder** |
| 17 | Windows Defender is blocking Openote from saving into this folder. Its ransomware protection — "Controlled folder access" — guards Documents, and Openote is not on its list of allowed programs. | **Windows Security’s “Controlled folder access” is blocking Openote.** |
| 18 | Openote is not allowed to save into this folder. | **Openote isn’t allowed to save here.** |
| 19 | Openote could not save into this folder: {reason} | **Couldn’t save here. {reason}** |
| 20 | Your notebooks are in: {folder} | Same |
| 21 | Nothing has been lost and nothing has been changed — Openote can read your notes, it just cannot save into this folder. | **Your notes are safe and unchanged.** |
| 22 | Copy my notebooks somewhere Openote can save | **Copy notebooks** |
| 23 | Copies them to {folder}. The originals stay exactly where they are. | **Copies them to {folder}. The originals stay.** |
| 24 | That did not work: {reason} | **Couldn’t copy the notebooks. {reason}** |
| 25 | Or allow Openote to save where it is | **Or allow Openote to save here** |
| 26 | 1. Open Windows Security, then Virus & threat protection. 2. Under Ransomware protection, choose Manage ransomware protection. 3. Choose Allow an app through Controlled folder access, then Add an allowed app, and pick Openote. 4. Start Openote again. | Same steps, using Windows’ own menu words in each language, checked against Microsoft’s help pages |

## When Openote can't start (English only)

| # | Now | Proposed |
|---|---|---|
| 27 | Openote couldn't start | Same, with a curly apostrophe |
| 28 | Something failed while opening your workspace. Your notes are not affected. Details below — please report this. | **Your notes aren’t affected. Report the problem and include the details below.** |
| 29 | {count} ink strokes could not be decoded and were left out. | **Some handwriting couldn’t be read and was left out.** |

## Also in the same change

- The welcome screen shows the finished import message in your language, not in
  English.
- The line stored in a page for older versions of Openote (*update Openote to see
  the table*) stays in English, as it is part of the file.

## Staying as they are

Sync with another device · Not one of the above? Choose the folder yourself. ·
Sign in · Your notebook is ready · Importing {file} · OneNote notebook package ·
Your notes belong to you (and its text) · Start writing · Next · Skip · Open ·
Copying your notebooks…
