# Caddy with Katapult DNS

A Caddy image with a Katapult DNS provider, for ACME DNS challenges (wildcard certs etc.).

- `libdns-katapult/` — fork of [libdns/katapult](https://github.com/libdns/katapult), rewritten for libdns v1 (needed by Caddy 2.10+). Adds SRV/CAA support, MX/SRV priority on writes, and v1 `SetRecords`/`DeleteRecords` semantics.
- `caddy-dns-katapult/` — fork of [caddy-dns/katapult](https://github.com/caddy-dns/katapult), updated to Caddy v2.11.

## Image

GitHub Actions publishes an amd64 image to GHCR on every push to `main`:

```sh
docker pull ghcr.io/d34ndev/katapult-caddy:latest
```

Tags: `latest`, the Caddy version (e.g. `2.11.7`), `sha-<commit>`, and `<version>` for `v*` git tags. It's a drop-in replacement for the official `caddy` image.

## Build

To build it yourself:

```sh
docker build -t caddy-katapult .
docker build --build-arg CADDY_VERSION=2.11.7 -t caddy-katapult .
```

## Caddyfile

```caddyfile
{
	acme_dns katapult {env.KATAPULT_API_TOKEN}
}
```

or per site:

```caddyfile
example.com, *.example.com {
	tls {
		dns katapult {env.KATAPULT_API_TOKEN}
	}
}
```

## Tests

```sh
cd libdns-katapult && go test ./...
```

The tests run against an in-memory fake of the Katapult API. `libdns-katapult/README.md` covers the integration tests against the real API. To list a zone's records:

```sh
cd libdns-katapult
LIBDNS_KATAPULT_API_TOKEN=... LIBDNS_KATAPULT_ZONE=example.com go run ./example
```

## End-to-end test

Runs the image against a local [Pebble](https://github.com/letsencrypt/pebble) ACME server with validation disabled, so Caddy creates and deletes a real `_acme-challenge` record in Katapult without the domain needing to be delegated:

```sh
docker build -t caddy-katapult:dev .
KATAPULT_API_TOKEN=... E2E_DOMAIN=test.example.com e2e/run.sh
```

An API token restricted to ACME challenges is enough.

## Upstream

The libdns changes are proposed upstream in [libdns/katapult#2](https://github.com/libdns/katapult/pull/2). Once merged, the Caddy module change is just a dependency bump.
