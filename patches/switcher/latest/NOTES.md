---
tag: proton-pass@1.46.0
title: Proton Pass 1.46.0 multi-account fork
---

This set adds the multi-account switcher on top of upstream Proton Pass 1.46.0. The upstream commit stays the pin recorded in the catalog. Patches in this directory are the source of truth. `up/` is a generated checkout. Chrome opens the settings page in a tab.

The built extension keeps one saved session per account. A lock screen shows that account's name and email, and unlock uses that account's own PIN or password. Other saved accounts stay hidden until Switch account. The chooser can switch, add an account, or sign out. Pending revocation rows stay on Settings → Accounts until Proton confirms the revoke or a manual revoke succeeds.

Ordinary update checks are on by default and can be turned off on the Releases tab. The security status check stays on for a release build. Stable tags are `fork-<upstream>`; development tags are `fork-<upstream>-rN`. The tag baked into a build is the value in `config/release.conf`.

## Patches

- 00: point `@protontech` at public npm at install time
- 01: saved-account registry and pending revokes
- 02: worker add, switch, sign-out, and revoke retry
- 03: switcher messages, limited to extension pages
- 04: popup switcher, settings Accounts tab, and switch overlay
- 05: baked release tag, status file validation, and release notices
- 06: build date from `SOURCE_DATE_EPOCH`
- 07: revocation recording, retries, failed rows, and pending settings rows
- 08: per-account clipboard auto-clear and a one-time lock prompt
- 09: lock badge, header switch list, and settings switch progress
- 10: security severity, banners, and required update
- 11: saved token refresh and lock-screen account switch
- 12: skip onboarding during switch or add, close the finished login tab, and keep Copy token in development builds
- 13: compact toolbar popup, larger-window layout, parked-session resume, settings unlock and chooser layout, ordinary update-check controls, Copy token registry hydrate and clipboard fallback, local release times, and other-account lock labels
