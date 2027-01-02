#!/usr/bin/env bash
# The view link in a real browser (docs/server/27): opens with no name, a wrong secret and a stopped link are refused. Then /manage (docs/server/31).
#   tools/viewer-browser/run.sh <built viewer folder>
# HOST_NAME=127.0.0.1 is a server reached by a bare address, where no browser has passkeys (with PASSKEYS=none).
# With BROWSER=chrome|edge|firefox|safari only /manage, in that browser through its own driver (real.cjs), which needs `selenium-webdriver`.
# Needs the built server (cd server && npm run bundle:node), `playwright` for node, and esbuild (server/node_modules).
set -euo pipefail
viewer="${1:?usage: run.sh <built viewer folder>}"
here="$(cd "$(dirname "$0")" && pwd)"; root="$here/../.."
work="$(mktemp -d)"; port="${PORT:-8795}"; origin="http://${HOST_NAME:-localhost}:$port"
cleanup() { kill "$pid" 2> /dev/null || true; }
OPENOTE_ADDRESS="$origin" OPENOTE_PORT="$port" OPENOTE_DATA="$work" OPENOTE_PROCESSES=1 OPENOTE_WEB="$(cd "$viewer" && pwd)" \
  OPENOTE_SETUP_TOKEN=e2e-setup-token-not-secret OPENOTE_SESSION_KEY=k1:AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA \
  node "$root/server/packages/host-node/dist/openote-server.mjs" > "$work/server.log" 2>&1 &
pid=$!; trap cleanup EXIT
for _ in $(seq 1 50); do curl -fs "$origin/.well-known/openote" > /dev/null && break; sleep 0.2; done
"$root/server/node_modules/.bin/esbuild" "$here/ctl.ts" --bundle --platform=node --format=esm --outfile="$work/ctl.mjs" --log-level=error
node "$work/ctl.mjs" seed "$origin" "$work/seed.json"
cd "$work"
if [ -n "${BROWSER:-}" ]; then
  node "$work/ctl.mjs" panel "$origin" "$work/seed.json"
  node "$here/real.cjs" "$origin" "$work/seed.json"
  exit
fi
node "$here/browser.cjs" "$origin" "$work/seed.json" before
node "$work/ctl.mjs" panel "$origin" "$work/seed.json"
node "$here/panel.cjs" "$origin" "$work/seed.json"
node "$work/ctl.mjs" stop "$origin" "$work/seed.json"
node "$here/browser.cjs" "$origin" "$work/seed.json" after
[ -n "${SCREENSHOTS:-}" ] && cp "$work/viewer-opened.png" "$SCREENSHOTS" || true
