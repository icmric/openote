#!/usr/bin/env bash
# Runs the app's live-server tests (app/test/server_e2e_test.dart, and the click-through app/test/server_walk_test.dart) against the Node server, one fresh
# server per test, because a server is set up once. Needs the app's Flutter, and `npm run bundle:node` first.
#
#   server/tools/live-server-tests.sh            # every test
#   server/tools/live-server-tests.sh "moves to" # one, by the start of its name
#
# LIVE_APP_DIR runs another checkout's app (an older app against this server). Temp folders only; the server's data is thrown away each time.
set -u
root="$(cd "$(dirname "$0")/../.." && pwd)"
server="$root/server/packages/host-node/dist/openote-server.mjs"
[ -f "$server" ] || { echo "build the server first: (cd server && npm run bundle:node)"; exit 2; }
port="${LIVE_TEST_PORT:-8791}"
names=("set up, join" "moves to" "same box" "a cloud folder" "my other device" "your devices:" "discoverable:" "roles:" "old log with holes" "hand-outs:" "class import:" "starter: made once" "starter: kept" "team notebooks:" "an owner" "a personal owner" "a member who" "a refused person")
[ $# -gt 0 ] && names=("$@")
failed=0
start() { # port, folder: a fresh server, its process id in $pid
  OPENOTE_WEB="${web:-}" OPENOTE_ADDRESS="http://127.0.0.1:$1" OPENOTE_PORT="$1" OPENOTE_DATA="$2" OPENOTE_PROCESSES=1 OPENOTE_CLASS_FEATURES=1 \
    OPENOTE_SETUP_TOKEN=e2e-setup-token-not-secret OPENOTE_SESSION_KEY=k1:AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA \
    node "$server" > "$2/server.log" 2>&1 &
  pid=$!
  for _ in $(seq 1 50); do curl -fs "http://127.0.0.1:$1/.well-known/openote" > /dev/null && break; sleep 0.2; done
}
for name in "${names[@]}"; do
  data="$(mktemp -d)"
  # The click-through walks Manage in a browser, which a server offers only when it carries a viewer: an empty stand-in folder will do.
  web=""
  [[ "$name" == "an owner"* || "$name" == "a personal owner"* || "$name" == "a member who"* || "$name" == "a refused person"* ]] && { web="$(mktemp -d)"; echo "<!doctype html>" > "$web/index.html"; }
  start "$port" "$data"
  first=$pid
  # A person's devices on two servers: these tests have a second one.
  second="" data2="" address2=""
  if [[ "$name" == "your devices:"* ]]; then
    data2="$(mktemp -d)"
    address2="http://127.0.0.1:$((port + 1))"
    start "$((port + 1))" "$data2"
    second=$pid
  fi
  echo "== $name"
  # "an owner ..." is the click-through of the server window (it saves its pictures in app/test/goldens/walk_*.png).
  file=test/server_e2e_test.dart extra=""
  [[ "$name" == "an owner"* || "$name" == "a personal owner"* || "$name" == "a member who"* || "$name" == "a refused person"* ]] && { file=test/server_walk_test.dart; extra="--update-goldens"; }
  (cd "${LIVE_APP_DIR:-$root/app}" && ONOTE_TEST_SERVER="http://127.0.0.1:$port" ONOTE_TEST_SETUP=e2e-setup-token-not-secret \
    ONOTE_TEST_SERVER_2="$address2" \
    flutter test $file --plain-name "$name" --reporter expanded $extra) || { failed=1; tail -20 "$data/server.log"; }
  kill "$first" $second 2> /dev/null
  wait "$first" $second 2> /dev/null
  rm -rf "$data"
  [ -n "$data2" ] && rm -rf "$data2"
done
exit $failed
