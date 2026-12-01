"""Make the README's and the site's pictures from the screenshot set.

The screenshots are drawn by app/test/site_screenshots_test.dart at twice
1440 x 900 (see docs/planning/screenshots.md). This crops a few to the part
that matters, shrinks them and writes:

  docs/images/<name>-<light|dark>.png   for the README, at 1x
  site/img/<name>-<light|dark>.webp     for openote.org, at 1.5x

and prints each site picture's size at 1x, which is what its width and
height attributes in site/index.html should say.

Needs Pillow with WebP support. From the repository root:

  python tools/site_images.py <folder of screenshots>
"""
import os
import sys

from PIL import Image, ImageDraw

README = ['01-hero', '02-earlier-versions', '03-maths', '04-code', '06-flashcards',
          '07-board-planner', '09-onenote-import']
SITE = ['01-hero', '02-earlier-versions', '03-maths', '04-code', '06-flashcards',
        '07-board-planner', '09-onenote-import']

# (left, top, right, bottom) in the full-size picture. The page crops lose the
# rule under the page title; the two full-window shots keep only the part they
# are for, so it can be read at the width of a web page; the two dialogs are
# cut out along their own edges, without the dimmed app around them.
CROP = {
    '02-earlier-versions': (32, 32, 2036, 1592),
    '09-onenote-import': (32, 32, 1048, 1098),
    '03-maths': (0, 40, 2080, 1248),
    '04-code': (0, 40, 2120, 1010),
    '06-flashcards': (1512, 727, 2880, 1750),
    '07-board-planner': (650, 202, 2880, 1138),
}

# The dialogs' corner radius in the full-size picture. Outside it is made
# clear, so no dimmed corner shows wherever the picture is put.
ROUND = {'02-earlier-versions': 24, '09-onenote-import': 24}


def round_corners(img, r):
    big = 4
    mask = Image.new('L', (img.width * big, img.height * big), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        (0, 0, img.width * big - 1, img.height * big - 1), r * big, fill=255)
    img = img.convert('RGBA')
    img.putalpha(mask.resize(img.size, Image.LANCZOS))
    return img


def shrink(img, scale):
    w, h = img.size
    return img.resize((round(w * scale), round(h * scale)), Image.LANCZOS)


def main(src):
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    docs = os.path.join(root, 'docs', 'images')
    site = os.path.join(root, 'site', 'img')
    os.makedirs(docs, exist_ok=True)
    os.makedirs(site, exist_ok=True)
    for name in sorted(set(README) | set(SITE)):
        for mode in ('light', 'dark'):
            img = Image.open(os.path.join(src, f'{name}-{mode}.png')).convert('RGB')
            if name in CROP:
                img = img.crop(CROP[name])
            if name in ROUND:
                img = round_corners(img, ROUND[name])
            if name in README:
                out = os.path.join(docs, f'{name}-{mode}.png')
                small = shrink(img, 0.5)
                # 256 colours: screenshots are flat colour and anti-aliased
                # text, and this is what keeps each under about 300 KB.
                if small.mode == 'RGBA':
                    # Pillow's only quantiser for clear corners loses faint
                    # colours, so a cut-out window keeps every colour.
                    small.save(out, optimize=True)
                else:
                    small.quantize(256, method=Image.Quantize.MEDIANCUT,
                                   dither=Image.Dither.NONE).save(out, optimize=True)
                print(f'{out}: {os.path.getsize(out) // 1024} KB')
            if name in SITE:
                out = os.path.join(site, f'{name}-{mode}.webp')
                shrink(img, 0.75).save(out, quality=82, method=6)
                w, h = img.size
                print(f'{out}: {os.path.getsize(out) // 1024} KB, '
                      f'width="{round(w / 2)}" height="{round(h / 2)}"')


if __name__ == '__main__':
    main(sys.argv[1])
