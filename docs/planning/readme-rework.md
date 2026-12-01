# Reworking the README

A plan, 1 December 2026, for the owner to agree before anything is rewritten. The screenshots are
already in the current README (the hero under the title, and six pictures at the top of *What it
does*); this is about the words around them.

## Why

- **It goes stale.** *Known issues* says "on the list for v1.0.3", and *What's next* calls v1.0.3 the
  next release. Both are wrong the day 1.0.3 ships, and every release after.
- **It undersells.** *What it does* has nothing on earlier versions, the task board, AI helpers,
  themes, merging notebooks, backups or Review writing, all of which OneNote lacks
  ([differences-from-onenote.md](../differences-from-onenote.md)).
- **It front-loads caveats.** Someone arriving from a post meets three paragraphs of warnings and
  install steps before the list of what it does.

## Proposed order

1. **Title, one line, the hero picture.** As now.
2. **Two sentences on what it is**, then *Download* (the site) and *Try it in your browser*, as two
   links on one line.
3. **What it does.** The six pictures as now, then the full list grouped under short headings: *Write
   and draw*, *Maths and code*, *Study*, *Organise*, *Your files*. Each line short and true, taken
   from the differences list where it applies.
4. **Only in Openote.** The short version of the differences list (about eight lines), linking to the
   whole list.
5. **Install.** The table of downloads as now. The *Your OS will warn you* steps go in a fold
   (`<details>`), since only first-time installers need them.
6. **Where it's at.** *It works, and it's young*, shortened, with links to [TESTING.md](../../TESTING.md),
   the [roadmap](../../ROADMAP.md) and the issue tracker. **No known-issues table and no "next
   release" text**, so nothing goes out of date with a release.
7. **Documentation, Contributing, Licence.** As now, a little shorter.

## For the owner to decide

- **The known-issues table:** drop it in favour of a link to the issues and the roadmap (recommended,
  since it is wrong after every release), or keep it and update it each release.
- **The OS warning steps:** in a fold in the README (recommended), or only on the site with a link.
- **Shots 10 and 11** (the notebook's sync and backup details, and the four themes) are not used
  anywhere yet. The rework could add them under *Your files* and at the end of *What it does*.
