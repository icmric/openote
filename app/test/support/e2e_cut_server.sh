#!/bin/bash
# Stops and starts the local test server when test/server_e2e_test.dart asks (marker files in /tmp/e2e/cut), so the
# "feedback offline:" test has a real outage. Start it instead of the server, with ONOTE_TEST_CUT=/tmp/e2e/cut set for the test.
# Throwaway data in /tmp/e2e only.
# Stops and starts the local test server when the test asks (marker files in /tmp/e2e/cut).
D=/tmp/e2e/cut; rm -rf $D; mkdir -p $D
start() {
  cd /tmp/e2e && OPENOTE_ADDRESS=http://127.0.0.1:8790 OPENOTE_PORT=8790 OPENOTE_DATA=/tmp/e2e/data OPENOTE_PROCESSES=1 OPENOTE_CLASS_FEATURES=1 OPENOTE_SETUP_TOKEN=e2e-setup-token-not-secret OPENOTE_SESSION_KEY=k1:AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA nohup node /home/user/openote/app/assets/server/openote-server-node.mjs >> /tmp/e2e/server.log 2>&1 &
  SPID=$!
}
start
for i in $(seq 1 3000); do
  if [ -f $D/cut ]; then rm -f $D/cut; pkill -f openote-server-node.mjs; sleep 1; touch $D/cut-done; fi
  if [ -f $D/restore ]; then rm -f $D/restore $D/cut-done; start; sleep 3; touch $D/restored; sleep 1; rm -f $D/restored; fi
  sleep 0.3
done
