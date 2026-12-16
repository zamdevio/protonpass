# Build and reproducibility

> **Skim:** How the release tag is baked into a build and how builds are made reproducible.

**Source:** relocated verbatim from the former root `PLAN.md` ("Single source of truth" and "Reproducibility") on 2026-12-08; nothing was reworded. The command reference is in [`../../docs/scripts.md`](../../docs/scripts.md).

### Single source of truth

`config/release.conf` holds `FORK_RELEASE_TAG=fork-1.45.0-r35`. It is committed
in the release commit.

- `smoke.sh` and `patcher.sh` read it and pass it to the webpack `define`. A build without it
  bakes `fork-dev`; that value is explicit and shown in the Releases tab as "development build".
- CI on a `fork-*` tag fails if the tag name differs from `release.conf`, if the tag
  is not an annotated signed tag on `main`, or if `checksums.sha256` is unchanged from the
  previous tag.
- `build-info.json` records `forkTag`, `forkCommit`, `upstreamSha`, patch hashes, node and
  pnpm versions and a tree hash. The Releases tab shows the baked tag and short commit.

### Reproducibility

`DATE_VERSION` and `SOURCE_DATE_EPOCH` come from the upstream commit date. `builtAt` leaves
the checksummed set. Node 26.14.0 and the pnpm version are pinned in CI and
`release.conf`. A CI job builds twice on separate runners and compares checksums.

---

**Related:**
- [`../../docs/scripts.md`](../../docs/scripts.md) — patcher CLI, catalog, logs, environment overrides
- [`releases.md`](./releases.md)
- [`../../config/release.conf`](../../config/release.conf)
- [`../../patches/switcher/latest/06-reproducible-build.patch`](../../patches/switcher/latest/06-reproducible-build.patch)
