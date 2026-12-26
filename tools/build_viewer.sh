#!/usr/bin/env bash
# Builds the web viewer (docs/server/27) into a folder a server can carry:
#   tools/build_viewer.sh <output folder>
# Self-contained: the engine files are local (no CDN), and the page has no inline script, so the server's
# strict Content-Security-Policy holds. The server then serves the folder under /web/ (OPENOTE_WEB).
set -euo pipefail
out="${1:?usage: build_viewer.sh <output folder>}"
here="$(cd "$(dirname "$0")/.." && pwd)"
cd "$here/app"
# Git Bash on Windows would turn /web/ into a Windows path; this keeps that one argument as written.
MSYS2_ARG_CONV_EXCL='--base-href=' flutter build web --release -t lib/main_viewer.dart --base-href=/web/ --no-web-resources-cdn --output "$out"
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
# OPENOTE_FONT_CACHE (optional): a folder that keeps the checked fonts between builds, so a second build downloads none.
cache="${OPENOTE_FONT_CACHE:-}"
while read -r sum path; do
  [ -n "$sum" ] || continue
  mkdir -p "$out/fonts/$(dirname "$path")"
  if [ -n "$cache" ] && [ -f "$cache/$path" ] && echo "$sum  $cache/$path" | sha256sum -c --quiet - 2>/dev/null; then
    cp "$cache/$path" "$out/fonts/$path"
    continue
  fi
  curl -fsS --retry 3 -o "$out/fonts/$path" "https://fonts.gstatic.com/s/$path"
  echo "$sum  $out/fonts/$path" | sha256sum -c --quiet - || { echo "font $path is not the one listed"; exit 1; }
  if [ -n "$cache" ]; then mkdir -p "$cache/$(dirname "$path")"; cp "$out/fonts/$path" "$cache/$path"; fi
done < "$here/tools/viewer-fonts.txt"
# Point the engine at the server's own fonts (one place to put it; sed, so no Python is needed).
boot="$out/flutter_bootstrap.js"
[ "$(grep -c '_flutter.loader.load({' "$boot")" = 1 ] || { echo "flutter_bootstrap.js changed shape"; exit 1; }
sed -i 's|_flutter.loader.load({|_flutter.loader.load({\n  config: {fontFallbackBaseUrl: "/web/fonts/"},|' "$boot"
du -sh "$out"
