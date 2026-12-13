# CI and publishing

Forgejo is authoritative; GitHub mirrors it and provides native amd64
coverage. Keep native arm64 verification on Forgejo and both platform
digests in published manifests. Workflows test the native image by digest
before assigning release tags; do not rebuild between verification and
manifest assembly. Keep pinned actions, the Alpine/Renovate branch match,
and CrowdSec checksum and strict patch verification.

Forgejo's TLS daemon access and shared Buildx state are trusted-only.
Keep runner capacity one for the shared builder; cleanup removes the
builder container with `--keep-state`. Reproduce failures using
[local verification](../README.md#build-and-verification) with the failing
native digest. Use offline verification for script or policy failures
before repeating an image build.

Publishing requires a package-scoped `REGISTRY_TOKEN`. Configure Forgejo's
package cleanup rule separately: match only `docker-nginx/sha-[a-f0-9]{12}`,
keep the most recent 10 versions, and preview before enabling. The count is
for the package, not just matching tags. Preserve `latest`, unmatched tags,
and other packages. GitHub retention is managed by its workflow.
