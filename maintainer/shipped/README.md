# Shipped

> **Skim:** Dated record of what landed. Check here before re-implementing. Design lives in [`../systems/`](../systems/README.md); plans still ahead stay in [`../phases/`](../phases/README.md).

**Convention:** one file per landed slice or status snapshot, newest first. A record that is only in the working tree says **Local and uncommitted** in its first lines until it is committed. Prefer durable facts over commit hashes; name a hash only when the record is a historical snapshot that needs that exact revision.

| Date | Record | State |
|------|--------|-------|
| 2026-12-18 | [`productpass.md`](./productpass.md) — revocation, per-account security, release notices, session keepalive, account ops/stability | Local and uncommitted |
| 2026-12-08 | [`phase1fixes.md`](./phase1fixes.md) — Phase 1 critical fixes from `fix/phase1-clear` | Committed and on `main` |
| 2026-12-08 | [`status20261208.md`](./status20261208.md) — snapshot through the then-latest published development release | Historical |
| — | [`issuemap.md`](../shipped/issuemap.md) — historical issue list (relocated from `phases/`) | Archive |

## Maintainer workflow

1. Land the slice (tests green, `scripts/patcher.sh run` green).
2. Add a dated record here and a row above.
3. Fold durable behaviour into [`../systems/`](../systems/README.md).
4. Remove or shrink the phase doc that no longer has open slices, and update [`../focus.md`](../focus.md).
