# Work queue

> **Skim:** Detailed work still ahead, in the order to do it. Current slots stay in [`../focus.md`](../focus.md). Manual browser checks are on hold until the session and lock-screen work is built.

**Status:** ready. The local revocation, decision-free, release-status, tooling and patch-apply work is the current base.
**Related:** [`sessionkeep.md`](./sessionkeep.md) · [`../focus.md`](../focus.md) · [`README.md`](./README.md)

## Order

1. Record the current inactive-session removal paths (SK-1).
2. Refresh parked token sessions with that account's own tokens (SK-2).
3. Remove an inactive session from the saved list and keep the other accounts (SK-3).
4. Add account switching to the popup lock screen (LS-1).
5. Add the same switcher to the expanded `popup.html` lock screen (LS-2).
6. Add the same switcher to the settings lock screen (LS-3).
7. Document the behaviour that landed (SK-4).
8. Rebuild Chrome and Firefox (SK-5).
9. Return the manual browser checks to the user.

## Held manual checks

These stay with the user and wait until SK-5 has fresh builds.

- Offline revocation for a non-current account, the current account, and sign out all, then `scripts/revocation.sh`.
- Recent sign-outs notice, Clear, and the tracking toggle.
- Masked parked emails, reveal on click, and the lock badge.
- Account header opens the switch list.
- Settings switch progress instead of a blank lock flash.
- Extra onboarding tabs, and the add-account loading delay.
- Firefox temporary add-on smoke test.
- Tooling recovery drill.
- Idle parked account still resumes after sitting unused.
- Lock-screen switch on the popup, the expanded popup, and settings.
- An inactive session leaves the saved list, and another saved account can be chosen when one remains.
- Live token rotation keeps the active account signed in, and a refresh of one account does not sign the other out.

## Still later

- Per-account security stays unimplemented while the draft is unapproved. Patch number `08-account-security.patch` stays reserved.
- DF-4 and DF-5 stay open until the manual attribution check.
- DF-10 stays open while Q2 and Q3 are open.
- Release `fork-1.45.0-r35` stays blocked on Q2, Q3, Q12 and the user's green light.
- Firefox signed distribution stays blocked on D-1 and Q10.
- TL-6 stays open for discussion.
- The one-time release checklist stays last.
