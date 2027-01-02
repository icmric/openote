#!/usr/bin/env bash
# Proves an update keeps everything: builds the server from an earlier git ref (default: d39f714d, the commit
# that made the database steps one baseline; the steps before it cannot be opened by this code, so nothing earlier
# can be the starting point. Once a release exists, point this at the release's tag), fills it in, then starts this source on the same stored data and checks what is
# still there (server/packages/host-node/test/upgrade.test.ts). Temp folders only.
#
#   server/tools/upgrade-check.sh [node|cloudflare] [git-ref]
set -eu
root="$(cd "$(dirname "$0")/../.." && pwd)"
host="${1:-node}"
ref="${2:-d39f714d}"
work="$(mktemp -d)"
trap 'git -C "$root" worktree remove --force "$work/old" 2> /dev/null || true; rm -rf "$work"' EXIT
git -C "$root" worktree add --detach "$work/old" "$ref" > /dev/null
(cd "$work/old/server" && npm ci --silent && npm run build --silent)
cd "$root/server"
if [ "$host" = cloudflare ]; then
  (cd "$work/old/server" && npm run bundle --silent)
  npm run bundle --silent
  export OPENOTE_HOST=cloudflare
  export OPENOTE_OLD_BUNDLE="$work/old/app/assets/server/openote-server.js"
  export OPENOTE_NEW_BUNDLE="$root/app/assets/server/openote-server.js"
else
  (cd "$work/old/server" && npm run bundle:node --silent)
  npm run bundle:node --silent
  export OPENOTE_OLD_BUNDLE="$work/old/server/packages/host-node/dist/openote-server.mjs"
  export OPENOTE_NEW_BUNDLE="$root/server/packages/host-node/dist/openote-server.mjs"
fi
cd packages/host-node
npx vitest run test/upgrade.test.ts
