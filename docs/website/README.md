# The website's guides

The guides at openote.org/guides are written here and built into `site/guides/`. They stay off the
live site until the server release: `site/.assetsignore` lists `guides`, and nothing here deploys.

## Add a guide

1. Write `docs/website/guides/<slug>.html`. It holds only the lede and the body (see below).
2. Add it to `docs/website/guides.json`: under `pages`, and in the `pages` list of one section.
3. Pictures: see below.
4. `python tools/build_guides.py`. This writes the page, the menu on every page, the contents page,
   the search list and `sitemap-guides.xml`.
5. `cd app && flutter test test/site_guides_test.dart`. It checks the page is current and that every
   button name in bold is a word the app really shows, so a renamed button can't leave a guide behind.

### What goes in `guides.json`

| Field | What it is |
|---|---|
| `title` | The page's heading. Say what the person wants to do: "Export a page as a PDF". |
| `seo_title` | Optional. The words people type: "How to export a page as a PDF in Openote". |
| `desc` | The search result's text, 50 to 170 characters. |
| `summary` | One short line for the contents page and the search box. |
| `label` | Optional. A shorter name for the side menu. |
| `keywords` | Words people use that the page doesn't, for the search box ("undo", "trash"). |
| `meta` | Optional. One plain line under the lede: time, cost. |
| `next` | Optional. Up to three guides that usually come after. |
| `updated` | Optional. Set it to today's date when you change what the guide says. |

### Writing a fragment

- Start with `<p class="lede">`: one sentence that is the whole answer.
- Steps are `<ol class="steps"><li><b>Lead</b><p>One or two sentences.</p></li></ol>`.
- Button and screen names go in `[[double brackets]]`, exactly as the app writes them.
- Problems go in `<dl class="fixes"><dt>What the app says</dt><dd>What to do.</dd></dl>`.
- A picture is `{{img name "what it shows"}}`. Light and dark are picked up by themselves.
- Writing: short, plain, Australian English, no dashes in sentences, "device" not "computer". Say it
  once. If a sentence doesn't help someone do the thing, cut it.

### Pictures

Pictures are the app's own screenshots, light and dark, so a release can take them again.
`docs/website/pictures.json` lists each: which screenshot, where to cut, and numbered marks (the
numbers match the steps). To add one, add a case to the `dialogs` map and its key to the "guidepic"
list in `app/test/ui_screenshots_test.dart`, add it to `pictures.json`, then:

    cd app && ONOTE_SCREENSHOTS=1 flutter test test/ui_screenshots_test.dart --update-goldens --name "guidepic"
    cd .. && python tools/guide_pictures.py

The screenshots are drawn at two pixels to a CSS pixel (`guideScale` in the test, `"scale": 2` in
`pictures.json`), so they stay sharp on the page. Boxes and marks in `pictures.json` are in CSS pixels.
The PDF viewer pictures come from `test/docking_screenshots_test.dart` (`ONOTE_SCALE=2`), which needs libpdfium.so in
`<flutter>/bin/cache/artifacts/engine/linux-x64/lib/`. Copy them to `guidepic_pdf-floating_light.png` and so on.

## Making them live (with the server release)

1. Remove the `guides` line from `site/.assetsignore`, and add `sitemap-guides.xml`'s addresses to
   `site/sitemap.xml`.
2. Link Guides from the home page header and footer.
3. Merge to `master` in one change.

## Checklist: not yet tried with a real account

These are written from the app and its tests, but nobody has done them for real. They are for us, not for
visitors, so the pages say nothing about it. **The `guides` line in `site/.assetsignore` stays until every line
here is ticked.** Do the step, then delete the line.

- [ ] Cloudflare setup with your own web address (not the free `.workers.dev` one)
- [ ] Docker set up from the app, with the Cloudflare sign-in
- [ ] Google and Microsoft sign-in on a real server (only a stand-in has been tried)
- [ ] The recovery code window (Manage, Add notebook, Set up a server, Use a recovery code)
- [ ] A view link that opens in a browser without asking for a name
- [ ] Stop sharing
