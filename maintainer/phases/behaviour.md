# Behaviour changes

> **Skim:** Where the fork deliberately differs from upstream or from the current fork (BH-1 to BH-14).

**Source:** relocated verbatim from the former root `PLAN.md` ("Behaviour changes") on 2026-12-08; nothing was reworded.

## Behaviour changes

Each differs from upstream or from the current fork. All need a changelog entry.

- **BH-1 Popup switcher (B-6).** The popup menu keeps "Add account" and "Switch account" (confirmed working with two accounts). The account header becomes a button that opens the account list; with one account it shows "Manage accounts".
- **BH-2 First lock prompt (B-2).** No forced lock and no change to upstream defaults. After the second account is added the user sees a one-time prompt to set a PIN or password lock for the accounts that have none. Rows show a lock badge.
- **BH-3 Consent prompt for update and security notices (B-3).** Rationale: the banner only works if the check runs; the fork's audit guide promises no outbound calls except an opt-in check, so consent preserves that promise. One prompt, no pre-selected answer, toggle remains in Settings -> Releases. Recommended: ask once, one combined request per day.
- **BH-4 Sign-out confirmations (B-4).** Per-account sign-out asks for confirmation naming the email; "Sign out all" shows the account count and reverts after five seconds.
- **BH-5 Email masking and lock badge (B-5).** Parked accounts show masked emails with a reveal control and a lock-state badge.
- **BH-6 Copy token removed from release builds (B-1).** A dev build flag keeps it for revocation checks. The revocation check from the previous plan (item 9) stays a documented manual procedure using a dev build.
- **BH-7 Revoke retry (C-4).** Sign-out of a parked account while offline keeps a hidden `pendingRevoke` entry and retries; the user gets a notice if it expires.
- **BH-8 Flagged-build banner is not a hard gate.** A flagged build shows a non-dismissible red banner but vault access stays. Locking users out of their passwords because of a status file is a worse failure than a warning, and a compromised build can ignore its own checker (see Release process: advisory).
- **BH-9 Update notice only for extension changes.** Follows from V-1: no "update available" for docs-only releases.
- **BH-10 Switch progress (B-9, B-10).** A labelled "Switching to <email>" state replaces the blank lock flash; open pages follow it.
- **BH-11 Email-first rows (B-11).** Accounts rows and the submenu lead with the email.
- **BH-12 No onboarding tabs from account operations (B-7).** Switch and add do not open welcome tabs the user did not ask for (pending attribution).

---

**Related:**
- [`issuemap.md`](./issuemap.md)
- [`../../docs/decisions.md`](../../docs/decisions.md) — documented decisions

---

## Slices (rollout Phase 4)

Added 2026-12-08 so the behaviour changes can be worked through one slice at a time. Goal, fix, files and acceptance are quoted from [`issuemap.md`](./issuemap.md). Depends on rollout Phase 1. Decision Q7.

| Slice | Goal | Status |
|-------|------|--------|
| **BH-S1** | After sign-in "Unlock with" is None (upstream default). With several accounts the vault of every saved account is one click from open, and N token sets sit in storage. Auto-lock never runs without a lock. | Implemented locally. A second saved account prompts once to set a lock. A lock is not forced. |
| **BH-S2** | Confirmed live: per-row sign-out of an account acts on one click with no confirmation, removes the row and revokes the session. "Sign out all" has a two-click confirm (same button) with no timeout and no account count; not exercised live. | Implemented locally. |
| **BH-S3** | Parked-account rows show the full email and no lock state. | Implemented locally. |
| **BH-S4** | Confirmed live: with two accounts the popup menu has a "Switch account" submenu; the account header is still plain text and with one account only "Add account" appears. Switching depends on the submenu or Settings -> Accounts. | Implemented locally. |
| **BH-S5** | Onboarding tabs: sign-in leaves two extra tabs; adding account B opened the onboarding new-account page; one plain switch opened a "Thank you for installing" tab. Upstream opens `/onboarding.html#/welcome` when an `account.proton.me/auth-ext` tab messages the worker while a session exists (`ACCOUNT_EXTENSION`, `spotlight.ts` L69-96). Hypothesis for the switch case: a leftover Proton account tab re-fires that message when the switch makes `authStore.hasSession()` true again. Not yet attributed. | Implemented locally. Live tab check stays for the later batch. |
| **BH-S6** | Switching takes 5-12 s with a "Decrypting your data" screen each time: the switch parks the active account (full `stateDestroy`, logout teardown) and boots the target from scratch. | Decided. The full reboot and the existing progress state stay. |
| **BH-S7** | Open settings pages flash a blank lock page and reload during a switch. | Implemented locally. Live flash check stays for the later batch. |
| **BH-S8** | Two accounts with the same display name are hard to tell apart: rows lead with the display name and the email is secondary. This also makes a wrong sign-out easier (B-4). | Implemented locally. |
| **BH-S9** | The add-account login tab sat on "Loading..." for about 1 minute. | Partial. Timing is logged. Live cause check stays for the later batch. |
| **BH-S10** | Revoke is fire-and-forget (`void api(revoke).catch(noop)`). Offline sign-out removes the local copy while the token stays valid server-side, silently. | Implemented for non-current sign-out; completed by revocation stability. |
| **BH-S11** | Corrupt `switch:sessions` JSON hydrates to `[]`; the next persist overwrites every saved account. | Implemented locally. |
| **BH-S12** | Leftovers: stale `skipRefreshSetSessionForUIDs` entry if `onSessionRefresh` throws before the core's `setSession`; unused `void epoch` / `removeGeneration` / `clearGeneration`; `remove()` unblocks early when two removes overlap. | Implemented locally. |
| **BH-S13** | When no account is currently signed in (or a switch fails), the extension shows an empty/no-accounts state with no way to pick another saved account (B-13). | Implemented locally in [`sessionkeep.md`](./sessionkeep.md). |
| **BH-S14** | A switch or resume that fails with "your session is inactive" must not remove, revoke or auto-sign-out a healthy account; invalid-session handling stays attributed to the target UID (C-7). | Implemented locally in [`sessionkeep.md`](./sessionkeep.md). |

### BH-S1: B-2

- **Goal:** After sign-in "Unlock with" is None (upstream default). With several accounts the vault of every saved account is one click from open, and N token sets sit in storage. Auto-lock never runs without a lock.
- **Scope:** Issue-map fix: Keep the upstream default. Add a one-time prompt after "Add account" and when the Accounts tab first lists more than one account: "Several accounts are saved on this device. Set a PIN or password lock?" with "Set lock" and "Not now". Show a lock-state badge per row. (Behaviour change BH-2.)
- **Files touched:** Touches: 04
- **Acceptance / verify:** Tests: Component test: prompt shows once per account and is dismissible Acceptance: Prompt appears on the second account only
- **Status:** Implemented locally. The Accounts tab prompts once when more than one account is saved.

### BH-S2: B-4

- **Goal:** Confirmed live: per-row sign-out of an account acts on one click with no confirmation, removes the row and revokes the session. "Sign out all" has a two-click confirm (same button) with no timeout and no account count; not exercised live.
- **Scope:** Issue-map fix: Confirm dialog naming the email; "Sign out all" shows the count and reverts after 5 s. (BH-4)
- **Files touched:** Touches: 04
- **Acceptance / verify:** Tests: Component test Acceptance: Per-account sign-out needs confirmation
- **Status:** Implemented locally.

### BH-S3: B-5

- **Goal:** Parked-account rows show the full email and no lock state.
- **Scope:** Issue-map fix: Add a lock badge from `lockMode` in the entry metadata. Mask parked-account emails only in a way that keeps accounts distinguishable (first two characters plus the domain, reveal on click); see B-11. (BH-5)
- **Files touched:** Touches: 01 (metadata), 04
- **Acceptance / verify:** Tests: Component test Acceptance: Two accounts with the same display name stay distinguishable
- **Status:** Implemented locally. Parked emails are masked, reveal on click, and show a lock badge.

### BH-S4: B-6

- **Goal:** Confirmed live: with two accounts the popup menu has a "Switch account" submenu; the account header is still plain text and with one account only "Add account" appears. Switching depends on the submenu or Settings -> Accounts.
- **Scope:** Issue-map fix: Make the header a button that opens the same account list (and a "Manage accounts" entry when there is one account). (BH-1)
- **Files touched:** Touches: 04
- **Acceptance / verify:** Tests: Component test Acceptance: Popup switches accounts in two clicks from the header
- **Status:** Implemented locally. The account header opens the switch list.

### BH-S5: B-7

- **Goal:** Onboarding tabs: sign-in leaves two extra tabs; adding account B opened the onboarding new-account page; one plain switch opened a "Thank you for installing" tab. Upstream opens `/onboarding.html#/welcome` when an `account.proton.me/auth-ext` tab messages the worker while a session exists (`ACCOUNT_EXTENSION`, `spotlight.ts` L69-96). Hypothesis for the switch case: a leftover Proton account tab re-fires that message when the switch makes `authStore.hasSession()` true again. Not yet attributed.
- **Scope:** Issue-map fix: Step 1: repeat sign-in and a switch on a stock 1.45.0 build and with no Proton tab open. Step 2: if fork-caused, suppress `navigateToOnboarding` while `switching` is true and close the login tab after a successful add.
- **Files touched:** Touches: 02 if fork
- **Acceptance / verify:** Tests: Spec: `ACCOUNT_EXTENSION` during `switching` does not navigate Acceptance: Zero extra tabs on switch
- **Status:** Implemented locally. Onboarding navigation is skipped while a switch or add is running, and a successful add closes the login tab. The live tab check stays for the later batch.

### BH-S6: B-9

- **Goal:** Switching takes 5-12 s with a "Decrypting your data" screen each time: the switch parks the active account (full `stateDestroy`, logout teardown) and boots the target from scratch.
- **Scope:** Issue-map fix: Measure the stages first (park, resume, boot, decrypt) with timing logs in a dev build. Then decide: keep the safe full reboot and show progress ("Switching to <email>"), or cache the parked account's decrypted state in memory (a security trade-off; needs its own threat entry). Default: keep the reboot, add a progress state.
- **Files touched:** Touches: 02, 04
- **Acceptance / verify:** Tests: Timing assertion in a dev build Acceptance: Switch shows a labelled progress state; time per stage recorded
- **Status:** Partial; blocked on Q13 for the caching option.

### BH-S7: B-10

- **Goal:** Open settings pages flash a blank lock page and reload during a switch.
- **Scope:** Issue-map fix: Broadcast a "switching" state so open pages show the progress state instead of the lock page, then reload once.
- **Files touched:** Touches: 02, 04
- **Acceptance / verify:** Tests: Manual Acceptance: No blank lock flash
- **Status:** Implemented locally. Settings shows switch progress instead of the blank lock page. The live flash check stays for the later batch.

### BH-S8: B-11

- **Goal:** Two accounts with the same display name are hard to tell apart: rows lead with the display name and the email is secondary. This also makes a wrong sign-out easier (B-4).
- **Scope:** Issue-map fix: Lead with the email in the Accounts rows and the popup submenu; show the display name second; add an avatar initial or colour per account.
- **Files touched:** Touches: 04
- **Acceptance / verify:** Tests: Component test with duplicate names Acceptance: Rows distinguishable at a glance
- **Status:** Implemented locally.

### BH-S9: B-12

- **Goal:** The add-account login tab sat on "Loading..." for about 1 minute.
- **Scope:** Issue-map fix: Attribute with a timing log: Proton's page, the fork request, or `onForkConsumeStart`. If fork-side, show a progress notice in the popup.
- **Files touched:** Touches: 02 if fork
- **Acceptance / verify:** Tests: Manual Acceptance: Cause recorded
- **Status:** Partial. The worker logs add-account fork duration. The live cause check stays for the later batch.

### BH-S10: C-4

- **Goal:** Revoke is fire-and-forget (`void api(revoke).catch(noop)`). Offline sign-out removes the local copy while the token stays valid server-side, silently.
- **Scope:** Issue-map fix: Mark the entry `pendingRevoke` (hidden from the UI, tokens already stored) instead of deleting; retry on connectivity restore and worker start; delete on success; give up after 7 days with a notification.
- **Files touched:** Touches: 01, 02
- **Acceptance / verify:** Tests: Spec: offline revoke keeps a hidden entry; retry success deletes it; expiry notifies Acceptance: No token is left valid without a visible notice
- **Status:** Implemented for non-current sign-out; completed by revocation stability.

### BH-S11: C-5

- **Goal:** Corrupt `switch:sessions` JSON hydrates to `[]`; the next persist overwrites every saved account.
- **Scope:** Issue-map fix: Keep the raw value under `switch:sessions:corrupt` before the first write; notify once.
- **Files touched:** Touches: 01
- **Acceptance / verify:** Tests: Spec: corrupt input is preserved Acceptance: Spec green
- **Status:** Implemented locally.

### BH-S12: C-6

- **Goal:** Leftovers: stale `skipRefreshSetSessionForUIDs` entry if `onSessionRefresh` throws before the core's `setSession`; unused `void epoch` / `removeGeneration` / `clearGeneration`; `remove()` unblocks early when two removes overlap.
- **Scope:** Issue-map fix: Clear the skip flag in a `finally`; delete dead variables; reference-count `blocked`.
- **Files touched:** Touches: 01, 02
- **Acceptance / verify:** Tests: Spec for overlapping removes Acceptance: Lint clean; spec green
- **Status:** Implemented locally.

### BH-S13: B-13

- **Goal:** When no account is currently signed in (or a switch fails), the extension shows an empty/no-accounts state and offers no way to pick another saved account.
- **Scope:** Issue-map fix: Add the saved-account list and a switch action to the popup, the extension's larger/console windows and Settings, instead of the empty state.
- **Files touched:** Touches: 04
- **Acceptance / verify:** Tests: Component tests in popup, settings and the large window Acceptance: A saved account can be chosen from every surface, even with no active session
- **Status:** Implemented locally. The popup, expanded popup, and settings lock screens list the other saved accounts.

### BH-S14: C-7

- **Goal:** A switch or resume that fails with "your session is inactive" must not remove, revoke or auto-sign-out a healthy account; invalid-session handling stays attributed to the target `UserID`.
- **Scope:** Issue-map fix: Attribute every invalid-session removal to the target UID; on switch failure roll back to the previous account; add a worker test for an inactive target.
- **Files touched:** Touches: 02
- **Acceptance / verify:** Tests: Worker test: inactive target leaves the active account signed in and the target removed/not retried Acceptance: No healthy account is signed out; failed switch is atomic
- **Status:** Implemented locally. The inactive account leaves the saved list, and a healthy account stays signed in.
