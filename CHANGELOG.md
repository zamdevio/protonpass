# Changelog

## fork-1.45.0-r36 - 2026-12-18

Upstream: 1.45.0 (dff435a) | Extension changed: yes | Tests: 16 files / 345 | Seams: see `patches/switcher/proton-pass@1.45.0/seams.list`

Current ship cut for the 1.45.0 pin. The bare tag `fork-1.45.0` already points at an older Dec 2026 commit and is never moved, so this release uses the next development tag. Manual browser checks for the current Chrome and Firefox builds are done. Draft GitHub Release zips are produced by the tag workflow; the owner publishes after checking artifacts.

### Security

- Clipboard auto-clear is stored per account. A new account starts with clipboard auto-clear unset.
- Lock mode and auto-lock stay inside each account session. Autofill, theme, and the pause list stay shared.
- A lock prompt appears once when a second account is saved. Dismissing it leaves that account unlocked.
- Ordinary update notices are on by default and can be turned off in Settings → Releases. Security notices stay independent of that toggle.
- High and critical `fork-status.json` flags can gate the UI; unsigned status does not raise high or critical severity.

### Added / Changed / Fixed

- Multi-account add, switch, per-account sign-out, and sign out all.
- Parked token sessions refresh; inactive sessions leave the list; lock-screen switching works in popup and settings.
- Pending and failed revocation rows with retry limits; offline sign-out queues a revoke.
- Compact toolbar popup sizing, larger-window layout, settings unlock column, and sign-out dialogs for Sign out all / pending revoke explainers.
- Copy token stays in development builds only; Accounts tab can request clipboard access when needed.
- Releases tab shows times in the local timezone.
- Tag-triggered draft Chrome and Firefox zips with `INSTALL.md`, checksums, build info, and provenance.

### Docs

- Capabilities and install docs match checks-done status.
- Distribution constraints (same Proton extension id for add-account handoff) are recorded in `maintainer/phases/distribution.md`.

### Not verified

- Safari.
- Offline signing of `fork-status.json` (unsigned status stays informational for high/critical).
- Signed Firefox `.xpi` / store listings (blocked while the build keeps Proton’s extension id; see distribution notes).

## fork-1.45.0-r35 - 2026-12-14

Upstream: 1.45.0 (dff435a) | Extension changed: yes | Tests: 15 files / 330 | Seams: see `patches/switcher/seams.list`

This pre-release is not the final release. Manual checks in `check.md` are still open. The release checklist stays for after those checks and any remaining fixes.

### Security

- Clipboard auto-clear is stored per account. A new account starts with clipboard auto-clear unset.
- Lock mode and auto-lock stay inside each account session. Autofill, theme, and the pause list stay shared.
- A lock prompt appears once when a second account is saved. Dismissing it leaves that account unlocked.
- Update checks stay off until the one-time GitHub update question is answered. Security notices stay independent of that choice.

### Added / Changed / Fixed

- The Security tab names the active account. Other accounts stay read-only until Switch to edit, and that list stays available while the active account is locked.
- Account switching keeps parked sessions, lock-screen switching, inactive-session removal, and token rotation.
- Copy token is available only in a development build.

### Docs

- Manual checks are listed in `check.md`.

### Not verified

- The manual checks in `check.md`.
- Safari.
- Offline signing of `fork-status.json`. Unsigned status does not raise a high or critical notice.
