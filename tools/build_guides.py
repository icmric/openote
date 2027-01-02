"""Build the website's guides (openote.org/guides) from their sources.

Sources live in docs/website/:  guides.json (the list of guides, their
sections and wording for search engines) and guides/<slug>.html (one small
fragment each: the lede and the body). This writes, into site/guides/:

  <slug>.html         every guide, with the header, side menu, links and footer
  index.html          the list of guides, from the sections in guides.json
  search.json         what the search box looks through
  sitemap-guides.xml  the guides' addresses, for the release that makes them live

Nothing here uploads anything. site/.assetsignore keeps site/guides off
openote.org until the server release (docs/website/README.md).

  python tools/build_guides.py           write the files
  python tools/build_guides.py --check   exit 1 if a file is out of date (CI)

Needs Pillow only to read a picture's size.
"""
import html
import json
import pathlib
import re
import sys

from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parent.parent
DOCS = ROOT / 'docs' / 'website'
SITE = ROOT / 'site' / 'guides'
ORIGIN = 'https://openote.org'

PIC_SCALE = json.loads((DOCS / 'pictures.json').read_text(encoding='utf-8')).get('scale', 1)
MANIFEST = json.loads((DOCS / 'guides.json').read_text(encoding='utf-8'))
PAGES = MANIFEST['pages']
SECTIONS = MANIFEST['sections']
ORDER = [s for sec in SECTIONS for s in sec['pages']]
SECTION_OF = {s: sec for sec in SECTIONS for s in sec['pages']}

# The mark, as the home page carries it (one icon, no extra request).
HOME = (ROOT / 'site' / 'index.html').read_text(encoding='utf-8')
ICON = re.search(r'<link rel="icon"[^>]*href="(data:image/png;base64,[^"]+)"', HOME)[1]

esc = html.escape


def img(m):
    name, alt = m[1], m[2]
    light = SITE / 'img' / f'{name}-light.webp'
    dark = SITE / 'img' / f'{name}-dark.webp'
    if not light.exists():
        raise SystemExit(f'missing picture {light}')
    w, h = Image.open(light).size
    w, h = round(w / PIC_SCALE), round(h / PIC_SCALE)
    src = f'/guides/img/{name}-light.webp'
    tag = f'<img class="shot" src="{src}" width="{w}" height="{h}" loading="lazy" decoding="async" alt="{esc(alt)}">'
    if dark.exists():
        tag = (f'<picture><source media="(prefers-color-scheme: dark)" srcset="/guides/img/{name}-dark.webp">'
               f'{tag}</picture>')
    return f'<figure>{tag}</figure>'


def expand(body):
    body = re.sub(r'\{\{img ([a-z0-9-]+) "([^"]*)"\}\}', img, body)
    body = re.sub(r'\[\[([^\]]+)\]\]', lambda m: f'<span class="ui">{m[1]}</span>', body)
    return body


def link(slug, text=None):
    p = PAGES[slug]
    return f'<a href="/guides/{slug}">{esc(text or p["title"])}</a>'


def menu(current):
    out = []
    for sec in SECTIONS:
        tag = ' <span class="tag">Preview</span>' if sec.get('preview') else ''
        out.append(f'<p class="side-h">{esc(sec["title"])}{tag}</p><ul>')
        for s in sec['pages']:
            p = PAGES[s]
            label = esc(p.get('label') or p['title'])
            cur = ' aria-current="page"' if s == current else ''
            out.append(f'<li><a href="/guides/{s}"{cur}>{label}</a></li>')
        out.append('</ul>')
    return '\n'.join(out)


def head(title, desc, slug, ld):
    url = f'{ORIGIN}/guides/{slug}'.rstrip('/')
    if slug == '':
        url = f'{ORIGIN}/guides/'
    return f'''<!doctype html>
<html lang="en-AU">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{esc(title)}</title>
<meta name="description" content="{esc(desc)}">
<link rel="canonical" href="{url}">
<link rel="icon" type="image/png" sizes="32x32" href="{ICON}">
<link rel="apple-touch-icon" href="/apple-touch-icon.png">
<meta name="color-scheme" content="light dark">
<meta property="og:site_name" content="Openote">
<meta property="og:title" content="{esc(title)}">
<meta property="og:description" content="{esc(desc)}">
<meta property="og:type" content="article">
<meta property="og:url" content="{url}">
<meta property="og:image" content="{ORIGIN}/og.png">
<meta name="twitter:card" content="summary_large_image">
<link rel="stylesheet" href="/guides/guides.css">
<script src="/guides/search.js" defer></script>
<script type="application/ld+json">{json.dumps(ld, ensure_ascii=False)}</script>
</head>
'''


BAR = f'''<body>
<a class="skip" href="#top">Skip to the guide</a>
<header class="bar"><div class="in">
  <a class="home" href="/"><img src="{ICON}" width="28" height="28" alt="">Openote</a>
  <a class="here" href="/guides/">Guides</a>
  <form class="find" role="search" action="/guides/" onsubmit="return false">
    <input type="search" id="gs" placeholder="Search guides" aria-label="Search the guides" autocomplete="off">
    <ul id="gr" hidden></ul>
  </form>
  <a class="btn" href="/#download">Download</a>
</div></header>
'''

FOOT = '''<footer><div class="in">
  <a href="/">Openote</a>
  <a href="/guides/">Guides</a>
  <a href="https://github.com/icmric/openote">Source on GitHub</a>
  <a href="https://github.com/icmric/openote/issues">Report a problem</a>
  <a href="/privacy">Privacy</a>
</div></footer>
</body>
</html>
'''


def shell(current, inner):
    nav = menu(current)
    return f'''{BAR}<div class="layout">
<nav class="side" aria-label="Guides">
{nav}
</nav>
<main id="top">
<details class="mobile-menu"><summary>All guides</summary>
{nav}
</details>
{inner}
</main>
</div>
{FOOT}'''


def page(slug):
    p = PAGES[slug]
    sec = SECTION_OF[slug]
    frag = (DOCS / 'guides' / f'{slug}.html').read_text(encoding='utf-8')
    frag = expand(frag)
    title = p.get('seo_title') or p['title']
    full_title = title if 'Openote' in title else f'{title} · Openote'
    meta = f'<p class="meta">{esc(p["meta"])}</p>\n' if p.get('meta') else ''
    # The lede comes first in the fragment; the meta line goes under it.
    m = re.match(r'(<p class="lede">.*?</p>\n)(.*)', frag, re.S)
    lede, rest = (m[1], m[2]) if m else ('', frag)
    related = ''
    if p.get('next'):
        items = ''.join(f'<li>{link(s)}</li>' for s in p['next'])
        related = f'<aside class="related"><h2>Next</h2><ul>{items}</ul></aside>\n'
    i = ORDER.index(slug)
    prev = ORDER[i - 1] if i > 0 else None
    nxt = ORDER[i + 1] if i + 1 < len(ORDER) else None
    pn = '<nav class="pn" aria-label="Neighbouring guides">'
    pn += f'<a class="prev" href="/guides/{prev}"><small>Before</small>{esc(PAGES[prev]["title"])}</a>' if prev else '<span></span>'
    pn += f'<a class="next" href="/guides/{nxt}"><small>After</small>{esc(PAGES[nxt]["title"])}</a>' if nxt else '<span></span>'
    pn += '</nav>\n'
    updated = p.get('updated') or MANIFEST['updated']
    help_ = (f'<p class="help">Something wrong or missing? <a href="https://github.com/icmric/openote/issues">Tell us</a>. '
             f'Last checked {esc(updated)}.</p>\n')
    inner = (f'<article>\n<p class="crumbs"><a href="/guides/">Guides</a> › {esc(sec["title"])}</p>\n'
             f'<h1>{esc(p["title"])}</h1>\n{lede}{meta}{rest}{related}{help_}</article>\n{pn}')
    ld = [
        {'@context': 'https://schema.org', '@type': 'BreadcrumbList', 'itemListElement': [
            {'@type': 'ListItem', 'position': 1, 'name': 'Openote', 'item': ORIGIN + '/'},
            {'@type': 'ListItem', 'position': 2, 'name': 'Guides', 'item': ORIGIN + '/guides/'},
            {'@type': 'ListItem', 'position': 3, 'name': p['title'], 'item': f'{ORIGIN}/guides/{slug}'}]},
        {'@context': 'https://schema.org', '@type': 'TechArticle', 'headline': p['title'],
         'description': p['desc'], 'inLanguage': 'en-AU', 'url': f'{ORIGIN}/guides/{slug}',
         'dateModified': updated,
         'about': {'@type': 'SoftwareApplication', 'name': 'Openote',
                   'operatingSystem': 'Windows, macOS, Linux', 'applicationCategory': 'EducationalApplication'}},
    ]
    return head(full_title, p['desc'], slug, ld) + shell(slug, inner)


def index():
    out = ['<article>\n<h1>Openote guides</h1>\n<p class="lede">Short steps for the things people get stuck on.</p>\n']
    for sec in SECTIONS:
        tag = ' <span class="tag">Preview</span>' if sec.get('preview') else ''
        out.append(f'<h2>{esc(sec["title"])}{tag}</h2>\n')
        if sec.get('blurb'):
            out.append(f'<p class="sec-blurb">{esc(sec["blurb"])}</p>\n')
        out.append('<ul class="toc">\n')
        for s in sec['pages']:
            p = PAGES[s]
            out.append(f'<li><a href="/guides/{s}"><b>{esc(p["title"])}</b><span>{esc(p.get("summary") or p["desc"])}</span></a></li>\n')
        out.append('</ul>\n')
    out.append('<p class="help">Can’t find what you need? Use the search above, or <a href="https://github.com/icmric/openote/issues">tell us</a> what’s missing.</p>\n</article>\n')
    desc = MANIFEST['index_desc']
    ld = [{'@context': 'https://schema.org', '@type': 'CollectionPage', 'name': 'Openote guides',
           'url': ORIGIN + '/guides/', 'description': desc, 'inLanguage': 'en-AU',
           'hasPart': [{'@type': 'TechArticle', 'headline': PAGES[s]['title'], 'url': f'{ORIGIN}/guides/{s}'} for s in ORDER]}]
    return head('Openote guides: how to do things in Openote', desc, '', ld) + shell(None, ''.join(out))


def search():
    rows = []
    for s in ORDER:
        p = PAGES[s]
        rows.append({'u': f'/guides/{s}', 't': p['title'], 's': p.get('summary') or p['desc'],
                     'k': ' '.join([p.get('label', ''), p.get('keywords', ''), SECTION_OF[s]['title']]).strip()})
    return json.dumps(rows, ensure_ascii=False, separators=(',', ':'))


def sitemap():
    urls = [ORIGIN + '/guides/'] + [f'{ORIGIN}/guides/{s}' for s in ORDER]
    body = ''.join(f'  <url><loc>{u}</loc><lastmod>{PAGES[u.rsplit("/", 1)[1]].get("updated", MANIFEST["updated"]) if u != ORIGIN + "/guides/" else MANIFEST["updated"]}</lastmod></url>\n' for u in urls)
    return f'<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n{body}</urlset>\n'


def outputs():
    files = {'index.html': index(), 'search.json': search(), 'sitemap-guides.xml': sitemap()}
    for s in ORDER:
        files[f'{s}.html'] = page(s)
    return files


def main():
    for s in PAGES:
        if s not in ORDER:
            raise SystemExit(f'{s} is in guides.json but in no section')
        if not (DOCS / 'guides' / f'{s}.html').exists():
            raise SystemExit(f'no source for {s}')
    for f in (DOCS / 'guides').glob('*.html'):
        if f.stem not in PAGES:
            raise SystemExit(f'{f.name} is not in guides.json')
    files = outputs()
    if '--check' in sys.argv:
        stale = [n for n, t in files.items() if not (SITE / n).exists() or (SITE / n).read_text(encoding='utf-8') != t]
        extra = [f.name for f in SITE.glob('*.html') if f.name not in files]
        if stale or extra:
            print('Out of date, run python tools/build_guides.py:', ', '.join(stale + extra))
            sys.exit(1)
        return
    for n, t in files.items():
        (SITE / n).write_text(t, encoding='utf-8')
    for f in SITE.glob('*.html'):
        if f.name not in files:
            f.unlink()
    print(f'{len(ORDER)} guides written')


if __name__ == '__main__':
    main()
