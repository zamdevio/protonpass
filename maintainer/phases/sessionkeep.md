# Session keepalive and lock-screen switching

> **Skim:** Keep parked accounts usable after they sit unused, remove an account whose Proton session is already inactive, and let the lock screens switch to another saved account. Manual browser checks stay on hold until this work is built.

**Status:** implemented locally. Chrome and Firefox builds passed. Manual browser checks are ready for the user.
**Branch:** `main` (working tree).
**Related:** [`issuemap.md`](./issuemap.md) C-7 and B-13 · [`behaviour.md`](./behaviour.md) BH-S13 and BH-S14 · [`queue.md`](./queue.md) · [`../focus.md`](../focus.md) · [`../../docs/security.md`](../../docs/security.md)

## Why this exists

A saved account that is not the active account can sit unused for several days. Switching to it later can land on the welcome screen with "Your session is inactive." The parked session was not refreshed while it sat unused, so Proton no longer accepts it.

Proton issues an access token, a refresh token, and `ExpiresIn`. The client refreshes when the access token expires and a request uses that session. Refresh returns a new access token and a new refresh token. The 7-day value in the revocation queue is the revoke retry window, not the session lifetime.

The expanded popup is the same `popup.html` page opened in a tab. Settings has its own lock screen. Both, and the browser popup, should offer the remaining saved accounts when the current account is locked or signed out.

When Proton reports a session inactive, that account should leave the saved list. A healthy account must stay signed in.

## Current behaviour

Recorded before the implementation, from `auth.service.ts` and the core auth service.

- The active account refreshes through Proton's request path. A refresh writes the new `AccessToken`, `RefreshToken` and `RefreshTime` into that account's registry entry, and into `ps` only while that UID is still active.
- A parked account kept the tokens it had when it was parked. Nothing refreshed those tokens while the account stayed parked.
- `onSessionInvalid` clears `ps` for an invalid persistent session and records the affected `UserID`. Resume of a saved account removes that account when the resume fails as invalid, or when `invalidUserID` matches the target.
- Proton's inactive-session path shows "Your session is inactive." and then signs out softly. Soft logout keeps `switch:sessions`, so the dead account stayed in the saved list.
- The popup lock screen is `Lobby`, which is also the expanded `popup.html` view. Settings has its own unauthorized lock page. Neither offered a switch to another saved account.

After this change, saved token sessions refresh with their own tokens, an inactive account leaves the list, and those lock screens can switch to another saved account.

## Target design

### Keep parked token sessions alive

- Refresh a parked token session with that account's own `UID`, access token and refresh token. Use the same refresh request Proton uses. Do not switch the active account to do this.
- Write the rotated tokens only into that account's registry entry. Do not write them into `ps` or into another account.
- Run keepalive on the same account queue as switch and sign-out, so it cannot overlap a switch.
- Skip pending-revocation rows, failed revoke rows, and accounts that are signing out.
- Do not decrypt vault data to refresh a session. A locked account stays locked.
- Skip the attempt while offline, and try again later. A network error does not remove the account.
- If Proton answers that the session is inactive or unauthorized, remove that account from the saved list and leave every other account as it is.
- Do not log or display tokens.
- Cookie sessions stay out of the first keepalive slice. A cookie refresh is tied to the browser cookie session, and refreshing a parked cookie account could disturb the active account. Record that limit in the docs until a separate check shows a safe cookie path.
- Choose the interval from the measured idle failure, not from the 7-day revoke window. Until that measurement exists, refresh parked token sessions often enough to stay inside the observed failure window, and write the chosen interval into the docs with the reason.

### Remove a dead session

- When Proton reports the target session inactive or invalid, remove that `UserID` from the saved list.
- If the dead session was active and another saved account remains, resume the next saved account with its own lock.
- If none remain, show the sign-in screen.
- A failed switch rolls back to the previous healthy account. The inactive target is removed and is not retried as if it were still valid.

### Switch from the lock screens

- The popup lock screen, the expanded popup lock screen, and the settings lock screen show the saved-account list when another account remains.
- Choosing an account switches through the existing worker message. The target resumes with `forceLock`, so a locked target still asks for its own unlock.
- Switching does not unlock the current account first.
- Pending-revocation rows stay hidden from this list.
- The same list is available when the current session is gone and another saved account remains.

## Slices

| Slice | Goal | Status |
|-------|------|--------|
| **SK-1** | Record the current inactive-session removal paths and the idle case that shows "Your session is inactive." | Implemented locally |
| **SK-2** | Refresh parked token sessions with that account's own tokens, and store the rotated tokens on that account only. | Implemented locally |
| **SK-3** | Remove an inactive or invalid account from the saved list, keep other accounts, and resume the next saved account when the active one is gone. | Implemented locally |
| **LS-1** | Add the saved-account switcher to the popup lock screen. | Implemented locally |
| **LS-2** | Add the same switcher to the expanded `popup.html` lock screen. | Implemented locally |
| **LS-3** | Add the same switcher to the settings lock screen. | Implemented locally |
| **SK-4** | Document keepalive, dead-session removal, and lock-screen switching in the phase doc, `docs/security.md`, `docs/decisions.md` and `docs/capabilities.md`. | Implemented locally |
| **SK-5** | Rebuild Chrome and Firefox after the slices above, then hand the manual browser checks back to the user. | Implemented locally. Chrome and Firefox builds passed 15 test files and 327 tests. |

### SK-1: Record the inactive-session paths

- **Goal:** Know which path leaves a dead account in the list, and which path removes the wrong account.
- **Scope:** Read `onSessionInvalid`, resume failure handling, and the welcome screen shown after "Your session is inactive." Note the idle case separately from a switch failure.
- **Files touched:** This plan only, until the reading is recorded here.
- **Acceptance / verify:** The plan names each removal path and whether the dead account leaves the list.
- **Status:** Implemented locally. The inactive-session path signs out softly and previously left the account in `switch:sessions`. Resume already removed an invalid target. The active inactive session is now removed by `UserID`.

### SK-2: Refresh parked token sessions

- **Goal:** A parked token session stays acceptable to Proton while it is unused.
- **Scope:** Worker alarm, account-queue serialization, per-account refresh, registry write of rotated tokens, offline skip, removal on inactive or unauthorized response.
- **Files touched:** Worker auth service, alarms, and a later patch. Patch `08-account-security.patch` stays reserved. Use `11-session-keep.patch` unless a later patch number is already taken.
- **Acceptance / verify:** A parked token session receives rotated tokens without changing the active account. A refresh for account A does not write A's tokens into account B. An offline failure leaves the account in the list. An inactive response removes only that account.
- **Status:** Implemented locally. Interval is 12 hours, and a session refreshed within 6 hours is skipped. Cookie sessions are skipped.

### SK-3: Drop a dead session from the list

- **Goal:** An account whose session Proton rejects as inactive leaves the saved list.
- **Scope:** Invalid and inactive resume failures, attributed by `UserID`. Fall back to the next saved account when the active session is the one that died.
- **Files touched:** Worker auth service and switch tests.
- **Acceptance / verify:** The dead account is absent from the popup list and from Settings → Accounts. A healthy account stays signed in. The welcome screen appears only when no saved account remains.
- **Status:** Implemented locally. Worker tests cover an inactive active session and an inactive switch target.

### LS-1 to LS-3: Switch from the lock screens

- **Goal:** A locked or signed-out view can switch to another saved account.
- **Scope:** Popup lock screen, expanded popup lock screen, settings lock screen. Reuse the existing account list and switch message.
- **Files touched:** Popup, settings, and the shared lock view if both popup forms use it.
- **Acceptance / verify:** With two saved accounts, each lock screen can switch to the other account. The target stays locked when that account has a lock. With one saved account, the lock screen stays as it is.
- **Status:** Implemented locally. The popup and the expanded popup share `Lobby`, which renders `AccountSwitchList`. Settings renders the same list on its lock page. The live switch check stays manual.

### SK-4: Document the behaviour

- **Goal:** The docs describe keepalive, removal, and lock-screen switching as built.
- **Scope:** This plan, `docs/security.md`, `docs/decisions.md`, `docs/capabilities.md`, and the seam list if new anchors are added.
- **Acceptance / verify:** The docs state that parked token sessions are refreshed with their own tokens, that an inactive session is removed from the list, and that the lock screens can switch accounts. Cookie keepalive stays described as not included.
- **Status:** Implemented locally.

### SK-5: Rebuild, then return the manual checks

- **Goal:** Produce fresh Chrome and Firefox builds after the behaviour is in place.
- **Scope:** `scripts/patcher.sh run proton-pass@1.45.0` for Chrome and Firefox. Manual browser checks stay on hold until those builds exist.
- **Acceptance / verify:** Both builds pass the automated tests. The user then runs the held manual checks, including idle-account switch, lock-screen switch, and inactive-session removal.
- **Status:** Implemented locally. Chrome log `logs/run-20261213-062917.log` and Firefox log `logs/run-20261213-063222.log` both report 15 test files and 327 tests passed.

## Risks

- Refreshing a parked session rotates its refresh token. If the new tokens are not stored on that account, the next switch uses a dead token.
- A refresh that finishes during a switch can write tokens into the wrong account. Keepalive must use the same UID and epoch guards as the active-account refresh path.
- Cookie keepalive can disturb the active cookie session. Leave cookie accounts out until that path is checked separately.
- Removing an inactive account must not revoke or sign out a different account.

## Open questions

- [ ] How long can a parked token session sit before Proton answers "Your session is inactive"? Measure this during the later manual check if the code does not expose the lifetime.
