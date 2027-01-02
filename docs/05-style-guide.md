# Openote — Style Guide & Design System

> How Openote looks, feels and speaks: brand and voice, colour, typography,
> spacing, icons, component patterns, canvas interaction, motion and
> accessibility. Values marked *operative* are what new code must use.
>
> **Status (26 November 2026).** Reviewed against the code this day: the
> colour tokens (§3.1–3.4 match `OnoteColors`), the type ramp (§4.2a matches
> `OnoteType`), the surface roles (§3.7), and now the **colour-use rules (§3.9)**
> and **button hierarchy (§7a.2b)**, which `onoteTheme()` implements and
> `test/button_style_rules_test.dart` guards. Anything in a section dated
> before November that disagrees with the code is out of date, not a bug: say
> so and fix the text. Known gaps are listed in §13. Sections 7b and 7i
> describe the navigator and the notebook manager as they are now.
>
> **Related:** [Vision](00-product-vision.md) · [Requirements](02-product-requirements.md)

---

## 1. Design philosophy

Openote is a tool for thinking. The interface should feel like good stationery: calm, precise, and quietly excellent — never loud, never in the way. Five principles govern every decision.

**1. The page is the hero.** Everything that is not the user's content is chrome, and chrome recedes. Toolbars are quiet, panels collapse, and the canvas gets the light. If a pixel isn't the user's note, it earns its place or disappears.

**2. Calm over clutter.** OneNote's cluttered ribbon is a stated user complaint; we do the opposite. Progressive disclosure — show the few things needed now, keep power a click away. White space is a feature.

**3. Interpret, don't interrupt.** Formatting appears where you make it. No modal preview panes, no jarring mode switches for everyday writing. The tool responds; it does not demand.

**4. Native in spirit, consistent in soul.** We honor each platform's conventions (menus, shortcuts, dialogs) while keeping one recognizable Openote character across all of them. Consistent, not uniform.

**5. Accessible by default.** Contrast, keyboard paths, screen-reader labels, reduced motion, and legible type are requirements, not settings we hope people find. Good accessibility is good design for everyone.

---

## 2. Brand

### 2.1 The idea: ink on an open page

The brand concept is **ink** — the fountain-pen line, the mathematician's margin note, the handwritten diagram — set on an **open page**. It ties together the three things that make Openote distinctive (handwriting, math, freeform canvas) and the one thing that defines it (openness). Two visual motifs recur: the **ink stroke** (a confident, slightly tapered line) and the **open corner** (a page corner lifting, suggesting both "a page" and "open").

### 2.2 Name & wordmark

- **Name:** *Openote* — always one word, capital O, lowercase rest. Not "OpeNote," "Open Note," or "openote" in body text (lowercase acceptable in code/URLs/handles).
- **Wordmark:** the name set in the brand display weight, with the leading **"O" doubling as an open page corner or an ink dot** (design exploration — the "O" is the logo's home). The wordmark reads confidently at small sizes; it must remain legible at 16 px height.
- **App icon:** a single ink stroke forming an "O" / open-page corner on the brand Ink field, with a warm nib-brass highlight. Must work as a small favicon and a large tablet icon; test on light *and* dark OS backgrounds.
- **Clear space:** keep at least the height of the "O" clear on all sides.
- **Don'ts:** don't stretch, recolor outside the palette, add drop shadows/gradients not defined here, or place the wordmark on low-contrast backgrounds.

### 2.3 Tagline options

Primary: **"Notes that stay yours."**
Alternates: *"Your notes. Your format. Every platform."* (the earlier primary) · *"The open notebook."* · *"OneNote's freedom, without the lock-in."* · *"Ink, math, and ideas — openly yours."*

### 2.4 Brand personality

Openote is the **knowledgeable, unpretentious craftsperson**: competent, calm, a little opinionated about openness, generous with control. Not a hype startup, not a corporate suite. Think "well-made open-source tool by people who care," expressed with quiet confidence.

---

## 3. Color system

Color is built around two brand hues — **Ink** (deep indigo, the primary) and **Brass** (warm amber, the accent, evoking a pen nib) — on a family of warm-neutral "paper" grays. The palette is chosen to be distinct from OneNote's magenta-purple while staying in the considered, ink-on-paper world.

> All pairings below are designed to meet **WCAG 2.1 AA** (≥4.5:1 for body text, ≥3:1 for large text and UI boundaries). Hex values are the design tokens; verify final contrast in implementation (see §3.5).

### 3.1 Brand — Ink (primary)

| Token | Hex | Use |
|-------|-----|-----|
| `ink-50` | `#EEF0FF` | tinted backgrounds, hover fills (light) |
| `ink-100` | `#DFE2FF` | selected row fills, subtle emphasis |
| `ink-200` | `#C2C7FB` | borders on tinted surfaces |
| `ink-300` | `#9AA0F5` | disabled primary, decorative |
| `ink-400` | `#7B7FEE` | interactive hover (dark mode accents) |
| `ink-500` | `#5B5BE6` | **primary — default interactive** |
| `ink-600` | `#4A45D6` | primary pressed / hover (light) |
| `ink-700` | `#3D38B4` | primary text on light, focus |
| `ink-800` | `#302B8C` | headings on light (brand), dark surfaces |
| `ink-900` | `#20205C` | deepest brand, dark-mode canvas ink |

**Primary interactive = `ink-500`** on light; `ink-400` on dark (for contrast against dark surfaces). Primary button text is white (`#FFFFFF`) — verify AA on `ink-500`/`ink-600`.

### 3.2 Brand — Brass (accent)

Used sparingly — highlights, the pen/ink tool active state, small celebratory moments, and the nib accent in the logo. Never the dominant color.

| Token | Hex | Use |
|-------|-----|-----|
| `brass-100` | `#FBEFD3` | accent tint background |
| `brass-300` | `#F4CE7C` | decorative, highlight fills |
| `brass-400` | `#EBB24A` | **accent — default** |
| `brass-500` | `#D9971F` | accent pressed / text-on-light |
| `brass-700` | `#9A6A12` | accent text meeting AA on light |

> **Brass is the accent, and an accent is never a button.** It marks a tool
> that is switched on, a highlight, a moment of celebration, and one series in
> a chart. A button is ink (§7a.2b). Until 26 November the one tonal button in
> the app (*Add notebook*) took Material's default secondary colour, which is
> brass, and read as a different product; the theme now makes tonal a tint of
> the primary. `brass-300` is specified here and not yet defined in code: add it
> when first needed.

> Accessibility note: amber on white rarely meets 4.5:1 — use `brass-700` for accent *text*, and reserve `brass-400` for fills, indicators, and iconography with sufficient area/contrast.

### 3.3 Neutrals — Paper & Graphite

Warm-tinted neutrals so surfaces read as "paper," not clinical gray.

| Token | Hex (light) | Role |
|-------|-------------|------|
| `paper-0` | `#FFFFFF` | canvas / primary surface (light) |
| `paper-50` | `#FAF9F7` | app background |
| `paper-100` | `#F2F1ED` | sidebar / secondary surface |
| `paper-200` | `#E7E5DF` | dividers, borders |
| `paper-300` | `#D6D3CA` | strong borders, disabled |
| `graphite-400` | `#9A968C` | **disabled & decorative ONLY** — see note |
| `graphite-500` | `#6E6B63` | secondary & tertiary text, placeholders |
| `graphite-700` | `#403D38` | body text (light) |
| `graphite-900` | `#211F1B` | headings / max-contrast text (light) |

> **Correction (2026-08-05).** Earlier revisions assigned `graphite-400` the
> role "tertiary text" — but it measures **2.80:1 on `paper-50`** (2.95:1 on
> white), failing AA for text at any size, so this document contradicted its
> own §9. The role moves to `graphite-500` (5.06:1 ✓); `graphite-400` is
> reserved for disabled states and decorative strokes, where 3:1 does not
> apply. The app currently uses `graphite-400` as its default metadata colour
> in ~130 places — migrating them is v0.6 stage 3. Dark mode was already
> compliant (`moon-400` on `night-50` = 4.97:1).

### 3.4 Dark theme ("Night ink")

Not pure black — a deep warm charcoal so ink and brass glow without harshness. OLED-friendly but not clinical.

| Token | Hex (dark) | Role |
|-------|------------|------|
| `night-0` | `#17161C` | canvas / primary surface (dark) |
| `night-50` | `#1E1D24` | app background |
| `night-100` | `#26252E` | sidebar / secondary surface |
| `night-200` | `#33313C` | dividers, borders |
| `night-300` | `#45424F` | strong borders |
| `moon-400` | `#8E8A99` | tertiary text |
| `moon-300` | `#B8B4C2` | secondary text |
| `moon-100` | `#E6E3EC` | body text (dark) |
| `moon-0` | `#F6F4FA` | headings / max-contrast (dark) |

Dark-mode interactive uses `ink-400`; dark-mode accent uses `brass-400`. Both are tuned to sit above 3:1 against `night-0`/`night-100`.

### 3.5 Semantic colors

| Meaning | Light | Dark | Use |
|---------|-------|------|-----|
| Success | `#2E8B57` | `#5FCB8A` | saved, synced, confirmations |
| Warning | `#C67A12` | `#F0B03E` | reversible caution (distinct from brass accent by context/icon) |
| Danger | `#C63838` | `#F07373` | destructive actions, errors |
| Info | `#2F6FB3` | `#6FB0EA` | neutral information, tips |
| Sync-live | `ink-500` | `ink-400` | active sync / collaboration presence |

> In code, read `context.surfaces.danger`, `.success` and `.warning`, which pick
> the light or dark value. A **filled** red button is the light danger in both
> themes, because its words are white. `theme_hardcoding_ratchet_test` fails when
> `lib/ui` reads the raw colours for anything else. `info` is specified here but
> not in code yet: add it to `tokens.dart` when it is first needed.

> Never rely on color alone (§9). Pair every semantic color with an icon and/or text.

### 3.6 Content ink palette (for the user's pen & highlighter)

A default set of pen colors offered to users — chosen to be legible on paper *and* night surfaces, and colorblind-considerate. Users can pick any color; these are the curated defaults: Ink Black `#211F1B`, Ink Blue `#2F6FB3`, Ink Red `#C63838`, Forest `#2E8B57`, Violet `#6A4BC0`, Brass `#D9971F`, and Highlighter tints (yellow `#F7E27A`, green `#B6E39A`, pink `#F3B0C6`, blue `#A8CCF0`) at ~40% opacity.

### 3.7 Surface roles *(operative, added 2026-08-05 — the region → token map)*

The tokens above say what colours exist; this says **which region wears
which**, in both modes, so no widget ever decides for itself. The 2026-08 UI
review found this mapping being improvised per widget — 16 files branch on
`Brightness.dark` by hand, and in dark mode the planner picked the *canvas*
colour so panel and page merged into one black.

| Role | Light | Dark | Regions |
|---|---|---|---|
| `canvas` | `paper-0` | `night-0` | the page itself — **nothing else** |
| `chrome` | `paper-50` | `night-50` | command bar, status bar, side panels |
| `chrome-2` | `paper-100` | `night-100` | navigator sections column, wells, insets, code-block tints |
| `raised` | `paper-0` | `night-100` | menus, popovers, dialogs — always with elevation (§5.3) |
| `border` | `paper-200` | `night-200` | every hairline; regions do not draw private borders on top of shell dividers |

Rules: **widgets name a role, never check the brightness** (the roles live in
a `ThemeExtension`, v0.6 stage 1); the canvas is the only `canvas` surface, so
in dark mode the page reads as the deepest layer and chrome sits visibly above
it — "the page is the hero" holds at night too; adjacent regions of the same
role share one border, drawn by the shell, not one each.

**The one sanctioned reason to branch on brightness** is *alpha*, not colour: a
tint laid over a dark surface needs more opacity than the same tint on paper to
read as the same strength. Those few sites (a card tint, a drop shadow) may ask
the theme which mode it is. Asking in order to pick a **colour** is the thing
this section exists to stop — that is what a role is for.

**Interaction tints (operative).** State overlays are the *named* alphas of the
role's foreground colour — `hover .05` · `selected .10` · `selected-strong .14`
· `drag .18` · `border-on-tint .35` — replacing the twelve ad-hoc opacity
values counted in the 2026-08 review. Clicks never ripple (§7 Buttons).

### 3.8 Colours for data: bars, charts and legends *(added 26 November)*

A bar or a chart must never use a neutral grey for a real part of the whole.
A grey stretch reads as "empty" or "unused", and the largest part is often the
one that got grey (the notebook's own pages, in *Files and space*, did exactly
this). Rules:

1. **Every part of a whole is a colour, and the parts add up to the whole.**
   Grey (`textSecondary`, `border`) is for the *track* behind a bar, for
   "nothing here", and for disabled things, and nowhere else.
2. **Use the app's own colours, in this order:** ink (the main part, usually
   what the person wrote), then fern, then brass, then the section palette
   (§3.7's neighbour, `theme/section_palette.dart`) for more. A part that
   belongs to another (the changes kept for sync belong to the pages) is that
   part's colour at 45% opacity, not a new hue.
3. **Colour never carries it alone** (§9): every segment has a legend row with
   its name and its figure, in the same order as the bar.
4. **Each colour has a light-theme and a dark-theme value** (the section palette
   already does); a chart asks `sectionColorIn(context, token)` and never picks
   by brightness.
5. At least 3:1 against the surface it sits on, and a segment is never narrower
   than a sliver, so a small part is still seen.

*Files and space*, in this order (30 December 2026): pages ink · changes kept
for sync ink at 45% · Git history orchid · pictures and files fern · drawings
sky · videos brass. *Largest files* (`ui/largest_files_dialog.dart`) uses the
same colours for its row bars: drawings sky, everything else fern; a bar is as
long as its row is big beside the biggest, on a grey track. Every row folds out
into lines that each have something to do: *Go to it* (Quiet) and *Delete* (red
Standard) on a file, *Delete* on a page's earlier saves, *Open recycle bin* on a
binned page. A drawing a page shows has no Delete: it is the page's own ink.

### 3.9 Where each colour is used *(operative, added 26 November)*

One table, so no screen has to decide. If a use is not here, it does not get a
colour: ask first and add it here.

| Colour | Used for | Never used for |
|---|---|---|
| **Ink** (`primary`) | the one primary action in a view, every button's text and icon, links, focus rings, the selected row's tint, the "on" state of a toggle, the active tab | decoration, large panels, data other than "the main part" |
| **Ink tint** (`primary` at 13% light / 26% dark) | secondary (tonal) buttons, selected rows, an "on" toggle's fill | text on its own; anything that must be noticed first |
| **Brass** (`secondary`) | the accent: a tool switched on (pen, highlighter), a highlight, one data series, a small celebration, words added after a hand-in and the "Edited after hand-in" chip (§7o) | **buttons**, backgrounds, text, status |
| **Danger red** | destructive actions and the confirmation of one, errors, the *Delete* row at the end of a menu | decoration, "important", anything that is not about loss or failure |
| **Success green** | saved, synced, a tick that something worked | buttons, decoration |
| **Warning** / **Info** | reversible caution / neutral information. Warning is `context.surfaces.warning` (1 Dec); Info is not yet in code: add to `tokens.dart` at first use | buttons |
| **Section colours** (the eight) | a section's or notebook's own mark, chosen by the person; another person's caret, pointer and name tag on a shared page (§7m) | button or chrome colour; they label content, they do not style the app |
| **Paper / night surfaces** (§3.7) | regions, by role | text, or a status |
| **Graphite / moon text** | body, secondary and disabled text by role | a data colour |

Two rules sit above the table. **Chrome is quiet:** nothing in the frame is
louder than the page, so colour in the frame is ink, a tint of ink, or neutral.
**One accent at a time:** a surface shows ink as its action colour and, at
most, one of brass or the section colours as content; red and green appear only
when something is lost or worked.

---

## 4. Typography

### 4.1 Typefaces

| Role | Typeface | Rationale |
|------|----------|-----------|
| **UI** | **Inter** (or the platform system UI font as fallback) | Neutral, highly legible, excellent at small sizes, open-source (OFL). |
| **Editor body (default)** | Inter / system serif option offered | Users can choose; a clean sans is the default for on-screen notes. |
| **Reading serif (option)** | **Source Serif / Literata** | For users who prefer a book-like note; open licenses. |
| **Monospace / code** | **JetBrains Mono** or **Fira Code** | Clear code, distinguishable glyphs (0/O, 1/l/I), ligatures optional; open. |
| **Math** | **KaTeX / STIX Two Math** fonts | Proper math glyph coverage; matches the LaTeX rendering pipeline. |
| **Brand display** | A geometric display cut for the wordmark only | Distinct brand voice; not used in UI body. |

All chosen faces are **open-licensed** — consistent with the project's ethos and avoiding redistribution friction.

> **Implementation status (2026-08-05): met.** Inter (4 weights + italics) and
> JetBrains Mono are bundled (`pubspec.yaml` `fonts:`, style rows in
> LICENSING.md) and `onoteTheme` sets `fontFamily: 'Inter'` — the app looks
> the same on every OS. The `onoteFontFallback` chain sits *behind* the
> bundled faces and resolves the math/symbol glyphs Inter lacks; its order is
> load-bearing (see the comment in `onote_theme.dart`). Still open: the
> reading-serif option (Source Serif) is not offered yet.

### 4.2 Type scale (UI)

A modular scale (~1.20 ratio), in px at base 14 for dense desktop UI; the editor uses a comfier base 16.

| Token | Size / Line | Weight | Use |
|-------|-------------|--------|-----|
| `display` | 32 / 40 | 600 | brand moments, empty states |
| `h1` | 24 / 32 | 600 | page/section titles |
| `h2` | 20 / 28 | 600 | sub-sections |
| `h3` | 17 / 24 | 600 | group labels |
| `body-lg` | 16 / 24 | 400 | editor default |
| `body` | 14 / 20 | 400 | UI default |
| `label` | 13 / 16 | 500 | buttons, field labels |
| `caption` | 12 / 16 | 400 | metadata, hints |
| `mono` | 13.5 / 20 | 400 | code |

**Rules:** one to two weights per view (400 + 600). Avoid all-caps except tiny labels with tracking. Line length in the editor targets 60–80 characters for the linear-reading fallback (the freeform canvas is exempt). Never justify body text.

### 4.2a The operative UI ramp *(added 2026-08-05 — what chrome code actually uses)*

§4.2 is the aspirational scale and remains right for the editor and for large
surfaces. The app's *chrome*, however, grew *seventeen* distinct font sizes —
including half-pixel one-offs (10.5, 11.5, 12.5) — with the mass sitting
1–3px below the scale above. The revamp replaces all of them with this ramp,
**integer px only**, dense enough for a desktop tool and rhythmical enough to
read as one system:

| Token | Size / line | Weight | Use |
|---|---|---|---|
| `display` | 22 / 28 | 700 | a number or word that IS the message (a due count) — rare by design |
| `headline` | 18 / 24 | 600 | the one line of an empty state or first-run step |
| `ui-title` | 15 / 20 | 600 | dialog & sheet titles |
| `ui` | 13 / 18 | 400 | default chrome text — rows, menus, inputs, buttons |
| `touch` | 14 / 20 | 400 | `ui` where a finger does the choosing: the phone's lists and sheets |
| `ui-strong` | 13 / 18 | 600 | emphasis inside `ui` (row titles, counts) |
| `ui-sm` | 12 / 16 | 400 | secondary text, subtitles, tooltips |
| `caption` | 11 / 14 | 400 | metadata, hints, badges, the status bar |
| `overline` | 11 / 14 | 700, +0.5 tracking, caps | panel titles and list-group labels — the **only** all-caps style |

Sizes 9–10.5 are retired (badge counts move to `caption`); anything larger
than `ui-title` in chrome should be questioning why it isn't the editor scale.
They are `OnoteType` in `tokens.dart` and the `TextTheme` *(everywhere since
25 December)*, with `.quiet(context)` for supporting text and
`.danger(context)` for a problem. A bare `fontSize:` in `lib/ui` is a review
flag; codes to copy or read out are the exception (`mono`, larger).

### 4.3 In-editor Markdown rendering

Rendered Markdown maps to the editor scale: `# `→`h1`, `## `→`h2`, etc.; inline code and code blocks use `mono` with a subtle tinted background (`paper-100`/`night-100`); block quotes get a `ink-300` left border and `graphite-500` text; links use `ink-600`/`ink-400` with underline-on-hover. When the caret enters a span, its Markdown markers reveal in `graphite-400` (dimmed) — visible but quiet.

---

## 5. Spacing, layout & shape

### 5.1 Spacing scale (4-pt base)

`0, 2, 4, 8, 12, 16, 20, 24, 32, 40, 48, 64`. Use tokens (`space-2` = 8px, etc.); avoid arbitrary values. Default control padding: 8×12. Default panel padding: 16. Section rhythm: 24.

### 5.2 Radius *(revised 2026-08-05 — operative set)*

| Token | Value | Use |
|-------|-------|-----|
| `radius-sm` | 4px | inputs, checkboxes, small chips |
| `radius-md` | 6px | buttons, menu items, toggles, small controls |
| `radius-lg` | 8px | menus, popovers, cards, banners |
| `radius-xl` | 12px | dialogs, large floating surfaces, canvas text boxes |
| `radius-full` | 999px | avatars, pills |

> Revision note: the earlier set (4/8/12/16) never made it into code — the app
> shipped **thirteen** ad-hoc radii from 1.5 to 14. The operative set is one
> step tighter than the original because the app's realised character is denser
> than v0.1 imagined; 16px is retired (it reads consumer-mobile at this
> density). Stock Material 3 must never show through: un-themed M3 dialogs are
> 28px and M3 buttons are full stadiums, both of which the component themes
> (v0.6 stage 2) override.

Text containers on the canvas use `radius-xl` with a near-invisible border until hovered/selected — echoing OneNote's containers but calmer.

### 5.3 Elevation

Prefer **borders and subtle tints over heavy shadows** (flat, paper-like). Three levels only:

- `elevation-0` — flush, border-only (`paper-200`/`night-200`).
- `elevation-1` — popovers/menus: `0 2px 8px rgba(20,18,30,.08)` (light) / `0 2px 8px rgba(0,0,0,.4)` (dark) + 1px border.
- `elevation-2` — modals/dialogs: `0 8px 32px rgba(20,18,30,.16)` + 1px border.

### 5.4 App layout (desktop)

```
┌───────┬───────────────────────────────────────────────┬────────┐
│       │  Toolbar (contextual, quiet)                    │        │
│  Nav  ├───────────────────────────────────────────────┤ Optional│
│ side  │                                                │ panel  │
│ bar   │            THE CANVAS (the hero)               │(back-  │
│(note- │                                                │ links, │
│ books,│         infinite, pan/zoom, blocks             │ search,│
│ sect- │                                                │ props) │
│ ions, │                                                │        │
│ pages)│                                                │        │
└───────┴───────────────────────────────────────────────┴────────┘
```

- **Left navigator** collapses to icons or hides entirely (focus mode).
- **Toolbar** is contextual — it shows tools for the current selection/tool, not a fixed ribbon.
- **Right panel** is optional and on-demand (backlinks, search, page properties).
- **Tablet:** navigator becomes a slide-over; the pen toolbar can dock to a screen edge and be repositioned. **Phone (later):** single-column, canvas-first, gestures over chrome.

**Pinning to an edge** *(added 2026-11-25)*. To push something to the far end of a row, use the row's `mainAxisAlignment: end` (or an `Expanded` on what comes before it). Never a `Spacer()` beside a `Flexible`: the two share the row 1:1, so the flexible thing gets half the row and stops short of the edge by whatever of that half it does not use. That is why the word count sat away from the right of the status bar.

---

## 6. Iconography *(revised 2026-08-05)*

- **Current reality:** the app uses the **Material outline set** throughout —
  and that stays for v0.6. A swap to a Lucide/Feather-class set (1.75px stroke,
  rounded joins, closer to the ink line) remains the recorded aspiration, but
  it is a *content* change the token layer will make cheap later; changing
  1,000 glyph references mid-revamp would be churn without system gain.
- **Sizes are `OnoteIcon`** *(everywhere since 25 December)*: `mark` 12 (a
  tick on a tile, the arrow of a button that opens a menu), `sm` 16 (rows,
  panel headers, inline: the default), `md` 18 (command bar), `lg` 20 (rail),
  `touch` 22 (what a finger presses on a phone) and `xl` 32 (empty-state art).
  A bare `size:` on an `Icon` in `lib/ui` is a review flag. Filled variants only for
  active/selected toggle states.
- **Tool icons** get an active-state accent (`brass-400` fill or `ink-500` background) so the current tool is unmistakable.
- Always pair icon-only buttons with a tooltip and an accessible label.

---

## 7. Components

Baseline patterns; a component library/tokens file is a next-pass deliverable.

**Buttons** — the four weights are in §7a.2b, and only there. Height 28 (compact) / 32 (default), `radius-md`, `ui` label — **never the Material stadium shape**. Clear hover/pressed/focus/disabled states; visible focus ring (`ink-400`, 2px, offset 2px). Clicks respond with hover/pressed *tints* (the §3.7 named alphas), not the mobile ink ripple — `NoSplash` app-wide.

**Inputs** — 1px `paper-300`/`night-300` border, `radius-sm`, focus → `ink-500` border + ring. Labels above, hint/error below. Error state uses danger color **plus** an icon and message.

**Command bar** *(implemented)* — a **compact tabbed command bar** (Home · Insert · Draw · Page, and Equation while an equation is open): OneNote's few-clicks accessibility in Openote's calm language. A slim tab row (32px) over one command row (60px, or 44px with the names off; see §7a.2c) in divided groups; never more than two rows, never wrapping (overflow → "more" menu). Tabs organize breadth; the row stays quiet. Right-click **context menus** on blocks and canvas carry the same commands to the pointer — most actions reachable in ≤2 clicks. *(Supersedes v0.1's "contextual toolbar only" stance: the stakeholder explicitly values OneNote's everything-close-at-hand model; we keep the calm, drop the clutter.)*
Two refinements from the 2026-08 review (v0.6 stage 4): with no editor
focused, formatting groups **collapse to their group heads** instead of
rendering ~20 disabled glyphs — "disabled ≠ hidden" (§7a.2) holds, but the
first paint must not read as a wall of grey; and the right-hand cluster groups
into a panel switcher (§7c) + find + export rather than eight adjacent
unlabelled icon buttons.

**Navigator (notebooks/sections/pages)** — a tree with clear affordances for the hierarchy: notebooks as top items, section groups collapsible, sections as colored tabs, pages/subpages indented. Drag-to-reorder with a clear drop indicator. Selected item uses `ink-100`/`ink-900` tint, not a heavy bar.

**Tabs** — sections render as OneNote-style colored tabs; the color is user-assignable from the content-ink palette.

**Menus & context menus** — `elevation-1`, `radius-lg`, `raised` surface (§3.7), generous hit targets (≥32px rows), keyboard-navigable, with shortcut hints right-aligned. Full behavioural standards in §7a. *(Until themed in v0.6 stage 2, stock M3 menus show through at mobile row heights.)*

**Dialogs/modals** — `elevation-2`, `radius-xl`, focus-trapped, escapable, with a clear primary action. Reserve for genuinely modal decisions; prefer inline/non-blocking UI (the "interpret, don't interrupt" principle).

**Toasts** — **desktop spec (operative):** floating, max-width 440px,
bottom-left (clear of the right panel slot), `radius-lg`, `raised` surface,
`ui-sm` text; auto-dismiss, non-blocking; destructive actions offer **Undo**
in the toast rather than a confirm dialog where feasible. *(The app's 52
`SnackBar` sites currently render the stock full-window-width mobile slab —
one `SnackBarTheme` in v0.6 stage 2 converts all of them.)* Top on mobile,
later.

**Hints** *(added 22 December)* — a hint is a toast (above) with one button, tied to one action the person has just taken and never to time or to a screen. Rare by rule, kept in one place (`state/hint_ledger.dart`): shown the first time the action happens, once more only after ten of them in a row with none left alone between, then never; never again once its button is used. Text says what Openote just did, in one sentence; the button turns it off (*Turn off*). Drawn by `showHint` (`ui/hint_toast.dart`). First hint: taking back an automatic capital (Backspace, Ctrl+Z or the marker) offers to turn off *Capitalise sentences*. A new hint needs a key, a place that calls `chance` and `taken`, and its two strings; nothing else.

**Empty states** — warm, brief, instructive; a light brand illustration (an open page / ink stroke) + one-line guidance + a primary action ("Create your first notebook").

**Tags** — **shipped (TEXT-5, 2026-08)**, and the realised model is stronger
than the chip spec this section used to carry: a tag is a **per-paragraph
gutter marker** (OneNote's model — icon per `TagKind`, distinct icons not just
colour, to-dos with a live checkbox, an optional due date rendered as a quiet
`caption` chip), applied from the command-bar tag menu, imported from OneNote
files, rolled up in the find-tags panel, and feeding flashcards and the
planner. Normative rule the implementation must still meet: **the gutter must
not shift the tagged line's text** — markers hang in reserved space so a
tagged bullet aligns exactly with its untagged siblings *(currently violated;
v0.6 stage 5)*. `radius-full` chips remain the style for tag *pickers/filters*
if those surfaces appear later.

**Live embeds (transclusion boxes)** — an embed must read as *a window onto another page*, not native content, without shouting: a 1px `ink-200`/`night-300` border with a subtle `ink-50`/`night-100` tint, `radius-lg`, and a compact **source badge** (page icon + page title, `caption` size) pinned to the top edge; the badge and empty areas click through to the source, while links inside the embedded content keep their own behavior. States: **live** (badge normal), **syncing** (badge with subtle progress affordance, snapshot content shown), **source deleted** (content grayed, badge in `danger` tone, actions: remove / detach as copy), **circular** (placeholder chip, never a recursive render). Embedded content is visually read-only — no hover editing affordances inside.

---

## 7a. Interaction & component behaviour standards *(added at stakeholder request, Phase 2 — normative)*

These standardise what every menu, button, and click does, so the UI stays consistent as it grows. Any new surface MUST follow these unless a spec'd exception exists.

### 7a.1 Menus (dropdown & context)
- **Anatomy:** rows are 36px tall; a 16px leading icon; 13px label; right-aligned shortcut hint in `caption` size/`graphite-400` where a shortcut exists; `PopupMenuDivider`/thin divider between logical groups; max ~9 items per group before a submenu or dialog is preferred.
- **Context menus** open at the pointer, never centered. Every context-menu action must also be reachable from the command bar or a dialog (menus are accelerators, not sole homes).
  - **A box's menu starts with one row of icons** for what every box has: copy, cut, duplicate, bring to front, send to back, pin and delete, with the name and keys of each when pointed at. Rows with words are only for what that box alone can do. What its own bar has is not said again. *(Owner, 26 December: "super busy and has too much going on".)*
  - **Right-clicking a shape being written in** gives the same menu with paste in the row. With words chosen, the row is copy, cut and paste, for those words. A misspelt word still gets the writing menu.
- **Dismissal:** Esc, click-away, or action. Menus never nest more than one level.
- **Destructive items** (Move to recycle bin, Delete permanently) sit last, coloured `danger`, separated by a divider.

### 7a.2 Buttons & clicks
- **Single click** = primary action (select an object; *editable blocks: enter editing*; navigator: open page). **Drag** = move. **Right-click** = context menu. **Double-click** is never the *only* path to anything.
- **Toggle buttons** (snap, panels, tools) show selected state via `primary` tint + `primary.withValues(.14)` fill — never colour alone; the tooltip states the current state and what a click does ("Snap to grid: ON …").
- **A setting that is simply on or off is a `Switch`, on its own row** *(added 25 November, with the theme gallery)*. Label on the left, a sentence under it only if the label does not say enough, the switch on the right, so the row reads the same as every other row in Settings. Before this, on/off choices in Settings were two-segment buttons; a switch is what people already know for "on or off", so new on/off rows use it and the older ones move over when they are next touched. A choice between *more than two* things is still a segmented control or a dropdown, and a choice that has a *look* (a theme, a colour) is shown as that look, not as a name (`ui/theme_gallery.dart`).
- **Split buttons** (e.g. text colour): the main area applies the *current/last* value; the attached arrow (or long-press) opens the full picker. The button displays the current value (colour swatch underline, font name).
- **Anything that can be pressed shows the hand pointer and a hover box** *(added 2026-11-24, after the flashcard's pencil, tick and Question / Answer switch shipped without either)*. On a desktop the hand is the clearest sign a thing is pressable, and Flutter does not give it: an `InkWell`, `InkResponse` or `GestureDetector` defaults to the plain arrow on Windows, macOS and Linux, and takes no theme for it. The theme covers every Material button (`click_cursor_test.dart`); everything hand-built must do it itself:
  - Build small icon controls from **`IconTap`** (`ui/icon_tap.dart`). It has the hand, a faint rounded box under the icon on hover (`radius-md`, the glyph's colour at `selected` .10), a focus ring for the keyboard, Enter/Space to press, no tooltip and a screen-reader label. Do not write a private copy of it.
  - **Draw a hover box yourself; do not rely on ink.** An `InkWell` paints its hover on the nearest `Material` *behind* it, so anything opaque in between (a card's white face, a filled panel) hides it completely: the card's pencil had the hand and no box for exactly this reason. `IconTap` draws its box as its own decoration.
  - A bare `InkWell` / `InkResponse` passes `mouseCursor: WidgetStateMouseCursor.clickable` and a `hoverColor`. `click_cursor_source_test.dart` fails the build when one omits the cursor.
  - A `GestureDetector` with `onTap` sits under a `MouseRegion(cursor: SystemMouseCursors.click)`. No test can find these, so reviewers check by hand.
  - A `PopupMenuButton` built with a `child:` (not an `icon:`) is an `InkWell` the app cannot reach, and the theme's pointer is for the menu's rows, not for it: wrap the child in `ClickCursor` (`lib/ui/click_cursor.dart`). The word count, *Add date* and *Page background* all showed the arrow for this reason (25 Nov, "why has that been such an ongoing issue?"); `click_cursor_source_test.dart` now fails the build for one without it.
  - A whole-app test with a real mouse (`card_cursor_shell_test.dart` is the pattern) is the proof for a control that lives inside the canvas or an editor, where something above it could set a pointer of its own.
- **Icon-only buttons** always carry a tooltip; tooltips always include the shortcut in the form "Label (Ctrl+X)". *(Exception, §12 / the "quiet icons" rule: controls whose glyph says it all, such as close, undo, the card's pencil and tick, use `IconTap` with no tooltip.)*
- **A label does not change a command's colour** *(added 2026-08-05)*. Icon-only and icon-plus-label commands are the same control at two widths, and both take their foreground from `textPrimary`. This has to be said because Material 3 gives `TextButton` a `primary` foreground by default: the Insert tab, built from `TextButton.icon` because `Icons.functions` does not read as "equation" the way `B` reads as bold, therefore rendered its whole row in the accent while every other tab rendered in ink — so switching tabs changed the toolbar's palette. The accent is reserved for **state** (§3.5); spending it on "this is a button" leaves nothing to say "this one is on". Use the shared `CommandButton` / `CommandTextButton` rather than a bare `TextButton` anywhere in the command bar.
- **Disabled ≠ hidden, and a command row never changes shape** *(strengthened 2026-08-05)*. Commands that could apply but currently don't (formatting with no editor focused) render **disabled in place**, and the tooltip says why (§7a.2c). (A one-line hint after the last control did this until 30 November.)

  This is stronger than it was, and the earlier version caused a real defect. A previous revision let the Home row collapse to three group heads when nothing was focused, reasoning that ~20 greyed glyphs reads as broken. It traded one problem for a worse one: clicking into a text box made fifteen buttons appear and shoved everything to their right across the toolbar, so the control being reached for moved out from under the pointer at the exact moment the app started being used. **Layout that moves while you aim at it is a harder failure than layout that looks quiet.** A command bar's positions are muscle memory; nothing may take that away to look tidier.

  The permitted way to make a disabled row calm is *contrast* (see §3.7 `textDisabled`), never *absence*.

### 7a.2c The command row *(operative, added 30 November with the command row rework)*

One rule for every tab: **a control shows its name, shows its value, or is a glyph every text editor uses.**

- **Named commands** (Graph, Pen, Blank, every Insert command) are `CommandButton`: the icon (24px, `OnoteIcon.command`; 20px with the names off) on top and its name under it, 11px, at least 54px wide and 52px tall, `radius-md`+1 (7px), ink foreground. On, it takes the selection tint and the accent; a command that opens a menu has a small ▾ beside its icon, and a click opens the menu (its first entry is the command itself when it has one). **The name is centred under the icon, not under icon and ▾** (owner, 1 December): it is moved by half the ▾'s width when painted, so no button grows. Names are one word where one will do (*Snap*, not *Snap to grid*; the tooltip says it in full).
- **Icons are one line weight**: Material outlined icons use 2 units in 24; a symbol drawn to sit beside them (`ui/line_icons.dart`) uses 2.4, as a lone symbol has less ink than an icon with a frame. **Where the board draws an icon Material does not have, the app draws the board's** (Snap, Subjects), so the two never disagree. The Equation tab's family symbols (±, ≤, ∫, α, ∈, f(x)) are drawn as line icons at that weight (`mathFamilyGlyph`), not set in the maths font, whose ±, ≤, ∫ and ∈ are hairlines and have no bold.
- **Value controls** (Style, Font, Size) are fields: a 30px box with a 1px border showing the current value and a ▾. They need no name; the tooltip carries it.
- **Two or more glyphs that are seldom pressed share one** *(owner, 24 December)*: the button does what its picture shows and the arrow beside it opens the rest. Underline also holds strikethrough, subscript and superscript. Bullets also holds numbers and checklist, and shows the one used last. Link is on Home.
- **Pen size** *(issue #56)* is one control in the row: a minus, the dot the pen will put down, the size as a field that can be typed into with a ▾ for the presets, and a plus. Steps are half a pixel, typing is snapped to the same and kept in range. Nothing opens a second window. Its name, Size, sits under it on the named row.
- **Glyph controls** (bold, italic, lists, the colour buttons, Tag, zoom) are 30px square with a 20px icon on the 44px row, and 36px with a 26px icon on the 60px row, so a tab of glyphs fills the height the names give it rather than sitting in dead space (owner, 1 December). Their name is a tooltip. A colour button has a 3px bar under its glyph in the colour it will use and an arrow for the picker. Tag has a ▾ and shows the caret line's tag in its own colour. Home has no names: Tag had the only one, and it stood out.
- Small controls sit in the middle of the row. Groups are divided by the bar's hairline.
- **Narrowing.** The row is 60px while every tab fits with its names. When any tab would not, the names go on **every** tab at once and the row is 44px, so switching tabs or opening an equation never changes the row's height. Only then does anything fold into **More**: from the end of the row, except where a tab says otherwise (Home folds the font field first and keeps bold, italic and underline to the last). Hints that only explain fold away first. The Equation tab is the one exception to the order: its families fold into its own More before the names go, because its row is by far the widest and would otherwise take the names off every tab at an ordinary window.
- **The Equation tab** appears after Page, divided from it, only while an equation is open, in the accent with the selection tint behind it. It opens by itself when an equation is entered, and not again until the next one, so clicking Home sticks. Leaving the equation removes it and the row returns to the tab that was chosen.
- With nothing to act on, a control greys out in place and its tooltip says why. There is no hint text at the end of the row.

### 7a.2b Button hierarchy *(operative, added 26 November — one family)*

Buttons used to differ without a rule: some filled, some boxed, some bare text,
and one (*Add notebook*) bronze. They do different jobs, so they may differ,
but **the difference is the job, never the screen**. There are four weights,
all in one hue (ink), and one meaning for red.

| Weight | Flutter | Look | Use it for | How many |
|---|---|---|---|---|
| **Primary** | `FilledButton` | solid ink, white text (graphite on dark) | the one thing this dialog or panel is for: *Save*, *Export*, *Done*, *Accept*, and the confirm in a question | **one per view** |
| **Secondary** | `FilledButton.tonal` | ink tint, ink text, no outline | a prominent action that is not the main one, or an invitation to add: *Add notebook*, *Join* | a few; never two beside each other |
| **Standard** | `OutlinedButton` | hairline border, ink text, no fill | tools in a row and actions on a thing: *Duplicate*, *Export…*, *Open folder*, *Open* on a found notebook | any number |
| **Quiet** | `TextButton` | no box, ink text (`textSecondary` in dense chrome where it must not compete) | *Cancel*, dismiss, *Ignore*, inline and footer tools such as *Recycle bin* | any number |

**Destructive** uses the same four shapes in danger red, and the weight says how
final it is: the entry point (*Move to recycle bin*) is **Standard** in red; the
**filled** red button appears only inside the question that asks "are you
sure", as its confirm. Red is for loss and failure; it is never decoration.

**Rules.**
1. **Pick the weight by the job.** The same job has the same weight everywhere:
   every "do this to the selected thing" in a details pane is Standard; every
   *Cancel* is Quiet; every confirm is Primary (or red-filled if it destroys).
2. **A footer reads left to right: Quiet, then Primary** (`Cancel` · `Save`),
   right-aligned. A question puts the safe answer in the Quiet slot.
3. **One hue.** Text and icon on every weight are ink, or red for destructive.
   Brass, section colours and green are never a button's colour (§3.9);
   `test/button_style_rules_test.dart` fails the build for a button style that
   uses them.
4. **One shape.** A rounded rectangle at `radius-md` (§5.2), never a pill. A pill
   is a *chip* (a suggested fix, a filter), which is a choice and not a button.
5. **One size.** At least 28 px high at the standard density, 16 px leading icon,
   `ui` text, sentence case, no counts (§7e), no "…" (§11.3).
6. **Icon-only controls** are `IconTap` (§7a.2) or a themed `IconButton`, and are
   not part of this hierarchy. A **toggle that is on** is an ink tint fill with
   an ink glyph, not a Secondary button.
7. **States.** Hover: a faint box in the label colour (`hover .05`); pressed has
   no ripple (§7); disabled is `textDisabled`, not hidden (§7a.2); focus is a
   visible ring. The hand pointer is on all of them (`click_cursor_test.dart`).
8. **Don't override in place.** A screen that needs another look for a button
   asks for a new weight here first. `styleFrom` is for size and padding, or
   red; not for a new colour or shape.

### 7a.3 Dialogs & pickers
- Dialogs are for **choices too rich for a menu** (colour wheel, font list, recycle bin, version history). `radius-xl`, max-height 60% of window, content scrolls — never the chrome.
- **Pickers over ~10 options are searchable** (font picker). Lists render each option in its own value where meaningful (fonts in their face, colours as swatches).
- **Code language picker** (built 16 Dec; `editor/code_language_picker.dart`): the grouped list stays (*Runs on this device*, the C family, common languages, web pages, *Maths and statistics*, *Hardware*, *Functional and logic*, data files, terminal, then *Pseudocode* and *Plain text*), with a search box on top that has the keyboard from the start, and **Recent** (the last four languages picked, newest first) above the groups. Typing turns the list into one list, best match first (a name, id or alias, exact before a start before a later word before anywhere), with the top row tinted; **Enter takes the top row**. Down from the search box, and Tab, walk the rows; Up from the first row goes back to the search box; Enter or Space picks a row. *No matching languages.* when a search finds nothing.
- **One window for choosing from a long list** *(25 December; `ui/search_list.dart`)*: a search box over a list under headings, for a code language, a diagram (tiles), a font (each in its own face, a sample under it) and a page. The box has the keyboard, typing narrows the list with the row Enter would take tinted, the arrow keys and Tab walk it, and the one in use has a tick. 420 px wide (a grid of diagrams up to 560), 70% of the window high and never over 640, *Cancel* under it.
- **Choosing a page** (`ui/page_list.dart`): that list, with the pages under their sections in the sidebar's order, subpages indented, a lock on one with a passcode, and *(this page)* on the open one. The same in Link, Insert ▸ Link and Insert ▸ Window.
- Enter = confirm/primary, Esc = cancel, focus starts in the search field where present.
- **Colour picker standard** (built 30 Nov; `ui/color_picker.dart`, board *Colour picker*): a **panel that drops under the button** that opened it (a sheet from the bottom under 600 px wide), not a dialog. Top to bottom: the way back (*Automatic* for text and pen, *No highlight*, *No background*), **Suggested** (Openote's own colours for the job: the pen colours, or the highlighter's), one grid of ten hues in a pale, full and dark shade plus six greys, **My colours** (made on the wheel, newest first, sixteen at most, each with a × on hover and *Remove* on right-click or long press, Undo in the panel, ending in a dashed + that opens the wheel), and **More colours**: a wheel, one Brightness slider, the colour shown as it will look, the hex code, and one primary button, **Use**, which applies the colour and keeps it in My colours. One click on a swatch applies and closes; with the wheel open a swatch loads it and a second click uses it. No RGB or transparency sliders; a stored `RRGGBBAA` colour still reads and writes.
- **Starting and importing a notebook** (30 Dec; `ui/new_notebook_dialog.dart`, `ui/notebook_manager.dart`, `ui/onenote_cloud_dialog.dart`, `ui/route_card.dart`). *New notebook* is 620 wide: a name, then the layouts as **layout tiles** three to a row (a small picture of the sections in section colours, the name, a line), the chosen one with a 2 px ink outline on a faint tint; *Import a notebook* (standard, with the download icon) sits bottom left, *Cancel* and *Create* bottom right. *Import a notebook* asks *Where is it now?* and lists **route cards** (icon, name, one line) under *From another app* and *From Openote*. **Import from OneNote** starts with the pasted link: a sentence, the field labelled *OneNote link*, a tinted box with the three steps to get a link, then one full width primary, *Import this notebook*; *Other ways in* (an exported file, signing in with its BETA tag) come after a rule. While it imports the window holds only the step, a bar with the megabytes and percent when downloading, a tinted line once nothing has moved for 15 seconds, and *Cancel*. When it stops part way it says what happened in red and *Nothing was added to your notebooks.*, with *Cancel* and *Try again*.
- **One of several, explained: a choice card** (`ui/choice_card.dart`). A bordered card with a radio, a name and one line saying what it means; the chosen one is outlined in the ink hue on a faint tint. Used by Export's formats, a merge's *Each as a group* / *As loose sections*, and the OneNote import's *Separate notebooks* / *One notebook*. Not for two words that need no line under them (use a segmented control).
- **Which server: server tiles** (`ui/server_tile.dart`, owner's pick, 24 Dec), in Join with a code and Move to my server. Tiles at least 84 px high, three to a row and two when narrow: icon, then the name on up to two lines. The chosen one has a 2 px ink outline on a faint tint. The address is the tooltip, and shows under the name only when two servers share a name. A long list scrolls on its own, so the buttons stay on screen. For choosing by name alone; a choice that needs explaining is a choice card.
- **Choose what to keep** (built 3 Dec; `ui/two_versions_dialog.dart`, golden `dialog_two-versions_*`): opened from the status bar's *Choose a version*, which shows in the warning colour, in the save chip's shape (icon and words, click cursor), only while a box has two versions. One sentence on what happened, then per box a heading *On “page”* and three choice cards: **Keep both** first and chosen, so the primary button never loses anything; **This version** and **The other version**, whose line is a preview of the box (its words, or what kind of box it is, or *Deleted in this version.*). **Keep** (primary) and **Later** (quiet), which closes and leaves the link. No technical words: not *log*, *copy* or *conflict*.
- **Merge notebooks** (built 1 Dec; `ui/merge_dialog.dart`, board *Merging notebooks*): **Merge** (tick boxes; a notebook that cannot take part is greyed with the reason, never hidden), **Into** (*A new notebook* with a name field, or a notebook not ticked), **Arrange** (choice cards, *Each as a group* first), then two sentences only when they apply: a cloud folder's sections leave it on the other devices (warning colour), and the old notebooks go to the recycle bin (always, before Merge). Then a bar. **Done is not a screen** (owner, 1 Dec: "no reason they should have to click through so many screens"): the dialog closes, the merged notebook opens, and a notice says *Merged into …* with **Undo**. Only when nothing moved does the dialog stay, as *Nothing was merged* with the reason and *Back*, because then there is something to do.

### 7a.4 Shortcuts
- Shortcuts are **accelerators only** — never the sole route to a function (the colour-flick Ctrl+Shift+C accelerates the picker's last-used value; the picker is the primary path).
- Bare-letter shortcuts exist only when no text field is focused; formatting accelerators (Ctrl+B/I, Ctrl+Shift+C) work *while* typing; shortcuts never shadow text input.
- The status bar surfaces the core set; every shortcut also appears in its button's tooltip.

### 7a.5 State persistence (feel)
- The app **remembers where you were**: last notebook + page on launch; per-page scroll position and zoom when flicking between pages. Restoring is instant (no animation). Panels (links, find) and theme persist per session.
- Every stateful control reflects persisted state on first paint — no flash of defaults.

### 7a.6 Feedback & latency
- Every action gives feedback within 100ms (state change, snackbar, or visible result). Long operations (>300ms: exports) show a snackbar on completion with the target path.
- **Performance budgets (PLAT-4 restated for UI):** page switch < 100ms; notebook switch < 250ms; keystroke-to-paint < 16ms on typical pages. No per-frame JSON decoding or allocation storms on hot paths (decoded content is cached and invalidated by `updatedAt`).

## 7b. The navigator *(rewritten 2026-08-05 for the two-column redesign — normative)*

The navigator is how users move through notebooks. It has been through three
shapes: an expand-everything tree, then a **stacked two-zone pane** (v0.3 of
this guide), and — after real use showed the two zones fighting over one
column's height, and the stakeholder asked for OneNote's width flexibility —
the current **two-column** layout (2026-08-04), which this section now
describes. The stacked description this section used to carry is superseded.

**Shape.** A notebook bar and search box over **two side-by-side columns** —
sections on the left, the active section's pages on the right — each
independently scrollable and **independently resizable** (sections 96–220px,
pages 140–320px), the whole navigator collapsible to a **44px rail** (Ctrl+\)
holding the notebook, Home, and a chip per section. This is knowingly the
OneNote shape; what Openote adds is the **Home pane** (favourites · recents ·
the planner's coming-up summary), a **remembered per-section page** so
browsing never loses your place, and the rail.

**Anatomy (top to bottom).**
1. **Notebook bar** — current notebook name + switcher; opens the notebook menu (switch · rename · delete · new · imports · recycle bin). Right-click the bar *or any notebook row in the menu* for that notebook's actions **without switching to it first**.
2. **Search** — every notebook shown in the sidebar, by name and by what is on the page (§7b-4); a result opens the page (or focuses the section) and clears the query.
3. **Columns** — left: **Home**, then section groups → sections (groups indent their sections behind a guide rail; colours user-assignable). Right: the active section's pages and subpages, indented by level, collapsible per branch.
4. **Footer** — new section · new page/section group · recycle bin.

**Rules.**
- **One active section** at a time (`AppState.activeSectionId`); it stays in sync with the open page, so navigating by any route (search, page link, backlink) keeps the navigator honest.
- **Activating a section restores your place there** — the page you were last on, not its first page.
- **Direct manipulation first:** double-click renames inline (never a dialog); drag reparents (page→section, page→page = subpage, section→group); right-click opens the node menu. Every node kind — group, section, page, **and notebook** — must expose the same interaction vocabulary.
- **Destructive actions are recoverable:** delete soft-deletes to the recycle bin with an Undo notice, and Ctrl+Z / redo undo and redo it. That holds for a **notebook** too (clicked row and Delete, or right-click ▸ Delete; no question, as for a section). A notebook in a shared folder asks first, because the other devices keep theirs. A notebook keeps its file on disk and is restored losslessly. The bin auto-purges after **30 days** and shows each item's remaining lifetime.
- The last notebook cannot be deleted (there is always somewhere to be).
- **Default widths must not truncate a typical title** ("Week 1 — Propositional
  logic"); ellipsis is for the outliers, not the norm (v0.6 stage 5 tunes the
  defaults and minimums).

### 7b-2. Several notebooks in the navigator *(added 26 November)*

With more than one notebook the left column is a tree: each notebook is a
folding row (its own mark and colour, a small cloud when synced, a `⋮` menu),
and its sections and groups fold inside it. Notebooks and sections drag: a
notebook to reorder (a line shows where; below the last puts it last), a
section or group to another notebook, onto a specific row there, above or
below, with Ctrl+Z to undo the move. Folded groups stay as you left them when
you switch notebook. The notebook menu: *Rename · New section · New section
group · Icon and colour · Manage · Export · Hide from sidebar · Move to recycle bin*
(red, last, after a divider). Under the tree, one row opens the notebook
manager: **Manage** (longer is cut off at the usual width).

### 7b-3. Teams in the navigator *(added 5 December — normative; docs/server/19)*

A team (a *space* on the server) is a **heading** in the
notebooks column, drawn like the column's own *Notebooks* heading: 11 px,
bold, letter-spaced capitals in `textSecondary`, a fold caret on the left, a
`border` rule above it, the full name in a tooltip. Its notebooks sit under it
as ordinary notebook rows **at the same indent as the person's own**: a team
adds no level. The person's own notebooks come first; teams follow.

- **Names** come from the app, never the server: *Team material*, *My
  work*, *Shared*; groups and members by their own names.
- **Colour:** a team's notebooks wear the team's section colour token on
  their mark. The heading has no colour.
- **Marks** (14 px, right): `Icons.lock_outline` in `textSecondary` when the
  person can only view (tooltip *You can view this. Only a team lead
  can change it.*); `Icons.sync_problem` in `warning` when the server can't be
  reached, on the notebook and on its heading, with the sync dot's words as
  its tooltip (§7j). No cloud: the status bar names the server.
- **Team leads:** *Members* (`Icons.group_outlined`) and *Groups*
  (`Icons.workspaces_outlined`) are folding rows with a count in 11 px
  `textSecondary`, folded at first. A member is one row, caret and name, no
  mark. *Find* (a 28 px field) shows above the members when there are more
  than ten.
- **The next-member strip:** while a team lead has a member's work open, a
  36 px strip above the page (`chrome`, `border` under it): ink
  `chevron_left`, the name in 12.5 px semibold, *3 of 28* in `textSecondary`,
  ink `chevron_right`. The arrows open that member at the page with the same
  title, or their first page.
- **States:** an ended team (archived, or the person removed) shows one
  `caption` line, *Ended. You can still read it.*, and locks; nothing is
  removed. A team waiting for its team lead is a heading with one line and an
  11 px spinner: *Waiting for Ms Patel*.
- **Menus:** the heading's ⋮ (on hover; right-click and long-press always)
  holds *Fold all* and *Hide from sidebar*. A team notebook's menu has no
  *Rename*, *Merge* or *Move to recycle bin*; a view-only one has no *New
  section* either. Team notebooks are not dragged, sections are not dragged
  out of them, and nothing is dropped into a view-only one.
- **⋮ on notebook rows** (all of them, not only teams) shows on hover, on
  the open notebook, or with the keyboard on the row, so names keep their
  room. The right-click and long-press menus are unchanged.
- **Width:** the notebooks column widens to 168 px the first time a team
  appears, unless the person has set their own width.

### 7b-4. Icons, colours and search *(added 23 December, issue #117 — normative)*

**Every notebook, section and page has a mark and a colour**, and one panel
changes both: *Icon and colour* in its right-click menu
(`ui/icon_colour_panel.dart`). No words in the panel, no button to confirm: a
click applies at once and the sidebar behind it shows the result.

- **Colour row:** the section colours, with *No colour* (an empty ring) first
  where the thing may have none. The one in use has a tick.
- **Icon grid, six wide:** the thing's usual icon first, which is the way back,
  then the built-in set (`theme/item_icons.dart`, Material outlined icons), and
  last a **+**. The + opens a field for any emoji and a short row of common ones.
  Its name is a tooltip only.
- The grid is drawn in the colour picked, so the two choices are seen together.
  The icon in use has the tint an open row has.
- **Nothing changes until someone picks.** Notebooks keep their book, sections
  their ring, pages their sheet.
- Marks are drawn by `ui/item_marks.dart` everywhere (sidebar, phone drawer,
  Manage, search). Do not draw one by hand.
- **Sidebar icons** in Settings ▸ Appearance turns them off. A coloured line then
  carries the colour, so it is never lost.

**Search** covers the open notebook first, then every other one not hidden from
the sidebar. There are no filters to choose. Results sit under their notebook's
mark and name; each wears its page's own mark, with the words found in bold. A
small icon in front of the line says when it was an equation (drawn, not its
code), a tag, code or a file. Locked pages are never found, by name or by
content.

### 7b-5. Dividers *(added 23 December, issue #117 — normative)*

**Add divider** in a page's or notebook's right-click menu puts a thin line
above it. The line is `surfaces.border`, 1px, 8px in from each side. It may carry
a label: `caption` size in the secondary text colour, at the left, with the line
running on after it.

- Its own right-click menu has two items: *Add label* (*Rename* once it has one)
  and *Remove*. A double-click opens the label too. Emptying the label leaves a
  plain line.
- It is dragged like any row. It is not a heading: it does not fold, search
  passes over it, and it takes nothing with it.
- **It stays where it is when the rows around it move,** are sorted, or are
  deleted. Sorting keeps the pages on each side of it apart.
- Between pages it is part of the notebook and syncs. Between notebooks it is
  this device's own, as the order of the notebooks is.
- Not offered on a subpage, where folding would hide it, or on sections, which
  have groups.

## 7c. Side panels *(added 2026-08-05 — normative)*

The app grew five right-hand panels (study, planner, find-tags, links/backlinks,
page outline) that each hand-rolled the same anatomy at four different widths
(240–320px), and all five could open at once — 1,360px of chrome on a Row,
which zeroes the canvas on a 1366px laptop. The pattern is now fixed:

- **One slot, one panel.** Right-hand panels share a single slot, **320px** to
  start; opening one closes the current one.
- **Every panel is resized and placed the same way** *(added 2026-11-24; Review
  writing did it first)*. Beside the page, its left edge is a handle that drags
  it between 10% and 45% of the window's width (never under 96px, never so wide
  the page keeps under 460). Each panel remembers its own width as a **share of
  the window**, not pixels, so it is big on a big screen and small on a small one
  (a panel starts at about 22% of the width, the viewer 32%). The bottom starts at 30% of the window's height, and
  goes down to 10%. A very narrow panel drops its title and then puts its tools on a row of their own; a very short one shows only its header. When the page would keep less than 460px, the
  panel becomes a sheet along the bottom of the window instead, with a grab bar
  that drags its height (one remembered share for all panels). The shell decides
  and provides `PanelPlacement`; `SidePanel` draws the edge or the sheet, so a
  panel built on `SidePanel` gets all of this and writes none of it. A panel
  that needs touch-sized rows in the sheet asks `SidePanel.isSheet(context)`. The command bar presents the panel
  toggles as one segmented group. *(Rationale: no found workflow needs two at
  once, and OneNote's task-pane model is the familiar shape. If a real
  two-panel workflow emerges, the slot gains a pin — the Row does not gain a
  sixth width.)*
- **Shared scaffold.** Every panel is `SidePanel(title, actions, body,
  footer?)`: an `overline` title with a 16px leading icon, trailing compact
  icon actions ending in close; body; optional footer row. Panels do not draw
  their own outer borders (§3.7) or invent private header styles.
- **Surface:** `chrome` (§3.7) — in dark mode panels sit *above* the canvas,
  never on the same black.
- **Empty states** follow §7: one `ui-strong` line, one short `ui-sm`
  paragraph, then real actions — never skeleton/placeholder bars, which read
  as content that failed to load.
- **Every state offers a next action** (the study-panel rule, adopted
  app-wide): a panel with nothing to show says what would put something there,
  with the affordance in reach.
- **Docking** *(added 27 Dec 2026, the owner's "basically what VS Code has")*:
  a panel docks on the left, the right or the bottom (`ui/dock_layout.dart`).
  Every edge holds any number of panels and shows them all: side by side along
  the bottom, one above the other down a side (`ui/dock_group.dart`). Opening a
  panel adds it to its edge and never closes another; the × closes it. A divider
  between two panels is dragged to share the room out (a wide grab area, a
  resize cursor, and it takes the ink colour on hover; the shares are
  remembered), and the handle on
  the edge facing the page sets the whole group's width (sides) or height
  (bottom). When there is no room for what is open (a panel needs about 60 px down a side or 120 across the bottom) the window shows the one in use as the bottom sheet and closes nothing. Everything is resizable in all three places and scrolls rather than
  overflows when it is short. A panel opens where it was last put, the right at
  first. The whole top bar is the handle, apart from the buttons on it: drag it
  toward an edge, or click the icon for Left, Right and Bottom (the panel's name follows the pointer while it is dragged, and an edge counts as reached within about 14% of the width, or 22% of the height for the bottom, so it need not be touched); a slot of the right size opens exactly where it will land (before, between or
  after the panels there, or on an empty edge) and the panels already there
  slide over and shrink to make room, gliding back if the drag leaves; it docks
  into that slot on release. A group slides out of its edge and back in
  (260 ms, `OnoteMotion.large`) the way a window snaps in Windows 11, and not
  at all when the system asks for reduced motion. A window too narrow for the
  page beside the panels shows only the one in use, as the bottom sheet. Page
  tags, links and outline are still one slot.
- **The viewer** is a panel that can also float: a window over the page,
  dragged by its title bar and resized from any edge or corner. Its title row
  holds the buttons (zoom out and in about the middle of the view, whole page,
  find), so the title and the tools take one row, docked or floating. Find
  opens its own full-width bar just under the row, with the count and the
  arrows, and the keyboard goes straight into it. Dragged toward the
  right, left or bottom it lights that edge and docks as a panel, by the edge of the
  window that leads (its right edge going right, its left going left, its bottom
  going down) and not by where the pointer is, so a window grabbed in the middle
  docks as soon as its edge arrives; a docked
  viewer dragged out by its top bar becomes a window under the pointer at
  once, as in Windows 11. Moving it moves one finished layer and
  never rebuilds the app or redraws the pages. Resizing it redraws the pages at
  once, as the window changes, with no stretch and no redraw on release. Find
  looks for a typed phrase across a line break too, and starts as it is typed. Only one copy of the pages is
  ever on screen.
  Where it floats is for the sitting, not saved. Narrower than 720 px it opens
  as the bottom sheet.

**Layouts by room (approved 29 Dec).** A panel lays itself out for the room it has, not for one shape stretched. Along the bottom (wide and short) the parts sit in columns: Study is deck and deadline, then the count and progress, then the buttons; Planner is Overdue and Later; Tags is one column per tag; Outline flows its headings into up to four columns; Links is Linked from beside Links to; Review is one column per kind, each with its name as the heading, its colour (the same as its underline on the page) and its own Fix all. Beside the page they stack, and at 10% only the title row stays. A column is never narrower than about 220 px, and below that the parts stack. In the Planner's narrow rows the date goes under the title so the title is not cut. Pulling a panel off an edge makes that edge slow to catch it again: its dock zone is about a third of its usual size until the panel has been out in the middle, so the other edges are easy to reach from there. The PDF viewer shows pages side by side when there is room (none narrower than 340 px, up to six) and one page once zoomed in about a quarter past fitting the row; it comes back to the row when zoomed out well below fitting one page, or on Fit. The page count is automatic: there is no button for it.

## 7d. The shell's fixed regions *(added 2026-08-05 — normative)*

Four regions frame the canvas. They were each designed independently and
disagreed on height, type and colour; this fixes their anatomy so the frame
reads as one frame.

**Status bar** — 24px, `chrome` surface, one `border` hairline above, all text
`caption` in `textSecondary`. **Left = state, right = teaching.** The left
cluster reports what the app is doing (save state, sync, engine) with each item
paired to an icon per §9; the right cluster carries the shortcut cheat-sheet
(§7a.4). **It never truncates its own labels** — when width runs short, items
drop from the right (least important first) rather than every label
ellipsising, because "Sync…" is not a shorter way of saying "Synced 2 min ago",
it is a different, useless message. A dropped cluster stays reachable from its
tooltip. The sync item names **the place** the notes go (*Google Drive*), never
a count of devices; its tooltip says how many use it.

**Breadcrumb** — the notebook ▸ section trail above the page. `caption`,
`textSecondary`, on `chrome`. It is **context, not navigation duplication**:
the navigator already shows the tree, so the breadcrumb earns its row only when
it says something the navigator cannot (a collapsed rail, a page reached by
search or backlink). When the navigator is expanded and the page is visible in
it, the row is redundant chrome and should not consume vertical space.

**Find bar** — appears under the command bar, `chrome` surface, one hairline
below, standard control metrics. Match count in `caption`; Enter/Shift-Enter
step; Esc closes and restores focus to the canvas. Never a floating overlay
over the page: find is a mode of the frame, not a thing on the note.

**Notice lines above the page** *(added 18 December)*. A notebook that is not
all here, or one that this device can only read, says so in **one line above
the page**, never over it: `chrome2`, padding `x5` across and `x3` down, a
16 px icon and `small` text, both `textSecondary`, two lines at most. Quiet
buttons (`TextButton`) at the end only when there is something to do. It
steals no focus and renders nothing when there is nothing to say.

**A read-only page** *(added 18 December; owner: "if they are read only they
shouldn't be able to edit the page")*. When the notebook can only be read
(the person may only view it, they were removed, a newer format), the page is
drawn **without an editor**: the same read-only views as a window onto
another page, on a `canvas` card with a `border` and `radius-md`, fitted to
the width with the − 100% + zoom in the corner (as in *Earlier versions*).
Links and videos work and text can be selected; nothing can be typed, and the
title shows the plain arrow, not the text cursor. The notice line says why:
`Icons.visibility_outlined` and *You can view this notebook but not change
it.*, or the sync dot's reason (§7j) when the server gave one.

**Empty states of the shell** (no notebook, no page) get the §7 empty-state
treatment at `lg` icon size, centred, with the primary action as a real button
— not a link.

**Every fixed region runs to the edge of the region it owns** *(added
2026-08-05)*. A chrome strip does not get an outer gutter: the first and last
control's own padding **is** the optical margin. An extra 6–12px of leading or
trailing space makes the strip read as floating inside the window rather than
being part of the frame, and it also throws away the one target a pointer can
be flung at infinitely fast and always hit (Fitts's law — the screen edge). The
one sanctioned asymmetry is a *text-only* trailing cluster, which sits `x3`
rather than flush because a bare line of type touching the frame reads as
clipped where a glyph inside a button does not.

Note "the region it owns", not "the window": the command bar starts after the
navigator, and that is correct — it is the content column's frame, not the
application's.

## 7e. Indicators: badges, counters and progress *(added 2026-08-05 — normative)*

**Badges** — a count on a toggle (cards due, items today). `caption` weight
700, `radius-full`, 4×1 padding, on `primary` fill with `onPrimary` text;
`danger` when the count means *late*, `brass-500` when it means *waiting for
you*. **A badge shows only actionable counts** — a number that is permanently
non-zero stops being read, so badge "due now", never "total". Colour never
carries the meaning alone (§9): the tooltip says which state it is.
*(25 November, owner:)* **a badge never shows more than "9+"**, and every
badge is the one `CountBadge` widget (`ui/count_badge.dart`), so the cap,
size and place are the same everywhere. The **Recap** badge counts only
reviews the person has started that have come due, never cards not yet
studied; any later study tool follows the same rule. **No other button
carries a count** (sections in a group, items in the bin, hidden notebooks):
a number earns a place only where it is the content, such as the pages an
export will hold.

**Inline counts** in list headers ("Question (12)") are plain `caption` in
`textSecondary`, never badges — a badge in a list header is decoration.

**Progress** — anything over 300ms shows determinate progress where the total
is known and an indeterminate 3px bar where it is not, in `primary` on a
`chrome-2` track. Long operations (import, export, repair) report **what** is
being processed, not just a percentage. On completion, a toast (§7) naming the
result and, where a file was written, its path.

**Never skeleton placeholders.** Grey bars standing in for text read as content
that failed to load, and Openote's slow operations are rare and nameable. Say
what is happening in words.

## 7f. Content chrome on the canvas *(added 2026-08-05 — normative)*

Everything drawn *around* the user's content on the page. The governing rule is
§1's first principle — the page is the hero — so this chrome is the quietest in
the app and most of it is invisible until pointed at.

- **Block frame.** Untouched: no border. Hovered: 1px `border`. Selected: 2px
  `primary` outline plus handles (§8.4). Radius `xl`, matching the canvas text
  container. Chrome is **reserved inside the block's own bounds**, never drawn
  at negative offsets — `RenderBox.hitTest` rejects anything outside the box's
  size, so overflowed chrome is ungrabbable (§8.1).
- **The move bar** is the only chrome that is always visible on a hovered
  block, because it is the only affordance that has no other discoverable path.
  **It is the top of the box, not a slab on it** (owner, 1 December): one
  outline runs round bar and box in the frame's own colour and weight, the bar's
  top corners take the box's `xl` radius and the box's top corners go square
  beneath it, and no line parts the two. The bar is a tint inside the outline
  (`primary` at .14, .24 in dark, when chosen; `textPrimary` at .05, .08 in
  dark, on hover), never a solid accent. A six-dot grip sits in the middle;
  Duplicate and Delete sit at the right in `primary` (in `textSecondary` on
  hover). Same 16px strip, same place. **Everything a box offers is there on
  hover**, not only once it is chosen: the bar, Duplicate, Delete and the resize
  handles (owner, 1 December). Delete on a box only hovered removes that box;
  chosen, it removes the selection. A box that is one of several chosen, but
  not the first, shows no buttons of its own, as the selection's bin covers it.
  The resize handles are solid and **centred on the frame's line**, in
  `primary` when chosen and `borderStrong` (the hover frame's colour) when only
  pointed at; they stay for the whole of a resize drag.
- **Media blocks** (image, PDF slide, attachment) carry no frame of their own;
  the block frame above is the whole treatment. An attachment shows its icon,
  filename in `ui`, and size in `caption`/`textSecondary`.
- **A playing video's bar** *(added 19 December, when Windows and macOS began
  playing through their own engine)*. On Windows and macOS the bar is
  Openote's (`media/video_controls.dart`); on Linux, libmpv's. One row along
  the bottom of the video on a `black54` scrim, **white on black in both
  themes**, because the video is the background, not the page: Play or Pause,
  the time (`m:ss / m:ss`, tabular figures, 12px), the place in the video as
  a slider (white, a 3px track, `white24` behind), sound off or on, and Full
  screen. Every control is an `IconTap` (20px glyph, 32px box) with a short
  tooltip, and has the hand pointer. A click on the picture plays or pauses.
  The bar shows while the pointer is on the video or it is paused, and fades
  after 2.5 s of stillness while it plays. **Full screen** fills the Openote
  window with the same player, so nothing restarts; Escape or Exit full screen
  goes back. Close (the ✕ at top right) is unchanged and gives the player
  back.
- **Tables** use `border` hairlines, a `chrome-2` header row, `ui` cells, 8×4
  cell padding. The grid is the structure — no zebra striping, no shadows.
- **The tag gutter** hangs in reserved space to the left of the line and
  **must not shift the text it decorates** (§7 Tags).
- **The in-page title band** is part of the page's layout, not an overlay: it
  reserves its own height so no block can render through it.
- **Alignment guides and the snap grid** use `ink-400` at low opacity and
  appear only during the drag that needs them.

## 7f-2. Alerts and interruptions *(added 2026-08-05 — normative)*

The one surface allowed to appear over the page uninvited. Because it is
uninvited, the rules are tighter than anywhere else.

**Anatomy.** A stack of cards, bottom-right, max 380px wide, `raised` surface,
`radius-lg`, one `border` hairline, elevation 6. At most **three** cards; the
rest collapse into a count in a header strip on `chrome2`. A stack that fills
the window is a modal dialog wearing a disguise.

**It floats, it never pushes.** An alert that reflows the layout moves the line
being typed on, which is a worse interruption than the one being delivered. It
lives in the shell's `Stack`, above everything, and takes no space.

**It never auto-dismisses.** A nudge that vanished while the user was looking at
the other monitor is precisely the failure the feature exists to prevent. Every
card is dismissible in one click and ignoring it is a valid outcome — the badge
and the panel still hold it.

**Every card offers its actions, and the primary one is doing the thing.** Join
(when there is a link) and Go to the note come before Snooze and Done, because
the alert's purpose is to get you to the thing, not to get itself off screen.
An action that appears to work and does not — a Join button opening nothing —
must say so; silent failure at 9:01 is worse than no button.

**Both dismissals exist and mean different things.** "Finished with it"
resolves the underlying item; "not now" only hides the display. Never wire a
button labelled *Done* to the second one — that was a shipped bug, and it read
as the button being broken because the badge stayed lit behind it.

**Say what the channel cannot do.** An in-app alert cannot reach a user when the
app is closed. That is stated in the settings dialog, not discovered. Any alert
channel added later inherits this rule.

## 7g. Study and planner surfaces *(added 2026-08-05 — normative)*

These are the two places where Openote stops being a notebook and becomes a
study tool, and both were built before this guide covered them.

**The review card** — a single centred column, max 560px, on `raised`. The
question in the editor's reading size, not chrome type: it is the user's own
note and should look like it. Reveal is one full-width action; grade buttons
sit in one row, **each labelled with what it will do** ("Good · 4d") so the
schedule is previewed rather than hidden. Progress through the sitting is a
determinate bar (§7e), not a fraction buried in a corner.

**The rule both surfaces obey: never a dead end.** Every state — nothing due,
session finished, nothing dated — offers the next action in reach. A disabled
button with no explanation is the failure mode this rule exists to prevent.

**Agenda rows** (planner) are: leading control (checkbox for a task, icon
otherwise, `sm`), title in `ui`, optional subtitle in `caption`/
`textSecondary`, trailing relative time in `caption` — `primary` normally,
`danger` and weight 700 when overdue. Group headings use `overline`. Rows are
`OnoteSpace.row`.

**A date is day, month, year: `25 Dec 2026`**, in English too (owner, 25
December 2026), and a time is `3:21am`. Every one comes from
`l10n/planner_words.dart` and `study_words.dart`, which put them in each
language's own order; Flutter's date pickers are asked for Australian English.
`date_style_test` fails when a screen formats a date itself. File sizes likewise
come from `formatBytes` (`l10n/formats.dart`).

**Dates read as words, not numbers.** "Friday", "in 3 days", "yesterday" inside
a fortnight; a date beyond it. A countdown a reader has to do arithmetic on has
failed.

## 7h. Setup, onboarding and management dialogs *(added 2026-08-05 — normative)*

The dialogs a user meets once (first run, import, sync setup) and the ones they
return to (notebook manager, recycle bin, version history). They carry more
copy than any other surface, which is exactly why they need rules.

- **Dialog anatomy:** `ui-title` title, `ui` body, `radius-xl`, max-height 60%
  of the window with the *content* scrolling (§7a.3). Width is chosen per
  dialog and stated in one place, not per child.
- **One way to build it** *(25 December)*: `DialogBody` holds the width, the
  scrolling and the gutter (only when there is a bar), the spinner while rows
  are on their way and the red line when something went wrong. Its rows are
  `DialogRow`, its groups `DialogHeading` (`small`, weight 600,
  `textSecondary`), its switches `DialogSwitch`. A window that asks a server
  uses `ServerCalls`, so it says problems in the same words.
- **Done where something can be changed, Close where it can only be read**:
  Done is Primary, Close is Quiet. A notice with one thing to say has *OK*.
- **Prose is `ui`**, one idea per paragraph, and it
  explains *what will happen* before offering the control that does it. The
  voice rules (§11) are load-bearing here: this is where Openote does most of
  its talking.
- **Destructive actions** state what is kept, not only what is lost — "your
  cards and notes are unchanged" — and prefer an undo toast to a confirm
  dialog wherever the action is recoverable (§7).
- **Management lists** (notebooks, mirrors, versions) are rows of: name in
  `ui-strong`, path or metadata in `caption`/`textSecondary` (paths in `mono`),
  actions right-aligned as icon buttons with tooltips.
- **Onboarding never blocks.** The first-run flow offers a way straight to a
  blank page at every step; nothing it asks for is required to start writing.
- **Paths are selectable text**, never a `Text` a user cannot copy.

**Opening a link to a file or folder** *(added 23 December, issue #117)*. A
click asks *Open “week1.pdf”?*, with the folder under it, *Cancel* and *Open*. A
program or script is refused with a notice and never asked about, because the
note may be somebody else's. The link is made in the Link window with *Choose
file* or *Choose folder* (Quiet, with an icon, under the address); the path then
fills the address and can be removed but not typed.

**Closing with *Keep running when I close the window* on** *(Windows; Settings ▸
Connections, off to begin with)*. The first close shows one note in the bottom
right corner, *Openote is still syncing*, with *Close completely* (Standard) and
*OK* (Primary). After that a close is silent. *Close completely* also turns the
setting off. The icon beside the clock opens the window; its menu is *Open* and
*Quit*. Never write "tray".

### 7h-3. Management windows: a page for each job *(added 25 December — normative; `ui/server_window.dart`, `ui/server_window_pages.dart`)*

A window that manages something with more than about three jobs (the first is a server's) is **one window with a list of pages down its left**, not a dialog with a row of text buttons that each open another dialog.

- **The list** (168 px, `Icons` + name, the open page in the ink tint like a selected row): the pages everyone needs first (*Notebooks*, *Account*), then a small `caption` heading, *For admins*, over the pages only admins see (*Overview*, *People*, *Server*). Someone who is not an admin never sees that heading. Under about 600 px it is one row of choice chips above the page. An admin's window opens on *Overview*, anyone else's on *Notebooks* *(26 Dec, changed 2 January 2027)*.
- **The bottom bar is *Done*** and nothing else. Nothing opens on top of a page except a confirm or an input; a page that needs more room becomes a page.
- **A page can also be a dialog's content.** People, Activity, Updates, Backups and Sign-in are built once, with `dialogOrPage`: as a dialog they have a frame and a closing button, inside `InPage` they are the page itself (no frame, no title, no closing button, as wide as the page). Inside `InSection` as well, one of them is **a section of a longer page**: it neither scrolls nor fills the height, and the page around it scrolls with the same visible scroll bar (`DialogScrollBody`). *Server* is sections, not tabs: *Updates*, *Backups*, *Safety*, then *More*. *People* is the list with *How people sign in* under it; its other tabs are *Roles* (§7h-4) and *Activity*, a long list of its own.
- **Overview** *(2 January 2027; `ui/server_overview_page.dart`)*: one sentence at the top, *All well* or *3 things need you*, then the things that need the admin as rows with one Standard button each (*See who*, *Open*), then *Good* in plain lines, then the number of people. Brass for waiting, never red. **A part that could not be read says nothing: *All well* is said only when both the updates and the backups were read**, and a backup that never ran is a thing that needs the admin.
- **One look for each thing on a page:** a part is a grey heading (`DialogHeading`), a thing to open is a row with *Open* at its end (`PageRow`, never an icon link), what a switch turns on is opened from the switch's own row, and a part's main action is Secondary (`mainAction`), because the window's *Done* is the Primary one. A line (`PageDivider`) separates parts that hold several headings each, such as Updates, Backups and Safety. Something few servers need with fields to fill in is one row that opens a window, with the technical words inside. Sign-in is three of them: the organisations that join, the organisation's own sign-in, and its own Google or Microsoft app. The last two hold *Turn off* too (Quiet, before *Cancel*, only when it is set up). It asks first and says who stays signed in and how people get in on a new device.
- **The line under a field is never cut off.** The theme lets help and errors wrap, so a field sets no limit of its own (`field_help_test`).
- **More** is a Quiet button with a chevron at the foot of *Server* that unfolds what most servers never change (devices each person may use, others adding notebooks, space for each person). It replaces the *Advanced* page.
- **People: find someone** *(2 January 2027)*: once five or more people are listed there is a search box (name, email or member ID, any part, any case) and a row of choice chips, *Everyone* and one for each role the people here have, so a role made later needs nothing added. Everyone is read a page at a time before the list is drawn. *No one matches.* when nothing does.
- **A page is rows.** A name in `ui-strong` with one `caption` line under it on the left, what can be done on the right: a switch for on or off, a small picker for a number, a Standard button (`OutlinedButton`, *Open*) for an action, a Secondary (tonal) button for the one thing the page wants done now. Primary is only *Done*. Red only for loss. Groups have a `small` heading.
- **Rare goes in *More*** (it was the *Advanced* page until 2 January 2027). The defaults must be right for the kind of server, so most people never open it. A setting that one number covers has no switch beside it (devices: the number, where 1 means one device); an old on/off setting that is off today keeps showing, so nothing is gained quietly.
- **Manage in a browser** *(2 January 2027; docs/server/31, `ui/server_browser_section.dart`, `viewer/panel_gate.dart`)*: its own heading on *Server*, above *Safety*: the address, **Open** (Standard) and the switch on one row, off at first. Open shows once it is on and opens the browser already signed in. Then *Signed-in browsers*, one row each (person, browser, last used) with **Sign out** (Standard). It is not shown for a server without the web pages. *Passkeys* follow, one row each with **Remove** (Standard). On the web page the first big change opens a small *Add passkey* dialog. Where passkeys cannot work, *Account* says so in one quiet line.
  - On *Account* the same rows show only the person's own. In a browser that is where **Add passkey** (Standard) is. In the app someone who is not an admin but whose role manages something has **Open** there.
  - **The web page is the same window filling the page**: up to 1040 px wide, the server's name and address at the top with **Sign out** (Standard) at the right, no *Done*, no frame. What only the app can do is left out, never greyed. Signing in is one box, *Code from Add device*, with **Use a passkey** (Standard, where the browser has them) and **Sign in** (Primary), 360 px wide in the middle of the page.
  - Activity says *In a browser* after the time of anything done there.
- **Waiting people:** a brass dot in the rail on the page where they are answered (never red: red is only for loss) and, on every other page, a line above the page (*3 people are waiting to join*, with a Quiet *See who* button that opens that page). Someone who asked to join the server or a team is on **People**; someone who asked for one notebook is on **Notebooks**, under *Waiting*, for whoever manages that notebook (also in that notebook's Share). **The line never leads to a page that does not show them.** All of them use one row, `ui/join_ask_row.dart`. It shows only when the server said so; a failed read shows nothing, never "none".
- **Hand-outs** (team page, for team leads): each hand-out folds open to its members with a state each: *Waiting for their device* (not yet collected, never shown as *Not started*), *Not started*, *Working*, *Handed in*, *Changed since handed in*, *Returned*. *Review* lists what came after hand-in and *Show on the page* marks those blocks on the page: one colour (brass) for anything added or changed, with the words *After hand-in* so colour is never the only cue. Marks are read from the hand-out record, never stored on the page, and run out after ten minutes.
- **Notebooks page:** a search box and **Add** (*New notebook*, *Join with a code*) on one row, then notebooks outside any team, each team under its name, then *Notebooks you can join*. On a server with collections, each collection is a folding heading (caret and name) holding its own notebooks, teams and one level of collections inside it. Only whoever may arrange collections (admins, or a role) sees *New collection*, a menu on each heading (*Rename*, *Delete*, which moves the contents up) and *Move to* on a row. Searching shows one flat list. The server only sends what the person may find; the window never hides what it was sent.
- **Who finds a notebook** (Share, a discoverable notebook): *Found by* with *Everyone* or one of the teams the person leads. Where members are kept apart, *Everyone* reaches team leads and admins only.

### 7h-4. Roles *(added 2 January 2027 — normative; `ui/server_roles.dart`, docs/server/30)*

Only on an organisation's server. A server from before roles keeps the three choices on each person's row.

- **Roles** is a tab of *People*, for admins: **New role** (Secondary), then a row for each role with how many people hold it and the collections it opens, and **Open** (Standard). *Admin* is first and has no button: it is fixed. Under *New people get*, a row for each email ending (*@school.edu*) with a small picker, then *Anyone else*. The pickers never list Admin.
- **One role** is a 480 px dialog: its name, *Can* (ticks in two columns, one on a phone), *Opens* (each collection with *Can view* or *Can edit* and a cross), then **Copy role** and **Delete role** (Quiet, danger) on the left and *Cancel*, **Save** on the right. A tick is a verb first and says the thing (*Make teams*); a tooltip only where the words are not enough. A tick the app has no words for is not shown and is never lost.
- **One person** (*Open* on their row): every role as a `FilterChip`, each press sent at once; then *Can* and *Opens*, which say what the roles come to and which role a collection comes from. *Admin* is a chip too and asks first. **Suspend** (Quiet) on the left.
- **Someone who is not an admin** sees only the pages and tabs their roles allow, without the *For admins* heading. What they see has no control that would be refused.
- **Share on an organisation's server** has no link or code. The box is *Add people or roles*; a role is a row among the people with *Role* under its name. One that comes through the notebook's collection says *Through its collection* and waits with **Let in** (Standard) for the owner; the same question is at the top of *Notebooks* under *Waiting*.

## 7i. The notebook manager *(added 26 November — normative)*

One window, two panes. **Left, the list (300 px):** *Notebooks* and a close
button; *On this device*, one row per notebook (drag handle, mark in the
notebook's colour, name in `ui-strong`, where it lives in `caption` with a cloud
or a computer, an eye-off when hidden; the open one wears the ink tint);
*Found in your cloud* with a settings cog and, for each, an **Open** (Standard);
a quiet foot of **Recycle bin** and **Check notebooks** (Quiet, each with its
icon); and **Add notebook** (Secondary, full width) that opens one menu of
everything you do once: new, open from a folder, open an Openote file, and the
imports. **Right, the details:** name, hide, colour, where it lives, *Files and
space* and *Advanced* folds, then one row of Standard actions (*Duplicate*,
*Export…*, *Remove from this device* when synced) with **Move to recycle bin**
(Standard, red) on the right. *Files and space* leads with one bar and a legend
(§3.8), then **Free up space**, one button that does the safe things in order.

The **export dialog** is one dialog for a page, section, group or notebook: scope
across the top, three formats (PDF first and chosen), a size line for Markdown
and Openote files, and **Export** as the Primary with *Cancel* Quiet.

## 7j. Joining a server *(added 5 December — normative)*

The way into an Openote Server (docs/server/07 A1 to A4, drawn in the server
mockups the owner agreed on 4 December). Joining is adding notebooks, so it
starts where notebooks are added: the **Add notebook** menu (§7i) gains a
*Server* heading (the same small `caption` heading as *Import from*) with one
item, **Join with a code** (`Icons.vpn_key_outlined`), and below it **Set up a
server** (`Icons.dns_outlined`).

**One dialog, three steps, 440 px wide**, each a normal dialog (§7h): title,
`ui` prose at 1.45, fields, then the actions. Done is not a step: the dialog
closes and a toast says *Joined “Year 10 Physics”*.

1. **Join with a code.** The server first (owner, 24 Dec): **server tiles** (§7a)
   for the servers this device is on, then **Another server** (plus icon). None
   is chosen beforehand. Choosing one shows, under the tiles, the *Join code*
   box (`mono`, 26 px, letter-spaced, centred, *000 0000* as its hint) and, once
   this device is signed in there, **the notebooks this person can see**: the
   same rows as the server's own window (book icon, name, owner and level, then
   *Add to this device*, *Join* or *Ask to join*; the icon alone when narrow),
   the ones already here last. No heading, and nothing when there are none. A
   long list scrolls on its own. *Another server*, or a device on no server,
   shows *Server address* (`mono`) above the code box. No prose and no helper
   lines. Actions: *Cancel* (Quiet; *Close* once a notebook was added), **Next**
   (Primary) for the code, off until it is whole. A code never goes to a server
   it is not for. A pasted invite or a link chooses the server.
2. **Join “name”.** A summary row says what the code joins, so nobody joins the
   wrong thing: the team mark in the team's colour (§3.8 data colours, never
   grey) or the organisation mark, the name in `ui-strong`, and *Organisation ·
   team lead* in `caption`. Then *Your name* and, only when the server asks,
   *Member ID* with the server's example as helper text. For a notebook's
   share code, *Your name* has the helper *Your own notebook? On a device that
   already has it, choose Add device instead.*, because a share code makes a
   new person who can only view or edit. Then one tinted note
   (`surfaceMuted`, `radius-md`, a shield icon) saying who will be asked and
   where the notes are kept. Actions: *Back* (Quiet), **Ask to join**
   (Primary), or **Join** when no one has to approve.
3. **Waiting for “name”.** A small spinner and *Asked to join “Year 10
   Physics” at 9:02 am.*, then prose: *You can close this and keep working.
   Openote will tell you when you're in, and the notebooks will appear in the
   sidebar.* Actions: *Withdraw request* (Quiet, on the left), **Close**
   (Primary).

**Set up a server** (new server on Cloudflare or Docker, 25 Dec 2026): every
question comes before the slow part. *Where* (two choice cards) → *About your
server* (**Personal** or **Organisation**, *Server name*, *Your name*; an
Organisation also asks *How do members work together?* with **Separately**
(chosen) and **Together**, which write the server's members-see-each-other,
cursor and link settings) → *Connect* (the key, then *Pick an address*: a free
part the person types, cleaned as they type to lower-case letters, digits and
hyphens with dots between up to four parts, then a drop-down of the domains in
the Cloudflare account (workers.dev too, for Cloudflare), and the full address
shown under it; a Docker address with more than one part shows a warning that
Cloudflare's free certificate covers one) → *Setting up* → *Your recovery
code*, with the archive row, then *ready*. An address already used by anything
in the account is never taken over: the error says so and offers another. A
server that already exists (*Finish a server*) keeps the older order below.
The steps in that older order:
*Set up a server* (prose, *Server address* and *Setup code*, both `mono`;
*Cancel*, **Next**); *About your server* (two choice cards (§7a), **Personal**,
*Organisation*, each with its one line, then *Server name* with the
helper *What people see when they join*, and *Your name*; *Back*, **Next**);
*Your recovery code* (prose saying it is the only way back in and to keep it
away from this device, the code centred in `mono` 17 px semibold in its own
panel (`chrome2`, `border`, `radius-md`, as on the server's page, S1), *Copy*
and *Save* (both Standard, with the copy and download icons) centred under it,
and a check box *I've saved it*, which saving the text file ticks; *Back*, **Set up**, which stays off until the box
is ticked). The recovery code is made on the device and shown before
anything is sent. Then the device joins as the server's first admin and a
fourth step, *“Eric's notebooks” is ready*, opens with a `success` tick and
*This device has joined it.* (otherwise *…as its first admin*), the address in
`mono` 12 px under it, then one card per next step, each with an icon, a
`ui-strong` title, a `caption` line and its own button (Standard): *Move a
notebook to it* with *Open notebooks* (Personal only), and *Use it on another
device* with *Add device*, which opens Add device for the new server (§7j-4).
**Done** (Primary) is the only action at the foot. *(Polish pass 2, 5
December: the steps were one paragraph naming menus.)* An address this device already knows answers *This address
now belongs to another organisation* before setup starts, with **Forget the old
server** (Quiet) under it.

**Set up on Cloudflare** *(added 5 December, docs/server/16; mockups D1 to
D3)*. Set up a server opens on one first step, *Set up a server*: who it is for (two
choice cards (§7a), **Personal** and *Organisation*), *Server name*, *Your name*,
and under them *It runs on*, two choice chips, **Cloudflare** (hint *You need a
Cloudflare account*) and *Docker* (hint *On a device you own*; with it *Reached through*, two more
chips, **Cloudflare** and *Tailscale*), then small print in
`textSecondary` 11 px that Openote isn't part of Cloudflare and that whoever runs a
server can read what is on it; *Cancel*, **Next**. A build with only one kind of
server inside it leaves the chips out. A build with neither opens on the address
step (*Where*, the only place that still has its own step). Every later step
starts with a thin step bar at the top: five segments for Cloudflare, six for
Docker, filled up to the current step (`ink`, the rest `border`). Back on a
later step always goes one step back, and on the first step it is *Cancel*. *Connect your Cloudflare account* has two numbered steps (a 22 px circle with
the number, a 13 px semibold heading, the body under it): *Make an API token*
(prose, then *Open Cloudflare* (Standard, with the open-in-new icon), which
opens Cloudflare's API token page with the permissions ticked) and *Paste it here*
(*API token*, obscured, `mono`, checked half a second after typing stops,
with a small spinner in the field). A good token shows a `success` tick and
*Works with the account “…”*; a token that reaches several accounts adds an
*Account* drop-down; a bad one says what is wrong in `danger`. Two lines of
small print follow: only free features, and what happens to the token. *Back*,
**Set up**, off until a key works. *Setting up your server* lists the five
steps, each with a `success` tick, a 14 px spinner, an empty circle in
`textDisabled`, or an `error_outline` in `danger` where it stopped, and *About
a minute.* under them. It has no buttons while it runs; when a step fails, its
reason in `danger` and *Cancel*, **Try again**, which carries on from that
step. Then *About your server* as above: the address and setup code step is
skipped, since the app made both.

**Servers** *(added 4 December, docs/server/15)*. Settings ▸ Connections has a
*Servers* row that opens a 520 px dialog listing each server this device has
joined: a card (`chrome2`, `border`, `radius-md`) with `Icons.dns_outlined`,
the server's name in `ui-strong` and *address · Personal · Joined as Eric* in
`caption`, a third line with the sync dot of §7e and its words (*Connected*,
*Connecting*, *Not connected…*, *Waiting for an answer*, or *Syncs when one of
its notebooks is open* with the hollow dot, since only the open notebook keeps
a connection), then **Add device** (Standard, §7j-4) and **Forget** (Quiet). With no
server yet the list is one card, centred: the server icon at 28 px, *No servers
yet* in `ui-strong`, one line, then *Add a server*. **Add a server**
*(2 January 2027, `ui/server_add_menu.dart`)* is one Secondary button with a
menu of three rows, each a name and one `caption` line: *Make my own* (*Set up a
new server*), *Join with a code or link* (*Someone sent you one*) and *Recover
a server* (*Get back in, or finish a setup*). It is the only door: a server list
that has servers shows the same button at the foot, beside *Done*, and the small
*Use a recovery code* and *Finish a server* links are gone from the list and the
first setup screen. *Recover a server* asks what you have: *A recovery code* or
*A server waiting for its setup* (its address and a setup code, to finish it or
to restore an archive on it). A setup that stopped on this device is a card in
the list with *Continue*. Forget asks
first (danger confirm): *This device signs out of it. Its notebooks stay on
this device as ordinary notebooks, and nothing is deleted.* The server window's
*Your devices* opens §7j-4, which has **Add device**.

**Errors** sit under the field they are about, in `danger`, in the words of
§11.3 rule 10; the server's own English never reaches the screen. While a step
is talking to the server its Primary shows the busy state of §7a.6 and the
fields are disabled.

**A server's notebooks** are ordinary notebooks in the sidebar (owner,
4 December), and a team's sit under its heading (§7b-3). Where one lives is said
in Notebook details: a card in the place of the folder card, *On “Riverside
High School”*, then a line with the sync dot and its words (*Connected to
“Org”*, *Syncs with “Org” when open*, *Connecting*, *Not connected…*), then
*Can view* or *Can edit* in `caption`. A server
notebook offers no folder move and no git: it lives on its server. The status
bar's sync chip names the organisation with `Icons.dns_outlined`, in the dot's
colour, and has no *check now* (sending is live).

The team mark is the notebook mark (`NotebookIcon`, 28 px) in the team's
section colour token; a token the app does not know falls back as any section
colour does. A staff or whole-organisation code shows `Icons.domain_outlined`
in `textSecondary`. The Member ID's helper is the server's example, or nothing.
Closing the dialog while waiting keeps the request alive: the app asks again
until it is answered (also after a restart) and says so in a toast: *Joined*,
*declined*, or *ran out. Ask again with the code*.

**The sync dot** (§7e) gains the server's states, each with the existing
dot colours and no new ones: *Connected* (success; the tooltip says
*Connected to “Org”*, or *Syncs with “Org” when open* for one not open), *Connecting* (a hollow `success` ring, the
in-progress look), *Not connected* (after 15 seconds; warning; *Changes are
kept here and sent later*), *Update Openote to keep syncing* (warning), *Not
sending* with the reason in its tooltip (warning). A server notebook that is
not open reads as Connected: it catches up when opened.

### 7j-4. Your devices *(added 25 December, docs/server/28)*

**Your devices** is the one home for a person's own devices: a row under
*Servers* in Settings ▸ Connections, with a chevron. It opens a 520 px dialog.
Each device is a row: its own icon (laptop, desktop or phone outline), the name
in `ui-strong`, then in `caption` *This device* or the servers it is on and, when
another device added it, *added by “…”*. A three-dot menu holds *Add to “…”*, *Sign out of “…”* for each server when it is
on more than one, and **Remove device** (the only danger item). A web browser
signed in as this person is listed too, as *A browser*, and each says when it was
last used. This is the only list of devices: a server's window says how many are
in use there and opens this one. Under them, *Also on your other
devices* lists servers this device is not on, each with **Join** (Standard); once
asked, words take the button's place (*Open Openote on Ideapad and choose
Allow*). A server someone turned down with *Not now* stays here. **Add device**
(Secondary, plus icon) sits under the lists, **Done** (Primary) at the foot.

**The device line** says that two devices are being, or have been, made one
person's. Two rounded squares (`chrome2`, `border`) with device icons in
the ink hue, a name and a `caption` under each, and a line between them:
**dashed while someone is deciding, solid once both are yours**. A
device is always a square and a person always a round. The line never stands
alone: the title above it asks or says the same in words, and a screen reader
hears a sentence. Use it for nothing else.

**Add device**, one window from Settings, Servers, a server's window and the
last step of setup:

1. The code: one line on what to do on the other device, the server (a menu only
   when there is more than one), the address in `mono` 16 px, the code in `mono`
   34 px, *Works once, for 15 minutes.*, the shield note (*Only for a device of
   yours. Never read it out or send it to anyone.*), and a small spinner with
   *Waiting for the device*. Only **Cancel** (Quiet).
2. *Is this your device?*: the device line, dashed. What saying yes does, admin
   included when that is so, and the shield note. *Not mine* (Quiet), **It's
   mine** (Primary).
3. *“…” is yours*: the line solid. The person's other servers, each with **Add**
   (Standard). **Done**.

On the new device, **Join with a code** (§7j) shows the matching pair: *Are you
Eric?* with the dashed line, then *Waiting for “Ideapad”*. Both sides always say
whose device joins as whom.

**The code box** groups as it is typed: device codes in threes, notebook codes as
three and four. Eight letters in threes is one short, so **Next** stays off and
the helper says so. A whole device code goes on by itself.

**Cards** use the corner stack (the alert popup), one thing each: *Let “…” join
“…”?* (**Allow**, *Not now*), *“…” is also on “…”* (**Join**, *Not now*), and
*“…” was added to your devices* (*OK* as Standard, *Not mine* as Quiet, since the
usual answer is that nothing is wrong). *Not mine* opens **Remove device**.

**Remove “…”?** names the servers it is signed out of, offers the devices it
added as check boxes, says that notes on it stay, then **Remove** (danger). It
ends in a report, one row per server, when any could not be done.

### 7j-5. One owner, and calm first days *(added 2 January)*

- A personal server has one owner, so its window shows nothing about organisations: no "For admins" caption, no Roles, no "How people sign in" (Okta, Keycloak and OpenID Connect are for organisations).
- The People page opens with the heading "Invite people" above the code; the hint says people who join with it wait to be let in.
- A brand-new server is not at fault for having no backup yet. Until the first backup is due (plus 30 minutes) the Overview says when it will run, in the time zone the admin chose. Only after that is it a "needs you" row. A server that does not say when keeps the old warning.
- A count names the thing counted: "1 Person", "2 People".
- A failed update check says what to do ("Try again later."). The technical reason sits behind a quiet Details button, never in the first line.
- Setup errors say what to do next: sign out and in again, or choose another name. They never show a raw status.

## 7k-0. Corner cards *(added 25 December — normative)*

Every card in the corner of the window is `CornerCard` (`ui/corner_card.dart`):
a due reminder, somebody asking to join, a device, a block, an import. One
thing each: an icon, a title, a line or two, then what can be done. The thing
to do is first on the left, the rest are Quiet at the far end. The cross puts
the card away, and there is none while somebody is waiting on an answer. The
border is red only when something is wrong. A new kind of card uses this
widget, never its own box.

## 7k-1. The simpler Share window *(added 26 December — normative, replaces the layout below)*

Built for a teacher who is not good with computers. The window shows only what
is needed, top to bottom: **Add people** (a search box: *Add people by name or
email*), then one link with **Copy link** (Secondary), then *Anyone with the
link can* with **Can view** | **Can edit**, then *Waiting* (only when someone
is), then *People*. The footer has **More options** (Quiet) on the left and
**Done** (Primary) on the right.

- **Add people.** Two letters or more search the people already on the
  server after a short pause. Each result has a name, a masked address
  (`s***@school.example`) to tell two of one name apart, and an **Add**
  (Standard). Add gives **Can view**; the person's row has the menu to change
  it. Nobody found says so and that they can join with the link. A server
  that keeps members apart shows a team lead only their own people (§ docs/server/14).
- **More options** opens in the same window: *Code to read out* (large, with
  **Copy code** and a refresh), **Copy invitation**, *Let people in without
  asking*, *Also open in a web browser*, *Who can find it*, and **Stop
  sharing** (Quiet, danger) beside More options in the footer. Nothing here is
  needed to share.
- No control is shown that does nothing. The directory and email-invitation rows wait until
  they work.

## 7k-2. Ends and passcode *(added 30 December — normative)*

Under the link bar is one quiet line: **Never ends · No passcode**. Each part is a Quiet button. The first opens a menu (Never, 30 minutes, 6 hours, 1 day, 1 week, 1 month, Pick a date, which opens the calendar then the time). It reads "Ends in 20 minutes" or "Ends in 3 hours" when near, then the date, and "Ended" after. The second opens a switch with the passcode in the mono face, **Copy** and **New passcode**. Copying the invitation adds a Passcode line. The web page and Join ask for the passcode in one field and no name.

## 7k. Sharing a notebook *(added 5 December — normative)*

A notebook on a Personal server can be shared with other people, a whole
notebook at a time, to view or to edit (docs/server/14). Only its owner shares.

**Move to my server.** In Notebook details, the *Only on this device* card
gains a Standard button, **Move to my server** (`Icons.dns_outlined`), when
this device belongs to a Personal server and the notebook syncs nowhere else.
It opens one confirm (§7h, 440 px): *Move “Kitchen” to your server?*, then
prose: *It will sync through “Eric's notebooks”. It stays on this device too,
and nothing is deleted.* Actions: *Cancel* (Quiet), **Move** (Primary). While
it works, the Primary shows the busy state (§7a.6) and a thin determinate bar
sits under the prose (a part of a whole: `primary` on the `border` track,
never grey for the part). A failure is a `danger` line under the prose, and
the notebook is as it was. Done closes the dialog with a toast, *Moved
“Kitchen” to your server*.

*A notebook in a cloud folder* (18 December): the same button sits under the
cloud folder card's own buttons, and the question gains a second paragraph:
*On this device it stops syncing through Google Drive. Anyone else who uses
it there, including your other devices, will need access shared again. The
copy in Google Drive is left as it is.* The move copies the notebook's folder
beside this device's server notebooks and follows the copy; the cloud folder
is not touched. A Drive folder notebook and one that syncs through git are
still not offered it.

**Share.** The server card in Notebook details (§7j) gains a Secondary button,
**Share** (`Icons.person_add_alt`, never brass), for the notebook's owner. It
opens the Share dialog: 480 px, title *Share “Recipes”*, closed with **Done**
(Primary), and **Stop sharing** on the left (Quiet, with `danger` text, since
everyone else loses the notebook at once).

0. **Who can find it** (tidied 20 December, after the owner found the
   dropdown and the two ⋮ menus messy): a two-segment control on the right,
   **Private** | **Discoverable**, with what the chosen one means in `small`
   on the left. When Discoverable, a second row, *People who find it* in
   `ui-strong`, with **Can view** | **Can edit** as a segmented control. Both
   choices always in view; no dropdown, no menu.
1. **Two codes**, one row each, *Can view* and *Can edit* in `ui-strong`. On
   the right, the code in `mono`, 18 px, letter-spaced, with **Copy** (Quiet,
   `Icons.copy`) which copies the code and the server address, and a quiet
   icon button (`Icons.refresh`, tooltip *Makes a new code. The old one stops
   working*). A row with no code yet has a Standard **Make code** instead.
   Under the codes, one switch row for every way in at once (both codes and
   the listing): **Let people in without asking**, with *You let each person
   in* or *Anyone with a code, or who finds it, gets in* under it, and the
   tooltip *Turning this on or off changes the codes too*. It shows on when
   any way in lets people in, so an open door never looks shut.
2. **Waiting** (only when someone has asked): each request is a row with the
   name in `ui-strong`, *Asked to view* or *Asked to edit* and the time in
   `caption`, then **Let in** (Standard) and **Decline** (Quiet).
3. **People**: the owner first (*Owner* in `caption`, nothing to change),
   then each person by name with one Quiet button on the right showing what
   they can do (*Can edit* ▾). Its menu: **Can view** and **Can edit** (a
   check on the current one), a divider, then **Remove** (`Icons.person_remove_outlined`,
   not red: it can be undone by sharing again). One control per row instead
   of a dropdown beside a button.
   When a code still lets anyone in, Remove then asks (18 December):
   *Ask before letting people in?* / *Anyone with the code gets in without
   asking, so Kim could join again with it. If you ask first, the code
   changes and you let each person in.* with *Cancel* and **Ask me first**.
   Yes turns each open code into an asking code, which also changes it.

The section headings (*Share with a code*, *Waiting*, *People*) are the
`caption` headings of §7i. **Stop sharing** asks first: *Stop sharing
“Recipes”?* / *Everyone but you loses it now, and both codes stop working.
What is on their devices stays there.* with *Cancel* and **Stop sharing**
(`danger` fill, the guide's look for loss).

**What you can do, on the server card** (Notebook details, §7j): one line
in `small` under the status. The notebook's owner on a Personal server reads
**You own it**; someone who manages a notebook they do not own (a team
lead) reads **You manage it**; everyone else **Can edit** or **Can view**
(20 December: the owner's own device said *Can edit*, which read as less
than they are).

**Someone asking, where the owner is** (19 December, after Eric found sharing
clunky: the owner only saw a request by opening Share). Each request for a
notebook this person shares and has on this device is also a card in the
alert stack (§7f-2), above any reminders and counted in its three: the
person-add icon in `primary`, *Kim Ng asked to join “Recipes”* in `ui-strong`,
*Asked to edit · 9:02 AM* in `small`, then **Let in** (Primary) and
**Decline** (Quiet) on the right. Its close button (tooltip *Not now*) only
sets the card aside on this device; the request still waits in Share, and
both answers there and on the card are the same. The app asks each server
who is waiting when it starts and every two minutes, one small call each, so
a card shows within two minutes wherever the owner is. A request for a
notebook not on this device makes no card: there is no name to show.

**Joining was blocked** *(added 24 December, owner: "make that super clear to
the admin")*. When a server blocks a network, or everyone, for guessing at
codes, its admins see a card in the same corner, above every other card: a
`danger` border and shield icon, *Joining was blocked on SERVER* in
`ui-strong`, then in `small` what was tried and from where, until when, and
the teams and notebooks whose code lets people in without asking (or *Nobody
can join without being let in*). **Unblock joining** (Standard) shows only for
one network's join codes; **Activity** (Quiet) opens the log. Wrong recovery
codes read *Someone tried to take over SERVER*. One device blocked by itself reads
*A device was blocked on SERVER*, with its name and person when it is signed in,
and its button is **Unblock device**. The card stays until closed,
also across restarts, and is told for a week. The People window lists the
blocks that still hold.

**Email alerts** *(added 24 December; docs/server/25)* is a Quiet button in
Activity. The window has one line of prose, then the fields in `ui`: *Send
from*, *Password* and *Send to*. *Mail server* and *User name* appear only when
the address is not one the app knows. **Save and test** is Primary; **Turn off**
is Quiet and shows only when it is on. A failed email is one `danger` line
under the prose.

**Joining with a share code** uses the Join with a code dialog (§7j)
unchanged. The summary row shows the notebook mark in the default notebook
colour, the notebook's title in `ui-strong`, and *Eric · Can view* in
`caption`; the waiting step waits for the owner.

**Also open in a web browser** *(added 24 December)*. The Share dialog has one
switch row under *Let people in without asking*, the same kind of row: *Also
open in a web browser*, with a line under it that says what it does (*Off.
Only the Openote app opens it.* / *People you let in can read it in a browser.
They cannot change it.*). Off unless the owner turns it on, and not shown at
all when the server does not allow web viewing. A browser is approved like any
other request and can only read.

## 7l. The website's guides *(added 5 December — normative; docs/server/17)*

openote.org/guides/ holds short task guides. They use the home page's tokens and type from one
shared file, `site/guides/guides.css`, and load nothing from another site.

- **Bar**: 60 px, `surface`, a bottom border: the mark (28 px) and *Openote* linking home,
  *Guides*, and **Download** (the one filled ink button).
- **Column**: 760 px. A breadcrumb (*Openote › Guides*), the `h1` (32 px), then **the answer**:
  one sentence in `text-2` at 19 px saying what the reader will do.
- **Before you start**: a bordered `surface` box with at most three bullets.
- **Steps**: numbered with a 28 px ink-tint circle; a bold lead of a few words, then one or two
  sentences in `text-2`. A picture from the real app goes under the step that needs it: a dialog
  cut out along its own rounded edge, never wider than it was taken, with its size set.
- **Commands** to type go in a code block (`pre`): `raised`, a 1 px border, 8 px radius, mono at
  14 px, one command per line, scrolling sideways rather than wrapping. A file or setting name in a
  sentence is inline `code`.
- **App words** are in bold `text` (`.ui`), exactly as the app shows them; a test fails when one
  is not in `app_en.arb`.
- **If something goes wrong**: the app's own message as the term, the fix in one sentence.
- **Warnings** use the brass left rule, as on the home page. **Next** links one or two guides.

Writing follows §11.3, and a guide reads in under two minutes.

**One file that does not fit on the server** (too big for it, or for the room
left) turns the sync dot amber, and its tooltip names the page: *A file on
“Waves” is too big for the space on the server. It stays on this device, and
everything else syncs.* No dialog: nothing is lost and nothing stops.

### 7j-2. Signing in with Google or Microsoft *(added 22 December)*

Where a server offers it (docs/server/22), the first step of **Join with a
code** gains, below the code field: a `caption` line (*This server also lets
you sign in with an account.*) and one **Standard** button, *Sign in with
Google* or *Sign in with Microsoft* (never filled: the primary stays *Next*,
and brand colours are never used). Pressing it opens the browser and the dialog
becomes a small waiting step (*Signing in*, a spinner, *Finish signing in in
your browser. Then come back to Openote.*) with *Open the browser again*
(Quiet, left) and *Cancel* (Quiet, right). When the server has the answer the
dialog carries on by itself. Every way it can
fail has its own sentence in the dialog's red error line.

The server window has **Account sign-in** (Quiet, with a tooltip) for admins,
and for anyone on a server that offers it. Its dialog is 460 px: the prose,
*Your account* with *Linked: address* and **Link my account** (Standard) or
*Unlink* (Quiet); for admins also a Google | Microsoft segmented control, the
client ID in `mono`, the client secret (hidden, *Saved. Leave empty to keep
it.*), the allowed email domains, a switch *New people must sign in this way*,
and the address to register with the provider, in `mono`, with *Copy*.
Actions: *Turn off* (Quiet, asks first), *Cancel* (Quiet), **Save** (Primary).

### 7j-3. New admins and the activity log *(added 23 December)*

**People** (admins only): a *Big changes waiting* section above the other
waiting lists, one row per request: the action in words (*Delete a notebook:
Year 9 maths*), *Asked by NAME*. An established admin sees **Agree** (Standard),
*Agree and trust* and *Decline* (both Quiet); the asker sees only *Withdraw*
(Quiet). A new admin's row in the list has a `caption` line, *New admin until
DATE. Big changes wait for another admin.*, and an established admin also sees
*Trust* (Quiet) beside the role. Nothing is greyed or locked: a new admin can
press everything, and a big action answers that it waits.

**Activity** (a tab on *People*, for admins and whoever a role lets see it): a plain list
of sentences newest first (*Ms Patel added someone to a team*). Under each
(`caption`) is who or what it was about, when the log says and it is not in the
sentence, then the time: *Dev Rao · 23 Dec 2026, 7am*. A status line
sits above (*The log is complete. Checked up to entry N.*, or in danger red when the
log was cut, changed or not signed by the server's key), with **Save a copy of the
log** (Standard) and *Close* (Quiet) below. Actions the app has no words for read
*NAME changed something on this server*, never a guess.

## 7m. Other people on the page *(added 19 December — normative)*

On a server notebook, everyone else on the same page shows where they are,
live, the way Eric expected after trying a real server (17 December): *"it
doesnt show the other persons cursor or caret at all"*. Nothing is shown on a
notebook that is not on a server, or to a person the server does not let see
the other (docs/server/04 §4).

- **One colour per person**: one of the eight section hues (§3.9), picked
  from the person's name, so it is the same on every device and every page.
  In a big team two people can share one; the name tag tells them apart.
- **Writing in a box** (changed 20 December, Eric: *"while im typing in a box,
  we should hide my cursor on other devices as it currently moves heaps and
  blocks it, but instead should highlight the outline of the box in the
  colour of the cursor of who is typing"*): the box they write in is
  outlined in their colour, 2 px, 6 px outside its content with the box's
  own corner radius (12), and their caret shows in it, 2 px wide and the
  height of their line. No pointer shows for them meanwhile. The caret keeps
  up with the letters and never glides; it follows the box if the box moves.
- **Not writing**: a small pointer arrow in their colour, outlined in the
  page colour so it reads on any page, where their pointer is. It **glides**
  to each new place rather than jumping (about 70 ms to cover two thirds of
  the way), so it looks smoother than the updates that move it.
- **Name tag**: the person's name in `caption`, weight 600, in the page colour
  on a fill of their colour, 4 px by 1 px padding, radius 3 (a rounded
  rectangle, not a pill). Over the top of a caret, or below and to the right
  of a pointer. **Shut by default.** It opens while the local pointer is over
  their pointer, their caret or the box they write in, and for 2.5 seconds
  when they start writing after 20 seconds or more without writing (or for
  the first time here). It opens by growing from its corner by the mark and
  fading in over 180 ms, and closes the same way back.
- Drawn over the page at screen size, so a caret and a tag stay the same
  size at any zoom. They take no clicks.
- Someone who leaves the page, closes the notebook or goes quiet for 30
  seconds disappears. Their own other devices show too, with their name.

Nothing else: no list of who is here, no colour on any box but the one being
written in, no follow mode yet
(spec 15 reserves *Follow me* and *Bring everyone here*).

## 7n. Diagrams *(flowcharts 23 December, the rest 24 December — normative)*

Approved by the owner from the mockups. Icons and where a button sits say how
it works. Words are only in tooltips. **Diagram** is one Insert command, apart
from Draw (owner, 24 December): it puts something on the page and leaves the
mouse as it was, where a pen changes what the mouse does.

### 7n.1 The Diagram window

- **One window for all of them**, in the form of the code language picker:
  search at the top, *Recent* under it, then headings with everything. Nothing
  folds out (the owner turned down a menu that grew a second list).
- **A tile is a small picture with its name under it**, 76 by 46, drawn in the
  section colours with the canvas's own fills. The pictures of charts are drawn by
  hand in code (`chart_picture.dart`), not from numbers. A diagram whose parts
  each have a place (*Timeline*, *Venn*, *Circuit*) is its own picture made
  small (`placed_picture.dart`). The tile Enter would take
  has the selection tint.
- **Headings, in order:** *Shapes and arrows*, *Charts*, *Plans*, *Comparing*,
  *Computing*, *Science and maths*. A chart goes where somebody would look for it:
  *Gantt* is a plan, and *Pyramid* and *Funnel* compare.
- **Opened from something on the page** (right-click a table, highlighted
  numbers, a list, or Mermaid text), it shows only what fits, the likeliest
  first, with no headings. The menu has no Diagram row when nothing fits.

### 7n.2 Shapes and arrows

- **Shapes** have a 1.6 px outline in `textSecondary`, or in their colour with
  a 14% tint of it over the page as the fill. Their words are centred, 14 px,
  in the page's own text colour whatever the shape's colour. A shape grows to
  fit its words and never clips them.
- **Arrows** are the same weight, under the shapes, with corners rounded at
  8 px. They keep clear of shapes in their way. Words on an arrow sit on its
  line on a patch of the page's colour.
- **Colours** are the eight section hues (§3.9), none, or one of the person's
  own behind a **+**. A hue is saved by name, so each theme shows its own.
- **Chosen**: a frame in the primary colour 6 px outside the shape with four
  square corner handles, and a round **+** on each side that has no arrow yet.
  A side that has one shows its + when pointed at. An arrow keeps its colour
  and line, so that a change to them is seen, with a halo of the primary colour
  round it and a ring at each end to pull.
- **While an end is pulled, or a new arrow is**, shapes near it show a dot at
  each place it can go. A dot grows as the pointer comes closer and is gone by
  about three shapes away.
- **The whole diagram moves by its grip**, the four-way arrow at its top left
  corner. A frame goes round all of it.
- **Pulled near to being in line, a shape goes into line**: with what its arrow
  goes to first, so that the arrow is straight. A corner pulled near the slant
  its box had keeps its proportions, and is free anywhere else. Circles, ovals
  and diamonds keep theirs when words make them grow.
- **The + is a handle, not a button** (§7a.2b), which is why it is round.
  Pressing it adds the next shape. Pulling it joins another shape, or asks
  which shape goes where it was let go.
- **The bar** above what is chosen holds icons only, on `raised` with a border:
  shape, colour, then Step through, Tidy and delete; or path, arrowheads, line
  (solid, thick, dashed or dotted), colour, then delete.
  Its buttons are 42 by 38 px. Its lists are grids of the choices themselves,
  over the bar where there is room, so that they never cover the shape. They
  hold **the parts of that kind of diagram**: a circuit offers components, a
  gate other gates, a ray diagram its lenses and mirrors.
- **The kinds of shape are near enough one size**, so that going through them
  does not jump about. The top left corner stays, one outline becomes the next,
  and coming back round gives exactly what was there.
- **Defaults**: a new shape is a Step. Each kind of shape has its own colour
  (owner, 23 December), and any shape can be given another, or none: start or
  end *fern*, step *ink*, decision *brass*, input or output *lime*, document
  *sky*, stored data *orchid*, another flowchart *rose*, jump *coral*. Changing
  a shape's kind changes its colour too, unless somebody picked it. A new arrow has one head, is
  solid, and takes its path from the newest arrow on the shape it leaves, or
  else on the page. The first two arrows out of a Decision say *Yes* and *No*.
  Write another answer on one and the other says its opposite, written the same
  way (*y* and *n*, *true* and *false*), until somebody writes on that one too.
- **Twelve shapes**: the eight that other apps call basic, and an *oval*, a
  *list with a heading* (a database table or a class), *text* with no outline,
  and a *frame*. A comment is a text shape or a text box. Don't add specialist
  shapes (*Delay*, *Manual input*, *Merge*) without the owner.
- **A frame** stands behind what is in it, with its name at the top left, an
  outline and no fill. Moving it moves what is in it.
- **A shape can hold a picture**, above its words. That is how another tool's
  icon looks as it did there.
- **A diagram from another app looks as it did there**: exact colours, lines,
  outlines, words and arrow ends (`flow_look.dart`). On a dark page fills
  stay, and a line or words that would be lost there are drawn lighter.
  Picking a colour or another shape makes it one of Openote's.
- **What cannot be shown has a stand-in**, never a gap: a picture that is
  missing or broken is a thin grey frame of the same size with a small
  landscape in it (`missingPictureLines`), and no words. An icon whose name is
  known is a box that says it. A font Openote has not got is Inter, or
  JetBrains Mono for code, made smaller where the words would not fit.
- **Words on an arrow never cover another arrow's**: shapes stand far enough
  apart for them, and two arrows between the same shapes run side by side.
- **Each kind of diagram offers the arrows that mean something in it**, and no
  others (owner, 26 December). A database has *One to many*, *One to one* and
  *Many to many*, then a list for each end with how many there are, named after
  the table there. Classes have the six lines of UML, a sequence its calls and
  replies, a process its messages. Where the line itself says something the bar
  has no list of lines. *Swap ends* is there when the ends differ. The bar
  shows the arrow just as it is, so one from another app keeps its look and is
  none of the choices.
- **Tidy** lines the whole diagram up and keeps to the way it already goes. It
  leaves pinned shapes where they are. One undo takes it all back. Pressed
  again on a diagram that is tidy, it turns it on its side. The button is there
  for a shape, a line or several of them, and only where it does something.
- **A chart with a loop is lined up around what goes on**: what follows the loop
  is straight under its question, what is in the loop stands beside it and the
  way back runs outside. A step that one answer skips is straight under its
  question too. No two ways use one corner of a question, arrows into one shape
  turn at one height and words cover no other line.
- **Tidy keeps clear of what can be seen on the page** (owner, 28 December): words,
  pictures and strokes, with 16 px round them. The empty part of a box does not
  count. All of the diagram moves together. Where there is no room near by it
  covers a little rather than going far away, so a full page is not a mess.
- **A critical path is worked out**, from the times on its arrows, and is
  *coral* with thicker arrows. A colour somebody picks stays.
- Handles and the bar are screen-sized at any zoom, and are not drawn while
  a shape is being dragged.

### 7n.2b By keyboard

Approved by the owner from a drawing, 24 December. The mouse is never needed.

- **The arrow keys go round, Ctrl adds, Alt moves the shape, Shift changes how
  it looks** (⌘ for Ctrl on a Mac; owner, 27 December: alone they go round, since
  that is what they do everywhere else). These act on
  what is chosen, and go on doing so while it is typed over, as in a
  spreadsheet's cell. **Enter** goes into the words, where the keys move the
  cursor as anywhere else, and **Esc** comes back out. While letters are being
  put together (Chinese, Japanese) the arrow keys belong to that.
- **An arrow key** stops on arrows as well as shapes. Typing there writes on the
  arrow. In the words it does the same once there are no more that way.
- **Ctrl with an arrow key** adds the next shape that way, joined and ready to
  type in. Holding it down adds one, never a row of them. In a mind map or a tree
  the key across adds one more beside this one, and the key back goes back. In
  the words it goes word by word first (on a Mac ⌘ only moves the cursor there).
  Out of an arrow it does nothing.
- **Two arrow keys at once** go between them. With Ctrl held the new shape is at
  45 degrees on a straight arrow. The first key adds at once and the second,
  within 120 ms and with the first still down, moves what it added. So nothing
  waits, and one key after another is still two shapes. Not in a diagram where
  the place means something.
- **Shift with an arrow key**: left and right change the shape, or an arrow's
  line and ends, or a chart's kind. Up and down change the colour.
- **Two strips come out** where the bar is and beside the shape: five choices,
  the one in force in the middle on the selection tint. They slide one place
  for each press (180 ms), stay 1.4 s and fade. With reduced motion they are
  just there. They take no clicks. One run of presses is one undo.
- **Backspace** in an empty new shape takes it away and goes back. **Ctrl+J**
  joins to a shape already there: the arrow keys pick it, Enter joins.
- The page slides, no further than it must, to keep what is chosen in view.

### 7n.2c Drawn by hand

Any one of three ways makes a rough shape neat. None needs another (owner,
24 December: *"far too many steps"* if they did).

- **Hold still** at the end of a stroke, for half a second, with a pen, mouse
  or finger. No setting up. Still held, a pull sizes it. *Settings, Pen and
  touch* turns it off.
- **Auto shapes**, a command beside the shapes on the Draw tab, lit while on.
  It neatens each shape as it is drawn. Off until chosen, then remembered.
- **Make shapes**, in the right-click menu of drawings that hold a rough
  shape. The row is not there when there is nothing to do.
- **The pen's colour goes with it.** A neat stroke keeps the pen's colour,
  size and strength. In a diagram the shape or arrow takes the colour. The pen
  that follows the theme gives none.
- **It becomes part of a diagram** when it is a box, diamond or oval drawn
  beside one of its shapes, or an arrow to or from one. Make shapes also makes
  one of boxes joined by a line. Anything over something on the page, or round
  a shape, stays a drawing: a diagram's shape is filled in and would cover it.
- **Not sure means nothing happens.** No message, no choice to make. One undo
  gives the drawing back as it was.

### 7n.2d Diagrams where the place means something

- **They are made of the same shapes and arrows**, so everything else in §7n holds.
  Tidy is not offered, because it would take a circuit apart. Logic gates are
  the exception (§7n.3c).
- **They start with no words**, except letters and numbers that are the same in
  every language (*B* and *b*, *n = 1*) and the four names of a SWOT.
- **One more is made just like the last**: the same shape, size and arrow, in the
  next colour. On a timeline it goes at the end, on the other side, and the line
  grows. A fishbone has two to a place and its head moves along. In a sequence
  diagram, across is one more person and down is the next thing said.
- **A ray diagram works while it is dragged**: the thing, its image, the lens and
  a focus each move the rest as the light would, and the line between them
  moves all of it. The thing goes onto a focus, or twice as far out, when it is
  near. Ctrl leaves it free.
- **Its arrows have one handle, at the tip**, to pull them taller or shorter
  (owner, 29 December). They stay where they stand. The lens or mirror grows when
  light would miss it and goes back to its own size after. Light meets a curved
  mirror on its drawn face. An image that would be off the page is left out and
  its dashed lines go to the edge.
- **Light is *coral* on its way to the lens or mirror and *brass* after it**
  (owner, 29 December), dashed lines too. The line through the middle is as long
  as it was made, and longer only while something on it is further out.
- **A ruler on its bar measures a ray diagram**, and takes that away again (owner,
  26 December). Distances are thin lines under it, the shortest first. Beside the
  image are *Real* or *Virtual*, how many times as large it is and how tall. Angles
  are a thin arc and a number. All of it is 12 px in `textSecondary`, clear of the
  rays, with no letters such as *u* or *v*, which differ between countries. Write
  over a distance or a height and the diagram becomes that. While it is measured,
  dragging goes in halves of a centimetre.
- **A number line** is one thing with one frame. Drag the line or a number to move
  all of it, and a point to move that along the line, onto a number when it is
  near one. In between it has its value over it. A pill at each end is pulled
  for more numbers or fewer, and a + there adds one. Writing over a number
  changes the range: 0 stays where it is and the others count in the new step.
  The bar has the step. The + on top, or a press on the line once it is chosen,
  adds a point. Pressing a chosen point empties or fills it.
- **A Gantt chart** is a chart, so its numbers are in a table: what, start, how
  long. The scale is in days, weeks from a Monday, or months, written the
  reader's way. Colours go by the parts of the plan where it has them. Something
  that takes no time is a diamond.

### 7n.3 Step through

- Everything but the way taken fades, and **a card at the foot of the page**
  says where it has got to. The card is `raised` with a border and `radius-lg`,
  and stays in one place, so going on is pressing the same spot again.
- **One way on is one Primary button** with an arrow and no words. **A choice is
  a Standard button for each**, with the arrow's own words. None of them is
  Primary: Openote never suggests an answer (owner, 24 December).
- Back and close are icons in the card's top corners. The arrow keys, Enter
  and Esc do the same.
- **At a split an arrow key goes the way the arrow does** (owner, 28 December).
  Where several go that way it lights the straightest one and its button. The
  arrow keys across them go from one to the next, and the same key again, or
  Enter, goes. With nothing that way, left and up go back.
- **Where it is now cannot be missed**: a 3 px frame in the shape's own colour
  with a halo, and its fill deeper (owner, 26 December). The colour is made darker or
  lighter until it is 3.2 to 1 against the page. A shape that is only black,
  white or grey has the text colour. An arrow lights up in its own colour, or
  else in that of the shape it goes to. The ones gone through are paler.

### 7n.3c Logic gates

- **A line out of a gate has the gate's colour all the way to where it ends**
  (owner, 28 December), so it can be followed where lines cross. It is worked out
  as it is drawn and never written on the line. So the gate's colour can change
  and the line goes with it, and a line given a colour of its own keeps that.
  Lines into the first gates stay grey. Logic gates only: other diagrams have
  few enough lines to follow.
- **An input is a switch and an output is a lamp** (owner, 29 December): a
  rounded square and a circle, 30 px, in the text colour, with the name in it.
  Never plain letters. They grow as wide as the name. On, a switch is lit in the
  primary colour and a lamp in *brass*.
- **Every open end shows a dotted +** while the diagram is pointed at or any of
  it is chosen: a dotted square for a way in, a dotted circle for a way out, in
  the primary colour with a dotted line to the gate. Nothing has to be chosen
  first. A press puts a switch or a lamp there, named *A*, *B*, *C* or *Q*, *R*,
  *S*. The name is chosen and not open, so typing replaces it. The solid + of a
  chosen gate always adds a gate.
- **An input's own letter turns it on and off** when it is a single letter, and
  so does its number.
- **Tidy lines gates up from input to output**, with or without an ending and
  where lines loop back. It never turns them on their side. Each line gets a
  lane of its own, does not go through a gate, and keeps the way in it was on.
- The same button plays them. **Press an input to turn it on or off**, or press
  its number. What is on is lit all the way along: gates and outputs in their own
  colour, or the primary colour where they have none, and thicker, each input and output with a 1 or a 0. What
  is off stays as thin as it was.
- The card at the foot has the inputs, the outputs and, behind an icon, the
  truth table with the row in force tinted. A gate with nothing on one of its
  inputs has no answer, and shows none.

### 7n.3a Run

- A flowchart with sums in it (*total = total + n*, *Input n*, *n > 5?*) is
  **run** as it is gone through. The same button and menu row then say *Run*,
  and it always begins at the start. One that is only words says *Step through*
  as before, and nobody is asked which they want.
- It is the same card with more in it, from the top: the values as chips, what
  was shown, the code when it is asked for, then the buttons. A value the last
  step changed has a primary border and tint.
- A question that can be worked out has one Primary button, with the words on
  that arrow. One that cannot is a choice, as in Step through.
- Beside the Primary button, ⏩ (Standard) goes on to the end, or to where the
  person has to do something. A field takes the place of both for an answer,
  and Enter goes on.
- A step that cannot be done says why in one line with the warning icon, and
  goes no further. Openote never guesses at a sum.
- **Code** is an icon beside close. The lines of the shape it is at are tinted.
  Copy and *Add to page* are icons in its corner.
- An AI helper can make and change a flowchart, and can never run one.

### 7n.3b Study

- *Make flashcards* on the right-click menu of a diagram makes one of every
  shape in it that has words, or of the ones chosen where there are several.
  The same row then says *Remove flashcards*. Frames and arrows are never one.
- **The question is the diagram itself**, as it is on the page, with a **?** in
  place of that shape's words and a 2 px frame in the primary colour round it.
  Turning the card puts the words back. It is never drawn smaller than three
  quarters, so a big diagram is shown in part, about the shape asked for.
- Where a card can only be words (Anki), it says what leads to the shape and
  what it leads to: *Sea → **?** → Rain*.

### 7n.4 Charts

- **Colours go in one fixed order**: *ink, fern, orchid, brass, rose, lime, sky,
  coral*. It was worked out so that neighbours differ in both themes and for
  somebody who does not see every colour. Don't reorder it. One set of numbers
  in a bar chart gives each bar its own colour. A chart can start further along
  the list (right-click, or Shift with up and down) and the rest follow on.
  Right-click **one bar, slice or line** and the colours are for that alone.
  It keeps its colour when it is given another name.
- **A chosen chart has a dot on everything that can be pulled**: the end of a
  bar, a point, the edge between two slices, an end of a piece of work. Pulling
  it writes the number, in the table too when it follows one. The scale stays
  still while it is pulled. Only a press and a pull does it, never scrolling.
  A chart that is not chosen has none, so moving it changes nothing.
- **Its axes say what they are**: the headings of the table, or the words typed
  in the two boxes under the title.
- **The same name twice in a Gantt chart is one line with a break in it.** A
  name with no days yet never repaints the others.
- **Touching fills stand 2 px apart** (§3.9): no outline round them. Bars have
  3 px corners at the end that shows the number, and square ones on the axis.
- Lines in the grid are hairlines in `border`, the axis is `textSecondary`, and words
  are 11 px. Words take the text colours, never the colour of their bar. A key
  is there when more than one set of numbers is.
- **A blank cell, or one with words in it, is a gap.** It is never zero.
- **The chart's bar** has the kind of chart, then *Numbers* (or *Go to table* and
  *Separate from table* while it follows one), copy and delete.

### 7n.5 Save as

*Save as* on the right-click menu opens under its own row, and the menu stays:
*PNG, SVG, PDF, draw.io, Excalidraw, Obsidian, Mermaid*, format names alone. A
format that cannot hold the diagram is not in it. A PNG, an SVG and a PDF are
drawn as on paper, whatever the theme. A PDF is one sheet the size of the diagram.
A saved draw.io or Excalidraw file looks the same there. An Obsidian one has the
same words, colours and arrows on Obsidian's own cards. All three come back into
Openote exactly as they went unless somebody changed them in between.

A maths graph has *Save as* too, with the formats that suit it: *PNG*, *SVG* and *PDF*.

## 7o. Feedback on handed-in work *(added 26 December — normative)*

Feedback is a layer beside the page, never on it. A lead's notes, marks and
decisions live in a Feedback panel and on a few marks in the page's margin. The
member's own page is never changed by them.

**The panels.** *Marking* is the lead's panel and *Feedback* is the member's. Both
are ordinary side panels (§7a) with their own saved width. Marking opens only
while a page is being marked: *Next* moves on to the next hand-in, *Send* gives
this person their marks and *Send all* gives everyone's. Neither button shows a
count. A draft says **Draft** in `caption` and nothing else. A decision uses a
word and a tick or cross, never red or green: *Approved* ✓, *Rejected* ✗,
*Changes needed*, *Pending*.

**Marks.** A box a lead gives a worth shows its mark beside it, in one column
down the page margin. *Full*, *Half* and *None* are Standard buttons and a custom
number sits beside them. Keys **1**, **2** and **3** do the same. The total adds
itself. A page with no worth on any box is decided on, not marked.

**What a page looks like after hand-in.** The page shows what was handed in.
- Words added inside a box that was there are the only thing in **brass** (the
  accent of §3.9, as a text wash). The rest of the box is unchanged.
- A new box gets a brass edge and the **After hand-in** tag.
- Edited or deleted text stays as it was handed in and carries the **Edited after
  hand-in** tag. Clicking it shows *Handed in* and *Now*.
- Moving or resizing is not a change.
- One small brass chip in the header, **Edited after hand-in**, opens the list of
  changes. There are no tabs and no numbered dots.

The tag is a 4 px rounded rectangle in `caption` on the brass tint with a brass
edge (`HandInTag`). It is a label, not a button, so it has no cursor of its own
unless it opens the change.

**Notes.** A note is shown by tinting the words it is about with the ink tint
(`primary` at 28%). The highlight is the note, so nothing else marks the place. A
note on a whole box tints that box's edge instead. In the Feedback list, a click
scrolls to the note and flashes it. A suggestion says *Use this* (Secondary) and
later *Used* or *Open* to the lead. *Done* ticks only on the member's own device.

**Send for review** *(parked for launch; docs/planning/send-for-review.md).* A page menu item, then a dialog
with a tick box to the left of each reviewer's name, so several can be chosen. **Send** is Primary and stays off until
one is ticked. The sender's Feedback panel shows an **Overall** line and one row per reviewer; anyone Rejected makes it
Rejected, else anyone asking for changes makes it Changes needed, else Pending, else Approved. Suggestions that
disagree stay side by side with the reviewer's name. Nothing is merged for the sender.

**Permission.** Leads read members' pages and cannot edit them. The permission
*Edit members' pages* is off by default and is the only way a lead can.

---

## 8. Canvas interaction guidelines

The canvas is the product; its interaction model deserves explicit rules so it stays predictable across platforms and input methods.

### 8.1 Tools & modes
- **Select/Move** (default): a container's **top bar** is the only place a drag moves it — inside a text box, click places the caret where you clicked and drag selects text, because that is what a click-drag in a text box means to everyone who has ever used one. Handles on the right edge, bottom edge and corner resize; marquee-drag empty space to multi-selects; clicking the bar selects the whole container (the reliable way into a multi-selection). Escape hatches for moving without the bar: **Alt-drag** the body, or **long-press then drag** on touch. Blocks with nothing to select — pictures, attachments — still drag by their body, as OneNote does.
  - Chrome is *reserved* around the block, never overflowed: `RenderBox.hitTest` rejects anything outside a box's own size (`Clip.none` affects painting only), so chrome drawn at negative offsets is mostly ungrabbable.
- **Text**: click empty canvas to create a text container and start typing (CANVAS-3). Double-click empty space also creates text (familiar OneNote behavior).
- **Pen / Highlighter / Eraser**: ink tools; while active, single-finger/pen draws and palm is rejected (INK-4). Two-finger gesture still pans/zooms.
- **Lasso**: freehand-select ink and mixed content. A stroke is caught when most of its points are inside the loop; anything else — a box, a picture, a graph — when at least half of its area is, which is the rule the marquee uses, so the two gestures agree. Neither catches a locked block: that is the page the rest is drawn on. It **selects and nothing else** — a selection must never rearrange storage, so making a lasting group is the group command.
- **Space** (#119, OneNote's Insert Space): on the Page tab, after Snap (Draw is full at 1366px). Press on the page and drag down to push everything that begins below the line down with the pointer, or across to push what begins right of it. Two dashed lines and a faint tint in the accent show the room. Dragging back takes the room away, and stops at the first box that is in the way. A box the line cuts through stays whole, and a locked block never moves. One undo puts the whole drag back. The how-to is the tooltip, not a line on the bar.
- **Flowchart shapes and arrows** (§7n): the first click chooses, the second puts the caret in. A shape drags by its body and has no top bar. An arrow is chosen by its line, not by the box round it. Typing over a chosen one writes in it, an **arrow key** goes to the next one, **Ctrl+arrow** adds a shape that way, **Alt+arrow** moves it, **Shift+arrow** changes how it looks, and **Esc** from writing leaves it chosen (§7n.2b).

### 8.2 Pan & zoom (CANVAS-2)
- **Pan:** space-drag or hand tool (mouse); two-finger drag (trackpad/touch); middle-drag optional. **Two scroll bars** (`canvas/page_scroll_bars.dart`), down the right edge and along the bottom, each only while the page is larger than the window that way: click the track to jump, drag to scroll, brighter under the mouse, `primary` while held.
- **Zoom:** Ctrl/⌘-scroll, pinch, and `Ctrl +/-`; zoom centers on the cursor/pinch point. **What is under the cursor stays there.** Zooming in, always: the page may go past its right and bottom edges for it. Zooming out, until the page's top or left edge comes into view, which then stays put. A touchpad sample either zooms or moves, never both (`canvas/trackpad_pinch.dart`), because Windows reports a pinch as movement as well. Provide **zoom-to-fit**, **reset (100%)**, and a zoom indicator.
- Momentum/inertial scroll on touch; never trap the user with no way back to content (edge hints / minimap, CANVAS-10/12).
- **A read-only page shown in a dialog** (Earlier versions) zooms the same way: Ctrl/⌘-scroll about the pointer, pinch, `Ctrl +/-`, and `Ctrl 0` to fit. It opens **fitted to the width, never above 100%**, and scrolls both ways with both bars showing. **− 100% +** sits in the bottom-right corner on a raised surface with a 1px border, not a shadow. Clicking the percentage fits the page again. The controls are `IconTap`, with no tooltips.

### 8.3 Placement: free vs. snap (CANVAS-5)
- A visible, one-tap toggle switches **Free** ↔ **Snap-to-grid**. In snap mode, an optional light grid shows and objects align on move/resize; holding a modifier temporarily inverts the mode (snap→free or free→snap) for one action.
- **Alignment guides** (magenta-free — use `ink-400`) appear when a moved object nears another's edge/center (Should, P2).

### 8.4 Selection feedback
- Selected block: 2px `ink-500` outline + resize handles at corners/edges; multi-select shows a bounding box. Hovered-but-unselected: 1px quiet border. Keep it minimal — the content, not the chrome, should dominate.

### 8.5 Input parity
Every core canvas action works with **mouse, trackpad, touch, and pen**. Document the gesture map per input in the component library. Keyboard users can create, navigate, and move blocks via shortcuts and arrow-nudge.

---

## 9. Accessibility

Non-negotiable, per PLAT-5. Targets **WCAG 2.1 AA**.

- **Contrast:** all text and meaningful UI meet AA (verify every token pairing; the palette is designed for it). Never encode meaning in color alone — pair with icon/text/pattern.
- **Keyboard:** every action reachable without a pointer; logical focus order; a visible focus ring everywhere (`ink-400`, 2px, 2px offset); no keyboard traps; documented shortcuts with a discoverable cheat-sheet.
- **Screen readers:** semantic roles/labels on all controls; the navigator exposes the hierarchy; canvas blocks expose type + content to assistive tech (a known hard area for own-canvas frameworks — treat as a first-class engineering task, not an afterthought — see [Tech Evaluation](03-technology-evaluation.md)).
- **Text sizing & zoom:** respect OS text-scaling; the editor offers its own text-size control; UI reflows without clipping to at least 200%.
- **Motion:** honor "reduce motion" — replace movement with fades; never animate essential information.
- **Targets:** minimum 32×32px (44×44 on touch) hit areas.
- **Color-vision:** the content-ink and semantic palettes are chosen to remain distinguishable across common color-vision deficiencies; verify with a simulator.

---

## 10. Motion

Motion clarifies, never decorates. It should feel like paper and ink — physical, quick, unfussy.

- **Durations:** micro (hover/press) 80–120ms; standard (panels) 160–220ms; large (page/notebook transitions) 240–320ms. A window opening or closing is 100ms (`OnoteMotion.dialog`) and a popup menu 120ms (`OnoteMotion.menu`, set on each menu through `OnoteMotion.menuAnimation`), because the person has just clicked and is waiting. A tooltip waits 300ms. Nothing slower without reason.
- **Easing:** standard `cubic-bezier(0.2, 0, 0, 1)` (decelerate-in); exits slightly faster.
- **Purposeful only:** animate to show relationship (where a panel came from), state change (saved/synced), or spatial continuity (zoom origin). No looping/idle animation.
- **Ink replay** (future) is the one expressive exception — replaying strokes in order is a delightful, content-driven animation.
- Always gated by "reduce motion."

---

## 11. Voice & tone (product writing)

How Openote speaks in UI copy, docs, and messages.

- **Clear, warm, unpretentious.** Plain language over jargon. Short sentences. Respect the user's intelligence and time.
- **Confident, not boastful.** State what things do; don't oversell. We're proud of openness — we say it plainly, not breathlessly.
- **Calm in errors.** Errors explain what happened and what to do next, without blame or alarm. "Couldn't reach your sync server — your notes are safe on this device. Retry?" not "Error 0x8007: sync failed."
- **Second person, active voice.** "Create a notebook," "Your notes are stored on your device."
- **Never scold, never dumb down.** No dark patterns, no guilt, no fake urgency.
- **Honesty about openness.** When we talk about the open format or lock-in, we're *precise* (e.g. we don't call OneNote's format "completely closed" — it's "documented but impractical to use elsewhere"). Accuracy is part of the brand.

### 11.1 Names and labels *(operative, added 26 November)*

- **A thing has a one-word name** wherever it can, and the shortest clear one where it can't. The names are fixed in §11.2. A chart's legend names are one word; the longer explanation is a tooltip, not part of the name.
- **A button label is as short as it can be and still clear:** *Add notebook*, not *Add a notebook*; *Open from folder*, not *Open one from a folder*. Drop articles and filler (*a*, *the*, *this notebook*, *one*) first. Keep a word only if dropping it makes it ambiguous: **"Remove" alone reads as delete, and "Remove from device" is vaguer than "Remove from this device"**, so that label keeps all four words. Four words that are clear beat one that is not.
- **A verb that deletes says so** (*Move to recycle bin*, *Delete*, *Delete everywhere*); *Remove* and *Stop* are for things that leave a list or stop happening and leave the thing itself alone, and the tooltip says which (*Stop copying here*).
- **Say how to use a control in a short tooltip, not grey text under it,** when the control is clear without the words and the hint is a one-liner (*Add mirror* → "One up-to-date copy somewhere else"). **Keep permanent text** when it is a warning, the state the person is in (*This device only* and its hint), or something they must read before acting (a deletion's consequences). A tooltip is never the only place a warning lives, and an icon whose meaning everyone knows gets no tooltip (§7a.2).
- Every string is in all seven languages in the same change (`english_text_ratchet_test.dart`).

### 11.2 Word list *(operative, agreed 26 November)*

One name for each thing, in every string. "Not" lists the words the name replaces. Older strings are being moved over section by section (`planning/wording-sweep.md`); new and changed strings follow this now.

**Your notes**

| Name | Means | Not |
|---|---|---|
| **Device** | Whatever Openote is running on | computer, phone, PC |
| **Notebook** | The top level. A folder that syncs on its own | library |
| **Group** | Holds sections and other groups | section group |
| **Section** | Holds pages. Has a colour | |
| **Page** | One sheet or canvas of notes | |
| **Subpage** | A page tucked under another (up to two deep) | sub-page |
| **Page and subpages** | A page together with the ones under it, as in Export | page group |
| **Favourite** | A page you chose to keep in the favourites list | |
| **Icon and colour** | How a notebook, section or page looks in the sidebar; one menu item for both | appearance, customise |
| **Divider** | A thin line between pages or notebooks in the sidebar, with a **label** if you want one | separator, heading |
| **Manage** | The screen for every notebook: where each is kept and shared. Under the tree and in a notebook's menu | sync and storage, notebook details |
| **Recent** | Pages opened lately; in the code language picker, languages picked lately | |
| **Passcode** | The code that hides a page or section inside Openote. Verbs: **Lock**, **Unlock** | password |

**On a page**

| Name | Means | Not |
|---|---|---|
| **Box** | Anything placed on a page that can be selected and moved | block, object |
| **Text box** | A box of writing | |
| **Table** | Rows and columns, inside writing | |
| **Picture** | A still image | image |
| **Video** | A video or a lecture recording | |
| **File** | Any other attached file | attachment |
| **Code** | A box of code that can be run. In a sentence: *code box* | code cell, code block |
| **Plain text**, **Pseudocode**, **Assembly** | The code box languages that are words, so they are translated; every other language name (*Python*, *Visual Basic*, *MATLAB*) is a name and stays as it is | |
| **Equation** | One piece of maths. **Maths** is the subject and the bar | maths equation |
| **Graph** | A curve drawn from an equation | |
| **Result** | An equation with values put in, and its answer. The button is **Evaluate** | |
| **Board** | Columns of cards you move along | task board |
| **Diagram** | Anything the Diagram window makes: shapes joined by arrows, or a chart. Each has its own name (*Flowchart*, *Mind map*, *Database*) | graphic, SmartArt |
| **Flowchart** | A diagram of steps and decisions | |
| **Chart** | Numbers drawn as a picture. The kinds are one word where one will do: *Bar*, *Line*, *Pie*. A **Graph** is drawn from an equation | graph, plot |
| **Numbers** | A chart's own table | data, dataset |
| **Tidy** | Lining a whole diagram up | auto-layout, arrange |
| **Step through** | Following a diagram one shape at a time | play, present, walk |
| **Run** | Doing what something says: a code box, or a flowchart with sums in it | execute, play, start |
| **Shape** | One step, decision or other piece of a diagram. Each has a name: *Start or end*, *Step*, *Decision*, *Input or output*, *Document*, *Stored data*, *Another flowchart*, *Jump*, *Oval*, *List with a heading*, *Text*, *Frame* | node, symbol, container |
| **Arrow** | The line joining two shapes. What it says at its ends has the name used for it in that kind of diagram: *One to many*, *Inheritance*, *Reply* | connector, edge, cardinality |
| **Auto shapes**, **Make shapes** | Rough drawings made neat: as they are drawn, or from what is chosen. Not *Snap*, which is the page's grid | ink to shape, recognise, convert |
| **Card** | One item on a board. Nothing else is called a card | |
| **Flashcard** | A question and an answer to study | card |
| **Window** | A live view of part of another page | page window, portal |
| **Link** | Clickable words that open a page, a web address, or a file or folder on this device | |
| **Drawing** | Pen and highlighter strokes. **Handwriting** only when it is words. **Ink** only as a colour | ink |
| **PDF** | The heading and item that brings a PDF in | PDF slides |
| **PDF printout** | A PDF's pages shown on the page | slides |
| **Pop-up viewer** | Openote's own window for reading a PDF over your notes. PDF's third choice is *In a pop-up viewer*: a small button on the page that opens it | as a file to open, attach the file |
| **Tag** | A mark on a line: **To-do**, Important, Question, Definition, Remember, Idea, Contact, Critical | To Do |

*Window* is also what the operating system calls the app's own frame. Don't use it for that in messages: say *Openote* ("Openote stays open").

**Parts of the app**

| Name | Means | Not |
|---|---|---|
| **Toolbar** | The bar across the top, with tabs **Home, Insert, Draw, Page** | ribbon |
| **Sidebar** | The left side: notebooks, sections and pages | navigator, section list |
| **Panel** | The right side: **Recap, Planner, Tags, Outline, Links** | side panel |
| **Notebooks** | The screen that lists and manages notebooks | notebook manager |
| **Settings** | App-wide choices | |
| **Theme** | A set of app colours | look, appearance |
| **Hide** / **Show** | For a pane, or a notebook in the sidebar | fold away |
| **Collapse** / **Expand** | For a list that opens and closes in place | fold, unfold |

**Where notes are kept**

| Name | Means | Not |
|---|---|---|
| **Notebook folder** | The notebook itself: a folder of files. The part that syncs | notebook file |
| **Working file** | Openote's own file for opening a notebook quickly. Stays on this device | notebook file, container |
| **Openote file** | A copy made by Export, to give to someone | |
| **Cloud folder** | A folder a service keeps the same across devices (Drive, OneDrive, iCloud, Dropbox, Syncthing) | shared folder |
| **Sync** | Keeping a notebook the same on every device, both ways | keep in step |
| **Mirror** | One up-to-date copy somewhere else. Never read back | |
| **Backup** | Dated copies, taken as often as chosen (once a day unless changed), as many kept as chosen (5 unless changed), closer together for recent ones, and none when nothing changed. **On this device** is one switch, off until turned on; turned off, its copies stay and so does **Restore**. Never read back into the notebook: **Restore** on the backup's row opens a dated copy as a new notebook | |
| **Copy to another place** | The server saves a locked copy of itself each day to an S3-compatible store or a WebDAV folder. Asks for the address, access details and the server's name typed; shows the key once; says where it copies, how the last one went | backup (that is the nightly copies on the server's own disk), sync, upload |
| **Go back** | Puts a Cloudflare server back to an earlier day and time inside the last 30 days, from its updates window. Names the time, says what is replaced, asks for the server's name typed. The state from before is kept aside for 30 days and is brought back only with the hosting account's setup code and the recovery code | rollback, revert, undo, restore (that is a backup) |
| **Archive** | One locked file made from a server's updates window, with everyone's notebooks, files and people, for setting up a new server. Needs its own key, shown once. Only helps if made before the server is lost, and the text says so. Taken back with **Restore** at the new server's setup | backup (that is the nightly copies on the server's own disk), export |
| **History** | The record of changes that sync relies on | change log |
| **Earlier version** | A page, section or group as it was at an earlier time, from the history. Buttons: **Restore** (one thing), **Restore all**, **Restore as a copy** | page version, snapshot |
| **Recycle bin** | Where deleted things wait before they are gone | bin, deleted items |
| **Merge** | Put one or more notebooks into another, each as a group (or as loose sections); the emptied ones go to the recycle bin. Menu item: *Merge into another notebook* | combine, join |
| **Two versions** | A box that two devices changed at the same time in ways that can’t be put together. The status bar says **Choose a version** (warning colour) and the dialog **Choose what to keep** offers **Keep both** (the default: the other version goes beside it as a second box), **This version** and **The other version**, each with a preview. Buttons: **Keep**, **Later** | conflict, conflict copy, duplicate |
| **Kept a box deleted on another device** | Status bar note (secondary text, the housekeeping note’s look) while the person is still in a box another device deleted; the box stays and is saved back. Goes when they leave the box. Not a warning and nothing to click | conflict, restored, undeleted |
| **kept because it changed after it was deleted** | The recycle bin row’s second line (in place of *Page · 2 days ago*, same look) for something another device deleted for good while this or another device was still changing it: the late work was put in the bin instead of being lost (S6). Restore and *Delete permanently* work as on any row; deleted for good again, it stays gone | conflict, resurrected, undeleted, purged |
| **Server** | An Openote Server: a computer an organisation or a person runs, that keeps notebooks in step for everyone who joins it | sync server, cloud |
| **Organisation** | The one kind of server for groups: teams and the people in them (a school, a business, a club). The other kind is **Personal** | school server, business server, org, tenant |
| **Team** | A group of people and notebooks on an organisation's server, with its team leads | class, space, course |
| **Layout** | The ready-made start of a new notebook or team: **Blank**, **Class** or **Project** (26 Dec 2026). A few starter sections, written once, with no link back. **Class** is the layout's name only; the group of people is still a *team*. Chosen as three `ChoiceCard`s under the name field (`ui/new_notebook_dialog.dart`, the New team window) | template, preset, scaffold |
| **Send to a team** | Putting an imported OneNote class notebook into a team. Student folders are held for the team leads until a lead has chosen who each student is (`ui/send_class_dialog.dart`) | export, migrate |
| **Team material** | A team's notebook of the team leads’ material (§7b-3) | Class material, Content library |
| **My work** | A member's own notebook in a team (§7b-3) | Student notebook |
| **Team lead**, **Member** | The two roles in a team. A server's own person is its **Admin** | teacher, student, owner (in a team) |
| **Join with a code** | Getting onto a server with the code someone gave you. The field is **Join code** (a *Code* is a box of code). Shown `482 9167`; the last digit is a check digit, never explained to people | sign up, enrol |
| **Personal** | A server that is one person's own, for their notebooks and the people they share them with | Just me, personal org |
| **Share** | Letting other people have a whole notebook, to view or to edit. Its people are **People** | invite, collaborate |
| **Can view** / **Can edit** | What someone may do with a shared notebook | read-only, viewer, editor |
| **Let in** / **Decline** | Answering someone who asked to join | approve, accept, reject |
| **Stop sharing** | Everyone but the owner loses the notebook | unshare |
| **Move to my server** | A notebook on this device, or in a cloud folder, starts syncing through one of your servers, and stays here too. With more than one, the servers are **server tiles** (an outlined rounded tile, three to a row, the server's icon over its name; the chosen one outlined in the ink hue on a faint tint; same-named servers show their address under the name; a long list scrolls). None is chosen for you and **Move** stays off until you pick | upload, migrate |
| **Set up a server** | Making a new server ready, from the app, with its **Setup code** (given once by the server) | install, configure |
| **API token** | Cloudflare's own name for what Openote needs to set a server up there, so the steps match Cloudflare's page (owner, 17 Dec 2026). Never kept on the device | access key, API key, key |
| **Servers** | The servers this device has joined, in Settings ▸ Connections | accounts, organisations |
| **Add device** | Making another device of yours one of **Your devices**, with a code typed on the new one. There is one way to do it and one window for it, wherever it is opened from | Add one of my devices, pair, link device |
| **It's mine** / **Not mine** | Answering *Is this your device?*. Only for a person's own devices | approve, trust, confirm |
| **I'm Eric** | The same question from the new device's side (*Are you Eric?*), with the person's name in the button | continue as |
| **Allow** | Letting your own device onto a server you are on. **Let in** stays for other people | approve, grant |
| **Remove device** | Signing one of your devices out of every server you share with it | revoke, unlink, unpair |
| **Hide from my other devices** | A server your other devices are not told about | private server |
| **Address name** | Set up a server on a Cloudflare account that already has Openote servers: the first part of the new server's web address (its Worker's name), suggested as the next free `openote-2`. The choice there is **Make a new server** or **Update “name”**; a second server's note says the API token reaches every server on the account, with **Use a different token** | Worker name, script name |
| **Server updates** | Where an admin sees the server's version, installs a newer one (**Check for updates**, **Update now**) and turns **Update the server automatically** on or off. It is the **Updates** part of the *Server* page, for admins only. A server on Cloudflare also has **Set up again** (Quiet), which runs Set up a server with the same account: it puts the server this app carries in place and keeps everything, and never replaces a newer server with an older one | upgrade, patch |
| **Server backups** | Where an admin keeps copies of the server and goes back to one: its nightly backups, going back in time, an archive, and copies in a folder or another place. It is the **Backups** part of the *Server* page, for admins only | snapshots, recovery |
| **You own it** / **You manage it** | What the server card in Notebook details says for the notebook's owner, or for someone who manages a notebook they do not own, in place of *Can edit* | owner access, admin |
| **Private** / **Discoverable** | Who can find a server notebook (*Who can find it* in Share): only people with its code, or everyone already on the server, who can **Join** it (or **Ask to join** when its owner lets each person in) | hidden, public, listed |
| **Add to this device** | Bring a server notebook this person can open onto this device, from the server window. Nothing comes onto a device by itself | download, sync, sync down |
| **Server page** | The server's own web page (its `/status`), opened in the browser | dashboard, portal |
| **Manage in a browser** | An admin manages the server on its own web page (`/manage`) instead of in the app. It opens no notebooks | web panel, dashboard, console |
| **Passkey** | What signs in a browser and approves big changes there, with a fingerprint, face or PIN | security key, WebAuthn, credential |
| **Your devices** | The devices that are yours, in Settings ▸ Connections (§7j-4); a server's own window says how many are in use there and opens it | sessions, logins, linked devices |
| **People** (a server) | Everyone on a server, for its admins and whoever a role lets look after people: who is waiting to be let in, the staff code, each person's roles, **Suspend** and **Resume** | users, members, directory |
| **Collection** | A named group of notebooks and teams on an organisation's server, which may hold one level of others. A role can open one | folder, category, group |
| **Activity** | The list of what was done on a server and by whom. Nobody can change it | audit log, history, events |
| **Role** | A name for what someone may do on an organisation's server (*Can*) and the collections they may open (*Opens*). Five come with a server: **Admin**, **Manager**, **Team lead**, **Member**, **Guest** | permission, policy, group, access level |
| **Suspend** / **Resume** | Stop someone using the server for now, keeping everything of theirs; and let them back | ban, disable, block |
| **Remove from this device** (a server notebook) | Takes it off this device only, once everything written here has reached the server. It stays on the server, where **Add to this device** brings it back | delete, leave |
| **Forget** (a server) | This device signs out of a server and keeps its notebooks as ordinary ones. Never deletes | remove, leave, disconnect |
| **Recovery code** | The one code that gets the owner back in after losing every device | backup code, master password |
| **Ask to join** | Sending a join request that a team lead or admin approves. Waiting for it: **Waiting for “Ms Patel”**; taking it back: **Withdraw request** | request access |
| **AI helper** | An AI tool you let read your notes. The setting is **AI access**. *MCP* only under *Advanced* | AI tool |

**Study and planner**

| Name | Means | Not |
|---|---|---|
| **Recap** | Going through flashcards that are due (the name was Study; owner 25 Dec 2026: Recall, Review, Quiz, Memorise rejected) | study |
| **Practice** | Going through flashcards without changing the schedule | |
| **Deck** | The flashcards being studied: this page, this section or the whole notebook | |
| **Review** | Checking spelling, grammar and punctuation | |
| **Due date** | The date a tagged line is due | |
| **Reminder** | A message at a time you chose | nudge |
| **Alert** | The pop-up before a calendar event | |
| **Calendar** | A calendar you subscribe to, shown read-only | timetable |
| **Event** | One item in a calendar | |
| **Deadline** | The date a section is being worked towards (was Exam date; owner 25 Dec 2026) | exam date |

**Actions**

| Word | Use it when |
|---|---|
| **New** | Making an empty thing: *New page*. Not *Create*, except on the button that confirms a new notebook |
| **Add** | Putting a thing into a list or onto another: *Add notebook*, *Add backup* |
| **Insert** | Putting something on a page |
| **Open** | Showing a thing that already exists |
| **Move to recycle bin** | A page, section, group or notebook goes to the recycle bin. The same words in menus and on buttons |
| **Delete** | Something inside a page (a box, row, card, reminder). Undo brings it back |
| **Delete permanently** | It cannot come back. Not *forever* or *for good* |
| **Delete everywhere** | It goes from every device |
| **Remove** | Taking something off a list or a thing; the thing itself survives |
| **Clear** | Emptying a value or a field: *Clear due date* |
| **Empty** | The recycle bin only |
| **Reset** | Back to the starting state. Not *Forget* |
| **Duplicate** | A second one beside the first |
| **Copy** | To the clipboard, or to another place |
| **Import** | Bringing notes in from elsewhere. Not *bring in*, *bring over* |
| **Export** | Saving a copy out |
| **Pin** / **Unpin** | Fixing a box in place |

### 11.3 Writing rules *(operative, agreed 26 November)*

1. **Plain words.** A fifteen year old understands it. Technical words only under *Advanced*.
2. **Australian English:** colour, organise, maths.
3. **Sentence case everywhere.** Names are lower case inside a sentence (*notebook*, *recycle bin*). Capitals only for the first word, brands (*Openote*, *OneNote*, *Google Drive*) and a quoted menu path.
4. **Headings in capitals are styled that way**, never typed in capitals.
5. **Buttons and menu items:** verb first, as short as stays clear, no counts, no full stop.
6. **No "…" on anything you press or type into.** A button or menu item says what it does; that it asks something next needs no mark. "…" is only for work in progress (*Saving…*).
7. **Titles:** no full stop. A question names the thing: *Delete “Chemistry” permanently?*
8. **Sentences** (body text, messages, errors) end with a full stop.
9. **Messages after an action** are past tense: *Moved “Week 3” to the recycle bin.*
10. **Errors:** what failed, what is safe, what to do. *Couldn't save this page. Your changes are still on screen. Check that the disk isn't full.* Don't start with *Openote*.
11. **No dashes joining two thoughts.** Use two sentences, and first ask whether the second is needed: drop it, or make it useful (*Saved. You can close this now.*).
12. **Tooltips:** one line, no full stop. A shortcut goes in brackets: *Bold (Ctrl+B)*.
13. **Contractions:** *can't*, *couldn't*, *isn't*.
14. **Quotes and apostrophes** are curly: “ ” ’.
15. **Speak to "you".** No *please*, *successfully* or *simply*.
16. **Names of the person's things** go in quotes: “Chemistry”.
17. **Menu paths:** *Insert ▸ Window*.
18. **Numbers** are digits, and plurals are handled in every language.
19. **Be accurate about openness.** A notebook is a folder in an open, documented format. It is not one file.
20. **Another app’s menus** are quoted in that app’s own words, for the system and language in use: *▸ “Always keep on this device”*. Where Openote doesn’t know the words, say what to do and name no menu.

Microcopy examples: empty page → "Click anywhere to start writing, or grab the pen to draw." · first launch → "Everything you make here lives on your device, in an open format you own." · sync off → "This device only. Put it in a cloud folder to use it on your other devices."

---

## 12. Do & don't (quick reference)

**Do:** let the canvas breathe · use Ink for one primary action per view · pick a button's weight by its job (§7a.2b) · give every part of a bar a colour (§3.8) · pair color with icon/text · animate with purpose · write plainly · meet AA · honor platform conventions · keep tools contextual.

**Don't:** rebuild the cluttered ribbon · use brass as a dominant color, or at all for a button · draw a part of a whole in grey · make a button a pill · rely on color alone · add gratuitous shadows/gradients · use modal dialogs where inline undo works · overstate claims · trap the user in a zoom/pan dead-end · ship an inaccessible canvas.

---

## 13. Tokens & next steps

This guide defines the *system*; realising it is now a concrete, staged plan —
**[v0.6 — the UI revamp](planning/archive/v0.6-ui-revamp.md)** — whose first two
stages produce the two artifacts this section has asked for since v0.1:

1. **`app/lib/theme/tokens.dart`** — the operative values of §4.2a, §5.1–5.3,
   §3.7 and §6 as code (type ramp, spacing, radii, icon sizes, named alphas,
   motion durations, surface roles as a `ThemeExtension`), consumed directly
   by widgets. This replaces the earlier "JSON/Style-Dictionary" ambition —
   one consumer, one language; indirection through JSON bought nothing.
2. **Component themes** filling `onoteTheme()` so no stock-Material metric or
   shape is visible anywhere (buttons, menus, dialogs, pickers, toasts,
   checkboxes, focus, hover, splash).

Known gaps, 26 November: the `info` colour is not in code (§3.5; `warning` is, since 1 Dec);
`brass-300` is not in code (§3.2); several older dialogs still set their own
button sizes with `styleFrom` (allowed for size, not colour or shape); the
translation of about 200 older English strings is the next piece of work.

Still ahead of the app, unchanged: logo & icon assets (wordmark, app icon,
custom glyphs) in SVG; a canvas interaction spec expanding §8 into a per-input
gesture map; an accessibility test plan (contrast matrix — first run 2026-08-05,
see §3.3 — keyboard map, screen-reader scripts). The **UI screenshot harness**
(`app/test/ui_screenshots_test.dart`) is the standing review instrument: any
visual change of substance regenerates its set before merging.

---

*Colors, type, and spacing here are a coherent, accessible starting system — not immutable law. Validate every contrast pairing in implementation, and let real usage on the canvas refine the details. The principles in §1, however, are the fixed points: calm, page-first, interpret-don't-interrupt, native-in-spirit, accessible-by-default.*
