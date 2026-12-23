# Release and tags

> **Skim:** Tag scheme, signing, artifacts and provenance, and how NOTES / CHANGELOG / INSTALL become the GitHub Release body.

**Related:** [`build.md`](./build.md) · [`../agents/releases.md`](../agents/releases.md) · [`../phases/buildrelease.md`](../phases/buildrelease.md) · [`../phases/checklist.md`](../phases/checklist.md) · [`../../packaging/INSTALL.md`](../../packaging/INSTALL.md) · [`../../scripts/releasenotes.sh`](../../scripts/releasenotes.sh)

## Scheme

- Stable release: `fork-<upstream>` (for example `fork-1.46.0`).
- Development release: `fork-<upstream>-rN`.
- Local non-release builds: `fork-dev` from `config/release.conf` (not tagged).
- `N` increments only when extension output changes. Docs and CI-only commits get no tag.
- On an upstream bump the development series restarts at `r1`. Old tags are never moved or deleted.
- CI opens a **draft prerelease**. The owner promotes it after checking the artifacts. Ordinary update notices ignore prereleases.

## Tags and signing

Annotated, SSH-signed tags (`git tag -s`). Protecting `fork-*` tags and requiring signed commits on `main` stays a user-side repository setting.

## Artifacts and provenance

`.github/workflows/release.yml` runs on `fork-*` tags:

1. Fail unless the tag equals `FORK_RELEASE_TAG` in `config/release.conf`.
2. Build Chrome and Firefox with `scripts/patcher.sh run`.
3. Pack each target into a zip that includes [`../../packaging/INSTALL.md`](../../packaging/INSTALL.md).
4. Attach the zips, per-target `checksums.sha256`, and `build-info.json`.
5. Attest provenance with `actions/attest-build-provenance`.
6. Create or update a **draft prerelease** with that body and the artifacts. The `release` environment gates the job.

The workflow uses the tag that triggered it. It does **not** auto-mark the release as Latest. The owner publishes the draft after checking artifacts. Ordinary update notices ignore prereleases until a full release is published as latest.

Verification: `gh attestation verify <zip> --repo zamdevio/protonpass`.

`scripts/patcher.sh run` stays the canonical trusted path. The zip is a convenience build. Preview the body anytime with `scripts/releasenotes.sh <fork-tag>`. `scripts/releaseartifacts.sh` still packs a local snapshot with `fork-status.json` when needed.

## Release body sources

| Source | Path | Role |
|--------|------|------|
| Pin note | `patches/switcher/<pin>/NOTES.md` | What the patch set for that upstream pin does. Frozen with the pin. |
| Working note | `patches/switcher/latest/NOTES.md` | Edited during development; copied into the frozen dir when the pin is validated. |
| Changelog | `CHANGELOG.md` | One section per fork tag (`## fork-…`). Per-release delta only. |
| Install doc | `packaging/INSTALL.md` | **Only** packaging doc. Copied into every release zip and included in the release body under Install. |

There is no second packaging essay. The release body is assembled; preview it with `scripts/releasenotes.sh <fork-tag>`.

## Assembly

`scripts/releasenotes.sh <fork-tag>` prints:

1. Title and unofficial-fork line
2. Upstream pin + baked fork tag
3. Matching `CHANGELOG.md` section, if present (`## <tag>` or `## <tag> - <date>`)
4. “What this build includes” from the pin `NOTES.md`
5. A downloads table for that tag’s asset names
6. `packaging/INSTALL.md` (H1 skipped so the release keeps one top title)

Pin resolution:

- `fork-1.46.0` or `fork-1.46.0-rN` → `proton-pass@1.46.0`
- Prefer `patches/switcher/proton-pass@1.46.0/NOTES.md`
- Else `latest/NOTES.md` when that pin is `PROTON_MAX_REF`

`--check` validates the note header and that `INSTALL.md` exists, without printing the body.

If NOTES or `INSTALL.md` is missing, the release job fails before publish.

How to write each layer: [`../agents/releases.md`](../agents/releases.md).

```
## fork-<upstream> - YYYY-MM-DD
Upstream: <version> (<short upstream sha>) | Extension changed: yes | Tests: N files / M
### Security
### Added / Changed / Fixed
### Docs
### Not verified
```

## Freshness

Priority docs must not invent the next fork tag. NOTES describe the pin. CHANGELOG names a fork tag only inside that tag's own section. The release workflow always derives the pin from the tag it is publishing. Do not put “current HEAD” or “next tag” claims in priority docs. Name a concrete fork tag only in changelog entries, smoke records, or when `config/release.conf` already holds that tag.
