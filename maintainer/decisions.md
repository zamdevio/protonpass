# Settled decisions

> **Skim:** Every decision the owner has settled, with its date, status and a link to the plan section that records it. Contributor-only. Open decisions stay in [`phases/questions.md`](./phases/questions.md) (Q1 to Q13) and in each plan's own open-question list. Design rationale for users and auditors is in [`../docs/decisions.md`](../docs/decisions.md), which this record does not replace.

**Scope:** settled decisions only. A decision appears here once the owner records it as decided; nothing is inferred from a recommendation. Numbering is local to this record and is not the numbering of the revocation-stability decisions or of Q1 to Q13.

## Revocation stability

Source plan: [`phases/revocationstability.md`](./phases/revocationstability.md).

| # | Decision | Settled as | Date | Status | Source |
|---|----------|------------|------|--------|--------|
| 1 | Retry hook | Wire Proton's half-built `onLogoutFailure` hook so every sign-out, current and non-current, queues the revoke for retry when offline or when it fails. | 2026-12-08 | Decided | [Decisions (2026-12-08), item 1](./phases/revocationstability.md#decisions-2026-12-08) · [RS-1](./phases/revocationstability.md#rs-1-record-and-sign-out-path) |
| 2 | Pending revocation state | A signed-out account stays in the local list as "pending revocation" instead of being deleted straight away. It is hidden from the popup switcher and shown only in the settings Accounts tab, with no Switch button. | 2026-12-08 | Decided | [Decisions (2026-12-08), item 2](./phases/revocationstability.md#decisions-2026-12-08) · [RS-5](./phases/revocationstability.md#rs-5-settings-ui-built-once) |
| 3 | Silent background retries | Queued revokes retry silently in the background with backoff, without spamming the API. | 2026-12-08 | Decided | [Decisions (2026-12-08), item 3](./phases/revocationstability.md#decisions-2026-12-08) · [RS-2](./phases/revocationstability.md#rs-2-silent-background-retries-with-backoff) |
| 4 | 7-day give-up | After 7 days of giving up, the pending row flips to "failed" with a manual Revoke button. | 2026-12-08 | Decided | [Decisions (2026-12-08), item 4](./phases/revocationstability.md#decisions-2026-12-08) · [RS-3](./phases/revocationstability.md#rs-3-7-day-give-up-flips-the-row-to-failed) |
| 5 | Manual Revoke limit | The manual Revoke button is limited to 3 tries per rolling 24 hours, not a calendar day, so the limit cannot be doubled around midnight. | 2026-12-08 | Decided | [Decisions (2026-12-08), item 5](./phases/revocationstability.md#decisions-2026-12-08) · [RS-4](./phases/revocationstability.md#rs-4-manual-revoke-limited-to-3-tries-per-day-worker-side) · [Open questions, item 3](./phases/revocationstability.md#open-questions) |
| 6 | Current-account offline sign-out | Fix the confirmed bug where signing out the current account while offline never retries. | 2026-12-08 | Decided | [Decisions (2026-12-08), item 6](./phases/revocationstability.md#decisions-2026-12-08) · [RS-1](./phases/revocationstability.md#rs-1-record-and-sign-out-path) |
| 7 | Patch number | Revocation stability is `patches/switcher/07-revocation-stability.patch`; per-account security is `08-account-security.patch`. | 2026-12-08 | Decided | [Open questions answered, item 7](./phases/revocationstability.md#decisions-2026-12-08) · [Open questions, item 1](./phases/revocationstability.md#open-questions) · [Patch placement](./phases/revocationstability.md#patch-placement) |
| 8 | Copy token | Final rule, 2026-12-08; replaces earlier same-day wording. Copy token exists only in `fork-dev` builds and never appears in release builds. In `fork-dev` the button is available on any row that still holds tokens: signed-in rows; pending-revocation rows, which keep `AccessToken`/`RefreshToken` (or the cookie fields) for the offline retry; and failed rows, which keep the same fields until the revoke succeeds or the user removes them. It is unavailable only once the account is fully gone from the device and its tokens are deleted: after a successful revoke, after "Remove from this device", or after any other path that wipes the record. Because `AUTH_SESSIONS` never carries tokens, the button fetches the token block of the row through a separate message that the worker answers only in `fork-dev` builds. | 2026-12-08 | Decided | [Open questions answered, item 8](./phases/revocationstability.md#decisions-2026-12-08) · [Open questions, item 2](./phases/revocationstability.md#open-questions) · [RS-5, Copy token rule](./phases/revocationstability.md#rs-5-settings-ui-built-once) |
| 9 | Retry backoff | Exponential backoff with full jitter: 1 minute base, doubling per attempt, 6-hour cap. `delay = random(0, min(cap, base * 2^attempts))`. | 2026-12-08 | Decided | [Open questions answered, item 9](./phases/revocationstability.md#decisions-2026-12-08) · [Open questions, item 4](./phases/revocationstability.md#open-questions) · [RS-2](./phases/revocationstability.md#rs-2-silent-background-retries-with-backoff) |
| 10 | "Why is this account still listed?" explainer | An info icon on pending and failed rows opens a sliding panel that explains why the signed-out account is still listed. | 2026-12-08 | Decided | [Open questions answered, item 10](./phases/revocationstability.md#decisions-2026-12-08) · [RS-6](./phases/revocationstability.md#rs-6-explainer-why-is-this-account-still-listed) |
| 11 | Recent sign-outs window | A fixed 48 hours. It is not configurable and not rolling: each entry is removed 48 hours after its `completedAt`. Users who do not want the history press Clear (with its inline confirm) or turn off the "Track recent sign-outs" toggle. | 2026-12-08 | Decided | [Open questions answered, item 11](./phases/revocationstability.md#decisions-2026-12-08) · [Open questions, item 10](./phases/revocationstability.md#open-questions) · [RS-7, User controls](./phases/revocationstability.md#user-controls-for-recent-sign-outs) |

## CI and upstream

| # | Decision | Settled as | Date | Status | Source |
|---|----------|------------|------|--------|--------|
| 12 | Upstream-drift workflow | The `upstream-drift` workflow runs daily on the cron `17 6 * * *`: 06:17 UTC = 14:17 MYT (UTC+8). It can also be run by hand (`workflow_dispatch`, with a `dry_run` input that writes nothing) and runs on a push to `main` that touches `config/fork.conf`. Notifications are GitHub-only: no mail secrets, no SMTP and no third-party mail action. A new drift issue is assigned to `zamdevio` and @mentions `@zamdevio`, and GitHub sends its own email for those and for a failed scheduled run. There is one GitHub issue per upstream version; when a newer version appears, the older open issue is closed as superseded, so at most one drift issue stays open. An open issue gets a silent daily "Last checked" edit and a reminder comment at most every 84 hours. The issue closes itself when `PROTON_MAX_REF` reaches or passes its version, right after a pin-bump push or on the next daily run. | 2026-12-08 | Decided | [`.github/workflows/upstream-drift.yml`](../.github/workflows/upstream-drift.yml) · [CI: Upstream drift watcher](./systems/ci.md#upstream-drift-watcher) · [Upstream version bump](./systems/upstream.md) |

## Release questions

Source list: [`phases/questions.md`](./phases/questions.md).

| # | Decision | Settled as | Date | Status | Source |
|---|----------|------------|------|--------|--------|
| 13 | Copy token in release builds (Q4) | Copy token never appears in release builds; it exists only in `fork-dev` builds. On which rows the button shows in `fork-dev`, see row 8. | 2026-12-08 | Decided | [Q4](./phases/questions.md) · [RS-5, Copy token rule](./phases/revocationstability.md#rs-5-settings-ui-built-once) |

## Revocation stability, continued

| # | Decision | Settled as | Date | Status | Source |
|---|----------|------------|------|--------|--------|
| 14 | Sign out all (revocation open question 6) | Yes. Sign out all while offline turns every account into a pending row, the same as single sign-out. | 2026-12-08 | Decided | [Open questions answered, item 13](./phases/revocationstability.md#decisions-2026-12-08) · [Open questions, item 6](./phases/revocationstability.md#open-questions) · [RS-1](./phases/revocationstability.md#rs-1-record-and-sign-out-path) |
| 15 | Lock-driven hard logouts (revocation open question 7) | Yes. A logout forced by a lock adapter creates a visible pending row, through `onLogoutFailure`. | 2026-12-08 | Decided | [Open questions answered, item 14](./phases/revocationstability.md#decisions-2026-12-08) · [Open questions, item 7](./phases/revocationstability.md#open-questions) · [RS-1](./phases/revocationstability.md#rs-1-record-and-sign-out-path) |
| 16 | `saveAccount` guard | The guard keys off the old session, not the user. It refuses a persist only for the session whose sign-out started, matched by the session `UID`, and never by `UserID`. Signing the same account in again while its old session is pending creates a new session with a new `UID`, which saves normally, alongside the pending row. | 2026-12-08 | Decided | [Open questions answered, item 15](./phases/revocationstability.md#decisions-2026-12-08) · [RS-1](./phases/revocationstability.md#rs-1-record-and-sign-out-path) |
| 17 | Hard-logout recording | Every hard logout records the active session before `logout`, including lock-adapter logout, and removes that account from the registry. Soft logout does not record. | 2026-12-12 | Decided for implementation | [Plan corrections, item 16](./phases/revocationstability.md#plan-corrections-2026-12-12) |
| 18 | Immediate revoke result | After a hard logout, one retry is awaited. Success or 401 drops the record before return. Other failures keep it. | 2026-12-12 | Decided for implementation | [Plan corrections, item 18](./phases/revocationstability.md#plan-corrections-2026-12-12) |
| 19 | Cookie-session retry | Cookie records skip the bearer probe and are retried with cookie auth. | 2026-12-12 | Decided for implementation | [Plan corrections, item 20](./phases/revocationstability.md#plan-corrections-2026-12-12) |
| 20 | Failed-row removal | A failed row stays until a revoke succeeds or the server answers 401. | 2026-12-12 | Decided for implementation | [Plan corrections, item 21](./phases/revocationstability.md#plan-corrections-2026-12-12) |

---

**Related:**
- [`focus.md`](./focus.md)
- [`phases/README.md`](./phases/README.md)
- [`phases/checklist.md`](./phases/checklist.md)
- [`phases/questions.md`](./phases/questions.md) — release questions Q1 to Q13 (Q4 decided)
