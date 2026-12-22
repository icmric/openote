#!/usr/bin/env bash
# Runs the server tests on the Android emulator that is already running (the
# Android workflow starts it). Each test gets a brand-new server, because a
# server is set up once. The server is the Docker image's program, started
# directly on this machine with throwaway data.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
PORT=8788
SETUP=e2e-setup-token-not-secret
SERVER_JS="$(ls "$ROOT"/server/packages/host-node/dist/*.mjs | head -1)"
FAILED=0

adb reverse tcp:$PORT tcp:$PORT

run_one() {
  local name="$1"
  local data pid
  data="$(mktemp -d)"
  OPENOTE_ADDRESS="http://127.0.0.1:$PORT" OPENOTE_PORT=$PORT OPENOTE_DATA="$data" \
    OPENOTE_PROCESSES=1 OPENOTE_TRUST_PROXY=false OPENOTE_SETUP_TOKEN="$SETUP" \
    OPENOTE_SESSION_KEY="k1:$(head -c 32 /dev/urandom | base64 | tr '+/' '-_' | tr -d '=\n')" \
    node "$SERVER_JS" > "$data/server.log" 2>&1 &
  pid=$!
  for _ in $(seq 1 60); do
    curl -sf "http://127.0.0.1:$PORT/.well-known/openote" >/dev/null && break
    sleep 1
  done
  echo "::group::on the emulator: $name"
  (cd "$ROOT/app" && flutter test integration_test/server_android_test.dart -d emulator-5554 \
    --plain-name "$name" \
    --dart-define=ONOTE_TEST_SERVER="http://127.0.0.1:$PORT" \
    --dart-define=ONOTE_TEST_SETUP="$SETUP")
  local rc=$?
  echo "::endgroup::"
  kill "$pid" 2>/dev/null; wait "$pid" 2>/dev/null
  if [ $rc -ne 0 ]; then
    echo "::error::failed on the emulator: $name"
    tail -40 "$data/server.log"
    FAILED=1
  fi
  rm -rf "$data"
}

run_one "set up, join"
run_one "my other device"
run_one "discoverable:"
run_one "two people type"
run_one "forgotten while"
run_one "moves to"

exit $FAILED
