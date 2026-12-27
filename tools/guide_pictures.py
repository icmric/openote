"""Make the guides' pictures from the app's own screenshots.

  1. Render the screenshots (they land in app/test/goldens/, which git ignores):
       cd app
       ONOTE_SCREENSHOTS=1 flutter test test/ui_screenshots_test.dart --update-goldens --name "guidepic"
     Each guide picture is a dialog or screen drawn in light and in dark by the
     "guidepic" tests in test/ui_screenshots_test.dart.
  2. python tools/guide_pictures.py

docs/website/pictures.json lists the pictures: the screenshot to take it from,
where to cut ("auto" cuts the dialog out along its own edges), and any numbered
marks to draw on it. A mark's numbers match the numbered steps beside the
picture. Output: site/guides/img/<name>-light.webp and -dark.webp. Pictures
are drawn in the app's own ink colour so they match the app and the site.

Needs Pillow with WebP.
"""
import json
import pathlib
import sys

from PIL import Image, ImageDraw, ImageFont

ROOT = pathlib.Path(__file__).resolve().parent.parent
GOLD = ROOT / 'app' / 'test' / 'goldens'
OUT = ROOT / 'site' / 'guides' / 'img'
SPEC = json.loads((ROOT / 'docs' / 'website' / 'pictures.json').read_text())
# The screenshots are drawn at this many pixels to a CSS pixel; boxes and marks in the spec are in CSS pixels.
S = SPEC.get('scale', 1)
FONT = ROOT / 'app' / 'assets' / 'fonts' / 'inter' / 'Inter-Bold.ttf'
INK = {'light': (91, 91, 230), 'dark': (123, 127, 238)}
ON_INK = {'light': (255, 255, 255), 'dark': (23, 22, 28)}


def auto_box(im):
    """The dialog's own edges: the white area around the middle of the screenshot."""
    w, h = im.size
    px = im.load()
    cx, cy = w // 2, h // 2
    same = lambda x, y: min(px[x, y][:3]) >= 253

    def edge(start, step, limit, at):
        i, run, last = start, 0, start
        while 0 <= i < limit:
            if same(*at(i)):
                last, run = i, 0
            else:
                run += 1
                if run > 24 * S:
                    break
            i += step
        return last
    ls, rs = [], []
    for yy in range(max(cy - 260 * S, 0), min(cy + 260 * S, h), 3 * S):
        sx = next((x for x in range(cx, cx + 200 * S) if same(x, yy)), None)
        if sx is None:
            continue
        ls.append(edge(sx, -1, w, lambda i: (i, yy)))
        rs.append(edge(sx, 1, w, lambda i: (i, yy)))
    left, right = min(ls), max(rs)
    ts, bs = [], []
    for xx in (left + 8 * S, right - 8 * S, left + 20 * S, right - 20 * S):
        sy = next((y for y in range(cy, cy + 200 * S) if same(xx, y)), cy)
        ts.append(edge(sy, -1, h, lambda i: (xx, i)))
        bs.append(edge(sy, 1, h, lambda i: (xx, i)))
    return (left, min(ts), right + 1, max(bs) + 1)


def mark(im, n, x, y, mode):
    """A numbered dot, in ink, with a halo so it reads on any picture."""
    d = ImageDraw.Draw(im, 'RGBA')
    r = 13 * S
    d.ellipse((x - r - 3, y - r - 3, x + r + 3, y + r + 3), fill=(255, 255, 255, 235) if mode == 'light' else (30, 29, 36, 235))
    d.ellipse((x - r, y - r, x + r, y + r), fill=INK[mode] + (255,))
    f = ImageFont.truetype(str(FONT), 15 * S)
    t = str(n)
    box = d.textbbox((0, 0), t, font=f)
    d.text((x - (box[2] + box[0]) / 2, y - (box[3] + box[1]) / 2), t, font=f, fill=ON_INK[mode] + (255,))


def make(p, mode, box):
    im = Image.open(GOLD / f'guidepic_{p["golden"]}_{mode}.png').convert('RGB')
    box = box or (tuple(v * S for v in p['box']) if p.get('box') != 'auto' else auto_box(im))
    c = im.crop(box).convert('RGBA')
    r = p.get('round', 12) * S
    if r:
        m = Image.new('L', (c.width * 4, c.height * 4), 0)
        ImageDraw.Draw(m).rounded_rectangle((0, 0, c.width * 4 - 1, c.height * 4 - 1), r * 4, fill=255)
        c.putalpha(m.resize(c.size, Image.LANCZOS))
    for k in p.get('marks', []):
        mark(c, k['n'], k['x'] * S, k['y'] * S, mode)
    return c, box


def main():
    only = set(sys.argv[1:])
    for p in SPEC['pictures']:
        if only and p['name'] not in only:
            continue
        box = None
        for mode in ('light', 'dark'):
            if not (GOLD / f'guidepic_{p["golden"]}_{mode}.png').exists():
                raise SystemExit(f'render the screenshots first: {p["golden"]} ({mode}) is missing')
            c, box = make(p, mode, box)
            c.save(OUT / f'{p["name"]}-{mode}.webp', 'WEBP', quality=88)
        print(p['name'], c.size)


if __name__ == '__main__':
    main()
