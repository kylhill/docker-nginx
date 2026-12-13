# docker-nginx

An Alpine-based Nginx image with dynamic modules and a patched CrowdSec Lua bouncer.

## Purpose

This repository owns the image; infra owns managed deployment configuration.
The image starts Nginx directly as PID 1 and does not generate configuration.
FastCGI and PHP are not supported.

## Getting started

Mount a complete `/config/nginx/nginx.conf` read-only. Provide writable
`/run` and `/tmp` on a read-only root. The health endpoint is `/health` on
`/run/nginx-healthcheck.sock`; see the [example](examples/basic/compose.yml).

```sh
scripts/verify-static.sh
scripts/verify-image.sh
IMAGE=docker-nginx:verify scripts/verify-integration.sh
```

`verify-image.sh` builds and tests locally; `verify-integration.sh` reuses
an existing image.

## Documentation

- [Build inputs and runtime defaults](Dockerfile)
- [Compatibility, CI and publishing](docs/ci.md)
- [Agent instructions](AGENTS.md)
