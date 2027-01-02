#!/bin/sh
# Runs the whole Tailscale way in (app/test/docker_tailscale_live_test.dart)
# with the real Tailscale program in Docker and a stand-in for its service.
# No account is used and nothing is set up at Tailscale. Needs Linux, Docker,
# Go, Flutter and openssl. Everything is built in a temporary folder.
#
#   tools/tailscale-stand-in/run.sh [folder to build in]
set -eu
here=$(cd "$(dirname "$0")" && pwd)
ip=${ONOTE_TAILSCALE_IP:-172.17.0.1} # Docker's own bridge on this machine
b=${1:-$(mktemp -d)}
mkdir -p "$b"; cd "$b"
fetch() { # module version folder patch
  [ -d "$3" ] && return
  cp -r "$(go mod download -json "$1@$2" | sed -n 's/^\t"Dir": "\(.*\)",*$/\1/p')" "$3"
  chmod -R u+w "$3"
  patch -d "$3" -p1 < "$here/$4"
}
fetch tailscale.com v1.104.7 tailscale tailscale.patch
fetch github.com/letsencrypt/pebble/v2 v2.10.3 pebble-src pebble.patch
[ -x pebble ] || (cd pebble-src && go build -o ../pebble ./cmd/pebble)
mkdir -p standin && cp "$here/main.go" standin/
if [ ! -x standin/standin ] || [ "$here/main.go" -nt standin/standin ]; then
  printf 'module standin\ngo 1.27\nrequire tailscale.com v1.104.7\nreplace tailscale.com => ../tailscale\n' > standin/go.mod
  (cd standin && go mod tidy && go build -o standin .)
fi
if [ ! -f p.pem ]; then
  openssl req -x509 -newkey rsa:2048 -nodes -keyout ca.key -out ca.pem -days 30 -subj /CN=standin-ca
  openssl req -newkey rsa:2048 -nodes -keyout p.key -out p.csr -subj "/CN=$ip"
  printf 'subjectAltName=IP:%s' "$ip" > ext
  openssl x509 -req -in p.csr -CA ca.pem -CAkey ca.key -CAcreateserial -out p.pem -days 30 -extfile ext
fi
cat > pebble.json <<J
{"pebble":{"listenAddress":"$ip:14000","managementListenAddress":"127.0.0.1:15000",
"certificate":"$b/p.pem","privateKey":"$b/p.key","httpPort":5002,"tlsPort":5001}}
J
PEBBLE_VA_ALWAYS_VALID=1 PEBBLE_VA_NOSLEEP=1 ./pebble -config pebble.json > pebble.log 2>&1 & one=$!
standin/standin -ip "$ip" -dir "$b/state" > standin.log 2>&1 & two=$!
trap 'kill $one $two' EXIT
n=0; until grep -q ready standin.log; do n=$((n+1)); [ $n -lt 60 ]; sleep 1; done
curl -sk --noproxy '*' https://127.0.0.1:15000/roots/0 > root.pem
cd "$here/../../app"
ONOTE_TAILSCALE_IP=$ip ONOTE_TAILSCALE_STANDIN=http://127.0.0.1:9102 \
ONOTE_TAILSCALE_ROOT=$b/root.pem ONOTE_TAILSCALE_CA=$b/ca.pem \
  flutter test test/docker_tailscale_live_test.dart
