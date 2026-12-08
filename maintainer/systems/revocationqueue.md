# Revocation queue

> **Skim:** How a signed-out account is revoked on Proton today (working tree), and where the redesign lives.

**Source:** bullets copied verbatim from [`docs/seams.md`](../../docs/seams.md); the redesign is in the phase doc.

## Current behaviour (working tree)

- API: `hydrate`, `list`, `put`, `get`, `remove`, `clear`, plus `queueRevoke`, `pendingRevokes`, `dropRevoke` and `takeCorruption`.
- Writes run one at a time in call order. Each call records when it was made, so a `put` that started before a `remove` or `clear` of the same account is discarded instead of bringing the account back. Unrelated writes are never dropped.
- An unreadable or wrong-shape `switch:sessions` value is moved to `switch:sessions:corrupt` instead of being overwritten, and the worker shows a one-time notice.
- **Sign out (other account)**: queues a revoke for that session, removes the entry, then revokes it with its own stored tokens. A revoke that fails stays queued and is retried when the worker starts and when the connection comes back. After seven days without server confirmation it is dropped and a notice tells you to end that session from the account's security settings on the web.

## Redesign

Every sign-out records the server revoke before sending it, retries in the background with backoff, and shows the account as "Pending revocation" until Proton confirms. The full design, state machine, patch placement, test procedure and risks are in [`../phases/revocationstability.md`](../phases/revocationstability.md).

## Verifying a revocation

`scripts/revocation.sh` calls `GET /core/v4/users` with a saved access token and prints whether it is still valid or revoked. See [`../../docs/scripts.md`](../../docs/scripts.md) for its input modes.

---

**Related:**
- [`switcher.md`](./switcher.md)
- [`../phases/revocationstability.md`](../phases/revocationstability.md)
- [`../phases/pending.md`](../phases/pending.md) — item 8, session revocation verification
