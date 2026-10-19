#!/usr/bin/env bash
# Runs the caddy-katapult image against a local Pebble ACME server. Pebble skips
# validation, so the domain doesn't need to be delegated to Katapult, but Caddy
# still creates and deletes the real _acme-challenge record through the API.
#
#   KATAPULT_API_TOKEN=... E2E_DOMAIN=test.example.com e2e/run.sh
set -euo pipefail

: "${KATAPULT_API_TOKEN:?must be set}"
: "${E2E_DOMAIN:?must be set}"
IMAGE="${IMAGE:-caddy-katapult:dev}"
DIR="$(cd "$(dirname "$0")" && pwd)"

curl -sfo "$DIR/pebble.minica.pem" https://raw.githubusercontent.com/letsencrypt/pebble/main/test/certs/pebble.minica.pem

cleanup() {
	docker stop caddy-e2e pebble >/dev/null 2>&1 || true
	docker network rm katapult-e2e >/dev/null 2>&1 || true
}
trap cleanup EXIT

docker network create katapult-e2e >/dev/null
docker run -d --rm --name pebble --network katapult-e2e \
	-e PEBBLE_VA_ALWAYS_VALID=1 -e PEBBLE_VA_NOSLEEP=1 \
	ghcr.io/letsencrypt/pebble:latest >/dev/null
docker run -d --rm --name caddy-e2e --network katapult-e2e \
	-e KATAPULT_API_TOKEN -e E2E_DOMAIN \
	-v "$DIR/Caddyfile:/etc/caddy/Caddyfile:ro,Z" \
	-v "$DIR/pebble.minica.pem:/etc/caddy/pebble.minica.pem:ro,Z" \
	"$IMAGE" >/dev/null

if timeout 120 docker logs -f caddy-e2e 2>&1 | grep -m1 -q "certificate obtained successfully"; then
	docker logs caddy-e2e 2>&1 | grep -E '"(creating|deleting) DNS record"' | jq -r '"\(.msg): \(.dns_name // .record_name)"'
	echo "OK: certificate obtained for $E2E_DOMAIN"
else
	docker logs caddy-e2e 2>&1 | tail -20
	echo "FAILED: no certificate for $E2E_DOMAIN" >&2
	exit 1
fi
