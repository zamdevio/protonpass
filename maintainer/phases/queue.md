# Work queue

> **Skim:** Detailed work still ahead, and the one manual-check list held for the finished product. Current slots stay in [`../focus.md`](../focus.md).

**Status:** remaining unblocked account work is implemented locally. Manual browser checks wait for one pass on the finished Chrome and Firefox builds.
**Related:** [`sessionkeep.md`](./sessionkeep.md) · [`../focus.md`](../focus.md) · [`README.md`](./README.md)

## Order

1. Record the current inactive-session removal paths (SK-1).
2. Refresh parked token sessions with that account's own tokens (SK-2).
3. Remove an inactive session from the saved list and keep the other accounts (SK-3).
4. Add account switching to the popup lock screen (LS-1).
5. Add the same switcher to the expanded `popup.html` lock screen (LS-2).
6. Add the same switcher to the settings lock screen (LS-3).
7. Document the behaviour that landed (SK-4).
8. Skip onboarding navigation during a switch or add, and close the login tab after a successful add (DF-4).
9. Keep Copy token in `fork-dev` builds only (DC-1).
10. Log add-account fork duration so the later check can name the delay (DF-5).
11. Rebuild Chrome and Firefox.
12. Return one manual-check list for the finished product.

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
- Tooling recovery drill.
- Idle parked account still resumes after sitting unused.
- Lock-screen switch on the popup, the expanded popup, and settings.
- An inactive session leaves the saved list, and another saved account can be chosen when one remains.
- Live token rotation keeps the active account signed in, and a refresh of one account does not sign the other out.
- Development builds still show Copy token. A release-tagged build does not.

## Still later

- Per-account security stays unimplemented while the draft is unapproved. Patch number `08-account-security.patch` stays reserved.
- DF-10 stays open while Q2 and Q3 are open.
- Release `fork-1.45.0-r35` stays blocked on Q2, Q3, Q12 and the user's green light.
- Firefox signed distribution stays blocked on D-1 and Q10.
- TL-6 stays open for discussion.
- The one-time release checklist stays last.
- Open questions Q1 to Q3 and Q5 to Q13 stay blocked.
