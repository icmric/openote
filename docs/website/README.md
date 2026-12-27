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

## Making them live (with the server release)

1. Remove the `guides` line from `site/.assetsignore`, and add `sitemap-guides.xml`'s addresses to
   `site/sitemap.xml`.
2. Link Guides from the home page header and footer.
3. Merge to `master` in one change.

## Steps nobody has tried yet

Put `{{untried "what"}}` after a step or section that has never been done with a real account. It shows as a
plain note, "Not tried yet with a real account". Do the step for real, then delete the line. Before the guides
go live, `grep -rn untried docs/website/guides` should find nothing.
