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

## The check

`app/test/english_text_ratchet_test.dart` counts every message still written in
the code, per file (widened 26 November, when it counted 1121 messages in 105
files where the first version saw 202; **1090 in 101 files** after section 1,
**1060 in 99** after section 2, **967 in 90** after section 3, **857 in 89**
after section 4, **825 in 84** after section 5, **689 in 74** after section 6, **685 in 74** after section 7, **628 in 68** after the first dead-wording pass, **599 in 65** after section 8, **470 in 50** after section 9, **459 in 48** after section 10, **353 in 46** after section 11, **336 in 42** after section 13, **222 in 30** after section 14, **38 in 15** after section 15). Text that stays in English is left out by file, by
name, or with `// stays-english: why` on the line.
`ONOTE_RATCHET_PRINT=ui/sidebar.dart` lists what a file is counted for.

## Sections, in order

"In code" is that count, grouped by section. Some are technical lines that a
section will mark as staying in English, and files shared by several sections
are split by hand, so treat the figures as close, not exact.

Review sheets for sections 4 to 13 were drafted together on 27 November, in
`wording/`. Each needs the owner's mark-up before it is applied, one section at a
time. Where two sheets change the same words, the earlier section's agreed words
win.

**All fifteen sections go in this release** (owner, 28 November). Insert and
Maths no longer wait for those bars to be reworked: they get sheets like the
rest, and any later change to either bar is written in all seven languages when
it is made.

| # | Section | What's in it | Translated | In code | Status |
|---|---|---|---|---|---|
| 1 | Sidebar | Notebooks, sections, pages, menus, passcodes | 138 | 0 | Done, 26 November |
| 2 | Notebooks | Manager, details, opening problems | 80 | 0 | Done, 27 November |
| 3 | Sync | Cloud folders, mirrors, backups, git, status dot | 175 | 0 | Done, 27 November |
| 4 | Storage | Save failures, tidying and updating storage | 15 | 118 | Done, 28 November ([sheet](wording/04-storage.md)) |
| 5 | Toolbar | Toolbar, colours, fonts, pens | 101 | 25 | Done, 28 November ([sheet](wording/05-toolbar.md)) |
| 6 | Page | Right-click menus, links, tables, tags, spelling, drag and drop, windows | 74 | 167 | Done, 28 November ([sheet](wording/06-page.md)) |
| 7 | Study | Flashcards, exams | 81 | 17 | Done, 28 November ([sheet](wording/07-study.md)) |
| 8 | Planner | Calendar, events, alerts, dates | 129 | 60 | Done, 29 November ([sheet](wording/08-planner.md)) |
| 9 | Import and export | OneNote, files, progress, export dialog | 58 | 135 | Done, 29 November ([sheet](wording/09-import-export.md)) |
| 10 | Settings | Settings, themes, updates, app frame, phone layout | 118 | 29 | Done, 29 November ([sheet](wording/10-settings.md)) |
| 11 | Shortcuts | Keyboard shortcuts list | 105 | 0 | Done, 29 November ([sheet](wording/11-shortcuts.md)) |
| 12 | AI helpers | Connection dialog | 34 | 2 | Done, 29 November ([sheet](wording/12-ai-helpers.md)) |
| 13 | First run | Welcome screens, startup failures | 44 | 0 | Done, 30 November ([sheet](wording/13-first-run.md)) |
| 14 | Insert | Insert menu, code, files, video, boards | 184 | 0 | Done, 30 November ([sheet](wording/14-insert.md)) |
| 15 | Maths | Maths bar and equation messages | 1 | 184 | Done, 30 November ([sheet](wording/15-maths.md)) |

## Adding a language

Openote uses Flutter's own localisation (`gen-l10n`): one `app_<code>.arb` file
per language in `app/lib/l10n`.

1. Copy `app_en.arb` to `app_<code>.arb` and translate it.
2. Add the language's own name and its English name to `kLanguageNames` and
   `kLanguageNamesInEnglish` in `l10n.dart`.
3. Run `flutter gen-l10n`, then the tests. They fail on a missing message or
   name.

The language list in Settings updates itself. A right-to-left language (Arabic,
Hebrew) would also need a layout pass, which has not been done.

## Staying in English for now

Technical error detail, developer messages, calendar file diagnostics, the
instructions AI helpers read, the welcome notebook, the installer and the
website. Later: installer languages, then website languages. Set-up guides for
server features go on the website when those features are built.

## Known breaks of the rules, to fix in their sections

- "…" on buttons, menu items and fields (all sections).
- Save messages call the app's frame "the window" (4).
- The PDF heading becomes *PDF* (14). (*Page window* became *Window* in 6.)
- The welcome tour's OneNote card describes signing in, but its button chooses a file (13).
- Month and day names are written in English for the planner, study figures
  and PDF export. Page dates and due dates in a note now use the shared names
  (`monthsShort`, `weekdaysShort` in `planner_words.dart`, done in 6); the rest
  move to them in 7, 8 and 9.
- Times are 12-hour in English and 24-hour in every other language
  (`clockIn`). A new language should get its own usual form from the same
  shared place (8).
- Maths search words beyond each symbol's name (*at most*, *no more than*) are English only; each language can gain its own (15).
- The connect dialog for AI helpers also says a passcode doesn't protect the
  files. Decide whether it needs to (12).
