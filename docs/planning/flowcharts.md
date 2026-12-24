# Flowcharts: design

Status: **approved by the owner and built, 23 December 2026.** The look is style guide §7n, the format spec 11 §4.3.
Carried on in [diagrams.md](diagrams.md), which has four more shapes, Tidy, Step through, charts and other tools' files.
Asked for by the owner for this version. Graphic design and wireframing tools come later (last section).

## What a person sees

1. **Insert ▸ Flowchart** puts down one *Start or end* shape, chosen, with the cursor in it. No dialog. It is on the right-click menu too, as it comes from the same catalog.
2. A chosen shape has a **+** on each side with no arrow yet. **Pressing** it adds the next shape in that direction, joined, with the cursor in it. **Dragging** it to a shape joins the two; dragging it to an empty spot offers the shapes there. The same drag from a side that already has an arrow starts at the shape's edge, where pointing shows its +.
3. **Click chooses, typing writes.** A click selects a shape, typing goes into it, a second click places the caret. The same for an arrow, whose words sit on its line. A shape drags by its body, as a picture does, so it has no move bar.
4. A small bar of icons sits by the chosen thing. Shape: shape, colour, delete. Arrow: path, heads, line, colour, delete. No words, only tooltips. The right-click menu has the same.
5. Grid snapping, alignment guides, groups, copy, undo and the lasso work as for any box.
6. Keyboard: an **arrow key** adds the next shape that way, **Alt+arrow** moves around, **Shift+arrow** changes the look (style guide §7n.2b). Esc from writing leaves the shape chosen. Ctrl+arrow already nudges. Tab order and screen reader labels name the shape and what it leads to.
7. Deleting a shape deletes its arrows with it. One undo brings all of it back.

Eight shapes: start or end, step, decision, input or output, document, stored data, another flowchart, jump.
Colours: none, the eight section colours (saved by name, so each theme shows its own value), or one of the person's own.

## How it is stored

Two new block types, which spec 04 already lists as `shape` / `connector`. They are ordinary boxes on the page, **not one big flowchart box**. Syncing keeps the last write to a box, so one box for a whole chart would lose one person's work whenever two people edited it together.

```jsonc
{"type": "shape", "x": 120, "y": 96, "w": 150, "h": 54,
 "content": {"shape": "decision", "text": "Exam today?", "color": "brass"}}

{"type": "connector",
 "content": {"from": {"id": "…", "side": "bottom", "x": 195, "y": 150},
             "to":   {"id": "…", "x": 195, "y": 220},
             "text": "Yes", "route": "elbow", "heads": "end", "dash": false}}
```

- An arrow names its shapes by id and **its path is worked out when drawn**. Moving a shape writes the shape only, so it can't clash with someone editing the arrow. No `side` means the nearest sensible side is chosen.
- `x`, `y` on an end is where it last was. If its shape is missing (deleted on another device at the same moment), the arrow stays with a loose end there. Nothing is lost and nothing is guessed.
- Text is in `content.text`, so typing syncs as small `block.patch` splices.
- The server stores operations without reading box types, so it needs no change. Versions without this feature show an unknown box and keep it unharmed (`Block.rawType`), as they did for boards and graphs.

## What changed

| Area | Change |
|---|---|
| Model | `BlockType.shape`, `.connector`; `block_schema.dart`; specs 10 and 11 |
| Drawing | One pure file for outlines, edge points and routes, used by canvas, windows, earlier versions and exports alike |
| Canvas | Arrows painted in one layer under the shapes and repainted with `dragOffset`, so they follow live; hit-testing by distance to the line, not its bounding box; `blockRect` for an arrow comes from its path |
| Text | The normal text editor inside a shape, centred, so bold and maths work. The shape grows to fit, never clips |
| Copy | Paste, duplicate, page copy and templates must point the copied arrows at the copied shapes (as `relinkGraphsIn` does for graphs). An arrow copied without its shapes keeps loose ends |
| Search, word count | Include words in shapes and on arrows |
| Export | PDF draws it; Markdown writes a Mermaid flowchart; JSON Canvas writes nodes and edges |
| AI access | The two types are described, so an AI helper can draw one |
| Words | "Flowchart" and the tooltips in seven languages; §8.1 and §11.2 of the style guide; the design board |

## Build order

1. Model, geometry and routing with unit tests. 2. Drawing in every view, and copying. 3. Making and editing: +, dragging, typing, the bar. 4. Export, search, AI access, languages, guide. 5. Two-device tests: move against relabel, delete against join, and a round trip through an older reader.

## Later, not in this version

- Basic graphic design and wireframing (owner, 23 December). Shapes and arrows are the base for it: it would add frames, more shapes and layers.
- From `PLANNING.md`: step through a chart one question at a time; open a box for more detail; turn a hand-drawn flowchart into shapes.
- Tidy up a whole chart in one press.
