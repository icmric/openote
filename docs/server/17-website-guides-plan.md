# 17. Website guides for servers, sync and sharing (plan 15, Part D)

Eric, 4 Dec: *"We also need clear instructions and documentation on the website about all of this
to help guide people through it (and also improve our SEO) … this must not be pushed to prod until
the actual server is pushed to prod … Nothing too crazy fancy, short clear simple instructions."*

## 1. Rules

- **Not live before the server.** `site.yml` deploys openote.org on every push to `master` that
  touches `site/**`. The guides are written on this branch and reach `master` only with the server
  release. Nothing in this plan runs a deploy, and the guides are not linked from the live home
  page until then. As a second lock, `site/.assetsignore` lists `guides`, so even a merge to
  `master` does not upload them; the server release removes that line.
- **Same site, same way.** Static HTML in `site/`, no build step, no third-party requests (no
  fonts, analytics or CDN), light and dark from `prefers-color-scheme`, the home page's tokens.
  Guides share one small stylesheet, `site/guides/guides.css`, rather than copying it into every
  page (still from this site, so the no-third-party rule holds).
- **Short and plain.** Each guide does one job: a one-line answer at the top, then numbered steps
  of one or two sentences each, one picture per step that needs one, and a short *If something
  goes wrong* list. Writing follows the style guide §11.3 (Australian English, no dashes in
  sentences, "device" not "computer", no phone mentions). Button and screen names are the app's
  own words from the word list (§11.2), in bold, exactly as on screen.
- **Pictures from the real app.** Taken by `site_screenshots_test.dart` and `tools/site_images.py`
  (light and dark WebP, with width and height set), never drawn by hand, so a release can take them
  again. Error texts in the guides are copied from `app_en.arb`, so a guide never says something
  the app does not.

## 2. Pages

| Path | Title (what people search for) | What it says |
|---|---|---|
| `/guides/` | Openote guides | One line per guide, grouped: *Sync and share*, *Running a server* |
| `/guides/sync` | Sync your notes between your devices, free | Why a "Just me" server; the three steps (set up on Cloudflare, Move to my server, Add a device); how to tell it is working (the green dot, *Connected to …*) |
| `/guides/cloudflare` | Set up a free Openote server on Cloudflare | Make a Cloudflare account (no card needed); **Set up a server** ▸ **Cloudflare**; **Open Cloudflare** and the two permissions; paste the key; what each setup step does; the recovery code; what free means (daily limits pause, never bill); every error the dialog can show, with what to do |
| `/guides/add-a-device` | Use Openote on another device | **Settings** ▸ **Servers** ▸ **Add a device**, the 15-minute code, **Join with a code** on the new device |
| `/guides/share` | Share a notebook to view or edit | **Share**, **Can view** / **Can edit**, sending the code, **Let in** / **Decline**, the switch to let anyone with the code in, **Stop sharing** |
| `/guides/join` | Open a notebook someone shared with you | Get Openote, **Join with a code**, waiting to be let in, where the notebook appears |
| `/guides/recovery-code` | Lost every device: get back into your server | What the recovery code is, the server's recover page, what it can and cannot do |
| `/guides/admins` | Run a server with other admins | Add an admin, agree to a new admin's big changes, Trust, Suspend, the activity log (school and business servers) |
| `/guides/docker` | Set up an Openote server on your own device with Docker | The in-app way (24): Docker, token, address, keeping it running, updating |
| `/guides/docker-server` | Run Openote on a Linux server with Docker Compose | Compose on a machine you look after, finished with *Finish a server* in the app; backups by command |
| `/guides/forget-or-remove` | Stop using a server | **Forget** keeps your notebooks as ordinary ones; taking a server down is a step in the Cloudflare dashboard, said in words |
| `/guides/privacy-and-cost` | Is it free, and who can see my notes? | Free plan only, no card; whoever runs the server can read what is on it, like any shared drive (end-to-end encryption comes later, said only once it is planned with a date); Openote has no central server and sees nothing |

Later, with their features: a school server guide (with the class sidebar design round), a
Docker guide (with the Docker work). Not now: guides for features already shipped (OneNote
import, flashcards). They would help search too, but they are not "all of this" and can be a
separate, earlier piece of work if Eric wants it.

## 3. How a guide page looks

The home page's header shrinks to a bar: the mark and *Openote* (links home), *Guides*, and
**Download** (the home page's filled button). Then a 760 px column:

1. `h1` the title; one line under it, the answer in a sentence (*You need a free Cloudflare
   account and about five minutes.*).
2. *Before you start*: at most three bullets.
3. Numbered steps. Each is a bold lead (*Open Set up a server*) and one or two sentences, with
   the picture under it at most 640 px wide, rounded 8 px, bordered like the home page's
   screenshots.
4. *If something goes wrong*: each problem as the app words it, and the fix in one sentence.
5. *Next*: links to the one or two guides that usually come after.

The footer is the home page's, plus *Guides*.

The look goes on the design board as one artboard (a guide page in light and dark at desktop and
phone width) before it is built, per the CLAUDE.md rule, and gets a short section in the style
guide (*The website's guides*).

## 4. Search (SEO), kept simple

- One clear job per page, said in the `title`, the `h1`, the `meta description` and the first
  sentence, in the words people type (*sync notes between devices*, *self-hosted*, *free*,
  *OneNote alternative* where true).
- `link rel=canonical`, Open Graph tags as on the home page, every guide in `sitemap.xml`.
- Structured data: `BreadcrumbList` and `TechArticle` in JSON-LD. Not `HowTo` (Google stopped
  showing it in 2023) and not `FAQPage` (shown only for government and health sites now).
- Fast: no script, pictures lazy-loaded below the first one, sizes set so nothing jumps.
- Links in: the home page gains a short *Sync and share* section and a *Guides* footer link,
  both added in the same release as the server.

## 5. Checks

- A test that every guide has a title, description, canonical, one `h1`, alt text on every
  picture, sizes on every picture, no third-party URL, and appears in the sitemap.
- A test that every bold button name in a guide exists in `app_en.arb` (catches a renamed button).
- The existing site XSS test still passes. Pages checked at phone width with Playwright before
  release.

## 6. Order

1. This plan; the board artboard and the style guide section.
2. `guides.css`, the index and `/guides/cloudflare` first (the one Eric's first test needed),
   then `/guides/sync`, then the rest.
3. Screenshots from the real app for each step.
4. The checks in §5.
5. With the server release: remove `guides` from `site/.assetsignore`; add the home page
   section, footer link and sitemap entries, merged to `master` together.

## 7. Decided

1. English first (Eric, 4 Dec). The other six languages can follow at `/de/guides/…` and so on.
