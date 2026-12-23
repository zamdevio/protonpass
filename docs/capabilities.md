# Capabilities

This page lists what this fork delivers once every phase in [`../maintainer/focus.md`](../maintainer/focus.md) and [`../maintainer/phases/`](../maintainer/phases/README.md) is finished. It is written for users and contributors and describes the target. The sections run from the most important feature down. Each section carries a status tag for where that item is today:

- **Shipped:** in the released builds.
- **Implemented locally:** in the current builds, and not yet in a published release of this pass.
- **In progress:** partly implemented, or still waiting on a check that is not done.
- **Planned:** designed, not yet coded or not yet approved.

## 1. Multiple accounts

**Status:** Implemented locally. Add, switch, per-account sign-out and sign out all are in the current builds. The owner loaded the 1.46.0 Chrome/Edge and Firefox builds; multi-account switching works, including resume of an already signed-in account. Not yet in a published stable release of this fork.

Proton built multi-session support into the extension's source but never wired it to the interface: the account-switch service exists and is never instantiated, and the session-list context exists with its value hardcoded to empty. This fork wires it up as a built-in account switcher inside one extension.

What you see:

- **Add an account once.** The account stays in a reusable list, and switching back to it needs no password.
- **Switch in one click.** The popup offers `Add account` and a `Switch account` dropdown. While a switch runs, the popup and settings pages show a full-screen "Switching to …" overlay.
- **Separate sessions.** Each account's encrypted session is stored separately, keyed by its `UserID`, and saved accounts survive a browser restart.
- **Accounts tab.** `settings.html` has an `Accounts` tab with the saved list, `Add account`, `Sign out` and `Sign out all`. Each row shows the display name and the full email, and each sign-out asks for confirmation naming the account.
- **Lock stays upstream's.** Each saved account keeps its own lock, and a resumed account comes back locked.
- **Parked sessions stay usable.** Saved token sessions are refreshed with that account's own tokens, so an account left unused does not go inactive just because it was not the active account. Cookie sessions are not refreshed this way. A switch refreshes the target account's tokens before it resumes that session.
- **Inactive accounts leave the list.** When Proton reports a session inactive, that account is removed from the saved list. Other accounts stay signed in.
- **Switch while locked or signed out.** The popup lock screen, the expanded popup, and the settings page use the same unlock for the active account: its PIN, password, or the lock that account has set. The screen shows that account's name and full email. Other saved accounts stay hidden until `Switch account`, so the small popup shows the unlock form or the account list, not both. The list shows each account's name and full email. The account you switch to keeps its own lock. If the target cannot resume after that refresh, the previous account is resumed when its session still works.
- **No welcome tab during account operations.** A switch or add does not open the onboarding welcome page, and a successful add closes the login tab. The add-account intent is stored so a worker restart during login still treats that fork as an add. A leftover login tab after that add is closed instead of showing an authentication error.
- **Popup layout follows the window.** A toolbar popup stays on the compact vault layout and stays at least 600×430. The larger-window tab fills the window and shows the desktop sidebar once the viewport is wide enough. Chrome, Brave, and Edge use that same rule.
- **Copy token stays in development builds.** Release builds do not show the action, and the worker refuses the request unless the baked tag is `fork-dev`.

Details: [`overview.md`](./overview.md), [`seams.md`](./seams.md), [`../maintainer/systems/switcher.md`](../maintainer/systems/switcher.md), [`../maintainer/phases/firefox.md`](../maintainer/phases/firefox.md)

## 2. Security layers per account

**Status:** Implemented locally. In the current builds and not yet in a published stable release of this fork.

Each account keeps its own security settings, so changing a setting for one account does not change it for another.

- **Lock and "Unlock with".** Each saved account keeps its own "Unlock with" choice (PIN, password or desktop biometrics) and its own auto-lock time. These values stay inside that account's stored session. PINs, passwords, and lock tokens are not copied between accounts.
- **Locked on switch.** An account that has a lock opens on its lock screen after every switch. An account with no lock opens directly.
- **Clipboard auto-clear per account.** Clipboard auto-clear is stored per account. The shared value from an earlier build is copied once to every saved account. A new account starts with clipboard auto-clear unset, so the first copy can ask.
- **Shared preferences stay shared.** Autofill, theme, and the pause list stay the same for every account, and a switch keeps them.
- **Security tab.** The Security tab names the active account and edits that account only. The other saved accounts are listed below, read-only, with their lock state, auto-lock time, and clipboard value, each with a `Switch to edit` button.
- **Lock prompt.** When a second account is saved, the Accounts tab asks once whether to set a lock. `Not now` leaves the account unlocked. Proton's default of no lock stays.
- **Update checks.** Ordinary update notices are on by default and can be turned off in Settings → Releases. Security notices for release builds stay on and are independent of that toggle.

Details: [`../maintainer/shipped/productpass.md`](../maintainer/shipped/productpass.md)

## 3. Behaviour changes

**Status:** Implemented locally. Automated checks cover the retry, failed-row, manual Revoke and settings behaviour. The owner confirmed multi-account use on the 1.46.0 Chrome/Edge and Firefox builds.

Sign-out tells you what happened on Proton's servers, not only on this device.

- **Pending revocation.** After a sign-out whose server revoke has not succeeded, the settings `Accounts` tab shows the account as "<email> — Pending revocation". It is hidden from the popup switcher, has no Switch button and cannot be resumed. The row turns into "Pending revocation" in place right after you confirm the sign-out, which is the feedback that the revoke is still in progress.
- **Offline sign-out.** Signing out while offline removes the account from this device, and its revoke stays queued. A pending row keeps only what the revoke needs (the session's revoke data and the email label); the vault key material is wiped at sign-out as before.
- **7-day give-up.** After 7 days the pending row turns into "<email> — Revocation failed" with a manual **Revoke** button, and automatic retries stop for that row.
- **Manual retry limit.** The Revoke button allows 3 tries per rolling 24 hours. The button shows how many tries are left ("Revoke (2 left today)"); when they are used up, it is disabled and shows "Try again after <time>". The limit is enforced in the extension's background worker, so a refused press sends no request to Proton.
- **"Why is this account still listed?" explainer.** The button next to a pending or failed row opens the same confirmation dialog used for sign-out. Close dismisses it. Retry asks Proton to end that session again. Automatic retries keep running while the row is pending.
- **Finished sign-outs while away.** Settings, Accounts keeps pending and failed revocation rows, with Revoke and the explainer. It does not keep a separate recent sign-out history. If a queued sign-out finishes while you are away, the popup shows a one-time notice, "N sign-outs finished on Proton while you were away", with a link to Accounts.

Details: [`../maintainer/shipped/productpass.md`](../maintainer/shipped/productpass.md), [`../maintainer/shipped/productpass.md`](../maintainer/shipped/productpass.md), [`../maintainer/systems/revocationqueue.md`](../maintainer/systems/revocationqueue.md)

## 4. Retry hook

**Status:** Implemented locally. Every hard logout is recorded before the revoke, and a current-account offline sign-out leaves a pending record that later retries can finish. Manual browser checks for the current pin are done.

Proton's sign-out code has a hook, `onLogoutFailure`, that runs when a revoke fails because the device is offline, but nothing uses it. The fork finishes this hook.

- **Every sign-out is recorded first.** Every sign-out path (the current account, another account, sign out all, and a logout forced by a lock) records its revoke before the request goes out. If the extension's background worker is offline, or the Proton API is unreachable or returns an error, the record is already there.
- **Retries in the background.** A `switch::revoke-retry` alarm retries queued revokes silently, with growing delays (exponential backoff, capped at 6 hours). Retries also run when the worker starts, when the connection comes back, and after a sign-out.
- **Confirmed.** When a retry succeeds, or Proton answers that the session is already gone, the row is removed.

Details: [`../maintainer/shipped/productpass.md`](../maintainer/shipped/productpass.md), [`../maintainer/systems/revocationqueue.md`](../maintainer/systems/revocationqueue.md)

## 5. Background: Proton's unfinished switch service

The fork exists because the extension work on account switching stopped upstream:

- Proton's switch service, `packages/pass/lib/auth/switch.ts`, was created on **2024-09-10**. Its last functional change was on **2024-10-12** (a `DisplayName` fallback). Commits in 2026-08 and 2026-10 are mechanical refactors only.
- The session-list context, `packages/pass/components/Core/SessionsProvider.tsx`, has only chore commits in 2026.
- The 2026 Proton Pass roadmap lists folders, SSH agent, biometric unlock, iFrame autofill, URL matching and offline mode, not account switching. Multi-account is available on web, Android and iOS.

Details: [`overview.md`](./overview.md#why-patch-now-instead-of-waiting-for-upstream), [`dualinstance.md`](./dualinstance.md)

## 6. Build integrity and tooling

**Status:** Implemented locally. Reproducible builds, pinned CI actions, double-build checksum comparison, `scripts/revocation.sh`, draft release artifacts, and `fork-status` notices are in the tree. The first published stable tag and any store / signed Firefox distribution wait on an explicit release request and [`../maintainer/phases/distribution.md`](../maintainer/phases/distribution.md).

Anyone can rebuild the extension from the pinned upstream source and check that it matches.

- **Reproducible builds.** `scripts/patcher.sh run proton-pass@1.46.0` clones the pinned upstream release tag (`f3dd084`), checks its commit, applies the numbered patches, hash-checks the patched source, runs the tests and builds. `scripts/patcher.sh view proton-pass@1.46.0` prints the note stored with those patches and does not start a build. The catalog, `patches/catalog/proton-pass@1.46.0.json`, pins the upstream commit and every patch hash, and a patch edit without a catalog update is rejected. The reproducible-build patch pins the baked build date to the upstream commit time instead of the time of the build.
- **Pinned CI.** The GitHub Actions workflows pin every action to a commit SHA with a version comment, run with top-level `permissions: contents: read` and `persist-credentials: false`. The verify workflow rebuilds the validated build from a clean checkout for Chrome and Firefox, and a second runner rebuild compares `checksums.sha256`.
- **Revocation check.** `scripts/revocation.sh` asks Proton whether a saved access token is still valid. Exit codes: 0 valid, 1 rejected (revoked or expired), 2 usage error, 3 network error. It takes input as flags, from a file, from the `PP_*` environment variables, or pasted on stdin, and it never prints or saves tokens.

Details: [`../maintainer/systems/build.md`](../maintainer/systems/build.md), [`../maintainer/systems/ci.md`](../maintainer/systems/ci.md), [`scripts.md`](./scripts.md), [`../maintainer/phases/buildrelease.md`](../maintainer/phases/buildrelease.md), [`../maintainer/phases/ci.md`](../maintainer/phases/ci.md)
