# Build and reproducibility

> **Skim:** How the release tag is baked into a build and how builds stay reproducible.

**Related:** [`../../docs/scripts.md`](../../docs/scripts.md) · [`releases.md`](./releases.md) · [`../../config/release.conf`](../../config/release.conf)

## Single source of truth

`config/release.conf` holds `FORK_RELEASE_TAG`. It is the only source for the webpack define and for `build-info.json`.

- `smoke.sh` and `patcher.sh` read it. A non-release tree uses `fork-dev`; the Releases tab shows that as a development build.
- A tag-triggered release job fails if the git tag differs from `release.conf`, or if the tag is `fork-dev`.
- `build-info.json` records fork tag, fork commit, upstream SHA, patch hashes, node and pnpm versions, and a tree hash.

## Reproducibility

`DATE_VERSION` and `SOURCE_DATE_EPOCH` come from the upstream commit date. `builtAt` leaves the checksummed set. Node and pnpm versions are pinned in CI and `release.conf`. `verify.yml` builds twice on separate runners and compares checksums.
