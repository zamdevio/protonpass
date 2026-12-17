# CI hardening

> **Skim:** Workflow hardening: pinned actions, permissions, scanners, double-build checksum compare.

**Status:** verify, upstream-drift, osv-scan, and fork-status workflows exist. Repository protection stays a user-side step.
**Related:** [`../systems/ci.md`](../systems/ci.md) · [`buildrelease.md`](./buildrelease.md)

## Slices

| Slice | Goal | Status |
|-------|------|--------|
| **CI-1** | Pin actions; least-privilege permissions; no persisted credentials | Implemented |
| **CI-2** | Patcher help and workflow lint cleanups | Implemented |
| **CI-3** | Branch protection, Dependabot, extra scanners | Decided. User-side / later |
| **CI-4** | Track upstream lockfile advisories | Implemented as residual risk + osv workflow |
| **CI-5** | Two runners build and compare checksums | Implemented in `verify.yml` |
| **CI-6** | Upstream drift watcher | Implemented |
