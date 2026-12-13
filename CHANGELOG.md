# Changelog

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
