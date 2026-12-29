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
| Diagrams whose parts each have a place: timeline, sequence, circuit and 16 more | `model/diagram_starters.dart`, `ui/placed_picture.dart` |
| What each kind is made of: gates, components, lenses | `model/flow_parts.dart` |
| What works itself out: the rays, the critical path, the other answer | `state/diagram_follow.dart`, `model/ray_optics.dart`, `model/critical_path.dart`, `model/answers.dart` |
| What each kind's arrows can say | `model/arrow_sorts.dart` |
| Distances and angles on a ray diagram | `model/ray_measures.dart` |
| A number line | `model/number_line.dart`, `state/number_line_ops.dart` |
| Going into line, and one outline becoming another | `state/flow_magnet.dart`, `canvas/flow_morph.dart` |
| Tidy and every other layout | `model/diagram_layout.dart` |
| Lanes for the lines between logic gates | `state/wire_lanes.dart` |
| A diagram before it is on a page, which everything makes: the window, a list, a file, an AI helper | `model/diagram_plan.dart`, `state/diagram_blocks.dart` |
| Step through | `model/diagram_walk.dart`, `canvas/diagram_walk_view.dart` |
| Run: a flowchart's sums, and its Python | `model/flow_code.dart`, `model/flow_python.dart`, `canvas/diagram_walk_view.dart` |
| Playing logic gates, and the truth table | `model/logic_run.dart`, `canvas/logic_play_view.dart` |
| Study: a diagram's words as flashcards | `study/flashcards.dart`, `ui/diagram_card.dart` (`card` on a shape) |
| Charts | `model/chart.dart`, `model/chart_drawing.dart`, `state/chart_ops.dart` |
| One picture for the page, SVG, PNG and PDF | `model/drawing.dart`, `export/diagram_drawing.dart` |
| draw.io, Excalidraw, Obsidian canvas and Mermaid, in and out | `diagram/` |
| Visio (`.vsdx`, `.vsdm`), in only, and the metafiles in it | `diagram/visio.dart`, `core/emf.dart` |
| AI helpers, and the picture they get back | `api/mcp_tools.dart`, `api/diagram_report.dart`, `api/diagram_image.dart` |
| Every kind from a few plain facts, for an AI helper | `api/diagram_data.dart` |
| The dotted + on the open ends of gates | `canvas/gate_ends.dart` |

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
  Mermaid diagrams. Of the 289 Mermaid diagrams of a kind covered, 280 open and
  the other 9 have mistakes in them or are only a part of one. The 17 of a kind
  not covered are `agentflow` and `eventmodeling`. The files are not in the repository. The
  tests use small ones written for them.
- 20 public Visio files: 18 open and were compared with how LibreOffice draws
  them. The other two are damaged on purpose, and are kept as files.
- **Words from another app are only words.** A `*` that is not a mark there must
  not become one here, so `plainly` puts something that is not seen beside it.
  `plainTextOf` leaves that out, so searching and counting never meet it, and
  `escaped` turns it into a `\` for an app that has those.
- **Compared side by side with the real apps**, 24 December: how draw.io 33.0.9,
  Excalidraw 0.18.1 and Mermaid 13 draw all of those files, and how draw.io and
  Excalidraw (0.18.1 and the newest build) draw what Openote saves.
  The page itself was compared too, not only the exported picture: it once
  spaced letters out and stretched small icons, which the picture did not.
- What Openote saves carries its own copy of each shape. It is used only while
  a sum of everything another app could change still matches, so a change made
  there always wins (`diagram/saved.dart`).

Drawn, but not worked out (26 December): a circuit has no current in it, forces
have no resultant, and the squares of a Punnett square do not follow the letters
beside it. Ray diagrams and number lines put on a page before 26 December stay as
they were drawn: only a new one moves by itself.

Known limits:

- Excalidraw's hand-drawn lines, hatching and handwriting font are not kept.
- Excalidraw has no bold, italics or second colour in one text, so those are
  not seen there. They are back when the file comes back.
- Inter becomes Helvetica in the other apps, so words are a little narrower.
- A draw.io cloud icon has only its name in the file. It is a box in the
  icon's colour with that name.
- Mermaid files say what is joined and not where it is, so they get Openote's
  own layout and look, with any colours the file sets.
- A few kinds of Mermaid say where things go: who says what in which order, or
  what happened when. `diagram/mermaid_placed.dart` puts each part in its place,
  as near as it can judge how big the words are. A sequence and a Gantt chart
  in days can be saved as Mermaid again. The other placed ones cannot, because
  a flowchart of them would lose what the places mean.
- A Gantt chart from Mermaid has one colour to a part, and the same name twice in a part is one line. What Mermaid calls done has a ✓, and
  what it calls critical or active looks like the rest.
- Visio pages are put one below another. The old kind of file, `.vsd`, is kept
  as a file. Shading that fades is one colour, and shadows are left out.
- An Obsidian canvas has no kinds of shape. They are written the way the
  Advanced Canvas plugin has them, and are cards without it. How a canvas looks
  is from the published format, as Obsidian itself could not be run here.
- A card in a canvas that shows another file has that file's name. The file is
  not looked for. One with more words than fit, which Obsidian scrolls, has
  smaller letters.
- A canvas cannot have an arrow that ends on nothing or a drawing by hand, so
  it is not offered for a diagram with one.
- Excalidraw draws its arrowheads, dashes and rounded corners in sizes of its own.

## By keyboard

Every diagram can be drawn without the mouse (style guide §7n.2b). The keys are
in `AppShell._canvasKeys`, what they do is in `flowchart_ops.dart` (`flowNext`,
`flowStop`, `startFlowJoin`), and the strips are `look_strips.dart`. While a
shape is typed over, `AppState.flowThroughId` names it: the arrow keys are then
still the diagram's.

## Running a flowchart

- `FlowProgram.of` reads the words of a chart, in any of the seven languages at
  once, and is null when nothing in it can be worked out. Words that are not a
  sum are passed by, and a question about something the chart does not hold is
  left for the person. Nothing is guessed: `1,000` could be a thousand or one,
  so it is not read.
- It has its own small interpreter. It can do sums, words and lists, and reach
  nothing outside the chart. After 10,000 steps it stops and says so.
- `flowPython` writes loops as `while` and questions as `if`. Where arrows
  cross in and out of loops, it writes one loop that keeps the number of the
  step. 3,000 made-up charts gave the same in Python as in Openote, and a test
  does 400 more where there is a Python.
- Known limits: a whole number out of a division prints as `3.0` in Python and
  `3` in Openote, and *Input* makes a number of anything that looks like one.
- There is no AI tool that runs one, and there must not be.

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

## Next

Everything on the list is built.
