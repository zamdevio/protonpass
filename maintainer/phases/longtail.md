# Long tail

> **Skim:** Scanners, install trust notes, advisory tracking, upstream bump rehearsal.

**Status:** partial. Install trust notes and osv scanning exist. Repository protection stays user-side. Upstream bump waits for an explicit go-ahead.
**Related:** [`1.46.0.md`](./1.46.0.md) · [`ci.md`](./ci.md) · [`pending.md`](./pending.md)

## Slices

| Slice | Goal | Status |
|-------|------|--------|
| **LT-1** | Repository protection and broader scanners | Decided. User-side step |
| **LT-2** | Document install trust (`--trust-lockfile`, public npm rewrite) | Implemented |
| **LT-3** | Track upstream advisories / osv | Implemented |
| **LT-4** | Rehearse the next upstream bump with the drift bot | Partial. Pin stays on the current validated tag until a green run |
