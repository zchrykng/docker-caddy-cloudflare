[![Docker](https://github.com/zchrykng/docker-caddy-cloudflare/actions/workflows/docker-publish.yml/badge.svg)](https://github.com/zchrykng/docker-caddy-cloudflare/actions/workflows/docker-publish.yml)

# docker-caddy-cloudflare

Caddy with the Cloudflare DNS challenge module for TrueNAS (`linux/amd64`).

Image: `ghcr.io/zchrykng/docker-caddy-cloudflare:main`.

## Set up updates once

1. Open a PR with the build workflow and dependency configuration. Confirm the **Build and smoke-test** check passes before merging. It builds the image, compares the compiled Caddy version with the pinned runtime image, and checks for `dns.providers.cloudflare`. The PR does not publish anything.
2. Merge to `main`. In [Actions → Docker](https://github.com/zchrykng/docker-caddy-cloudflare/actions/workflows/docker-publish.yml), open the merge run and confirm that the publish, sign, and promote step succeeded and reported the digest. The `:main` tag only moves after the tested candidate is signed. You can also select **Run workflow** on `main` to rebuild the current pins. This does not look up newer versions or restart TrueNAS.
3. Install the [Renovate GitHub App](https://github.com/apps/renovate) and grant it access to **only this repository**. Check for the Dependency Dashboard or an onboarding PR. Verify that it finds both Caddy stages, the Cloudflare Go module, and the workflow actions. If appropriate for your GitHub plan/settings, require **Build and smoke-test** on PRs to `main`.
4. Review and merge Renovate PRs when CI passes. The Caddy builder and runtime updates are grouped, and base-image digest changes are tracked even when the Caddy version doesn't change. The Cloudflare module and workflow actions are tracked separately. Nothing auto-merges or auto-deploys.

## Roll out to TrueNAS

1. **Record the running image and save the rollback reference.** Use the actual app/container configuration, not the current GHCR `:main` tag, to identify the running digest. Save the existing app settings and Caddyfile, and back up the persistent `/data` and `/config` mounts through TrueNAS as appropriate. If the running digest is not available from the registry, preserve the local image before replacing it.
2. **Verify the signature and pull by digest.** Copy the `ghcr.io/zchrykng/docker-caddy-cloudflare@sha256:…` reference from the successful run. On a host with Cosign and Docker, set `IMAGE` to that exact reference and run:

   ```sh
   cosign verify \
     --certificate-identity 'https://github.com/zchrykng/docker-caddy-cloudflare/.github/workflows/docker-publish.yml@refs/heads/main' \
     --certificate-oidc-issuer 'https://token.actions.githubusercontent.com' \
     "$IMAGE"
   ```

   Stop if signature verification fails. Otherwise, run:

   ```sh
   docker pull "$IMAGE"
   docker run --rm "$IMAGE" caddy version
   docker run --rm "$IMAGE" caddy list-modules | grep -Fx dns.providers.cloudflare
   ```

3. **Validate the real config without serving traffic.** For a Docker/Compose-based installation, run `caddy validate --config /etc/caddy/Caddyfile --adapter caddyfile` in a one-off container using the new digest. Reproduce the required read-only config/file mounts and secret injection privately; use separate writable data/config storage if needed. Don't bind production ports or pass secrets on the command line. This checks configuration, not live DNS-01 renewal.
4. **Redeploy in a maintenance window.** Change only the TrueNAS app's image reference to the new digest. Keep its existing ports, mounts, and Cloudflare credentials. Verify the running image, that Caddy stays up, and that representative HTTPS routes work; check the logs for startup and certificate errors.
5. **Roll back if needed.** Restore the previous image reference in the same app configuration, redeploy, and verify HTTPS again. A fresh registry tag does not update an existing container by itself.
