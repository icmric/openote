"""Make the README's and the site's pictures from the screenshot set.

The screenshots are drawn by app/test/site_screenshots_test.dart at twice
1440 x 900 (see docs/planning/screenshots.md). This shrinks them and writes:

  docs/images/<name>-<light|dark>.png   for the README, at 1x
  site/img/<name>-<light|dark>.webp     for openote.org, at 1.5x

Needs Pillow with WebP support. From the repository root:

  python tools/site_images.py <folder of screenshots>
"""
import os
import sys

from PIL import Image

README = ['01-hero', '02-earlier-versions', '03-maths', '04-code', '06-flashcards',
          '07-board-planner',
          '09-onenote-import']
SITE = ['01-hero', '02-earlier-versions', '03-maths', '04-code', '06-flashcards',
        '07-board-planner', '08-pen', '09-onenote-import']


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
            if name in README:
                out = os.path.join(docs, f'{name}-{mode}.png')
                small = shrink(img, 0.5)
                # 256 colours: screenshots are flat colour and anti-aliased
                # text, and this is what keeps each under about 300 KB.
                small.quantize(256, method=Image.Quantize.MEDIANCUT,
                               dither=Image.Dither.NONE).save(out, optimize=True)
                print(f'{out}: {small.size}, {os.path.getsize(out) // 1024} KB')
            if name in SITE:
                out = os.path.join(site, f'{name}-{mode}.webp')
                mid = shrink(img, 0.75)
                mid.save(out, quality=82, method=6)
                print(f'{out}: {mid.size}, {os.path.getsize(out) // 1024} KB')


if __name__ == '__main__':
    main(sys.argv[1])
