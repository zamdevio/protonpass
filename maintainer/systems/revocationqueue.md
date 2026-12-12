# Revocation queue

> **Skim:** How a signed-out account is revoked on Proton today (working tree), and where the redesign lives.

**Source:** bullets copied verbatim from [`docs/seams.md`](../../docs/seams.md); the redesign is in the phase doc.

## Current behaviour (working tree)

- API: `hydrate`, `list`, `put`, `get`, `remove`, `clear`, plus `queueRevoke`, `pendingRevokes`, `dropRevoke`, `updateRevoke`, `completeRevoke`, history controls and `takeCorruption`.
- Writes run one at a time in call order. Each call records when it was made, so a `put` that started before a `remove` or `clear` of the same account is discarded instead of bringing the account back. Unrelated writes are never dropped.
- An unreadable or wrong-shape `switch:sessions` value is moved to `switch:sessions:corrupt` instead of being overwritten, and the worker shows a one-time notice.
- **Sign out (other account)**: queues a revoke for that session, removes the entry, then revokes it with its own stored tokens. A revoke that fails stays queued and is retried with backoff when the worker starts, when the connection comes back, and when the `switch::revoke-retry` alarm fires. After seven days without server confirmation the row becomes `failed` and automatic retries stop. A manual Revoke is limited to 3 tries per rolling 24 hours.
- **Hard logout of the active session**: current-account sign-out, sign out all, and a lock-adapter logout record the active session's revoke before `logout`, remove that account from the registry, and retry once before returning. A failed revoke stays queued. Soft logout does not record a revoke. A persist of the session whose sign-out started is refused by `UID`.

## Redesign

Every sign-out records the server revoke before sending it, retries in the background with backoff, and shows the account as "Pending revocation" until Proton confirms. The full design, state machine, patch placement, test procedure and risks are in [`../phases/revocationstability.md`](../phases/revocationstability.md).

## Verifying a revocation

`scripts/revocation.sh` calls `GET /core/v4/users` with a saved access token and prints whether it is still valid or revoked. See [`../../docs/scripts.md`](../../docs/scripts.md) for its input modes.

---

**Related:**
- [`switcher.md`](./switcher.md)
- [`../phases/revocationstability.md`](../phases/revocationstability.md)
- [`../phases/pending.md`](../phases/pending.md) — item 8, session revocation verification
