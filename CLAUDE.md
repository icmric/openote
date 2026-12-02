# Openote: rules every session follows

Read this first. The details live in the files named; this is the part that must not drift.

## Design (the owner has had to correct drift here more than once)

Before touching any UI, read `docs/05-style-guide.md` §3.9 (where each colour is used), §7a.2b (button weights) and §11 (names, the word list and the writing rules). In short:

- **Four button weights, one hue.** Primary (filled ink, one per view), Secondary (`FilledButton.tonal`, an ink tint), Standard (`OutlinedButton`), Quiet (`TextButton`). Red only for loss. **Brass is never a button.** Rounded rectangles, never pills (pills are chips).
- **No grey for a real part of a whole** in a bar or chart. Grey is the track, or disabled.
- **Colour comes from tokens** (`OnoteColors`, `context.surfaces`, `sectionColorIn`), never `Brightness.dark` branches or `Color(0x…)` in `lib/ui`.
- **Anything clickable shows the click cursor** (`IconTap`, `ClickCursor`, `mouseCursor:`).
- **Every name comes from the word list (§11.2).** One word where possible; button labels as short as clear ("Remove from this device" stays long because "Remove" alone reads as delete). Short tooltips for how-to; permanent text only for warnings and state.
- **Writing (§11.3):** Australian English; no "…" on buttons, menus or fields (only for work in progress); two sentences rather than a dash; a notebook is a folder, not one file.
- **Every user-visible string is in all seven languages** (en de es fr it pt zh) in the same change. Nothing is tied to English. "device", not "computer". No numbers or counts on buttons. No phone-version mention in user-facing text.
- **If a screen needs a look the guide does not have, add it to the guide first.** Do not override a button's colour or shape in place.

Guard tests that fail the build: `button_style_rules_test`, `theme_hardcoding_ratchet_test`, `click_cursor_source_test`, `click_cursor_test`, `english_text_ratchet_test`, `test_hygiene_guard_test`, `source_hygiene_test`. Run them after any UI change. `ONOTE_SCREENSHOTS=1 flutter test test/ui_screenshots_test.dart --update-goldens` renders the real dialogs to `app/test/goldens/`: look at the result before saying a visual change is done.

**Keep the design board and the guide in step with the app in the same piece of work.** The board is the Claude Design artifact "Openote design board"; the code is the reference, not the board.

## Safety and process

- Never create a PR against main. Push only when asked. Don't do anything risky with commands.
- Never kill `openote.exe`. Never touch the `onote_core.dll` files.
- Tests only on copies of notebooks, never real ones. Tests must not scan real cloud folders.
- Fail safe: if it doesn't know something, it must not guess. Content in cards must never be lost.
- No duplicate implementations; use the existing helper.
- Ask the owner only about things not yet discussed and not small.
- Write scripts with the Write tool, not heredocs, when they contain backslashes or nested quotes.
