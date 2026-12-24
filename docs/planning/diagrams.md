# Diagrams: what is built, and what is next

Status: **approved by the owner 24 December 2026; the first part is built.** It
grew out of [flowcharts.md](flowcharts.md). The look is style guide §7n, the
format spec 11 §4.3 and §4.4, and the AI tools spec 14.

## Decided by the owner

- *Diagram* is one command on Insert, apart from Draw. The tab keeps its name.
- One window with everything in it, and no menu that folds out further.
- A chart follows a table as it is typed in, and stays when the table goes.
- Stepping through: the person picks when there is a choice. Otherwise it is one button.
- Other tools' icons look as they did where the file has the picture. Where it
  has not, the nearest shape with the words kept will do.

## Built

| Part | Where |
|---|---|
| The window, the kinds it offers and their starting shapes | `ui/diagram_picker.dart`, `model/diagram_kinds.dart` |
| Tidy and every other layout | `model/diagram_layout.dart` |
| A diagram before it is on a page, which everything makes: the window, a list, a file, an AI helper | `model/diagram_plan.dart`, `state/diagram_blocks.dart` |
| Step through | `model/diagram_walk.dart`, `canvas/diagram_walk_view.dart` |
| Charts | `model/chart.dart`, `model/chart_drawing.dart`, `state/chart_ops.dart` |
| One picture for the page, SVG, PNG and PDF | `model/drawing.dart`, `export/diagram_drawing.dart` |
| draw.io, Excalidraw and Mermaid, in and out | `diagram/` |
| AI helpers | `api/mcp_tools.dart`, `api/diagram_report.dart` |

## Rules for reading other tools' files

- A file is only read. Nothing in it runs and no address in it is followed.
  There is a limit on its size once unpacked.
- Words lying over a shape become that shape's words, and a box round others
  becomes a frame. An arrow with nothing at one end keeps a loose end there.
- A shape Openote has not got becomes the nearest, with its name in the words
  if it had none.
- Whatever a file asks for that is not here has something in its place, as big
  and with its arrows still on it. A picture that is only a link, or is
  damaged, is a grey frame, or a box named after the icon's file. A kind of
  shape newer than Openote is a box with its words. A Mermaid icon goes, or is
  its name where it had no words. An unknown font is Inter. Tried by putting
  nonsense in place of the fonts, pictures and shapes of the real files, 2,856
  ways: none failed, and no words or arrows were lost.
- Mermaid that has a mistake in it, or is a kind not covered yet, stays as text.
  Openote says so and draws nothing, because a diagram missing one line looks
  right and is wrong.
- Tried on 160 public draw.io and Excalidraw files, which all open, and 306
  Mermaid diagrams. Of the 193 Mermaid diagrams of a kind covered, 186 open and
  the other 7 have mistakes in them. The files are not in the repository. The
  tests use small ones written for them.
- **Compared side by side with the real apps**, 24 December: how draw.io 33.0.9,
  Excalidraw 0.18.1 and Mermaid 13 draw all of those files, and how draw.io and
  Excalidraw (0.18.1 and the newest build) draw what Openote saves.
  The page itself was compared too, not only the exported picture: it once
  spaced letters out and stretched small icons, which the picture did not.
- What Openote saves carries its own copy of each shape. It is used only while
  a sum of everything another app could change still matches, so a change made
  there always wins (`diagram/saved.dart`).

Known limits:

- Excalidraw's hand-drawn lines, hatching and handwriting font are not kept.
- Excalidraw has no bold, italics or second colour in one text, so those are
  not seen there. They are back when the file comes back.
- Inter becomes Helvetica in the other apps, so words are a little narrower.
- A draw.io cloud icon has only its name in the file. It is a box in the
  icon's colour with that name.
- Mermaid files say what is joined and not where it is, so they get Openote's
  own layout and look, with any colours the file sets.
- Excalidraw draws its arrowheads, dashes and rounded corners in sizes of its own.

## By keyboard

Every diagram can be drawn without the mouse (style guide §7n.2b). The keys are
in `AppShell._canvasKeys`, what they do is in `flowchart_ops.dart` (`flowNext`,
`flowStop`, `startFlowJoin`), and the strips are `look_strips.dart`. While a
shape is typed over, `AppState.flowThroughId` names it: the arrow keys are then
still the diagram's.

## Drawn by hand

Built 24 December. `ink/sketch.dart` reads points as a shape, with no page or
pen in it. `state/sketch_ops.dart` decides what that becomes and puts it in the
strokes' place. A reader of writing or maths would be a second file beside the
first, handing its answer to the second. The look and the rules: style guide
§7n.2c.

- Read: line, arrow, circle and oval, rectangle, triangle, diamond, and shapes
  of four to eight sides. An L counts, a star does not.
- One stroke, or several: a line and its head, a box drawn a side at a time
  (several only with Make shapes, but for a head put on a line).
- Limits set against about 30,000 drawings from Google's Quick, Draw! (public,
  not in the repository), drawn in a hurry with a mouse. Read as what was asked
  for: circles 97%, lines 94%, squares 90%, triangles 89%. Most of the rest
  were left open or were something else. Scribbles left alone: over 99%.
- Known limits: a curved arrow is left as ink. A label written in a box after
  it became a shape is not grouped with it.

## Next, in order

1. **Study**: hide the labels of a diagram and bring them up as flashcards.
2. The rest of the list: process and lanes, system, timeline, Gantt, critical
   path, journey, Venn, quadrant, SWOT, fishbone, sequence, logic gates, Git,
   circuit, forces, rays, energy levels, pedigree, Punnett, number line.
3. Mermaid text for the kinds drawn from it.
4. **Run** a flowchart and show its code.
5. Obsidian canvas and Visio files.
