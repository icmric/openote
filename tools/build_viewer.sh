#!/usr/bin/env bash
# Builds the web viewer (docs/server/27) into a folder a server can carry:
#   tools/build_viewer.sh <output folder>
# Self-contained: the engine files are local (no CDN), and the page has no inline script, so the server's
# strict Content-Security-Policy holds. The server then serves the folder under /web/ (OPENOTE_WEB).
set -euo pipefail
out="${1:?usage: build_viewer.sh <output folder>}"
here="$(cd "$(dirname "$0")/.." && pwd)"
cd "$here/app"
flutter build web --release -t lib/main_viewer.dart --base-href /web/ --no-web-resources-cdn --output "$out"
cp web_viewer/index.html "$out/index.html"
cp web_viewer/boot.js "$out/boot.js"
# Not used without cross-origin isolation (which the server does not ask for), and the largest files.
rm -rf "$out/canvaskit/skwasm"* "$out/canvaskit/wimp"* "$out/canvaskit/experimental_webparagraph"
# **Nothing is fetched from outside.** The engine looks for a font for a character the app's own fonts lack
# (a symbol, a rare script) at fontFallbackBaseUrl, by default fonts.gstatic.com. It is pointed at the
# server's own /web/fonts/ instead, and the few fonts it most needs are put there, each checked against the
# hash listed in tools/viewer-fonts.txt (Roboto and Noto, SIL Open Font License). Any other font is simply
# missing there (a box instead of the character), never fetched elsewhere. Chinese (simplified, traditional,
# Hong Kong), Japanese and Korean come as about 100 small slices each (about 12 MB in all); a visitor's browser
# fetches only the slices its text needs.
while read -r sum path; do
  [ -n "$sum" ] || continue
  mkdir -p "$out/fonts/$(dirname "$path")"
  curl -fsS --retry 3 -o "$out/fonts/$path" "https://fonts.gstatic.com/s/$path"
  echo "$sum  $out/fonts/$path" | sha256sum -c --quiet - || { echo "font $path is not the one listed"; exit 1; }
done < "$here/tools/viewer-fonts.txt"
python3 - "$out/flutter_bootstrap.js" <<'PY'
import sys
p = sys.argv[1]
s = open(p).read()
needle = "_flutter.loader.load({"
assert s.count(needle) == 1
open(p, "w").write(s.replace(needle, needle + "\n  config: {fontFallbackBaseUrl: \"/web/fonts/\"},"))
PY
du -sh "$out"
