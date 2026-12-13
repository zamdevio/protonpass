# Build and release plumbing

> **Skim:** Rollout Phase 2: reproducible builds, provenance fields, tag rules, signed tags, release artifacts.

**Status:** partly implemented locally; several slices blocked on decisions. Depends on rollout Phase 1. **Related:** [`../systems/build.md`](../systems/build.md) · [`../systems/releases.md`](../systems/releases.md) · [`rollout.md`](./rollout.md)

## Slices

| Slice | Goal | Status |
|-------|------|--------|
| **BP-1** | Builds are not bit-reproducible: `DATE_VERSION` is the build time (7 bundles differ per build); `builtAt` is in `build-info.json`; CI uses floating `node-version: '26'`. | Implemented locally. |
| **BP-2** | `build-info.json` records only the upstream tag and sha. It has no fork tag, no fork commit, no patch hashes, no tool versions, so an artifact cannot be traced to a release. `verify_source` hashes patched files only. | Implemented locally. |
| **BP-3** | A new `rN` tag is cut for every commit, including docs and CI changes (r34 says "no new build was produced"). Users with an identical extension see "update available"; the number does not mean the extension changed. 34 releases in about 30 hours. | Decided. Docs-only and CI-only commits get no new `rN` tag. |
| **BP-4** | 33 of 34 tags are lightweight and unsigned (only `r19` is annotated and signed); 7 early commits are unsigned; no tag protection ruleset. | Decided. Protecting tags stays a user-side repository step. |
| **BP-5** | No release artifacts, no provenance, no CHANGELOG file; release notes exist only as GitHub release bodies. | Decided. Artifacts wait for an actual draft release. |

### BP-1: R-2

- **Goal:** Builds are not bit-reproducible: `DATE_VERSION` is the build time (7 bundles differ per build); `builtAt` is in `build-info.json`; CI uses floating `node-version: '26'`.
- **Scope:** Issue-map fix: `DATE_VERSION` and `SOURCE_DATE_EPOCH` from the upstream commit date; drop `builtAt` from the checksummed set; pin Node 26.14.0 and the pnpm version. CI builds twice and compares `checksums.sha256`.
- **Files touched:** Touches: `smoke.sh`, `verify.yml`
- **Acceptance / verify:** Tests: CI job Acceptance: Two builds produce identical checksums
- **Status:** Implemented locally.

### BP-2: R-3

- **Goal:** `build-info.json` records only the upstream tag and sha. It has no fork tag, no fork commit, no patch hashes, no tool versions, so an artifact cannot be traced to a release. `verify_source` hashes patched files only.
- **Scope:** Issue-map fix: Record `forkTag`, `forkCommit`, `upstreamSha`, patch hashes, node/pnpm versions; add a full-tree hash of `up/` after patching.
- **Files touched:** Touches: `patcher.sh`
- **Acceptance / verify:** Tests: Spec on the JSON shape Acceptance: `build-info.json` identifies the release
- **Status:** Implemented locally.

### BP-3: V-1

- **Goal:** A new `rN` tag is cut for every commit, including docs and CI changes (r34 says "no new build was produced"). Users with an identical extension see "update available"; the number does not mean the extension changed. 34 releases in about 30 hours.
- **Scope:** Issue-map fix: New rule: an `rN` tag only when extension output changes (patches, catalog, build scripts, pinned deps). Docs/CI commits stay untagged.
- **Files touched:** Touches: docs/release-process.md
- **Acceptance / verify:** Tests: CI check: tag requires a changed `checksums.sha256` Acceptance: Next two docs-only commits get no tag
- **Status:** Decided 2026-12-14. Docs-only and CI-only commits get no new `rN` tag.

### BP-4: V-2

- **Goal:** 33 of 34 tags are lightweight and unsigned (only `r19` is annotated and signed); 7 early commits are unsigned; no tag protection ruleset.
- **Scope:** Issue-map fix: Annotated, SSH-signed tags (`git tag -s`), `.github/allowed_signers` published, ruleset forbidding tag delete/force-update and requiring signed commits on `main`.
- **Files touched:** Touches: repo settings (user), docs
- **Acceptance / verify:** Tests: `git tag -v` in the release workflow Acceptance: Release workflow fails on an unsigned tag
- **Status:** Decided 2026-12-14. Protecting tags stays a user-side repository step.

### BP-5: V-3

- **Goal:** No release artifacts, no provenance, no CHANGELOG file; release notes exist only as GitHub release bodies.
- **Scope:** Issue-map fix: `CHANGELOG.md`; tag-triggered workflow builds Chrome and Firefox, attaches zip + `checksums.sha256` + `build-info.json`, runs `actions/attest-build-provenance`, creates a draft release that the user publishes.
- **Files touched:** Touches: workflows, docs
- **Acceptance / verify:** Tests: workflow dry run Acceptance: `gh attestation verify` passes on the zip
- **Status:** Decided 2026-12-14. Artifacts wait for an actual draft release.
