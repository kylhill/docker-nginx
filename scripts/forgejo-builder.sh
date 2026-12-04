#!/usr/bin/env bash
set -Eeuo pipefail

context=docker-nginx-ci
node="${BUILDX_BUILDER:?Set BUILDX_BUILDER for the job}0"

remove_stale_container() {
    local container
    container="$(docker container ls -aq --filter "name=^/buildx_buildkit_${node}$")" || return
    if [[ -n "${container}" ]]; then
        # Omitting --volumes preserves the BuildKit state for the next job.
        docker container rm --force "${container}"
    fi
}

if [[ ${DOCKER_HOST:-} != tcp://localhost:2376 || ${DOCKER_TLS_VERIFY:-} != 1 || -z ${DOCKER_CERT_PATH:-} ]]; then
    echo "Configure DOCKER_HOST=tcp://localhost:2376 and client TLS before running this helper." >&2
    exit 1
fi

case "${1:-}" in
    create)
        daemon_arch="$(docker info --format '{{.Architecture}}')"
        case "${daemon_arch}" in
            arm64 | aarch64) ;;
            *)
                echo "oci must provide a native arm64 Docker daemon; found ${daemon_arch}." >&2
                exit 1
                ;;
        esac

        # A cancelled job can lose its local Buildx metadata before removing
        # the daemon-side container. Recreate it with the current configuration.
        remove_stale_container
        docker context create "${context}" \
            --docker "host=${DOCKER_HOST:?},ca=${DOCKER_CERT_PATH:?}/ca.pem,cert=${DOCKER_CERT_PATH}/cert.pem,key=${DOCKER_CERT_PATH}/key.pem"
        docker buildx create \
            --name "${BUILDX_BUILDER}" \
            --node "${node}" \
            --driver docker-container \
            --buildkitd-config .forgejo/buildkitd.toml \
            --driver-opt "image=${BUILDKIT_IMAGE}" \
            --use \
            "${context}"
        ;;
    remove)
        status=0
        if docker buildx inspect "${BUILDX_BUILDER}" >/dev/null 2>&1; then
            docker buildx rm --keep-state "${BUILDX_BUILDER}" || status=$?
        fi
        remove_stale_container || status=$?
        if docker context inspect "${context}" >/dev/null 2>&1; then
            docker context rm "${context}" || status=$?
        fi
        image="${2:-}"
        if [[ -n "${image}" ]] && docker image inspect "${image}" >/dev/null 2>&1; then
            docker image rm "${image}" || status=$?
        fi
        exit "${status}"
        ;;
    *)
        echo "Usage: ${0##*/} create|remove [IMAGE]" >&2
        exit 2
        ;;
esac
