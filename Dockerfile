# syntax=docker/dockerfile:1@sha256:572cebbc2b15e6f84c077742952674889cb63cd5e9b80abdffcbe587b6f19183

FROM docker.io/library/alpine:3.24@sha256:f59abe656b692d901e184be3445e084786602108599d2a51d229c0f5a48c71bf

SHELL ["/bin/ash", "-o", "pipefail", "-c"]

LABEL org.opencontainers.image.title="docker-nginx" \
      org.opencontainers.image.description="nginx reverse proxy on Alpine Linux" \
      org.opencontainers.image.url="https://github.com/kylhill/docker-nginx" \
      org.opencontainers.image.source="https://github.com/kylhill/docker-nginx" \
      org.opencontainers.image.documentation="https://github.com/kylhill/docker-nginx" \
      org.opencontainers.image.authors="Kyle Hill" \
      org.opencontainers.image.vendor="Kyle Hill" \
      org.opencontainers.image.licenses="GPL-3.0-only"

RUN set -eux; \
  apk add --no-cache --no-progress \
    "curl=8.23.0-r0" \
    "lua5.1-cjson=2.1.0-r12" \
    "nginx=1.30.8-r1" \
    "nginx-mod-http-brotli=1.30.8-r1" \
    "nginx-mod-http-geoip2=1.30.8-r1" \
    "nginx-mod-http-lua=1.30.8-r1" \
    "nginx-mod-http-zstd=1.30.8-r1" \
    "tzdata=2026f-r0"; \
  # Remove default config
  rm -f /etc/nginx/http.d/default.conf; \
  # Alpine stores its module symlink below this directory. Arbitrary-UID
  # operation needs traverse access to load nginx modules.
  chmod 0755 /var/lib/nginx

# Install CrowdSec nginx bouncer
# renovate: datasource=github-release-attachments depName=crowdsecurity/cs-nginx-bouncer
ARG CROWDSEC_BOUNCER_VERSION=v1.2.6
ARG CROWDSEC_BOUNCER_SHA256=17ea1e5a4805dd292263dd62a07409a9dfcbd4e9a4b62beca2c15abcda7227ae
LABEL io.github.kylhill.docker-nginx.crowdsec-bouncer.version="${CROWDSEC_BOUNCER_VERSION}"
RUN --mount=type=bind,source=patches/crowdsec-lua.patch,target=/tmp/crowdsec-lua.patch,ro \
    set -eux; \
    apk add --no-cache --virtual .crowdsec-build-deps \
      "patch=2.8.1-r0"; \
    CROWDSEC_STAGE="$(mktemp -d)"; \
    CROWDSEC_ARCHIVE="$CROWDSEC_STAGE/bouncer.tgz"; \
    CROWDSEC_DIR="$CROWDSEC_STAGE/lua-mod"; \
    \
    # download, verify, and extract the bouncer tarball
    curl -fsSL --retry 5 --retry-all-errors --retry-delay 2 \
      --connect-timeout 15 -o "$CROWDSEC_ARCHIVE" \
      "https://github.com/crowdsecurity/cs-nginx-bouncer/releases/download/${CROWDSEC_BOUNCER_VERSION}/crowdsec-nginx-bouncer.tgz"; \
    echo "${CROWDSEC_BOUNCER_SHA256}  ${CROWDSEC_ARCHIVE}" | sha256sum -c -; \
    tar -xzf "$CROWDSEC_ARCHIVE" -C "$CROWDSEC_STAGE" --strip-components=1; \
    \
    # Apply the local CrowdSec fixes without allowing fuzzy
    # matches, so a future upstream source change fails the build.
    patch --batch --forward --fuzz=0 -p1 \
        -d "$CROWDSEC_DIR/lib" \
        < /tmp/crowdsec-lua.patch; \
    \
    # Keep the bouncer and its vendored modules together as upstream ships them. \
    install -d -m 0755 /usr/local/lua/crowdsec; \
    cp -R "$CROWDSEC_DIR/lib/." /usr/local/lua/crowdsec/; \
    printf 'return "%s"\n' "${CROWDSEC_BOUNCER_VERSION#v}" \
        > /usr/local/lua/crowdsec/bouncer_version.lua; \
    \
    # Install the templates shipped with the bouncer. \
    install -d -m 0755 /var/lib/crowdsec/lua/templates; \
    cp -R "$CROWDSEC_DIR/templates/." /var/lib/crowdsec/lua/templates/; \
    \
    # cleanup
    rm -rf "$CROWDSEC_STAGE"; \
    apk --no-network --repositories-file /dev/null \
      del .crowdsec-build-deps; \
    # apk.log records build timestamps and is not useful at runtime. \
    rm -f /var/log/apk.log

# ports
EXPOSE 80/tcp 443/tcp 443/udp

STOPSIGNAL SIGQUIT

HEALTHCHECK --interval=5m --timeout=3s --start-period=30s --start-interval=5s --retries=3 \
  CMD ["curl", "--fail", "--silent", "--show-error", "--max-time", "2", "--unix-socket", "/run/nginx-healthcheck.sock", "http://localhost/health"]

CMD ["nginx", "-c", "/config/nginx/nginx.conf", "-e", "stderr", "-g", "daemon off; pid /run/nginx.pid;"]
