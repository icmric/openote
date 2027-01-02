#!/usr/bin/env bash
# Makes a full, made-up organisation in a new temporary folder and leaves the server running on it.
#   server/tools/load/start.sh <folder> [people] [log entries] [edits in the biggest notebook]
set -eu
here="$(cd "$(dirname "$0")" && pwd)"; work="$1"; shift
[ -e "$work" ] && { echo "$work exists already"; exit 1; }
mkdir -p "$work/data"; touch "$work/data/seedable"; cd "$here/../.."
npm run bundle:node --silent
for f in seed drive; do npx esbuild "tools/load/$f.ts" --bundle --platform=node --format=esm --target=node22 --external:bufferutil --external:utf-8-validate --log-level=warning \
  --banner:js="import { createRequire as r__ } from 'node:module'; const require = r__(import.meta.url);" --outfile="$work/$f.mjs"; done
cp packages/host-node/dist/openote-server.mjs "$work/server.mjs"
cat > "$work/up.sh" <<UP
#!/usr/bin/env bash
export OPENOTE_ADDRESS=http://127.0.0.1:\${PORT:-8790} OPENOTE_PORT=\${PORT:-8790} OPENOTE_DATA=$work/data OPENOTE_SETUP_TOKEN=load-test OPENOTE_SELF_UPDATE=off OPENOTE_BACKUP_TIME=\${BACKUP:-03:00} OPENOTE_PROCESSES=\${PROCS:-4}
cd $work; exec node \${NODE_ARGS:-} server.mjs
UP
chmod +x "$work/up.sh"
up() { "$work/up.sh" > "$work/log" 2>&1 & echo $! > "$work/pid"; for _ in $(seq 100); do curl -s --noproxy 127.0.0.1 -o /dev/null http://127.0.0.1:${PORT:-8790}/status && return; sleep 0.2; done; exit 1; }
up
curl -s --noproxy 127.0.0.1 -H 'Content-Type: application/json' -H 'Accept: application/json' -d '{"code":"load-test","kind":"organisation","name":"Load test","timeZone":"Australia/Sydney","updatesTime":"03:00","adminName":"First","recoveryCode":"ABCDEFGHJKMNPQRSTUVWXYZ2","saved":true}' http://127.0.0.1:${PORT:-8790}/setup > "$work/setup.json"
kill "$(cat "$work/pid")"; wait
node "$work/seed.mjs" "$work/data" "$work/seed.json" "$@"
echo "Filled $work/data: $(du -sh "$work/data" | cut -f1)"
