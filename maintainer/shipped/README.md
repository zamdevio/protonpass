# Shipped

> **Skim:** Dated record of what landed. Check here before re-implementing. Design lives in [`../systems/`](../systems/README.md); plans still ahead stay in [`../phases/`](../phases/README.md).

**Convention:** one file per landed slice or status snapshot, newest first. A record that is only in the working tree says **Local and uncommitted** in its first lines until it is committed.

| Date | Record | State |
|------|--------|-------|
| 2026-12-08 | [`phase1fixes.md`](./phase1fixes.md) — C-1 to C-6, B-4, B-11, R-1, S-1, S-2, D-2, D-3 and the partial B-9/B-10, R-2/R-3, S-2 items | Committed, merged into `main` (`b1ac4e1`, signed) and pushed; not released |
| 2026-12-08 | [`status20261208.md`](./status20261208.md) — everything through `fork-1.45.0-r34` | Released |

## Maintainer workflow

1. Land the slice (tests green, `scripts/patcher.sh run` green).
2. Copy [`../templates/shipped.md`](../templates/shipped.md) to a new file here and add a row above.
3. Fold durable behaviour into [`../systems/`](../systems/README.md).
4. Tick the item in the phase doc and update [`../focus.md`](../focus.md).
