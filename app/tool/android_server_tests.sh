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

MODE="${1:-servers}"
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

if [ "$MODE" = servers ]; then
run_one "set up, join"
run_one "discoverable:"
run_one "two people type"
run_one "forgotten while"
run_one "moves to"
run_one "a cloud folder"
run_one "my other device"

fi

# The sign-in's way home: a loopback listener inside the app, reached while the
# app is in the background (the browser is in front during a real sign-in).
signin_background() {
  local log; log="$(mktemp)"; adb logcat -c
  (cd "$ROOT/app" && timeout 1500 flutter test integration_test/signin_background_test.dart \
    -d emulator-5554 > "$log" 2>&1) &
  local pid=$!
  local port=38911 up=""
  # The app is ready when something answers on the port (a bare knock does not
  # carry a secret, so it changes nothing).
  for i in $(seq 1 400); do
    kill -0 $pid 2>/dev/null || break
    out="$(timeout 30 adb shell "printf 'GET / HTTP/1.0\\r\\n\\r\\n' | nc -w 2 127.0.0.1 $port" 2>&1)"
    [ $((i % 10)) -eq 1 ] && echo "probe $i: [$out]"
    echo "$out" | grep -q "HTTP/" && up=1 && break
    sleep 2
  done
  if [ -z "$up" ]; then echo "::error::sign-in listener never started"; cat "$log"; kill $pid 2>/dev/null; FAILED=1; return; fi
  echo "listener is up; sending the app to the background"
  adb shell input keyevent KEYCODE_HOME
  sleep 90
  echo "app process after 90 s in the background:"; timeout 30 adb shell 'ps -A | grep openote' || echo '(none)'
  for _ in 1 2 3; do
    timeout 30 adb shell "(printf 'GET /signin?secret=abc123 HTTP/1.0\\r\\nHost: 127.0.0.1\\r\\n\\r\\n'; sleep 2) | nc -w 5 127.0.0.1 $port" 2>&1 | head -3 | sed 's/^/browser got: /'
    sleep 3
  done
  echo "files on the phone:"; timeout 30 adb shell 'run-as com.example.openote.test ls code_cache' 2>&1 | head
  # The test prints its verdict to the device log; the runner itself may hang
  # on the way out once the app has been sent away, so it is not waited for.
  local verdict=""
  for _ in $(seq 1 30); do
    verdict="$(timeout 30 adb shell 'run-as com.example.openote.test cat code_cache/signin_result' 2>/dev/null | tr -d '\r')"
    [ -n "$verdict" ] && break
    sleep 2
  done
  kill $pid 2>/dev/null
    tail -5 "$log"
  if [ "$verdict" = "ok" ]; then
    echo "sign-in listener answered from the background: ok"
  else
    echo "::error::sign-in listener failed in the background ([$verdict])"; FAILED=1
  fi
}
[ "$MODE" = signin ] && signin_background

exit $FAILED
