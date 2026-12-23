# Changelog

## fork-1.46.0 - 2026-12-23

Upstream: 1.46.0 (f3dd084) | Extension changed: yes | Tests: 17 files / 347 | Seams: see `patches/switcher/proton-pass@1.46.0/seams.list`

Stable release for the 1.46.0 pin. The multi-account switcher is unchanged in behaviour. Upstream renamed the Rust worker bridge, added Pass Lite, and opened Chrome settings in a tab. Builds now require Node 26.15.0. The owner loaded the Chrome/Edge and Firefox builds; multi-account switching works, including resume of an already signed-in account. Draft GitHub Release zips come from the tag workflow; the owner publishes after checking artifacts.

### Security

- Saved sessions still reuse upstream's encrypted envelope. No patch decrypts or re-encrypts a session.
- Fork switcher messages stay limited to extension pages. Upstream `AUTH_LITE_FORK` stays registered and origin-checked.
- Lock mode and auto-lock stay inside each account session. The leftover auto-lock alarm check is unchanged.

### Added / Changed / Fixed

- Pin moves from Proton Pass 1.45.0 to 1.46.0.
- Switcher UI follows the renamed `createRustWorkerProxy` bridge and keeps upstream Pass Lite context fields.
- Chrome settings open in a tab. The larger-window settings layout already covers that size.
- CI and local scripts require Node 26.15.0, matching upstream `engines.node`.

### Docs

- Current-pin docs, catalog, and frozen patches name `proton-pass@1.46.0`.

### Not verified

- Safari.
- Offline signing of `fork-status.json` (unsigned status stays informational for high/critical).
- Signed Firefox `.xpi` / store listings (blocked while the build keeps Proton's extension id; see distribution notes).

## fork-1.45.0 - 2026-12-18

Upstream: 1.45.0 (dff435a) | Extension changed: yes | Tests: 16 files / 345 | Seams: see `patches/switcher/proton-pass@1.45.0/seams.list`

Stable release for the 1.45.0 pin. Reclaims the `fork-1.45.0` tag from an earlier Dec 2026 snapshot so the bare stable name matches the current ship cut (same content as `fork-1.45.0-r36`). Manual browser checks for Chrome and Firefox are done. Draft GitHub Release zips come from the tag workflow; the owner publishes after checking artifacts.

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

## fork-1.45.0-r36 - 2026-12-18

Upstream: 1.45.0 (dff435a) | Extension changed: yes | Tests: 16 files / 345 | Seams: see `patches/switcher/proton-pass@1.45.0/seams.list`

Ship cut that landed immediately before the stable `fork-1.45.0` reclaim. Same extension output as the stable tag above.

### Security

- Same as `fork-1.45.0`.

### Added / Changed / Fixed

- Same as `fork-1.45.0`.

### Docs

- Same as `fork-1.45.0`.

### Not verified

- Same as `fork-1.45.0`.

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
