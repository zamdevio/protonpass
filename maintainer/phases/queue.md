# Work queue

> **Skim:** Current order for the finished local builds, the held manual checks, and the steps that wait until those checks pass.

**Status:** local implementation for the current product pass is in place. Docs now describe that behaviour. Manual browser checks come next. A release waits until those checks pass.
**Related:** [`../focus.md`](../focus.md) · [`checklist.md`](./checklist.md) · [`peraccountsecurity.md`](./peraccountsecurity.md)

## Order

1. Refresh the user docs and the maintainer statuses so they match the local builds. Done in this pass. The in-development banner stays.
2. Run the held manual checks in the local list `maintainer/temp/check.md`, together, on the current Chrome and Firefox builds.
3. Fix anything those checks find, then rebuild Chrome and Firefox.
4. Commit the local work when asked. Push only when asked.
5. Run the release checklist after the manual checks pass. Keep the in-development banner until that release step.
6. Cut `fork-1.45.0-r35` only after the checklist and an explicit release request. Publish zips with provenance through a draft release that needs approval.
7. Leave these until their own step: signed Firefox distribution, the offline status-signing key, and the user-side repository settings.

A new release is not next. The current builds are `fork-dev`, the manual checks are still open, and the work is uncommitted.

## Held manual checks

These stay with the user and wait until the finished builds are ready. Run them together, not slice by slice.

- Offline revocation for a non-current account, the current account, and sign out all, then `scripts/revocation.sh`.
- Recent sign-outs notice, Clear, and the tracking toggle.
- Masked parked emails, reveal on click, and the lock badge.
- Account header opens the switch list, and one saved account shows Manage accounts.
- Settings switch progress instead of a blank lock flash.
- A switch does not open a welcome or "Thank you for installing" tab, including when a Proton account tab is already open.
- Adding an account does not leave an onboarding tab, and the login tab closes after success.
- Add-account loading delay: note how long the login tab stays on "Loading...", and the worker log line `add-account fork finished in`.
- Sign-in does not leave extra tabs that the user did not open.
- Firefox temporary add-on smoke test.
- Idle parked account still resumes after sitting unused.
- Lock-screen switch on the popup, the expanded popup, and settings.
- An inactive session leaves the saved list, and another saved account can be chosen when one remains.
- Live token rotation keeps the active account signed in, and a refresh of one account does not sign the other out.
- Development builds still show Copy token. A release-tagged build does not.
- Clipboard auto-clear stays with the account that chose it, including after a switch.
- A new account starts with clipboard auto-clear unset, and the first copy can ask.
- Autofill, theme, and the pause list stay the same after a switch.
- The Security tab names the active account. Other accounts are read-only until Switch to edit.
- The other-accounts list stays available while the active account is locked.
- Adding a second account shows the lock prompt once. Not now leaves the account unlocked.
- The first popup asks whether to check for updates, with neither Yes nor No preselected. Security notices still appear when update checks stay off.
- Two-account lock check: record each account's lock mode, switch between them, and confirm an account with a lock opens locked while an account with no lock opens directly.

## Still later

- Release `fork-1.45.0-r35` stays blocked on the manual checks and an explicit release request.
- Firefox signed distribution stays later. The extension ID stays Proton's for now.
- Publishing zips with provenance waits for an actual draft release.
- Signing `fork-status.json` waits for an offline key. Until then, an unsigned file does not raise high or critical severity.
- Protecting `main` and `fork-*` tags, and enabling Dependabot security updates, stays a user-side repository step.
- The one-time release checklist stays after the manual checks.
