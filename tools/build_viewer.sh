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
du -sh "$out"
