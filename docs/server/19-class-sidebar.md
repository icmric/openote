# 19. Teams in the sidebar

*(Written when the app said class, teacher and student. It now says team, team lead and member.)*

The design round that 01 §4 and 07 §2 (A6) left open: how a class (a *space*: a class, or a team on a
business server) shows in the app's notebooks column, for a student and a teacher. **Agreed by the owner, 5 December; built 5 December** (see §10). Drawn in [mockups/class-sidebar.html](mockups/class-sidebar.html), pictures in
[mockups/class-sidebar/](mockups/class-sidebar/) (`CS1-light.png` and so on, light and dark).

Until this is agreed and built, server notebooks stay ordinary notebooks in the sidebar (owner,
4 December; style guide §7j).

## 1. The idea

A class is a **heading** in the notebooks column, drawn like the column's own *Notebooks* heading
(11 px, bold, letter-spaced capitals, `textSecondary`), with a fold caret on its left. Its notebooks
sit under it as **ordinary notebook rows at the same indent as the person's own notebooks**. Nothing
gains a level of indent.

Why: the notebooks column is narrow (136 px by default, 96 to 220). The first drawing (A6) made a
class a folding row with its notebooks one step in. That costs 16 px of every name in a class and puts
a class notebook's sections three steps in (CS6). A heading costs no width, and the rows under it work
exactly as notebooks do today: fold, open, sections inside, right-click menu.

- **Order:** the person's own notebooks first under *Notebooks*, then each class in the order joined.
  Headings drag to reorder, as notebooks do. A thin `border` rule separates the groups.
- **Colour:** the class colour (a section token, never a new one) is on its notebooks' marks
  (`NotebookIcon`). The heading has no mark of its own: chrome is quiet (§3.9). A person can still
  recolour a class notebook on their own device.
- **Marks on a row** (right side, 14 px, only these): a lock when the person can only view; the sync
  dot's warning mark when it can't sync (tooltip in §7j's words). Server notebooks carry no cloud: the
  heading already says where they live, and the status bar names the server.
- **Width:** at 136 px *Class material* and most class names are cut off (CS7). So the column widens
  to **168 px the first time a class appears**, only if the person has never set their own width.
- **⋮ on rows:** shown on hover, on the open notebook, and on a heading under the pointer. Today a
  notebook row always shows it, which takes 24 px from every name. The right-click and long-press
  menus are unchanged. This applies to all notebook rows, not only class ones.

## 2. Student (CS1)

```
NOTEBOOKS                     +
 › My notes                 ☁
 › Recipes
──────────
⌄ YEAR 10 PHYSICS
 › Class material           🔒
 ⌄ My work                  ⋮
     Waves / Electricity / Homework
 › Shared
 › Group 3
──────────
› YEAR 10 MATHS                 (folded: one line)
```

## 3. Teacher (CS2, CS3)

- *Class material* and *Shared* as notebook rows (no lock: the teacher can edit).
- **Students** is a folding row (`Icons.group_outlined`, the count in `caption`). Unfolded, each
  student is one row: caret and name, no notebook mark (room for names). Each is that student's
  *My work*; it unfolds to its sections like any notebook. Nothing downloads until one is opened.
- **Find** (a small field) appears at the top of *Students* once there are more than ten. It filters
  as you type.
- **Groups** is a folding row the same way (`Icons.workspaces_outlined`).
- **Requests:** when people are waiting to join, an ink count badge sits on the heading (§7e). A click
  on the badge opens Manage class at its requests.
- **Stepping through students (CS3, in the first build, owner 5 December):** while a student's work is open, a strip above the
  page shows *‹ Sam Lee 14 of 28 ›*. The arrows open the next or previous student at the page with the
  same name, or their first page if they have none. It is for marking: the same task, student after
  student. The strip is chrome (`chrome`, `border` below), ink icons, no new colours.

## 4. States (CS4)

| State | Shows |
|---|---|
| Can only view | A lock on the notebook row |
| Shared paused by the teacher | A lock on *Shared* and one `caption` line under it: *Shared is paused by Ms Patel.* |
| Can't reach the server | The warning mark on the heading and on each notebook; tooltip *Can't reach “School”. Changes are kept here and sent later.* |
| Waiting to join | The heading and one line with a small spinner: *Waiting for Mr Okafor*. Becomes the class when let in |
| Ended (archived, or removed from the class) | One `caption` line, *Ended. You can still read it.*, and a lock on what is left. Stays until the person chooses *Leave class* (owner, 5 December) |
| Hidden | As a hidden notebook: gone from the sidebar, back from Manage |

## 5. Menus (CS5)

- **Teacher, heading:** Manage class · Show code · New group · *divider* · Fold all · Hide from
  sidebar · *divider* · Archive class · **Move class to recycle bin** (red, last).
- **Student, heading:** Class details · *divider* · Fold all · Hide from sidebar · *divider* · Leave
  class (asks first).
- **A class notebook (student):** the notebook menu without *Rename*, *Merge* and *Move to recycle
  bin* (the class owns it). *Class material* also loses *New section*.

## 6. Dragging

Notebooks can't be dragged into or out of a class (the server decides what is in it). A section or
page dragged **from** a class notebook into the person's own notebook is copied, never moved, so the
class keeps it. Into a class notebook they can edit, it is moved as today, with Ctrl+Z.

## 7. Other kinds

- **A team** (business server): the same heading; *Shared* is usually its only notebook.
- **"Just me" server and notebooks shared with you:** no heading. They are the person's own
  notebooks, under *Notebooks*, as today.

## 8. Questions for the owner

1. ~~Class as its own heading or a folding row?~~ **Its own heading** (owner, 5 December).
2. ~~Next-student strip in the first build?~~ **Yes, include the arrows** (owner, 5 December).
3. ~~Ended class: keep or remove?~~ **Keep it, read-only**, until they choose *Leave class* (owner, 5 December).

All three answered: the design is agreed and ready to build when the owner says go.

## 9. When it is built

Style guide §7b-2 gains the class heading, and §11.2 the words *Class material*, *My work*, *Shared*,
*Students*, *Groups*, *Leave class*, *Class details*, *Find*, in seven languages. The design board
(“Openote desktop UI”) gains an artboard from these mockups. The guard tests in CLAUDE.md run after.

## 10. Built (5 December)

Built as above, with the style guide's §7b-3. What the app does now:

- Classes come from the session answer (`spaces`, each notebook's `space`), kept in the account and
  in a `serverSpacesSeen` setting so an ended class keeps its name. They are refreshed when the
  app starts and whenever notebooks are brought in. A class notebook no longer listed is marked
  ended and becomes read-only; nothing is removed.
- Headings, *Students* and *Groups* folds, *Find*, locks, warnings, *Ended* and *Waiting for* lines,
  the heading menu (*Fold all*, *Hide from sidebar*), class notebook menus, the 168 px widening,
  ⋮ on hover, and the next-student strip.
- Sections are not dragged out of a class notebook at all (copy and paste instead), rather than
  copied as §6 first said: the fail-safe choice until copying across is built.

Not yet, because they need the class management screens (07 §4) or more from the server:
*Manage class*, *Show code*, *New group*, *Archive class*, *Move class to recycle bin*, *Class
details*, *Leave class*, the requests badge on the heading, the *Shared is paused* line, and
downloading a student's work only when it is opened (today a teacher's device brings in every
student's notebook when it joins, as before).
