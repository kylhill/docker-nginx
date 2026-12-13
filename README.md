# docker-nginx

Alpine-based Nginx image with the dynamic modules and patched CrowdSec Lua
bouncer declared in the [Dockerfile](Dockerfile). FastCGI and PHP are not
supported. Deployment configuration, certificates, GeoIP data and CrowdSec
credentials belong to the operator (infra for managed deployments).

Mount a complete `/config/nginx/nginx.conf` read-only. The image starts Nginx
directly as PID 1; it does not generate or repair config. Provide writable
`/run` and `/tmp` on a read-only root. The health endpoint is `/health` on
`/run/nginx-healthcheck.sock`; see the [example](examples/basic/compose.yml).
For arbitrary UIDs, both the runtime directories and the external config
must be accessible; Alpine's relative module paths need traversable
`/var/lib/nginx`.

## Build and verification

```sh
scripts/verify-static.sh
scripts/verify-image.sh
IMAGE=docker-nginx:verify scripts/verify-integration.sh
```

The second command builds locally and runs integration; the third reuses an
existing image. Set `TEST_CASES=contract`, `enabled`, or `nonroot` to isolate a
failure. Fixtures use disposable containers, volumes and a private network;
the daemon need not see checkout paths. The test TLS identity and CrowdSec
credentials are synthetic.

Use the [CI and publishing runbook](docs/ci.md) for platform, digest, cache,
and release checks.
