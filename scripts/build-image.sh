#!/bin/sh
set -eu

# Run from the repository root in both the test and publish jobs.
docker build --pull --platform linux/amd64 --tag caddy-candidate \
    --label "org.opencontainers.image.source=https://github.com/$GITHUB_REPOSITORY" \
    --label "org.opencontainers.image.revision=$GITHUB_SHA" .
docker run --rm -i --entrypoint sh caddy-candidate -s < scripts/smoke-test.sh
