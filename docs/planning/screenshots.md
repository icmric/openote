# Screenshots for the README and the site (M5)

Planned and **first taken 1 December 2026** ([v1.0.3 M5](v1.0.3.md#must)). **Placed 1 Dec:** the README has the hero and shots 2, 3, 4, 6, 7 and 9 (`docs/images/`). The site
(`site/img/`) has the hero, then 3, 4, 2, 6 and 7 under *What it does*, and 9 beside the OneNote
import. Shot 8 (pen) is not used: the hero already shows writing on slides. The site was reworded
the same day (owner: less about being young, no comparisons with OneNote, no drop shadows).
`tools/site_images.py` makes both sets from the full-size shots, crops 6 and 7 to the part that
matters and cuts the two dialogs out along their edges. The site goes live when this reaches
`master`. The README's words are to be reworked: [readme-rework.md](readme-rework.md).

## Taking them

`app/test/site_screenshots_test.dart` draws the real app at 1440 × 900 (saved at twice that), light
and dark, from the screenshot notebook alone in a workspace of its own. No other notebook's name can
appear, and nothing on screen is touched. From `app/`:

```bash
ONOTE_SITE_SHOTS=<folder> ONOTE_SITE_NOTEBOOK=<notebook .onote> flutter test test/site_screenshots_test.dart
```

- The notebook may be a packed file, or a workspace notebook with its folder beside it. It is copied.
- Slides are drawn from `pdf-pages/<hash>_<page>.png` beside it, since pdfium doesn't run in tests.
- `ONOTE_SITE_CLOUD` names a folder to stand for Google Drive in shot 10, so the path shown is tidy.
- The planner's dates are in the notebook. Move them forward before a later run.
- The first set is in `local-samples/screenshots/` (not committed).

The owner approved the set on 1 Dec. Differences from the plan below: shot 8 uses the Welcome
page's handwriting, shot 9 is the import list only, shot 11 uses the pendulum page so each theme
shows, and the toolbar shows icons without names at this width.

## What they are for

Whoever arrives from a post decides in about ten seconds. The screenshots have to answer three
questions in order:

1. **Is it a real OneNote replacement?** A full window that looks like a student's notebook, with typing, ink, a PDF and
   maths on one page.
2. **Is it more than a copy?** The features OneNote doesn't have
   ([differences-from-onenote.md](../differences-from-onenote.md)), one crop each.
3. **Will it run on my machine, and is it safe to try?** All three systems, and your notes in your own folder.

## One notebook for every shot

Build **one notebook just for the screenshots**, with invented but believable content: a
first-year university student with **Biology**, **Calculus** and **Physics** sections, a
**Planner** with an exam, and a few subpages. There must be no real names, emails or anything from a real notebook. Keep it in the repo
(`site/screenshots/notebook/`, or built by a script through the MCP tools) so every shot can be
taken again for each release without rebuilding by hand.

It can double as the rework of the demo notebook (*Before the post*, in the plan). One set of content would serve
both the site's pictures and the browser demo, so it's worth deciding together.

**Every shot uses the same settings:** Windows, the window at 1440 × 900 at 100 % interface size, the default theme, English,
no notifications or update banners, and a clean sidebar (no "Test" notebooks). Each shot is taken in **light and dark**.
The README and the site pick one or the other to match the reader's own setting, through `<picture>` and `prefers-color-scheme`.

## The shots

| # | Shot | What's in it | Frame | Used in |
|---|---|---|---|---|
| 1 | **The hero** | The Biology lecture page: a PDF slide printout with handwriting and a highlighter over it, typed notes beside it with a heading and a list, one equation, a picture. The sidebar shows the three sections in colour, with the page list. The Home tab is open, with names under the icons. | Full window | README top, site hero |
| 2 | **Earlier versions** | The visual restore: today's page and an earlier one side by side, changes marked, with one change being brought back on its own. | Dialog crop | "Only in Openote" (site), README feature table |
| 3 | **Maths** | A line being typed (`int_0^1 x^2 dx`) next to its 2-D rendering, a solved equation, and a graph box drawn from it. | Page crop | Both |
| 4 | **Code that runs** | A SQL or JavaScript cell with its output under it, on a Physics page. | Page crop | Both |
| 5 | **A window onto another page** | The Calculus formula sheet's corner shown on a revision page. **Take this after the window rework** (raised 1 Dec), or leave it out, because today a long page is shrunk too small to read. | Page crop | Site |
| 6 | **Flashcards** | Cards inline in a lecture page, and the study panel open on one card. | Window crop with the panel | Both |
| 7 | **Board and planner** | A task board of assignments on a subject's front page, and the planner showing the exam countdown. | Two crops side by side | Site |
| 8 | **Pen** | A page of handwriting and shapes with the Draw tab open, ideally taken on the tablet with a real pen. | Page crop | Site |
| 9 | **Bring your OneNote notebooks** | The import dialog with several notebooks ticked, then the imported page beside it. Don't show OneNote's own window or logo. | Two crops | Both |
| 10 | **Your folder, your sync** | The notebook's details: syncing through a cloud folder, the backup switch, Restore. | Dialog crop | Site, next to the format and sync wording |
| 11 | **Themes** | Four slices of the same page (light, dark, True Black, high contrast) cut on the diagonal. | Collage | Site |

## Where they go

**README** (renders on GitHub, so keep it light):

- Shot 1 under the tagline, before *It works, and it's young*.
- *What it does* becomes a short two-column table of shots 2, 3, 4, 6 and 9, each with a caption of one line. The
  text bullets stay below it for anyone who wants the full list.
- The images live in `docs/images/` (PNG, compressed, under about 300 KB each).

**Site** (`site/index.html`):

- **Hero:** shot 1 under the lede and the *Try it* link, light or dark to match the visitor.
- **What it does:** the bullets become rows of text and picture, alternating sides. Use shots 3, 8, 9 and 10. The text is
  what's there today, trimmed.
- **A new "Only in Openote" section** after it: shots 2, 4, 5, 6 and 7, with the wording taken from
  `differences-from-onenote.md`, one line each. This is where the "it's its own thing" message lands.
- **Themes:** shot 11, a thin strip.
- WebP for the site (`site/img/`), with `width` and `height` set so nothing jumps while loading, and alt text
  that says what's on screen.
- `og.png` (link previews) stays as it is unless shot 1 makes a better one. That's a separate decision.

## Optional: three short clips

Some things only make sense moving. Use muted, looping WebM/MP4 clips of a few seconds each, for the site only, with
the still frame as a fallback:

- restoring one change from an earlier version;
- holding the pen still to erase;
- typed maths turning into 2-D.

Skip them if they make the page slow: keep each under about 1 MB.

## Decided (owner, 1 December)

- **Subjects:** Biology, Calculus and Physics.
- **No Mac or Linux shots.** The app looks the same on all three systems.
- **Clips are wanted but optional.** They show off the motion and the subtle animations, and the stills come first.
- **Shot 5 (a window onto another page)** is left out until the window rework. That rework isn't in this release.
- **The README gets reworked around a features list** with most of the shots: it's stale anyway, and the pictures need new places.
  The site stays shorter: the hero, then a few crops (shots 3, 8 and 9 under *What it does*; 2, 4, 6 and 7 under *Only in Openote*).
- **Order:** rework the demo notebook first and make it look good, then use it for the screenshots.
