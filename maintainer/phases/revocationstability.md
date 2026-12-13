# Revocation stability (workstream)

**Status:** implemented locally. RS-1 to RS-7 and the RS-9 packaging are in the tree. RS-8's automated path is covered by the worker tests. The real offline browser check stays for the later manual pass.
**Branch:** `main` (working tree). The earlier note that this lived uncommitted on `fix/phase1-clear` is obsolete.
**Related:** [`issuemap.md`](./issuemap.md), [`rollout.md`](./rollout.md) and [`questions.md`](./questions.md) (issue map, phased rollout, Q1-Q13), C-4 (revoke retry), BH-7 (revoke retry behaviour), the per-account security settings plan (patch 08).

File references are relative to `up/` (the patched tree) unless they start with `scripts/`, `docs/` or `patches/`. They were read on this branch on 2026-12-08. "Verified" means read in code. "Hypothesis" means the code allows it but no test or live run confirms it yet.

**Order of work:** this workstream's **Phase 1 (revocation stability) comes first**. **Phase 2** is everything else in the plan, tracked in [Phase 2](#phase-2-everything-else-in-the-plan) below so nothing is missed.

The "Phase 1" and "Phase 2" labels in this document belong to this workstream. They are separate from the "Phase 0 - Plan and decisions" ... "Phase 6 - Long tail" rollout in [`rollout.md`](./rollout.md).

## Decisions (2026-12-08)

Recorded as decided, with the original intent preserved.

**Phase 1: revocation stability, done first.**

1. Finish Proton's half-built retry hook: wire `onLogoutFailure` so every sign-out, current and non-current, queues the revoke for retry when offline or when it fails.
2. Keep the account in the local list in a "pending revocation" state instead of deleting it straight away. Hide it from the popup's account switcher, and show it only in the settings Accounts tab, with no Switch button.
3. Retry silently in the background with backoff, without spamming the API.
4. After 7 days of giving up, flip the pending row to a "failed" state with a manual "Revoke" button.
5. Limit that manual Revoke button to 3 tries per day.
6. Fix the confirmed bug where signing out the current account while offline never retries.

The slice order in [Slices](#slices) differs from this decision numbering: slices are grouped by layer (store and worker, then the settings UI once, then packaging).

**Open questions answered (2026-12-08).**

7. **Patch number:** this work is `patches/switcher/07-revocation-stability.patch`. Per-account security moves to `08-account-security.patch`.
8. **Copy token:** final rule, 2026-12-08; replaces earlier same-day wording. Only in `fork-dev` builds, never in release builds. In `fork-dev` the button is available on any row that still holds tokens: signed-in rows; pending-revocation rows, which keep `AccessToken`/`RefreshToken` (or the cookie fields) for the offline retry; and failed rows, which keep the same fields until the revoke succeeds or the user removes them. It is unavailable only once the account is fully gone from the device and its tokens are deleted: after a successful revoke, after "Remove from this device", or after any other path that wipes the record. See the Copy token rule in RS-5.
9. **Backoff:** confirmed as proposed: 1 minute base, doubling per attempt up to a 6-hour cap, with full jitter (RS-2).
10. **"Why is this account still listed?" explainer:** kept. An info icon on pending and failed rows opens a sliding panel that explains the pending state (slice RS-6).
11. **Recent sign-outs window:** a fixed 48 hours. It is not configurable and not rolling: each entry is removed 48 hours after its `completedAt`. Users who do not want the history press Clear (with its inline confirm) or turn off the "Track recent sign-outs" toggle (slice RS-7).
12. **Manual limit window:** rolling 24 hours rather than a calendar day, so the limit cannot be doubled around midnight (RS-4).
13. **Sign out all:** yes. Sign out all while offline turns every account into a pending row, the same as single sign-out (RS-1).
14. **Lock-driven hard logouts:** yes. A logout forced by a lock adapter creates a visible pending row, through `onLogoutFailure` (RS-1).
15. **`saveAccount` guard:** the guard keys off the old session, not the user. It refuses a persist only for the session whose sign-out started, matched by the session `UID`, and never by `UserID`. A new sign-in of the same account while its old session is pending saves normally (RS-1).

**Phase 2:** once revocation is solid, move on to the other items in the plan. Each one is tracked in this document.

## Plan corrections (2026-12-12)

These corrections keep the intended behaviour and remove assumptions that would force the slices to be redone.

16. **Hard logout is recorded before the request.** Every hard logout records the active session's revoke before `logout` runs, including current-account sign-out, sign out all, and a lock-adapter logout. The account is removed from the registry when that logout ends the session. Soft logout does not record a revoke.
17. **`onLogoutFailure` is a backup.** The hook still runs only for an offline revoke failure and receives only the `UID`. The wrapper snapshots the session while it is still readable, and if the record is missing after `logout` returns, it writes that snapshot before the sign-out continues. The hook is not the primary path for 5xx or other failures.
18. **Resolve the immediate attempt before returning.** After a hard logout, the recorded revoke is retried once. Success or 401 drops the record before the operation returns, so a normal online sign-out does not leave a pending row. Any other failure keeps the record.
19. **Revocation rows are identified by `UID`.** A pending old session and a new sign-in of the same `UserID` can exist together. Switch and resume keep reading `entries` only.
20. **Cookie sessions skip the bearer probe.** The read-only `GET /core/v4/users` probe runs only when the pending record has an access token. A cookie session is retried by calling revoke with its cookie auth. A probe is never required for a cookie record.
21. **Failed rows stay until a revoke succeeds.** A failed row is removed when a manual revoke succeeds or the server answers 401. "Remove from this device" is not part of this work unless that option is decided later.
22. **Backoff floor.** The first automatic attempt right after sign-out stays immediate. Later automatic delays use the decided full-jitter formula, then wait at least 1 minute so the alarm floor is respected.
23. **Store updates keep `queuedAt`.** Retry state is written with an update that changes attempt and state fields and never resets the original `queuedAt`.
24. **Catalog hashes include the patched sources.** Patch 07 is added with its own hash. `files` and `sourceHashes` are updated for every file the patch adds or changes, including `auth.alarms.ts` when that file changes. Patches 00-06 keep their own file hashes.

## Current behaviour (verified)

### Sign-out paths

| Path | What happens today | Retry queued? |
| --- | --- | --- |
| Sign out another (non-current) account | `signOutAccount` (`applications/pass-extension/src/app/worker/services/auth/auth.service.ts` L837-852) builds a `PendingRevoke` with `toPendingRevoke` (L593), stores it with `multiSessions.queueRevoke` (L841), removes the registry entry (L842), clears `ps` if it holds that account, then fires `retryPendingRevokes()` without awaiting it (L850). | Yes, recorded before the request goes out. |
| Sign out the current account | L854-863: `++accountEpoch`, `multiSessions.remove(target)` (L858), then upstream `authService.logout({ soft: false, broadcast: false })` (L860), then the next saved account is resumed with `forceLock`. | **No. Confirmed bug (RS-1 records it, RS-8 closes it end to end).** |
| Sign out all | L820-830: `revokeStoredSessions()` (L634-645) queues a pending revoke for every registry entry and tries it, `multiSessions.clear()` removes the entries but keeps `revokes`, then upstream `logout` revokes the active session. | Only for entries in the registry. If the active account is missing from the registry, its revoke depends on upstream `logout` and is not retried (hypothesis, not tested). |

### Upstream `logout` and the unused hook

`logout` in `packages/pass/lib/auth/service.ts` (L280-304):

- For a hard logout (`soft: false`) it awaits the revoke. If the revoke fails with an offline error, it calls the optional `config.onLogoutFailure?.(UID)` (L293). Any other error is swallowed.
- It then calls `api.reset()`, `authStore.clear()` and `onLogoutComplete` regardless of the revoke result.
- Upstream's own comment on the hook (L120-122): "Only the session `UID` is passed (should be stored to revoke after)".
- Neither upstream nor the fork sets `onLogoutFailure`. The only references in the tree are the declaration and the call.

Consequences:

- An offline revoke of the current account is dropped: no queue entry, no retry, no notice. The token stays valid on Proton's servers until it expires or is revoked from the account's security page.
- Because `onLogoutFailure` only fires on **offline** errors, wiring the hook alone does not cover other failures (5xx, timeouts that are not classified as offline). Decision 1 asks for retry "when offline **or when it fails**", so the fork records the revoke **before** the request (see RS-1).
- The official upstream extension removes the account locally right away and never retries. Decision 2 deliberately differs from this (see [Risks](#risks)).

### Pending-revoke storage and retry triggers

- `packages/pass/lib/auth/multiSessions.ts`: the `switch:sessions` payload is `{ version: 1, entries, revokes? }` (L57). `PendingRevoke` (L45-55) holds `UID`, `UserID`, `AccessToken`/`RefreshToken` or `cookies` + `RefreshTime`, `PrimaryEmail`, `queuedAt`. The comment on it: "It is not an account any more: it never appears in `list()` and cannot be switched to."
- `queueRevoke` (L256-266) keeps one entry per `UID` and preserves the original `queuedAt`. `clear()` (L243-252) removes accounts but keeps `revokes`. All store operations run through one serialized queue with the C-1 ticket design.
- `retryPendingRevokes` (`auth.service.ts` L647-675) is single-flight. For each pending revoke it calls `attemptRevoke` (L608-623), which treats success and "session invalid" (401, `getIsSessionInvalid`) as done and drops the entry. Otherwise, after `REVOKE_RETRY_TTL` = 7 days (L137) it **drops the entry** and sends the `auth-revoke-expired` warning (L662-667). That notice has no `endpoint: 'page'`, and the worker's notification router defaults to `popup` (`worker/store/index.ts` L194-196), so it never reaches the settings page.
- Triggers: worker start (`authService.listen`, L1126) and connectivity turning `ONLINE` (L1228-1234). There is no timer between triggers, so a worker that stays alive and online does not retry until one of those happens.

### Other confirmed bugs that affect this workstream

- **Resurrect (medium).** `saveAccount` (L572-583) writes a session when the registry knows the account **or** `authStore.getUserID() === session.UserID` (L579-580). During current-account sign-out the entry is removed first (L858) while `authStore` still holds the account until upstream `logout` clears it, so a persist (`onSessionPersist`, L474) that starts in that window re-adds the signed-out account.
- **Stale list (medium).** `ExtensionCore.tsx` L282-300 reloads the account list on every `switch:sessions` change and on auth-store changes, with no ordering. Replies to `AUTH_SESSIONS` can arrive out of order, so an older list can overwrite a newer one. One sign-out writes the registry up to 3 times (hypothesis on the count).
- **No sign-out feedback (low).** After confirming sign-out, nothing tells the user whether the server revoke succeeded or is pending.

### Account lists in the UI

- `handleAuthSessions` (`auth.service.ts` L915-926) returns `{ sessions: multiSessions.list() }`, which is the `entries` metadata only.
- `packages/pass/components/Core/SessionsProvider.tsx`: `useAllSessions` returns everything; `useAvailableSessions` filters out the current account.
- Popup switcher: `MenuDropdown.tsx` "Switch account" submenu (L199-205) and `MenuUserPanel.tsx` switcher use `useAvailableSessions`.
- Settings Accounts tab: `applications/pass-extension/src/app/pages/settings/Views/Accounts.tsx` uses `useAllSessions` and renders each row with Copy token, Switch / Account settings and the sign-out icon (L67-103).

## Target design

### Storage: pending state on the existing `revokes` queue (recommended)

Two options were considered:

| Option | Description | Assessment |
| --- | --- | --- |
| A. Pending state on the registry entry | Keep the `entries` record and add `state: 'pending' \| 'failed'`. | The entry holds the full encrypted session (`EncryptedAuthSession`), including the encrypted `blob` with `keyPassword` (the vault key password), `offlineKD` and `sessionLockToken`, plus lock fields and `userData` (`packages/pass/lib/auth/session.ts` L57-86). Keeping it keeps vault key material on the device after sign-out. Rejected. |
| **B. The existing `revokes` queue, shown as rows** | Keep the account out of `entries`, keep its minimal `PendingRevoke` record in `revokes`, and add a revocation state to that record. `AUTH_SESSIONS` returns the revoke records as extra rows with a `revocation` field, and only the settings Accounts tab renders them. | Keeps only what the revoke needs. Reuses the C-4 queue, its ticket ordering and `clear()` keeping revokes. **Recommended.** |

**Security requirement (RS-5):** a pending or failed row keeps **only** what is needed to revoke the session on the server: `UID`, `UserID`, `AccessToken` and `RefreshToken` (or `cookies` + `RefreshTime` for cookie sessions), plus `PrimaryEmail` for the label. The registry entry with the vault key material (`keyPassword`, `offlineKD`, lock tokens) is removed at sign-out as today, and the logout teardown clears cached vault data (`storage.local.clear` with the preserve list, `fileStorage.clearAll`, `auth.service.ts` L304-314). Nothing in the pending row can decrypt the vault.

Proposed fields added to `PendingRevoke` (all optional, validated on read like `isPendingRevoke`, L85-90):

| Field | Meaning |
| --- | --- |
| `state` | `'pending'` (automatic retries running) or `'failed'` (7 days passed, automatic retries stopped, manual Revoke offered). Missing means `'pending'` for records written before this change. |
| `attempts` | Number of automatic attempts so far (retry or probe). |
| `lastAttemptAt` | Time of the last automatic attempt. |
| `nextAttemptAt` | Earliest time for the next automatic attempt (backoff). |
| `manualAttempts` | Timestamps of manual Revoke presses, pruned to the last 24 hours. |
| `failedAt` | Time the row flipped to `failed`. |

The payload stays `version: 1`; unknown fields are ignored by older readers, and the fork has no backward-compat layer.

### State machine of a signed-out account

```
signed in (entries) --sign out--> pending (revokes)
pending --revoke succeeds or probe/revoke returns 401--> removed (done)
pending --7 days since queuedAt--> failed (revokes, automatic retries stop)
failed --manual Revoke succeeds or returns 401--> removed (done)
failed --manual Revoke fails--> failed (counts toward the 3-per-day limit)
```

### Patch placement

A new `patches/switcher/07-revocation-stability.patch`, applied after 06 (decided 2026-12-08). Revocation ships first, so it takes the next free number; the per-account security plan becomes `08-account-security.patch`. Patches 00-06 and their catalog hashes stay unchanged.

| File | Patch | Change |
| --- | --- | --- |
| `packages/pass/lib/auth/multiSessions.ts` | 01 owns it | `PendingRevoke` fields, validation, `markRevokeFailed`, manual-attempt counter, revoke records exposed for `AUTH_SESSIONS`. `revokeHistory` list next to `revokes`, append, prune and cap; `trackRevokeHistory` flag; clear-history (visibility gap). |
| `packages/pass/lib/auth/service.ts` (upstream) | new hunk | None planned if the fork records before calling `logout` (RS-1). If the hook is wired upstream, it is a small fork hunk that calls `config.onLogoutFailure`. |
| `applications/pass-extension/src/app/worker/services/auth/auth.service.ts` (+ `auth.switch.spec.ts`) | 02 owns it | Record-before-logout for the current account and sign out all, `onLogoutFailure` wiring, backoff scheduler, alarm, 7-day flip, manual revoke handler, resurrect fix, status probe. |
| `applications/pass-extension/src/app/worker/services/auth/auth.alarms.ts` | 02 owns it | A `switch::revoke-retry` alarm built with the existing browser-alarm helper. Each tick also prunes expired `revokeHistory` entries (visibility gap). |
| `applications/pass-extension/src/types/messages.ts`, `worker/channel.ts` | 03 owns them | `AUTH_SESSIONS` response gains revocation rows; new `AUTH_REVOKE_RETRY` message added to `FORK_SWITCHER_MESSAGES` (strict origin check). Recent sign-outs entries and the unseen-notice flag carried to settings and the popup; the `trackRevokeHistory` flag, a message to set it and a message to clear history (visibility gap). |
| `packages/pass/lib/auth/switch.ts` | 05 owns it | `SwitchableSession` gains optional `revocation?: { state; queuedAt; manualRemaining; retryAfter? }`. |
| `packages/pass/components/Core/SessionsProvider.tsx` | 04 owns it | Popup-facing hooks exclude revocation rows. |
| `applications/pass-extension/src/lib/components/Extension/ExtensionCore.tsx` | 04 owns it | Ordered `AUTH_SESSIONS` reloads (stale-list fix). |
| `applications/pass-extension/src/app/pages/settings/Views/Accounts.tsx` | 04 owns it | Pending and failed rows, manual Revoke button, limit text, sign-out feedback. "Recent sign-outs" section for revocations completed in the last 48 hours, with a "Clear" button, an inline confirm and the "Track recent sign-outs" toggle (visibility gap). |
| Popup notification channel (existing worker notification router, `worker/store/index.ts` L194-196) | | One-time, dismissible popup notice "N sign-outs finished on Proton while you were away" with a link to settings, not shown when tracking is off (visibility gap). |
| `patches/switcher/seams.list` | | Semantic anchors for the new hunks (no line numbers). |

---

## Phase 1: revocation stability

## Slices

Added 2026-12-08. Reordered 2026-12-08 so each slice builds on the one before it and no slice has to be reopened: the stored record and sign-out path, then the worker retries and states, then the settings UI built once, then packaging as patch 07. The section headings carry the slice IDs. The Decisions list 1 to 6 above keeps the original decision numbering, which is not the slice order. Each slice has **Intent**, **Implementation notes**, **Acceptance criteria** and a **Checklist**.

| Slice | Section | Goal | Status |
|-------|---------|------|--------|
| **RS-1** | [Record and sign-out path](#rs-1-record-and-sign-out-path) | Every sign-out (current, non-current, sign out all) records the revoke before logout; `onLogoutFailure` safety net; `saveAccount` guard against resurrection; full `PendingRevoke` record defined once | Implemented locally |
| **RS-2** | [Worker retries](#rs-2-silent-background-retries-with-backoff) | Silent background retries with backoff, the `switch::revoke-retry` alarm and single-flight | Implemented locally |
| **RS-3** | [Failed flip](#rs-3-7-day-give-up-flips-the-row-to-failed) | After 7 days the pending record flips to "failed" and automatic retries stop | Implemented locally |
| **RS-4** | [Manual revoke](#rs-4-manual-revoke-limited-to-3-tries-per-day-worker-side) | Manual Revoke limited to 3 tries per rolling 24 hours, enforced in the worker | Implemented locally |
| **RS-5** | [Settings UI, built once](#rs-5-settings-ui-built-once) | Pending and failed rows in settings only, Revoke button with count and retry-after, ordered `AUTH_SESSIONS` replies, dev-only Copy token request | Implemented locally |
| **RS-6** | [Explainer](#rs-6-explainer-why-is-this-account-still-listed) | Info icon on pending and failed rows opens a sliding panel explaining the state | Implemented locally |
| **RS-7** | [Recent sign-outs](#rs-7-recent-sign-outs-visibility-gap-revocations-that-finish-unseen) | Recent sign-outs, with opt-out, Clear and expiry | Implemented locally |
| **RS-8** | [Close the offline bug end to end](#rs-8-close-the-offline-bug-end-to-end) | End-to-end worker test and the real offline test with `scripts/revocation.sh` for the current-account offline sign-out | Implemented locally. The real offline browser check stays for the later manual pass |
| **RS-9** | [Package patch 07](#rs-9-package-patch-07) | Patch 07, catalog entry, seams, upstream per-patch entry, docs, green `patcher.sh run` | Implemented locally |

Verify with the [real offline test procedure](#real-offline-test-procedure) and [`scripts/revocation.sh`](../../scripts/revocation.sh).

### RS-1: record and sign-out path

**Intent:** wire `onLogoutFailure` so every sign-out, current and non-current, queues the revoke for retry when offline or when it fails.

**Implementation notes**

- **Record before the request.** Non-current sign-out already does this (L840-841). Every hard logout, including current-account sign-out, sign out all, and lock-adapter logout, records a `PendingRevoke` for the active session **before** calling upstream `logout`. The wrapper around `logout` does this, because lock adapters call `logout` directly. Soft logout does not record. If the process dies or the network fails during `logout`, the record already exists. A hard logout that ends the session also removes that account from the registry.
- **Wire `onLogoutFailure`.** The fork passes an `onLogoutFailure(UID)` callback in the core auth-service config. When it fires, it snapshots the session for that `UID` while the fields are still readable. After `logout` returns, a missing record is written from that snapshot and a retry is scheduled. This is the safety net for an offline failure, including lock-adapter logouts (`lock/session/adapter.ts` L170, `lock/password/adapter.ts` L137, `lock/desktop/adapter.ts` L58). The hook is not the path that covers 5xx failures; record-before does that.
- **Drop on success.** After upstream `logout` returns, the recorded revoke is retried once and awaited. `attemptRevoke` returns true on success or 401, so an already-revoked session is dropped before the operation returns. This costs at most one extra revoke request per successful sign-out.
- Upstream `logout` itself is not changed (ground rule: never weaken an upstream path). The fork records around it.
- Also fixed in this slice, because the pending state must be reliable:
  - **Resurrect:** `saveAccount` (L579-580) accepts a persist when `authStore.getUserID()` matches even though the registry no longer knows the account. Fix: the guard keys off the old session, not the user. It refuses a persist only for the session whose sign-out started, matched by the session `UID`, and never by `UserID`. Signing the same account in again while its old session is pending creates a new session with a new `UID`; that new session saves normally, alongside the pending row. The store's ticket rule only cancels puts called **before** a `remove`, so a put started after the remove still needs this guard.

**Acceptance criteria**

- Every sign-out path (current, non-current, sign out all, lock-driven hard logout) leaves a pending revoke record when the server revoke does not succeed, whatever the error type.
- A successful online hard logout does not leave a pending record after the operation returns.
- No path records a revoke for a session that upstream signed out with `soft: true`.
- A lock-driven hard logout removes the ended account from the registry, so it cannot be switched to.
- A persist of the old session whose sign-out started is refused, matched by its session `UID`; no other session is refused by the guard.
- Signing the same account in again while its old session is pending succeeds: the new session (new `UID`) is saved as a signed-in row, and the pending row for the old session stays.

**Checklist**

- [x] Record the active session's `PendingRevoke` before upstream `logout` in current-account sign-out.
- [x] Record it in sign out all, including when the active account is not in the registry.
- [x] Record it before a lock-driven hard logout, and remove that account from the registry.
- [x] Wire `onLogoutFailure` as a safety net that restores a missing record after `logout` returns.
- [x] Worker test: current-account sign-out with an offline error leaves one pending record.
- [x] Worker test: current-account sign-out with a 500 leaves one pending record.
- [x] Worker test: non-current sign-out still leaves exactly one pending record (no duplicates per `UID`).
- [x] Worker test: lock-driven hard logout while offline leaves a pending record.
- [x] Define the full `PendingRevoke` record in one go: `state`, `attempts`, `lastAttemptAt`, `nextAttemptAt`, `manualAttempts` and `failedAt` (all optional, like `isPendingRevoke`); validate on read. Later slices only use these fields.
- [x] Guard `saveAccount` so it refuses a persist only for the session whose sign-out started, matched by session `UID`, never by `UserID`.
- [x] Worker test: a persist started during current-account sign-out does not resurrect the account.
- [x] Worker test: signing in again to an account whose old session is pending succeeds; the new session is saved and the pending row for the old `UID` stays.

### RS-2: silent background retries with backoff

**Intent:** retry silently in the background with backoff, without spamming the API.

**Implementation notes**

- **Scheduler.** One `switch::revoke-retry` alarm, built with the existing browser-alarm helper (`applications/pass-extension/src/lib/utils/alarm.ts`), is set to the earliest `nextAttemptAt` among pending rows. The `alarms` permission is already in both manifests.
- **Triggers:** the alarm, worker start (L1126), connectivity `ONLINE` (L1234), a sign-out, and the manual button. All go through the existing single-flight `retryPendingRevokes`, which skips rows whose `nextAttemptAt` is in the future. An `ONLINE` event therefore retries at once only if the backoff has elapsed.
- **Backoff (decided 2026-12-08):** exponential with full jitter.
  - `delay = random(0, min(cap, base * 2^attempts))`, with `base` = 1 minute and `cap` = 6 hours.
  - The first automatic attempt right after sign-out stays immediate (as today, L850).
  - The floor is 1 minute because Chrome enforces a minimum alarm period on older versions and `minimum_chrome_version` is 102.
  - `attempts`, `lastAttemptAt` and `nextAttemptAt` are persisted on the revoke record, so a worker restart keeps the backoff.
- **Silent:** automatic retries send no notification. Only the row state in settings changes.
- **Probe instead of blind revoke:** an automatic attempt can be the read-only status probe from [Verification tool](#verification-tool). A probe counts toward the backoff budget.

**Acceptance criteria**

- Automatic retries never send more than one request per pending row per backoff interval, across worker restarts.
- No notification appears for automatic retries.
- Delays grow exponentially up to the 6-hour cap, with jitter.

**Checklist**

- [ ] Add the `switch::revoke-retry` alarm for the persisted `attempts`, `lastAttemptAt` and `nextAttemptAt` (fields defined in RS-1).
- [ ] Make every trigger respect `nextAttemptAt` and single-flight.
- [ ] Unit test: backoff sequence and cap with a seeded random source; persisted across re-hydration.
- [ ] Worker test: repeated `ONLINE` events within the backoff interval cause no extra request.
- [ ] Worker test: worker restart before `nextAttemptAt` does not retry early.
- [ ] Real offline test: offline sign-out, bring the worker back online, observe one retry, then growing intervals.

### RS-3: 7-day give-up flips the row to "failed"

**Intent:** after 7 days of giving up, flip the pending row to a "failed" state with a manual "Revoke" button.

**Implementation notes**

- Today the 7-day check **drops** the record (L659-660). The new behaviour sets `state: 'failed'` and `failedAt`, keeps the record (still only the revoke data), stops automatic retries and the alarm for that row, and shows the manual **Revoke** button in settings.
- The `auth-revoke-expired` notice is kept, reworded to point to the settings Accounts tab, and sent with `endpoint: 'page'` so the settings page can show it. The settings row itself is the durable signal.
- A failed row is removed only when a manual Revoke succeeds (or the server answers 401).

**Acceptance criteria**

- A pending row older than 7 days becomes "Revocation failed" with a Revoke button and is not deleted.
- Automatic retries stop for failed rows.
- The give-up notice reaches the settings page.

**Checklist**

- [ ] Replace the drop at expiry with the flip to `failed`.
- [ ] Exclude failed rows from the alarm schedule.
- [ ] Send the expiry notice with `endpoint: 'page'`.
- [ ] Unit test: a record with `queuedAt` 7 days + 1 ms ago becomes `failed`, is kept, and survives `clear()`.
- [ ] Real offline test: with a shortened TTL in a dev build, confirm the flip and the notice in settings.

### RS-4: manual Revoke limited to 3 tries per day (worker side)

**Intent:** the manual Revoke button is limited to 3 tries per day to prevent spam.

**Implementation notes**

- **Rate-limit storage:** `manualAttempts: number[]` on the revoke record (timestamps). Before a manual attempt, timestamps older than 24 hours are pruned. If 3 remain, the request is refused without an API call.
- **Rolling 24 hours** (decided 2026-12-08) rather than a calendar day, so the limit cannot be doubled around midnight.
- **Message:** new `AUTH_REVOKE_RETRY { UID }`, added to `FORK_SWITCHER_MESSAGES` so the strict origin check applies (C-2). The worker checks the limit, records the timestamp, runs the revoke (or the probe first), and returns `{ ok, state, manualRemaining, retryAfter }`.
- The counter is stored in `switch:sessions`, so a UI reload does not reset it.

**Acceptance criteria**

- At most 3 manual revoke requests per row per rolling 24 hours, enforced in the worker, not only in the UI.
- A refused manual attempt sends no API request.

**Checklist**

- [ ] Add the prune/check logic for `manualAttempts` in the store (field defined in RS-1).
- [ ] Add `AUTH_REVOKE_RETRY` and its handler; add it to `FORK_SWITCHER_MESSAGES`.
- [ ] Unit test: 4th manual attempt within 24 hours is refused; after 24 hours it is allowed.
- [ ] Worker test: a refused attempt makes no API call; a content-script origin gets `unauthorized`.
- [ ] Real offline test: press Revoke while the worker is offline 3 times, confirm the 4th is refused.

### RS-5: settings UI, built once

**Intent:** keep the account in the local list in a "pending revocation" state instead of deleting it straight away; hide it from the popup account switcher; show it only in the settings Accounts tab, with no Switch button.

**Implementation notes**

- Storage is the `revokes` queue (option B above). The registry entry is removed at sign-out, as today; only the minimal revoke record remains.
- **Security requirement:** the pending row holds only `UID`, `UserID`, tokens (or cookie fields) and `PrimaryEmail`. Vault key material and cached vault data are wiped at sign-out. A pending or failed row can never be resumed or switched to: `switchAccount` and `resumeAccount` only read `entries`.
- **Data to the UI.** `handleAuthSessions` appends the revoke records as rows with `revocation: { state, queuedAt, manualRemaining }`. The response never contains tokens.
- **Popup filtering.** In `SessionsProvider`, `useAvailableSessions` (used by the popup `MenuDropdown` submenu and `MenuUserPanel`) excludes rows with `revocation`. The popup "Switch account" submenu is unchanged when no other usable account exists.
- **Settings.** `useAllSessions` returns all rows; `Accounts.tsx` renders revocation rows after the signed-in accounts, with:
  - pending: label "<email> — Pending revocation", no Switch, no sign-out icon. Copy token is shown in `fork-dev` builds (see the Copy token rule below).
  - failed: label "<email> — Revocation failed", a **Revoke** button (RS-4), no Switch. Copy token is shown in `fork-dev` builds.
- **Copy token rule (final, 2026-12-08; replaces earlier same-day wording).** Copy token exists only in `fork-dev` builds; release builds never render it on any row. In `fork-dev` the button is available on any row that still holds tokens: signed-in rows; pending-revocation rows, which keep `AccessToken`/`RefreshToken` (or the cookie fields) for the offline retry; and failed rows, which keep the same fields until the revoke succeeds or the user removes them. It is unavailable only once the account is fully gone from the device and its tokens are deleted: after a successful revoke, after "Remove from this device", or after any other path that wipes the record. A developer can copy the token block of a signed-in, pending or failed row and check it with `scripts/revocation.sh`. Because `AUTH_SESSIONS` never carries tokens, the button fetches the token block of the row through a separate message that the worker answers only in `fork-dev` builds.
- **UI:** the button shows "Revoke (2 left today)"; when exhausted it is disabled with "Try again after <time>".
- **Stale list:** `ExtensionCore.tsx` L284-287 applies every `AUTH_SESSIONS` reply. Fix: number each request and ignore replies older than the last applied one (or have the worker attach a registry revision).
- The "Sign out all" count counts signed-in accounts only.
- **Sign-out feedback:** after confirming sign-out, the row turns into "Pending revocation" in place, which is the visible feedback that was missing.

**Acceptance criteria**

- After any sign-out whose revoke has not succeeded, the settings Accounts tab shows the account as "Pending revocation"; the popup switcher does not list it.
- A pending or failed row has no Switch button, and no message can resume it.
- In `fork-dev` builds, Copy token shows on signed-in, pending and failed rows, that is, on every row that still holds tokens. Release builds show no Copy token on any row. The button disappears once the record and its tokens are wiped: after a successful revoke, after "Remove from this device", or after any other path that removes the record.
- The stored pending record contains no vault key material (`keyPassword`, `blob`, `offlineKD`, lock tokens).
- The settings list and popup never show an older account list after a newer one.

**Checklist**

- [ ] Return revocation rows from `AUTH_SESSIONS` without tokens.
- [ ] Exclude revocation rows from `useAvailableSessions`.
- [ ] Render pending rows in the settings Accounts tab without Switch.
- [ ] Unit test (`multiSessions.spec.ts`): a revoke record never appears in `list()`; its stored JSON has no session blob or key fields.
- [ ] UI test (`fork-accounts.spec.tsx`): pending row shows in settings with no Switch; popup submenu omits it.
- [ ] Worker test: `AUTH_ACCOUNT_SWITCH` to a pending account's `UserID` fails and changes nothing.
- [ ] Real offline test (service-worker DevTools, see [Real offline test](#real-offline-test-procedure)): sign out, see the pending row in settings, confirm it is absent from the popup.
- [ ] Render failed rows in the settings Accounts tab with the manual **Revoke** button.
- [ ] UI test: failed row shows "Revocation failed" and a Revoke button.
- [ ] UI: button state, remaining count, retry-after time.
- [ ] UI test: button disabled with retry-after text when exhausted.
- [ ] Order `AUTH_SESSIONS` replies in `ExtensionCore`.
- [ ] UI test: out-of-order `AUTH_SESSIONS` replies keep the newest list.
- [ ] Dev-only Copy token request: the separate message that fetches the token block for a signed-in, pending or failed row, answered by the worker only in `fork-dev` builds (Copy token rule above).
- [ ] UI test (`fork-accounts.spec.tsx`): in `fork-dev`, Copy token shows on signed-in, pending and failed rows; a release build shows no Copy token on any row; the button is gone once the record and its tokens are wiped.

### RS-6: explainer ("Why is this account still listed?")

**Intent:** answer, next to the row, why an account the user signed out of is still in the Accounts list (decided 2026-12-08).

**Implementation notes**

- An info icon on every pending and failed row in `Accounts.tsx` (patch 07). It has an accessible label, "Why is this account still listed?".
- Pressing it opens a sliding panel (drawer or dialog, using the existing Proton UI components) with plain-language text:
  - Pending: the account is signed out on this device and its vault data is wiped; Proton has not yet confirmed the session is ended, so the fork keeps only what it needs to retry, retries in the background and removes the row once Proton confirms.
  - Failed: automatic retries stopped after 7 days; use Revoke (3 tries per rolling 24 hours) or end the session from Proton's web security page.
- The panel shows the row's state and queued time from `revocation` data only; it never shows or fetches tokens.
- No new permissions and no network requests.

**Acceptance criteria**

- Every pending and failed row shows the info icon; signed-in rows do not.
- The panel text matches the row state and closes with Escape, the close button or a click outside.

**Checklist**

- [ ] UI: info icon and sliding panel in `Accounts.tsx`, with texts for pending and failed.
- [ ] UI test (`fork-accounts.spec.tsx`): icon only on revocation rows; panel opens with the matching text and closes.

### RS-7: Recent sign-outs (visibility gap: revocations that finish unseen)

**Gap.** After an offline sign out all, or an offline sign-out of the last account, the user lands on the sign-in screen. Upstream `logout` clears the local session (`authStore.clear()`), while the pending revoke records survive separately, because `clear()` keeps `revokes`. The user then signs in to an account and opens settings. By that time the background retry, which runs on connectivity `ONLINE`, on worker start and on the `switch::revoke-retry` alarm, has often already succeeded and dropped the record. The pending row in the settings Accounts tab is therefore never seen. The only way to observe it is a rare race: the user signs in while still offline, and the network returns during that session. Today only the logs show it.

**Outcome.** The user never learns whether their sessions were actually ended on Proton. For a security-sensitive multi-account tool, where users trust the fork with live Proton sessions, that is a trust gap.

**Options considered**

| Option | Trade-off |
| --- | --- |
| a. Logs only (status quo) | Invisible to users. Nothing to check after the fact. |
| b. Transient toast or banner on the next sign-in: "N sessions were signed out on Proton while you were offline" | Visible, but easy to miss, only in the popup, and lost once dismissed. |
| c. Compact revocation history in settings, kept for 24-48 hours after completion | Durable and checkable, low noise, but the user has to go to settings to see it. |

**Chosen approach (proposed): c as the source of truth, plus a narrow one-time notice.**

- **Recent sign-outs in settings.** The settings Accounts tab gets a compact "Recent sign-outs" section listing revocations completed in the last 48 hours: email, outcome ("Ended on Proton", "Already ended", "Removed from this device without ending") and completion time. Pending and failed rows stay where they already are (RS-5; the failed state comes from RS-3). Completed entries move into this list.
- **Storage.** A small `revokeHistory` list in the `switch:sessions` payload, next to `revokes`, holding only the email, an outcome with no `UID`, `queuedAt` and `completedAt`. No tokens, no `UID`, no vault data. Capped at 20 entries. Automatic expiry is described under [User controls](#user-controls-for-recent-sign-outs).
- **One-time notice.** On the next popup open after one or more revokes that had been queued (not resolved by the immediate attempt) complete, the popup shows a single aggregated, dismissible notice: "N sign-outs finished on Proton while you were away", with a link to settings. It is shown once, marked seen and never repeated.
- **Silent normal sign-outs.** The notice is not shown for revokes that succeed immediately while online. Normal online sign-outs stay silent.
- **Failures.** Failures already notify through the 7-day failed state (RS-3), and that notice is sent with `endpoint: 'page'` as in the existing fix.
- **"Removed from this device without ending".** This outcome exists only if open question 5 (Remove from this device on failed rows) is decided yes.

#### User controls for recent sign-outs

Three controls act on the completed history only: an opt-out, a manual Clear and automatic expiry. None of them touches the pending or failed revocation rows.

**1. Opt-out: "Track recent sign-outs" (default ON).**

- **UI.** A toggle in the settings Accounts tab, next to "Recent sign-outs". Label: "Track recent sign-outs". Description: "Turning this off means you won't see which sign-outs finished on Proton. The list only keeps the email, the outcome and the times, so turning it off adds little privacy."
- **Default:** on, tracking enabled.
- **When off:** no new `revokeHistory` entries are written, the existing history is wiped at the moment the toggle is switched off, and the one-time popup notice is not shown. A pending unseen-notice flag is cleared too, so the notice does not appear later.
- **When turned back on:** tracking starts again with an empty list. Nothing is backfilled.
- **Design boundary.** The opt-out does **not** hide pending or failed revocation rows, and does not stop the 7-day failed notice (RS-3). Those are safety state, not history, and always stay visible. It also does not change the retry behaviour: queued revokes still retry in the background exactly as before.
- **Privacy trade-off.** Turning it off means the user loses visibility into completed revocations, and with it the confirmation that sessions ended on Proton. The history only holds the email, the outcome and the times, so the privacy gain is small. The label says this honestly instead of presenting the toggle as a privacy feature.
- **Storage.** `trackRevokeHistory: boolean` in the `switch:sessions` payload, next to `revokes` and `revokeHistory`. Missing means on. `switch:sessions` (`MULTI_SESSIONS_KEY`) is on the preserve list of the logout teardown's `storage.local.clear` (`auth.service.ts` L304-312), so the choice survives sign-out, including sign out all. It is **not** stored in the global `settings` key, which `onLogoutComplete` wipes (`void ctx.service.settings.clear()`, L302). It is not stored in the per-account `switch:settings` either, because the flag is global (one choice for the device), not per account.

**2. Manual Clear.**

- A "Clear" button on the "Recent sign-outs" list wipes all completed entries on demand.
- **Confirm:** a lightweight inline confirm in place of the button ("Clear recent sign-outs? Clear / Cancel"), with no undo. Reason: the data is only labels and times, capped at 20 entries and gone after 48 hours anyway, so a modal dialog is out of proportion. An inline confirm still stops a stray click from deleting the confirmation the user was looking for, and no undo state has to be kept.
- Clearing removes completed history only, never pending or failed rows. It also clears a pending unseen-notice flag.
- The button is disabled or hidden when the list is empty.

**3. Automatic expiry.**

- Each entry is removed 48 hours after its `completedAt`.
- Pruning runs on every read and every write of the `switch:sessions` payload, and on each tick of the existing `switch::revoke-retry` alarm, so expired entries vanish even if settings is never opened.
- The alarm is otherwise scheduled only for pending rows. While `revokeHistory` has entries, it stays scheduled for the earliest `completedAt + 48h` (or the next pending retry, whichever is sooner), so expiry does not depend on a pending row existing. Once both lists are empty, the alarm is cleared.
- The 20-entry cap stays: when a 21st entry is added, the oldest is dropped.

**Rationale.** This gives visibility without noise. The settings history covers users who missed or dismissed the notice, and normal online sign-outs add no UI.

**Acceptance criteria**

- Offline sign out all, then sign in to a new account: after the network returns, settings shows the completed entries in "Recent sign-outs" for 48 hours.
- The popup notice appears once, on the next popup open after the queued revokes complete, and does not repeat after it is dismissed or shown.
- Normal sign-outs that succeed immediately while online add no history entry and no notice.
- `revokeHistory` contains no tokens and no `UID`s.
- History entries are pruned 48 hours after `completedAt`, and the list never holds more than 20 entries.
- Expired entries disappear from `switch:sessions` after a `switch::revoke-retry` alarm tick, even if settings was never opened since they completed.
- "Track recent sign-outs" is on by default. Turning it off wipes existing history, stops new entries and suppresses the one-time popup notice.
- With tracking off, pending and failed rows and the 7-day failed notice are still shown.
- The opt-out survives sign-out and sign out all.
- Clear, after its inline confirm, empties "Recent sign-outs" and leaves pending and failed rows unchanged.

**Checklist**

- [ ] Add `revokeHistory` to the `switch:sessions` payload in `multiSessions.ts`, with validation on read, prune after 48 hours and a cap of 20.
- [ ] Append a history entry when a queued revoke completes (success, or 401 "already ended"), and when a failed row is removed from the device if that option is added.
- [ ] Do not append entries for revokes resolved by the immediate attempt while online.
- [ ] Render "Recent sign-outs" in `Accounts.tsx` below the pending and failed rows, also when no account is signed in.
- [ ] Popup: one-time aggregated notice with a link to settings; store the seen flag so it never repeats.
- [ ] Unit test (`multiSessions.spec.ts`): history entries hold no tokens or `UID`; entries older than 48 hours are pruned; the 21st entry drops the oldest.
- [ ] Worker test: a queued revoke completed on `ONLINE` appends one history entry and sets the unseen-notice flag; an immediate online revoke does neither.
- [ ] UI test (`fork-accounts.spec.tsx`): "Recent sign-outs" lists completed entries with email, outcome and time.
- [ ] Real offline test: steps 9-12 of the [real offline test procedure](#real-offline-test-procedure).
- [ ] Add `trackRevokeHistory` (default on) to the `switch:sessions` payload, validated on read; confirm it is not written to the global `settings` key.
- [ ] With tracking off, skip the history append and clear any unseen-notice flag.
- [ ] Switching tracking off wipes `revokeHistory`; switching it back on starts empty.
- [ ] Add a clear-history store operation and message that never touches `revokes`.
- [ ] UI: "Track recent sign-outs" toggle with the transparency and privacy description; "Clear" button with the inline confirm.
- [ ] Prune expired history on read, on write and on each `switch::revoke-retry` alarm tick; keep the alarm scheduled while history exists.
- [ ] Unit test (`multiSessions.spec.ts`): tracking off blocks appends and wipes history; clear removes only history; expiry on an alarm tick with no pending rows.
- [ ] Worker test: sign out all with tracking off leaves `revokes` retrying and pending rows visible; the opt-out is kept after sign out all.
- [ ] UI test (`fork-accounts.spec.tsx`): toggle off hides "Recent sign-outs" and the one-time notice but not pending or failed rows; Clear inline confirm empties the list.

### RS-8: close the offline bug end to end

**Intent:** fix the confirmed bug where signing out the current account while offline never retries.

**Implementation notes**

- Covered by RS-1's record-before-logout in the current-account path (L854-863) plus the `onLogoutFailure` safety net. It is tracked separately because it is the confirmed bug.

**Acceptance criteria**

- Signing out the current account while the worker is offline leaves a pending record that is retried when the worker is back online.

**Checklist**

- [ ] Worker test: current-account offline sign-out, then `ONLINE`, the pending record is revoked and removed.
- [ ] Real offline test: current-account offline sign-out (service-worker DevTools offline), confirm the pending row, go online, confirm it is revoked with `scripts/revocation.sh`.

### RS-9: package patch 07

**Intent:** package the finished revocation-stability work (RS-1 to RS-8) as one reviewable patch, `patches/switcher/07-revocation-stability.patch`, with its catalog entry, seams and upstream entry, and updated docs, so per-account security (patch 08) can build on top of it. Modelled on PAS-6 in the per-account security plan ([`peraccountsecurity.md`](./peraccountsecurity.md), "7. Patch placement").

**Implementation notes**

- **Patch file.** New `patches/switcher/07-revocation-stability.patch`, applied after 06 (see [Patch placement](#patch-placement)). It carries the hunks from RS-1 to RS-8. Patches 00-06 and their catalog hashes stay unchanged; 08 applies on top of 07.
- **Catalog.** `patches/catalog/proton-pass@1.45.0.json` gets the 07 entry (`file` and `sha256`), and `files` lists every file the patch touches, including new fork files.
- **Seams.** Semantic anchors (no line numbers) for the new hunks go in `patches/switcher/seams.list`; the patch 07 row goes in the patch table of `docs/seams.md`.
- **Upstream entry.** A new patch adds its per-patch entry under "Per-patch entries" in [`../systems/upstream.md`](../systems/upstream.md) in the same change that adds the patch: Changes, Security and behaviour, Checks, Anchors and tests.
- **Docs.** `docs/capabilities.md` statuses for the revocation sections (sections 3 and 4) move from Planned to done; the revocation rows in `docs/security.md` and `docs/threats.md` describe the new behaviour (current-account offline sign-out recorded, 7-day flip to failed instead of dropping, manual Revoke limit, Recent sign-outs).

**Acceptance criteria**

- Patch 07 applies cleanly after 06 on `proton-pass@1.45.0`, and patches 00-06 keep their catalog hashes.
- The catalog records `07-revocation-stability.patch` with its sha256, and `files` lists every touched file.
- `seams.list`, `docs/seams.md` and the per-patch entry in `maintainer/systems/upstream.md` describe patch 07.
- `docs/capabilities.md`, `docs/security.md` and `docs/threats.md` match the built behaviour.
- `scripts/patcher.sh run proton-pass@1.45.0` is green.

**Checklist**

- [ ] Create `patches/switcher/07-revocation-stability.patch` from the RS-1 to RS-8 changes.
- [ ] Add the 07 entry (`file`, `sha256`) to `patches/catalog/proton-pass@1.45.0.json`; add new files to `files`.
- [ ] Add the new semantic anchors to `patches/switcher/seams.list` and the patch 07 row to `docs/seams.md`.
- [ ] Add the patch 07 per-patch entry in `maintainer/systems/upstream.md`.
- [ ] Update `docs/capabilities.md` statuses and the revocation rows in `docs/security.md` and `docs/threats.md`.
- [ ] `scripts/patcher.sh run proton-pass@1.45.0` is green.

### Real offline test procedure

DevTools Offline on the settings page only cuts that page's network. The background service worker does the revoke, so throttle the **worker's own** DevTools:

1. Build with `scripts/patcher.sh run proton-pass@1.45.0` (build `fork-dev`) and load it in Chrome or Edge.
2. Open `chrome://extensions` (or `edge://extensions`), find the fork, and click "service worker" to open the worker's DevTools.
3. In that DevTools window, set Network to **Offline**.
4. Before signing out, copy the account's token block with Accounts → Copy token (dev build, B-1) into a file outside the repo.
5. Sign out the account. Check `switch:sessions` under Application → Extension storage → Local: the `revokes` array has the record, `entries` no longer has the account. Settings shows "Pending revocation"; the popup does not list it.
6. Set the worker's Network back to **No throttling**. Within the backoff the record is retried.
7. Run `scripts/revocation.sh <token file>` on the copied block: HTTP 401 / exit code 1 means the revoke reached the server.
8. Repeat steps 3-7 for the current account (RS-1, RS-8) and for sign out all.
9. Visibility gap: while the worker is offline, sign out all (or sign out the last account) and confirm the sign-in screen. Stay offline and sign in to an account, or let the network return only after signing in. Set the worker back to No throttling. Open the popup: the one-time notice "N sign-outs finished on Proton while you were away" appears, with a link to settings. Close and reopen the popup: it does not appear again. Open settings → Accounts: "Recent sign-outs" lists each completed sign-out with email, outcome and time. Inspect `switch:sessions` in Extension storage: `revokeHistory` has no tokens and no `UID`. With a shortened history window in a dev build, confirm the entries are pruned.
10. Automatic expiry: with a shortened history window in a dev build, leave completed entries in `revokeHistory`, close settings and wait for the next `switch::revoke-retry` alarm tick. Inspect `switch:sessions`: the expired entries are gone without settings being opened.
11. Clear: with entries in "Recent sign-outs" and at least one pending or failed row, press Clear, confirm inline. "Recent sign-outs" is empty; the pending and failed rows are unchanged.
12. Opt-out: turn "Track recent sign-outs" off. Existing history is wiped. While the worker is offline, sign out all, then bring it back online. No history entry and no popup notice appear, but pending rows (and later a failed row with its notice) still show in settings. Sign in again and confirm the toggle is still off.

---

## Verification tool

**What it is.** `scripts/revocation.sh` (added on `main` in 370f041, "chore: keep the token revocation check in scripts/") is a bash script that uses `curl` and `python3`. It reads the `UID`, `UserID`, `AccessToken` and `RefreshToken` block from Accounts → Copy token, from a file or pasted on stdin. It calls `GET https://pass-api.proton.me/core/v4/users`. HTTP 200 means the token is still valid; anything else means it was revoked or expired. `--refresh` also tests `POST /auth/refresh`, which rotates the token on success. It never prints tokens.

**How to run it.**

```
scripts/revocation.sh token.txt
scripts/revocation.sh --refresh
```

The working tree upgrades the script (uncommitted) with more input modes, in order of precedence: flags (`--uid`, `--access-token`, `--refresh-token`, `--user-id`, also `--flag=value`), a file (`--file <path>`, positional path, or `-` for stdin; `KEY=VALUE`, `KEY: VALUE` or `KEY VALUE` lines, case-insensitive key aliases, CRLF and quotes stripped), the environment variables `PP_UID`, `PP_ACCESS_TOKEN`, `PP_REFRESH_TOKEN`, `PP_USER_ID`, and pasted stdin when nothing else is given. Flags override file values field by field. Exit codes: 0 valid (HTTP 200), 1 rejected, 2 usage error, 3 network error.

```
scripts/revocation.sh --uid "$PP_UID" --access-token "$PP_ACCESS_TOKEN"   # flags
PP_UID=... PP_ACCESS_TOKEN=... scripts/revocation.sh                     # environment
scripts/revocation.sh --file token.txt                                   # file
scripts/revocation.sh                                                    # paste, then Ctrl-D
```

**Its role in this workstream.**

- It is the verification reference for pending-revocation accounts: the manual and QA oracle in the acceptance tests for the background retry (RS-2), the 7-day give-up (RS-3) and the manual Revoke button (RS-4).
- The extension cannot run a shell script. The in-extension status check, used to confirm a pending revoke and to show the manual button's status, is a worker-side equivalent of the same read-only `GET /core/v4/users` probe, using the pending row's kept tokens:
  - **401:** the session is already gone. Mark it revoked and drop the row.
  - **200:** the session is still valid. Retry the revoke.
- The in-extension probe never uses the `--refresh` path, because that rotates tokens.
- A probe attempt counts toward the backoff budget, so it does not add API traffic.
- Cookie sessions (`cookies: true`, no bearer tokens) cannot be checked with the bearer-header probe or the script as written (open question).

**Checklist**

- [ ] Build the worker-side probe: `GET /core/v4/users` with the pending row's `UID` and access token, `sideEffects: false`, silent; 401 drops the row, 200 schedules or runs the revoke.
- [ ] Never call `/auth/refresh` from the probe.
- [ ] Count each probe as an attempt in the backoff.
- [ ] Worker test: probe 401 drops the row; probe 200 leads to a revoke attempt; the probe never calls refresh.
- [ ] Manual step in the real offline test: after the worker is back online, confirm with `scripts/revocation.sh <token file>` that the copied token is rejected (exit code 1).

---

## Risks

| Risk | Mitigation |
| --- | --- |
| **Decision 2 deliberately differs from upstream.** The official extension removes the account locally right away and never retries. Keeping a visible pending row keeps the account's tokens (but no vault keys) on the device until the revoke succeeds or the user acts. | The row keeps only revoke data (security requirement). Tokens are stored in the same `switch:sessions` envelope as today. Document the difference in `docs/decisions.md` and the changelog as a behaviour change. |
| A pending row lingers for up to 7 days, and a failed row indefinitely. | Automatic backoff, manual Revoke (3 per day), and a settings row that names the state. |
| Pending tokens at rest. | Same storage as today's `revokes`; no new exposure beyond C-4. |
| Extra API traffic from the immediate retry after a successful sign-out, probes and manual presses. | Backoff with cap and jitter, single-flight, probe counted in the budget, 3-per-day manual limit. |
| Record-before-logout duplicates upstream's revoke. | One record per `UID`; 401 counts as done. |
| Touching `auth.service.ts` again (highest upstream drift, security critical). | New patch 07, small hunks, seam anchors, existing C-series specs as the guard. |
| Resurrect or stale-list fixes regress switch behaviour. | Worker and UI tests for switch and persist races before and after. |
| DevTools Offline on the page gives a false "offline" result. | The procedure throttles the service worker's own DevTools. |
| Queued revocations finish in the background while no account is signed in, so the user never sees the pending state and cannot tell whether the sessions ended on Proton ([visibility gap](#rs-7-recent-sign-outs-visibility-gap-revocations-that-finish-unseen)). | "Recent sign-outs" in settings, kept 48 hours, plus a one-time popup notice with a link to settings. |
| History keeps email addresses after the revoke is done. | Only email, outcome and times; no tokens, `UID` or vault data; pruned after 48 hours, capped at 20; opt-out and Clear. |
| The opt-out or Clear is mistaken for hiding safety state, so a user turns off tracking and stops seeing unfinished revocations. | The opt-out and Clear act on completed history only. Pending and failed rows and the 7-day failed notice are never affected, and the toggle description says so. |
| A user turns off tracking and later cannot confirm that sessions ended on Proton. | Default on, and the description says plainly that turning it off removes that confirmation for little privacy gain. |
| The opt-out is reset by sign-out if stored in a key that the logout teardown wipes. | Stored in `switch:sessions`, which is preserved at logout, not in the global `settings` key. |

## Open questions

1. **Patch number.** Decided 2026-12-08: `07-revocation-stability.patch`; per-account security becomes 08.
2. **Copy token.** Decided 2026-12-08, final rule the same day; replaces earlier same-day wording: `fork-dev` builds only, never in release builds. In `fork-dev` the button is available on any row that still holds tokens: signed-in rows; pending-revocation rows, which keep `AccessToken`/`RefreshToken` (or the cookie fields) for the offline retry; and failed rows, which keep the same fields until the revoke succeeds or the user removes them. It is unavailable only once the account is fully gone from the device and its tokens are deleted: after a successful revoke, after "Remove from this device", or after any other path that wipes the record. See the Copy token rule under [RS-5](#rs-5-settings-ui-built-once).
3. **Manual limit window.** Decided 2026-12-08: rolling 24 hours, not a calendar day, so the limit cannot be doubled around midnight. See [RS-4](#rs-4-manual-revoke-limited-to-3-tries-per-day-worker-side).
4. **Backoff numbers.** Decided 2026-12-08: base 1 minute, cap 6 hours, full jitter, as proposed.
5. **Failed rows.** Settled for implementation on 2026-12-12: a failed row stays until a revoke succeeds or the server answers 401. "Remove from this device" is not added unless it is decided later.
6. **Sign out all.** Decided 2026-12-08: yes. Sign out all while offline turns every account into a pending row, the same as single sign-out.
7. **Lock-driven hard logouts.** Decided 2026-12-08: yes. A logout forced by a lock adapter creates a visible pending row, through `onLogoutFailure`.
8. **Cookie sessions.** Settled for implementation on 2026-12-12: a cookie record is not checked with the bearer probe. It is retried by calling revoke with cookie auth.
9. **Adding the same account again while it is pending.** Settled by the `saveAccount` guard decision: keep both rows, because they are different `UID`s.
10. **Recent sign-outs window.** Decided 2026-12-08: a fixed 48 hours, not configurable and not rolling. Each entry is removed 48 hours after its `completedAt`. Users who do not want the history press Clear (with its inline confirm) or turn off the "Track recent sign-outs" toggle. See [User controls for recent sign-outs](#user-controls-for-recent-sign-outs).

---

## Phase 2: everything else in the plan

Starts once Phase 1 (revocation stability) is solid. Status is taken from the working tree on `fix/phase1-clear` (see [`../shipped/phase1fixes.md`](../shipped/phase1fixes.md)).

### Issue-map items (`issuemap.md`)

- [ ] **C-1** Registry store drops queued writes. Working tree: implemented (ticket queue); needs the user green light.
- [ ] **C-2** Switcher messages missing from `strictOriginCheck`. Working tree: implemented; include the new `AUTH_REVOKE_RETRY` in Phase 1.
- [ ] **C-3** `fork-status.json` validation. Working tree: implemented.
- [ ] **C-4** Revoke retry. Working tree: implemented for non-current sign-out; **superseded and completed by Phase 1 of this workstream** (decisions 1-6, slices RS-1 to RS-9).
- [ ] **C-5** Corrupt `switch:sessions` overwrites accounts. Working tree: implemented.
- [ ] **C-6** Leftover skip flag and dead counters. Working tree: implemented.
- [ ] **T-1** Tests for the switch logic. Partly covered by the C-series specs; remaining paths open.
- [ ] **B-1** Copy token exposure (Q4, decided 2026-12-08: never in release builds, `fork-dev` only).
- [ ] **B-2** No lock after sign-in; lock prompt for multi-account (Q7).
- [ ] **B-3** Update and security check off by default (Q5).
- [ ] **B-4** Sign-out confirmations. Working tree: implemented.
- [ ] **B-5** Email masking and lock badge.
- [ ] **B-6** Popup switcher entry point.
- [ ] **B-7** Onboarding tabs from account operations (needs attribution on a stock build).
- [ ] **B-8** Clipboard auto-clear default "Never".
- [ ] **B-9** Slow switch. Working tree: progress overlay only; timing not measured.
- [ ] **B-10** Lock flash on open settings pages during a switch. Working tree: progress overlay only.
- [ ] **B-11** Email-first rows. Working tree: implemented.
- [ ] **B-12** Add-account login tab "Loading...".
- [ ] **R-1** Release tag baked by `smoke.sh`. Working tree: implemented (`config/release.conf`).
- [ ] **R-2** Bit-reproducible builds. Working tree: partial (patch 06).
- [ ] **R-3** Build provenance fields. Working tree: partial (`forkTag`, `forkCommit`, `forkDirty`).
- [ ] **S-1** Actions pinned, workflow permissions. Working tree: implemented (zizmor not in CI).
- [ ] **S-2** `patcher.sh` help case. Working tree: partial.
- [ ] **S-3** Install trust notes.
- [ ] **S-4** Upstream dependency advisories.
- [ ] **N-1** CodeQL, zizmor, gitleaks, osv in CI; rulesets.
- [ ] **V-1** Tag only extension changes.
- [ ] **V-2** Signed annotated tags.
- [ ] **V-3** Release artifacts, provenance, CHANGELOG.
- [ ] **V-4** Tag grammar cleanup.
- [ ] **V-5** Advisory pipeline and signed status file (Q9).
- [ ] **D-1** Extension identity and distribution (Q1, Q10).
- [ ] **D-2** Doc drift. Working tree: implemented.
- [ ] **D-3** Threat-model claims vs C-1. Working tree: implemented.

### Per-account security settings plan (patch 08)

- [ ] **PAS-0** Reproduction run with logging for the inconsistent lock (H1-H5).
- [ ] **PAS-1** Store: `switch:settings` keyed by `UserID`, queue integration, validation, second quarantine key.
- [ ] **PAS-2** Worker: settings service split, `keepSettings`, awaited clears, `reload()`, alarm guard.
- [ ] **PAS-3** UI: Security tab header for the active account, other accounts read-only with "Switch to edit".
- [ ] **PAS-4** Migration of the shared clipboard value to every saved account.
- [ ] **PAS-5** Sign-out and cleanup rules, orphan cleanup.
- [ ] **PAS-6** Patch 08, seams, catalog, docs, threat model.
- [ ] **PAS-7** Live two-account test and retest of the "lock sometimes works" scenario.

Interaction with Phase 1: the per-account plan's cleanup table removes the `switch:settings` entry when the registry entry is removed. A pending-revocation row has no settings entry to keep, so the two designs agree; confirm when both are built.

### Open questions (`questions.md`)

- [ ] **Q1** Personal use only or published for others.
- [ ] **Q2** Tag scheme `fork-<upstream>-rN` or semver.
- [ ] **Q3** Reset `rN` on upstream bumps; handling of r2-r34.
- [ ] **Q4** Copy token in release builds. Decided 2026-12-08: never in release builds, `fork-dev` only.
- [ ] **Q5** Security/update check default and consent.
- [ ] **Q6** Flagged builds: banner or hard gate.
- [ ] **Q7** Lock prompt for multi-account.
- [ ] **Q8** Draft release with provenance needing approval.
- [ ] **Q9** Sign `fork-status.json`.
- [ ] **Q10** New extension ID for release builds.
- [ ] **Q11** Rulesets, required signed commits, Dependabot security updates.
- [ ] **Q12** Docs-only commits get no tag.
- [ ] **Q13** Switch speed vs caching parked accounts.

### Per-account security settings plan: open questions

- [ ] **PAS-Q1** Other accounts' settings read-only with "Switch to edit", or inline clipboard editing.
- [ ] **PAS-Q2** Non-security preferences stay global but stop resetting on a switch, or become per account.
- [ ] **PAS-Q3** New-account clipboard default: unset or 2 minutes.
- [ ] **PAS-Q4** Migration source: every saved account or only the active one.
- [ ] **PAS-Q5** Rollback mirror of the clipboard value.
- [ ] **PAS-Q6** Hide the other-accounts list while the active account is locked.
- [ ] **PAS-Q7** Alarm guard always or only if H3 reproduces.
- [ ] **PAS-Q8** Q7 lock prompt ships in the same release.
