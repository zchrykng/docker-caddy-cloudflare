#!/bin/sh
set -eu

caddy_bin=${1:-caddy}
: "${CADDY_VERSION:?Set CADDY_VERSION to the expected version, including v}"

version=$("$caddy_bin" version)
printf '%s\n' "$version"
if [ "${version%% *}" != "$CADDY_VERSION" ]; then
    printf 'Expected Caddy %s, got %s\n' "$CADDY_VERSION" "$version" >&2
    exit 1
fi

modules=$("$caddy_bin" list-modules)
if ! printf '%s\n' "$modules" | grep -Fx 'dns.providers.cloudflare'; then
    printf 'Missing dns.providers.cloudflare module\n' >&2
    exit 1
fi
