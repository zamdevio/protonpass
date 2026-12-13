# Release and tags

> **Skim:** Tag scheme, signing, artifacts and provenance, changelog. The tag rules were decided on 2026-12-14. A release still waits for the manual checks and an explicit release request.

**Source:** relocated verbatim from the former root `PLAN.md` ("Release and tag process (proposal)": Scheme, Tags and signing, Artifacts and provenance, Changelog) on 2026-12-08; nothing was reworded.

## Release and tag process

### Scheme

Keep `fork-<upstream version>-r<N>`. The upstream base matters more than a fork
semver because every patch is anchored to one upstream commit, and
`parseForkTag` already orders by upstream version then N. Semver adds a second
number users cannot map to a Proton version (alternative in Q2).

- `N` increments only when extension output changes (a patch, the catalog, a build
  script that changes output, a pinned dependency). Docs, CI and plan commits do not
  get a tag.
- On an upstream bump the series restarts: `fork-1.46.0-r1`. The existing
  `fork-1.45.0` stays as the historical zero build; there is no `fork-1.45.0-r1` and
  none is invented. Old tags are never moved or deleted.
- Releases are created as pre-releases. The user promotes one to a full release after
  the checklist below. The update check ignores pre-releases, so "latest" means
  "tested". The `-stable` tag grammar is removed from the parser.

### Tags and signing

Annotated, SSH-signed tags (`git tag -s`); the public key is published in
`.github/allowed_signers`; README documents `git tag -v`. A GitHub ruleset forbids
deleting or force-updating `fork-*` tags and requires signed commits on `main`
(user-side setting, Q11).

### Artifacts and provenance

A tag-triggered workflow builds Chrome and Firefox, then uploads the zips,
`checksums.sha256` and `build-info.json`, runs `actions/attest-build-provenance`, and
creates a draft pre-release. A protected GitHub environment `release` requires the user's
approval before the workflow can publish. Verification:
`gh attestation verify <zip> --repo zamdevio/protonpass`. `patcher.sh run` stays the
canonical trusted path; the zip is a convenience build. No artifact is published for an
in-progress security fix until the fix is verified.

### Changelog

`CHANGELOG.md`, Keep a Changelog style, one section per tag:

```
## fork-1.45.0-r35 - 2026-12-10
Upstream: 1.45.0 (dff435a) | Extension changed: yes | Tests: N | Seams: N
### Security
### Added / Changed / Fixed
### Docs
### Not verified
```

The GitHub release body is generated from the section, so the file is the source of truth.

---

**Related:**
- [`build.md`](./build.md) — `release.conf` and reproducible builds
- [`advisory.md`](./advisory.md) — advisory flow
- [`../agents/architecture.md#6-identity-of-release-builds`](../agents/architecture.md#6-identity-of-release-builds)
- [`../phases/questions.md`](../phases/questions.md) — Q2, Q3, Q8, Q11, Q12
