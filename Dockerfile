ARG CADDY_VERSION=2.11.9

FROM caddy:${CADDY_VERSION}-builder AS builder

COPY libdns-katapult /src/libdns-katapult
COPY caddy-dns-katapult /src/caddy-dns-katapult

# Replace directives in the module's own go.mod are ignored by xcaddy, so the
# local libdns provider has to be swapped in here too.
RUN xcaddy build \
    --with github.com/caddy-dns/katapult=/src/caddy-dns-katapult \
    --replace github.com/libdns/katapult=/src/libdns-katapult

FROM caddy:${CADDY_VERSION}

COPY --from=builder /usr/bin/caddy /usr/bin/caddy
