# Wording sweep

Agreed with the owner, 26 November 2026. The English is reworked section by
section, then translated. The names and writing rules are in the style guide,
§11.2 and §11.3.

## How each section goes

1. A review sheet: current English, proposed English, and what is cut, merged or
   moved to a tooltip. The owner marks it up. No code changes yet.
2. One change puts in the agreed English and all six translations, moves any
   English still written into the code into the translation files, and lowers the
   baseline in `english_text_ratchet_test.dart`.
3. Remove translation keys the section no longer uses.

## Before section 1

- Widen `english_text_ratchet_test.dart`: it misses much of the English still in
  the code (roughly 550 lines found on 26 November, against the 202 it counts).

## Sections, in order

Counts are approximate, from 26 November.

| # | Section | What's in it | Translated | In code | Status |
|---|---|---|---|---|---|
| 1 | Sidebar | Notebooks, sections, pages, menus, passcodes | 146 | 10 | |
| 2 | Notebooks | Manager, details, opening problems | 61 | 20 | |
| 3 | Sync | Cloud folders, mirrors, backups, git, status dot | 128 | 70 | |
| 4 | Storage | Save failures, tidying and updating storage | 15 | 90 | |
| 5 | Toolbar | Toolbar, colours, fonts, pens | 101 | 7 | |
| 6 | Page | Right-click menus, links, tables, tags, spelling, drag and drop, windows | 74 | 60 | |
| 7 | Study | Flashcards, exams | 81 | 0 | |
| 8 | Planner | Calendar, events, alerts, dates | 129 | 25 | |
| 9 | Import and export | OneNote, files, progress, export dialog | 58 | 90 | |
| 10 | Settings | Settings, themes, updates, app frame, phone layout | 118 | 10 | |
| 11 | Shortcuts | Keyboard shortcuts list | 0 | 70 | |
| 12 | AI helpers | Connection dialog | 34 | 3 | |
| 13 | First run | Welcome screens, startup failures | 32 | 11 | |
| 14 | Insert | Insert menu, code, files, video, boards | 67 | 90 | waits for the bar rework |
| 15 | Maths | Maths bar and equation messages | 1 | 25 | waits for the bar rework |

## Staying in English for now

Technical error detail, developer messages, calendar file diagnostics, the
instructions AI helpers read, the welcome notebook, the installer and the
website. Later: installer languages, then website languages. Set-up guides for
server features go on the website when those features are built.

## Known breaks of the rules, to fix in their sections

- "…" on buttons, menu items and fields (all sections).
- *Delete* in the page, section, group and notebook menus becomes *Move to recycle bin* (1).
- *phone* in the Google Drive messages (3).
- *Delete forever*, *Delete permanently* and *removed for good* all mean one thing (1).
- Headings typed in capitals: *COMING UP*, *SEEN*, *QUESTION*, *ANSWER* (1, 7).
- Save messages call the app's frame "the window" (4).
- Buttons with counts: *Review {count}*, *Practice all {count}*, *Delete {count} videos* (3, 7).
- *Page window* becomes *Window*; the PDF heading becomes *PDF* (6, 14).
- The welcome tour's OneNote card describes signing in, but its button chooses a file (13).
