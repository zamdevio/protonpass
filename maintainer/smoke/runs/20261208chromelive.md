# Chrome live test (2026-12-08)

> **Skim:** Single-account observations and the two-account switch test, run by the user in Chrome.

**Source:** relocated verbatim from the former root `PLAN.md` ("Live browser test" and "Two-account switch test results") on 2026-12-08; nothing was reworded.

## Live browser test (2026-12-08, Chrome, real Proton Free account)

Observed (reported by the user's test run, not re-run by the scan):

- Sign-in works; no console errors; no tokens in logs.
- Switching is reachable at Settings -> Accounts. The popup account header is plain
  text. With one account the popup menu offers only "Add account"; the "Switch
  account" submenu renders only when another saved account exists (patch 04) and
  was confirmed in the two-account test (B-6).
- Accounts row: display name and full email, buttons Copy token / Account settings /
  sign-out icon. No email masking, no lock-state indicator (B-5).
- Copy token is one click with no confirm or reauth; clipboard clearing default is
  "Never" (B-1, B-8).
- After sign-in "Unlock with" is None (upstream default). The vault is readable
  without a lock; auto-lock (10 min) applies only when a lock exists (B-2).
- Releases tab: update and security check disabled by default; "Check now" works
  (B-3).
- Sign-in leaves two extra onboarding tabs open (B-7). The two-account test below saw
  more of this: the add flow and a plain switch each opened one.
- "Add account" sits next to a red "Sign out all". Code review: "Sign out all" needs a
  second click on the same button (label changes to "Confirm sign out of all accounts"),
  with no timeout or account count; the per-account sign-out icon acts on one click
  (B-4).

### Two-account switch test results

Run by the user on 2026-12-08 in Chrome: account A (the signed-in Free account) and
account B (`zamdevio@proton.me`). Both accounts show the display name "Abdisamed Mohamed".

| Check | Result |
| --- | --- |
| Add account B (`account.proton.me/authorize?...independent=1`) | Works. The login tab sat on "Loading..." for about 1 minute first (cause not attributed: Proton page or worker). No 2FA. The extension then opened the onboarding new-account page (upstream `auth-ext` redirect). (B-12) |
| Popup with two accounts | Menu gains a "Switch account" submenu. The header is still plain text. (B-6) |
| Accounts tab with two accounts | Rows show Switch / (current); Copy token and the sign-out icon on both rows. Both rows have the same display name, so only the email tells them apart. (B-11) |
| Switch A <-> B, 4 times | Worked every time; no prompt or PIN (Unlock = None). Each switch took 5-12 s with "Decrypting your data". Open settings pages flash a blank lock page, then reload. Item lists were correct. One switch opened an extra "Thank you for installing" onboarding tab. (B-9, B-10, B-7) |
| Extension reload | Both accounts persisted; A stayed current; switching to B and back worked without re-login. Reload while B is current was not tested. |
| Registry write loss (C-1) | Did not reproduce in this flow. The unit repro stands (`put(A);put(B)` keeps only B). The live flow serializes the writes. The worker-level test (`auth.switch.spec.ts`) loses the rotated tokens when a persist races a refresh, so C-1 is High. |
| Service worker console | No errors or warnings; no token-like values seen (coverage partial). |
| Sign out B (per-row icon) | One click, no confirmation; B removed at once; A stayed usable. (B-4) |
| Not tested | Copy token, Sign out all, two non-empty vaults, per-account autofill, reload while B is current, revoke checks with the API. |

---

**Related:**
- [`../../shipped/issuemap.md`](../../shipped/issuemap.md)
- [`../README.md`](../README.md)
