#!/usr/bin/env bash
set -Eeuo pipefail

case "${1:-}" in
    create)
        daemon_arch="$(docker info --format '{{.Architecture}}')"
        case "${daemon_arch}" in
            arm64 | aarch64) ;;
            *)
                echo "oci-build must provide a native arm64 Docker daemon; found ${daemon_arch}." >&2
                exit 1
                ;;
        esac

        docker buildx create \
            --name "${BUILDX_BUILDER}" \
            --node "${BUILDX_BUILDER}0" \
            --driver docker-container \
            --buildkitd-config .forgejo/buildkitd.toml \
            --driver-opt "image=${BUILDKIT_IMAGE}" \
            --use \
            "${BUILDX_CONTEXT}"
        ;;
    remove)
        docker buildx rm --keep-state "${BUILDX_BUILDER}"
        ;;
    *)
        echo "Usage: ${0##*/} create|remove" >&2
        exit 2
        ;;
esac
