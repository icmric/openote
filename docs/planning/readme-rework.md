# Reworking the README

**Done 1 December 2026**, with the three recommendations below taken (the owner asked for a review of the README after the site was reworded). Kept as the record of why.

The plan, as written: The screenshots are
already in the current README (the hero under the title, and six pictures at the top of *What it
does*); this is about the words around them.

**Tone (owner, 1 December, on the site):** don't keep saying Openote is young, since it is fairly
refined now; don't spell out what OneNote has and lacks; and keep the look plain (no drop shadows).
The site was reworded on those lines the same day, and the README should match it.

## Why

- **It goes stale.** *Known issues* says "on the list for v1.0.3", and *What's next* calls v1.0.3 the
  next release. Both are wrong the day 1.0.3 ships, and every release after.
- **It undersells.** *What it does* has nothing on earlier versions, the task board, AI helpers,
  themes, merging notebooks, backups or Review writing.
- **It front-loads caveats.** Someone arriving from a post meets three paragraphs of warnings and
  install steps before the list of what it does.

## Proposed order

1. **Title, one line, the hero picture.** As now.
2. **Two sentences on what it is**, then *Download* (the site) and *Try it in your browser*, as two
   links on one line.
3. **What it does.** The six pictures as now, then the full list grouped under short headings: *Write
   and draw*, *Maths and code*, *Study*, *Organise*, *Your files*. Each line short and true, in the
   site's words where they fit. No "only in Openote" list.
4. **Install.** The table of downloads as now. The *Your OS will warn you* steps go in a fold
   (`<details>`), since only first-time installers need them.
5. **Reporting a problem.** One or two lines linking to the issue tracker, [TESTING.md](../../TESTING.md)
   and the [roadmap](../../ROADMAP.md), without calling it young. **No known-issues table and no "next
   release" text**, so nothing goes out of date with a release.
6. **Documentation, Contributing, Licence.** As now, a little shorter.

## For the owner to decide

- **The known-issues table:** drop it in favour of a link to the issues and the roadmap (recommended,
  since it is wrong after every release), or keep it and update it each release.
- **The OS warning steps:** in a fold in the README (recommended), or only on the site with a link.
- **Shots 10 and 11** (the notebook's sync and backup details, and the four themes) are not used
  anywhere. Recommended: leave them out. Shot 10 is busy and leads with a warning, and the themes
  read fine as a line of text.
