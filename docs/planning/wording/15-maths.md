# 15. Maths: review sheet

**Agreed and applied, 30 November.** Q1: 176 symbol names are translated
(`mathSymbolName`). Function abbreviations (*sin*, *log*) and Greek letter
names keep their own. Search ranks the reader's language a little above
English, by how well each matches, so a close English match still beats a
loose one. Typing `\alpha` and similar stays English, like LaTeX itself. Q2:
problems are codes (`MathProblem`, `math/math_problem.dart`) worded where
they're shown. Lists such as *Enter u, a and t* use the shared `listIn`. Q3
(explained): a LaTeX command named in a message, such as `\foo`, is shown
exactly as typed, because it is a command, not a word; only the sentence
around it is translated. Q4: *Indices* stays. Row 34 became **x is on both
sides, so it can’t be graphed.** The maths bar's tabs and groups are ids,
worded by `mathTitleIn`. An empty equation reads **Empty equation. Click to
edit.**

Covers the maths bar, symbol search, writing LaTeX by hand, the answer after
*= then Space*, graphs and *Evaluate*, and what an equation says when it can't
be drawn. About 260 English messages, nearly all of it English only. The
largest part is the 180 symbol names (Q1).

*merge* means two or more entries become one. Key names follow each language,
as agreed in section 11.

## Questions

**Q1. Symbol names.** Every button has a name, shown on hover and searched
(*plus or minus*, *does not equal*, *theta*). There are about 180, plus extra
search words for many (*at most*, *no more than*). Recommendation: translate
each **name** into all seven languages, using the words schools there use.
Search finds the reader's language **and** the English name and search words,
so English search always works (a teacher's sheet, a video tutorial). The extra
search words stay English for now; each language can gain its own later.

**Q2. Problems from graphs, *Evaluate* and answers.** These are short
lowercase fragments today (*nothing to graph yet*, *one equals sign, please*),
written separately in three places, several saying the same thing.
Recommendation: one set of full sentences shared by all three (rows 25–40),
stored as a kind of problem and worded where it is shown, as the calendar's
were in section 8.

**Q3. A LaTeX command named in a message** (*doesn't know the command
\foo*) stays as typed; the sentence around it is translated.

**Q4. *Indices*.** The Shapes tab says *Indices, roots, brackets…*. *Indices*
is the Australian school word for powers, so it stays in English. Other
languages use their own school word (*Potenzen*, *potencias*, *puissances*,
*potenze*, *potências*, 指数).

## The maths bar: tabs

| # | Now | Proposed |
|---|---|---|
| 1 | Shapes · Operators · Compare · Calculus · Greek · Sets · Functions · Subjects · More | Same |
| 2 | Indices, roots, brackets, grids, accents | **Indices, roots, brackets, matrices and accents** |
| 3 | Plus or minus, times, divide, and the rest | **Plus or minus, times, divide and more** |
| 4 | Equals, inequalities, arrows | **Equals, inequalities and arrows** |
| 5 | Derivatives, integrals, limits, sums and products | Same |
| 6 | The whole alphabet, by name | **Every Greek letter** |
| 7 | Membership, subsets, number systems, and logic | **Membership, subsets, number sets and logic** |
| 8 | sin, cos, log, and friends | **sin, cos, log and more** |
| 9 | Geometry, statistics and science | Same |
| 10 | Build · Common · Greek · Compare · Sets & logic · Stats · Geometry · Science · Functions (search result groups) | Same, except **Sets and logic** and **Statistics** |

## Symbol search

| # | Now | Proposed |
|---|---|---|
| 11 | What are you after? "not equal", "theta" | **Search, such as “not equal” or “theta”** |
| 12 | Find a symbol by name · Recent | Same |
| 13 | Matches — Enter takes the first | **Enter picks the first match** |
| 14 | Openote doesn't have that as a button yet. Anything at all can be written by hand from ⋯ ▸ Write the LaTeX by hand. | **No button for that yet. You can write anything from More ▸ Write LaTeX.** |

## Writing LaTeX by hand

| # | Now | Proposed |
|---|---|---|
| 15 | Write the LaTeX by hand | **Write LaTeX** |
| 16 | Writing the LaTeX by hand — anything the buttons can't do goes here. | **Writing LaTeX. Anything the buttons can’t do goes here.** |
| 17 | Back to the buttons | Same |
| 18 | LaTeX or linear maths… e.g. \sum_(n=1)^oo 1/n^2 (field hint) | **LaTeX or plain maths, such as \sum_(n=1)^oo 1/n^2** |
| 19 | Tips: 1/2 is a fraction · \sqrt \sum \theta · = then space works it out · Tab fills the next box | **1/2 makes a fraction · \sqrt \sum \theta · = then Space works it out · Tab goes to the next box** |
| 20 | The buttons cannot draw this one, so it stays as typed text. / The buttons cannot draw '{x}' yet, so this stays as typed text. | **The buttons can’t show this, so it stays as LaTeX.** / **The buttons can’t show “{x}” yet, so it stays as LaTeX.** |

## Graph, Evaluate and angles

| # | Now | Proposed |
|---|---|---|
| 21 | Graph · Draw this equation as a graph beside it | Graph · **Graph this equation beside it** |
| 22 | Evaluate · Put values into this equation and see the result, beside it | Evaluate · **Try values in this equation, beside it** |
| 23 | Angles are in degrees — click for radians / Angles are in radians — click for degrees | **Degrees. Click for radians.** / **Radians. Click for degrees.** |
| 24 | More · Reset the view (graph) | Same |

## The answer after = then Space

| # | Now | Proposed |
|---|---|---|
| 25 | as a decimal · as a fraction | **As a decimal** · **As a fraction** |
| 26 | Work it out again · Copy | Same |
| 27 | Remove | **Delete** (word list: *Delete* inside a page) |
| 28 | Figures · Auto (significant figures) | Same |

## Problems a graph, Evaluate or an answer can show (Q2)

| # | Now | Proposed |
|---|---|---|
| 29 | nothing to graph yet (three places) | **Nothing to graph yet.** (*merge*) |
| 30 | nothing to work out yet (three places) / nothing to evaluate | **Nothing to work out yet.** (*merge*) |
| 31 | this equation uses something the grapher cannot read yet / … the calculator cannot read yet | **This uses something Openote can’t work out yet.** (*merge*) |
| 32 | one equals sign, please (twice) | **Use only one equals sign.** (*merge*) |
| 33 | a vertical line needs a number on the right | **A vertical line needs a number, such as x = 3.** |
| 34 | x is on both sides — that is an equation to solve, not a curve | **x is on both sides, so this is an equation to solve, not a curve.** |
| 35 | rearrange it to start with y = before graphing it | **Start it with y = to graph it.** |
| 36 | a vertical line has no value to work out | **A vertical line has no value to work out.** |
| 37 | not an expression / could not read that (twice) | **Couldn’t read that.** (*merge*) |
| 38 | could not evaluate | **Couldn’t work that out.** |
| 39 | give me one side of the equals sign (twice) | **Use one side of the equals sign only.** (*merge*) |
| 40 | a log needs a base above 1 | **A log needs a base above 1.** |
| 41 | factorial needs a non-negative whole number | **A factorial needs a whole number, 0 or more.** |
| 42 | rearrange it so one name is on the left before putting values in | **Put one letter on its own on the left, then try values.** |
| 43 | Nothing to evaluate — its equation is gone | **Its equation was deleted, so there’s nothing to work out.** |
| 44 | no value there | **No value** |
| 45 | not in this equation | **Not in this equation** |
| 46 | nesting too deep | **Too many brackets inside each other.** |

## When an equation can't be shown

| # | Now | Proposed |
|---|---|---|
| 47 | Openote can't lay this equation out as “{x}” yet. The maths below is saved exactly as it was written. | **Openote can’t show “{x}” yet. The maths is saved exactly as written.** |
| 48 | Openote doesn't know the command {x} yet. The maths below is saved exactly as it was written. | **Openote doesn’t know {x} yet. The maths is saved exactly as written.** (Q3) |
| 49 | Openote can't draw this equation yet. The maths below is saved exactly as it was written. | **Openote can’t show this equation yet. The maths is saved exactly as written.** |
| 50 | That maths couldn't be read, so nothing was changed. It's still on your clipboard. (pasting) | **Couldn’t read that maths, so nothing changed. It’s still on your clipboard.** |

## Screen readers and the inline editor

| # | Now | Proposed |
|---|---|---|
| 51 | equation / Equation (what a screen reader says) | **Equation** (the word the toolbar already uses) |
| 52 | activate to edit | **Activate to edit** |
| 53 | Done | Same |

## Symbol names (Q1)

About 180, translated as a list once the questions are settled; the owner
can read the result in the app's search. One English name gets tidied while
translating:

| # | Now | Proposed |
|---|---|---|
| 54 | brackets that grow | **brackets that fit** |

## Staying in English on purpose

LaTeX command and environment names (*Vmatrix*, *Bmatrix*, *\sqrt*), the
examples typed in LaTeX, and the extra English search words (Q1).
