# Settled decisions

> **Skim:** Every decision the owner has settled, with its date, status and a link to the plan section that records it. Contributor-only. Open decisions stay in [`phases/questions.md`](./phases/questions.md) (Q1 to Q13) and in each plan's own open-question list. Design rationale for users and auditors is in [`../docs/decisions.md`](../docs/decisions.md), which this record does not replace.

**Scope:** settled decisions only. A decision appears here once the owner records it as decided; nothing is inferred from a recommendation. Numbering is local to this record and is not the numbering of the revocation-stability decisions or of Q1 to Q13.

## Revocation stability

Source plan: [`shipped/productpass.md`](./shipped/productpass.md).

| # | Decision | Settled as | Date | Status | Source |
|---|----------|------------|------|--------|--------|
| 1 | Retry hook | Wire Proton's half-built `onLogoutFailure` hook so every sign-out, current and non-current, queues the revoke for retry when offline or when it fails. | 2026-12-08 | Decided | [Decisions (2026-12-08), item 1](./shipped/productpass.md#decisions-2026-12-08) · [RS-1](./shipped/productpass.md#rs-1-record-and-sign-out-path) |
| 2 | Pending revocation state | A signed-out account stays in the local list as "pending revocation" instead of being deleted straight away. It is hidden from the popup switcher and shown only in the settings Accounts tab, with no Switch button. | 2026-12-08 | Decided | [Decisions (2026-12-08), item 2](./shipped/productpass.md#decisions-2026-12-08) · [RS-5](./shipped/productpass.md#rs-5-settings-ui-built-once) |
| 3 | Silent background retries | Queued revokes retry silently in the background with backoff, without spamming the API. | 2026-12-08 | Decided | [Decisions (2026-12-08), item 3](./shipped/productpass.md#decisions-2026-12-08) · [RS-2](./shipped/productpass.md#rs-2-silent-background-retries-with-backoff) |
| 4 | 7-day give-up | After 7 days of giving up, the pending row flips to "failed" with a manual Revoke button. | 2026-12-08 | Decided | [Decisions (2026-12-08), item 4](./shipped/productpass.md#decisions-2026-12-08) · [RS-3](./shipped/productpass.md#rs-3-7-day-give-up-flips-the-row-to-failed) |
| 5 | Manual Revoke limit | The manual Revoke button is limited to 3 tries per rolling 24 hours, not a calendar day, so the limit cannot be doubled around midnight. | 2026-12-08 | Decided | [Decisions (2026-12-08), item 5](./shipped/productpass.md#decisions-2026-12-08) · [RS-4](./shipped/productpass.md#rs-4-manual-revoke-limited-to-3-tries-per-day-worker-side) · [Open questions, item 3](./shipped/productpass.md#open-questions) |
| 6 | Current-account offline sign-out | Fix the confirmed bug where signing out the current account while offline never retries. | 2026-12-08 | Decided | [Decisions (2026-12-08), item 6](./shipped/productpass.md#decisions-2026-12-08) · [RS-1](./shipped/productpass.md#rs-1-record-and-sign-out-path) |
| 7 | Patch number | Revocation stability is `patches/switcher/07-revocation-stability.patch`; per-account security is `08-account-security.patch`. | 2026-12-08 | Decided | [Open questions answered, item 7](./shipped/productpass.md#decisions-2026-12-08) · [Open questions, item 1](./shipped/productpass.md#open-questions) · [Patch placement](./shipped/productpass.md#patch-placement) |
| 8 | Copy token | Final rule, 2026-12-08; replaces earlier same-day wording. Copy token exists only in `fork-dev` builds and never appears in release builds. In `fork-dev` the button is available on any row that still holds tokens: signed-in rows; pending-revocation rows, which keep `AccessToken`/`RefreshToken` (or the cookie fields) for the offline retry; and failed rows, which keep the same fields until the revoke succeeds or the user removes them. It is unavailable only once the account is fully gone from the device and its tokens are deleted: after a successful revoke, after "Remove from this device", or after any other path that wipes the record. Because `AUTH_SESSIONS` never carries tokens, the button fetches the token block of the row through a separate message that the worker answers only in `fork-dev` builds. | 2026-12-08 | Decided | [Open questions answered, item 8](./shipped/productpass.md#decisions-2026-12-08) · [Open questions, item 2](./shipped/productpass.md#open-questions) · [RS-5, Copy token rule](./shipped/productpass.md#rs-5-settings-ui-built-once) |
| 9 | Retry backoff | Exponential backoff with full jitter: 1 minute base, doubling per attempt, 6-hour cap. `delay = random(0, min(cap, base * 2^attempts))`. | 2026-12-08 | Decided | [Open questions answered, item 9](./shipped/productpass.md#decisions-2026-12-08) · [Open questions, item 4](./shipped/productpass.md#open-questions) · [RS-2](./shipped/productpass.md#rs-2-silent-background-retries-with-backoff) |
| 10 | "Why is this account still listed?" explainer | An info icon on pending and failed rows opens a sliding panel that explains why the signed-out account is still listed. | 2026-12-08 | Decided | [Open questions answered, item 10](./shipped/productpass.md#decisions-2026-12-08) · [RS-6](./shipped/productpass.md#rs-6-explainer-why-is-this-account-still-listed) |
| 11 | Recent sign-outs window | A fixed 48 hours. It is not configurable and not rolling: each entry is removed 48 hours after its `completedAt`. Users who do not want the history press Clear (with its inline confirm) or turn off the "Track recent sign-outs" toggle. | 2026-12-08 | Decided | [Open questions answered, item 11](./shipped/productpass.md#decisions-2026-12-08) · [Open questions, item 10](./shipped/productpass.md#open-questions) · [RS-7, User controls](./shipped/productpass.md#user-controls-for-recent-sign-outs) |

## CI and upstream

| # | Decision | Settled as | Date | Status | Source |
|---|----------|------------|------|--------|--------|
| 12 | Upstream-drift workflow | The `upstream-drift` workflow runs daily on the cron `17 6 * * *`: 06:17 UTC = 14:17 MYT (UTC+8). It can also be run by hand (`workflow_dispatch`, with a `dry_run` input that writes nothing) and runs on a push to `main` that touches `config/fork.conf`. Notifications are GitHub-only: no mail secrets, no SMTP and no third-party mail action. A new drift issue is assigned to `zamdevio` and @mentions `@zamdevio`, and GitHub sends its own email for those and for a failed scheduled run. There is one GitHub issue per upstream version; when a newer version appears, the older open issue is closed as superseded, so at most one drift issue stays open. An open issue gets a silent daily "Last checked" edit and a reminder comment at most every 84 hours. The issue closes itself when `PROTON_MAX_REF` reaches or passes its version, right after a pin-bump push or on the next daily run. | 2026-12-08 | Decided | [`.github/workflows/upstream-drift.yml`](../.github/workflows/upstream-drift.yml) · [CI: Upstream drift watcher](./systems/ci.md#upstream-drift-watcher) · [Upstream version bump](./systems/upstream.md) |

## Release questions

Source list: [`phases/questions.md`](./phases/questions.md).

| # | Decision | Settled as | Date | Status | Source |
|---|----------|------------|------|--------|--------|
| 13 | Copy token in release builds (Q4) | Copy token never appears in release builds; it exists only in `fork-dev` builds. On which rows the button shows in `fork-dev`, see row 8. | 2026-12-08 | Decided | [Q4](./phases/questions.md) · [RS-5, Copy token rule](./shipped/productpass.md#rs-5-settings-ui-built-once) |
| 21 | Personal-use fork (Q1) | The fork stays for personal use. Packaged builds are not published as a Proton product. | 2026-12-14 | Decided | [Q1](./phases/questions.md) |
| 22 | Release tag shape (Q2) | Stable releases use `fork-<upstream>`. Development releases keep `fork-<upstream>-rN`. | 2026-12-17 | Decided | [Q2](./phases/questions.md) |
| 23 | Build index reset (Q3) | The build index resets to `r1` on each upstream bump. Historical `r2` through `r34` stay as they are. A bad tag is flagged through `fork-status.json`. | 2026-12-14 | Decided | [Q3](./phases/questions.md) |
| 24 | Update checks (Q5) | Ordinary update notices are on by default and can be turned off in Settings → Releases. Security notices for release builds stay independent of that toggle. | 2026-12-17 | Decided | [Q5](./phases/questions.md) |
| 25 | Flagged-build severity (Q6) | Low stays dismissible, medium stays a banner, and high or critical require an update. There is no blanket hard gate. | 2026-12-14 | Decided | [Q6](./phases/questions.md) |
| 26 | Lock prompt (Q7) | Adding a second account prompts once to set a lock. A lock is not forced, and Proton's default of no lock stays. | 2026-12-14 | Decided | [Q7](./phases/questions.md) |
| 27 | Release artifacts (Q8) | Zips with provenance are published through a draft release that the owner approves. Artifacts wait for an actual release. | 2026-12-14 | Decided | [Q8](./phases/questions.md) |
| 28 | Status signing (Q9) | `fork-status.json` is signed with an offline key before high or critical flags are treated as authoritative. Until that key exists, an unsigned file does not raise those severities. No private key is stored in the repository. | 2026-12-14 | Decided | [Q9](./phases/questions.md) |
| 29 | Extension ID (Q10) | Release builds keep Proton's extension ID for now. | 2026-12-14 | Decided | [Q10](./phases/questions.md) |
| 30 | Repository protection (Q11) | `main` and `fork-*` tags should be protected, commits should be signed, and Dependabot security updates should be enabled. Changing those repository settings stays a user-side step. | 2026-12-14 | Decided | [Q11](./phases/questions.md) |
| 31 | Docs and CI tags (Q12) | Docs-only and CI-only commits get no new `rN` tag. | 2026-12-14 | Decided | [Q12](./phases/questions.md) |
| 32 | Switch reboot (Q13) | A switch keeps the full reboot and the existing progress state. Decrypted vault state is not cached. | 2026-12-14 | Decided | [Q13](./phases/questions.md) |
| 33 | Per-account security | Lock mode and auto-lock stay inside each account session. PINs, passwords, and lock tokens are not copied. Only clipboard auto-clear is stored per account in `switch:settings`, keyed by `UserID`. The Security tab edits the active account only. Other accounts stay read-only with Switch to edit. Autofill, theme, and the pause list stay global and are kept across a switch. A new account starts with clipboard auto-clear unset. The current shared clipboard value is copied once to every saved account. A rollback may ask for the clipboard value again. The other-accounts list stays visible while the active account is locked. A leftover auto-lock alarm cannot lock the current account. The lock prompt is separate from the per-account store. | 2026-12-14 | Decided | [`shipped/productpass.md`](./shipped/productpass.md) |
| 34 | Fresh checkout flag (TL-6) | The current safe default stays. `--fresh` is not added. A stale `up/` is replaced only with consent or an explicit flag. | 2026-12-14 | Decided | [TL-6](./shipped/productpass.md) |
| 35 | Lock-expiry helper on 1.46.0 (UV-6) | Leave the leftover-alarm check in `08-account-security.patch` as-is. `authStore.isLockExpired()` returns false when last-extend is undefined, while the leftover-alarm guard also requires a defined last-extend before it reschedules. The two checks are not the same operation. | 2026-12-23 | Decided | [`phases/1.46.0.md`](./phases/1.46.0.md) |
| 36 | Fork helpers on 1.46.0 (UV-12) | Keep the fork's existing `requestFork({...})` call for Add account. Do not adopt Pass Lite or `getLiteForkSelector` in the switcher; that flow is an upgrade checkout, not multi-account. | 2026-12-23 | Decided | [`phases/1.46.0.md`](./phases/1.46.0.md) |

## Revocation stability, continued

| # | Decision | Settled as | Date | Status | Source |
|---|----------|------------|------|--------|--------|
| 14 | Sign out all (revocation open question 6) | Yes. Sign out all while offline turns every account into a pending row, the same as single sign-out. | 2026-12-08 | Decided | [Open questions answered, item 13](./shipped/productpass.md#decisions-2026-12-08) · [Open questions, item 6](./shipped/productpass.md#open-questions) · [RS-1](./shipped/productpass.md#rs-1-record-and-sign-out-path) |
| 15 | Lock-driven hard logouts (revocation open question 7) | Yes. A logout forced by a lock adapter creates a visible pending row, through `onLogoutFailure`. | 2026-12-08 | Decided | [Open questions answered, item 14](./shipped/productpass.md#decisions-2026-12-08) · [Open questions, item 7](./shipped/productpass.md#open-questions) · [RS-1](./shipped/productpass.md#rs-1-record-and-sign-out-path) |
| 16 | `saveAccount` guard | The guard keys off the old session, not the user. It refuses a persist only for the session whose sign-out started, matched by the session `UID`, and never by `UserID`. Signing the same account in again while its old session is pending creates a new session with a new `UID`, which saves normally, alongside the pending row. | 2026-12-08 | Decided | [Open questions answered, item 15](./shipped/productpass.md#decisions-2026-12-08) · [RS-1](./shipped/productpass.md#rs-1-record-and-sign-out-path) |
| 17 | Hard-logout recording | Every hard logout records the active session before `logout`, including lock-adapter logout, and removes that account from the registry. Soft logout does not record. | 2026-12-12 | Decided for implementation | [Plan corrections, item 16](./shipped/productpass.md#plan-corrections-2026-12-12) |
| 18 | Immediate revoke result | After a hard logout, one retry is awaited. Success or 401 drops the record before return. Other failures keep it. | 2026-12-12 | Decided for implementation | [Plan corrections, item 18](./shipped/productpass.md#plan-corrections-2026-12-12) |
| 19 | Cookie-session retry | Cookie records skip the bearer probe and are retried with cookie auth. | 2026-12-12 | Decided for implementation | [Plan corrections, item 20](./shipped/productpass.md#plan-corrections-2026-12-12) |
| 20 | Failed-row removal | A failed row stays until a revoke succeeds or the server answers 401. | 2026-12-12 | Decided for implementation | [Plan corrections, item 21](./shipped/productpass.md#plan-corrections-2026-12-12) |

---

**Related:**
- [`focus.md`](./focus.md)
- [`phases/README.md`](./phases/README.md)
- [`phases/checklist.md`](./phases/checklist.md)
- [`phases/questions.md`](./phases/questions.md) — release questions Q1 to Q13 (Q4 decided)
