# CI

> **Skim:** Workflows that exist now and the hardening plan.

**Source:** relocated verbatim from the former root `PLAN.md` ("CI hardening") on 2026-12-08; nothing was reworded. The "Current workflows" table is new.

## Current workflows

Facts read from `.github/workflows/` on 2026-12-08 (working tree).

| File | Trigger | Role |
|------|---------|------|
| [`verify.yml`](../../.github/workflows/verify.yml) | push, pull request, manual | Rebuilds the validated build from a clean checkout for `chrome` and `firefox`, shows the build attestation and uploads the reproduced extension |
| [`upstream-drift.yml`](../../.github/workflows/upstream-drift.yml) | daily at 06:17 UTC, manual | Looks for a newer upstream Pass tag and opens or updates a tracking issue |


## CI hardening

- Pin all actions by SHA with version comments; Dependabot for `github-actions`.
- Top-level `permissions: contents: read`; `persist-credentials: false`.
- Release job alone gets `contents: write`, `id-token: write`, `attestations: write`.
- Jobs: build matrix (chrome, firefox), reproducibility double build, shellcheck, actionlint,
  zizmor, gitleaks, scheduled osv-scanner (informational) and CodeQL (JavaScript) on the
  patched tree.
- Delete the `if: false` Safari job; Safari status lives in the docs.
- `upstream-drift.yml` keeps `issues: write`; the new-tag branch also runs the patcher in dry
  run and attaches the failing seam diff (item B).

---

**Related:**
- [`build.md`](./build.md)
- [`releases.md`](./releases.md)
- [`../phases/rollout.md`](../phases/rollout.md) — Phase 2 build and release plumbing
