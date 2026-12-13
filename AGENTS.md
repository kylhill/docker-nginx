# Agent instructions

Forgejo is authoritative; the GitHub mirror is not an edit target. This
repository owns the image; infra owns managed deployment configuration.
Never publish or deploy without explicit authorization.

Prefer deletion, native tools, least privilege and low resource use.
Document non-obvious contracts and recovery, not source walkthroughs.
Use temporary checks for ordinary changes; keep permanent fixtures for
consequential behavior not covered by native checks.

Use [canonical verification](README.md#build-and-verification): offline checks
for script changes, affected disposable runtime cases for fixtures, full
native verification for image dependencies. Keep both supported platforms,
digest and checksum integrity, and the [CI cache trust boundary](docs/ci.md).
Fixture config stays read-only and Docker resources must be cleaned on failure.
