# Build and release plumbing

> **Skim:** Reproducible builds, tag rules, signed tags, release artifacts.

**Status:** local build identity and reproducible smoke builds are in place. Tag-triggered zip artifacts are next.
**Related:** [`../systems/build.md`](../systems/build.md) · [`../systems/releases.md`](../systems/releases.md) · [`queue.md`](./queue.md)

## Slices

| Slice | Goal | Status |
|-------|------|--------|
| **BP-1** | Bit-reproducible build date and pinned Node/pnpm | Implemented |
| **BP-2** | `build-info.json` records fork tag, commit, patches, tools | Implemented |
| **BP-3** | Docs/CI-only commits get no new development tag | Decided |
| **BP-4** | Annotated signed tags and tag protection | Decided. Protecting tags stays a user-side repository step |
| **BP-5** | Release zips with checksums, build info, install guide, and provenance | Partial. Draft assets have been attached by hand before. Automate with `release.yml` |

### BP-5: Release artifacts

- **Goal:** On a `fork-*` tag, CI builds Chrome and Firefox, packs each target into a zip that includes `INSTALL.md`, attaches `checksums.sha256` and `build-info.json`, attests provenance, and opens a draft prerelease whose body comes from `NOTES.md` + `CHANGELOG.md` + `INSTALL.md`.
- **Files touched:** `.github/workflows/release.yml`, `scripts/releasenotes.sh`, `packaging/INSTALL.md`, [`../systems/releases.md`](../systems/releases.md), [`../agents/releases.md`](../agents/releases.md).
- **Acceptance / verify:** `scripts/releasenotes.sh --check <tag>` passes; pushing a matching annotated tag creates a draft with both zips and a full body; owner publishes when ready; `gh attestation verify` works on the zip.
- **Status:** Workflow, notes assembly, and install guide added. First real tag still waits for an explicit release request.
