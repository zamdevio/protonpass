# Upstream version bump

> **Skim:** How a new Proton Pass release becomes a new pin, end to end, and the permanent checklist every new upstream version goes through: whole-set checks (encryption, lock adapters, manifest, CSP and permissions, token handling, session revocation) and one entry per patch file. A new patch adds its entry here.

## Purpose

Keep every version bump repeatable and complete. The fork patches are anchored to one pinned upstream commit, so a new upstream tag means the patches must be re-validated against it before `PROTON_MAX_REF` moves. This page is both the map of the process and the checklist that stops an important security or behaviour effect from being missed.

## Status

- **Lifecycle:** `stable`, permanent. It is never closed and has no end date; it grows whenever a patch is added or changed.
- **Last reviewed (date / commit):** 2026-12-23, against upstream `proton-pass@1.46.0` (`f3dd084`), patches `00` to `13`.

## Scope

- **In scope:** the drift issue, reading the upstream change, seams, the patcher run, the catalog, the pin, release identity, and the per-patch and whole-set checklists.
- **Out of scope:** the drift workflow internals (see [`ci.md`](./ci.md#upstream-drift-watcher)), the release and tag process ([`releases.md`](./releases.md)), the one-time first-release checks ([`../phases/checklist.md`](../phases/checklist.md)).

## Primary artifacts

- **Pin:** [`config/fork.conf`](../../config/fork.conf) (`PROTON_MAX_REF`). **Release identity:** [`config/release.conf`](../../config/release.conf) (`FORK_RELEASE_TAG`).
- **Patches and anchors:** [`patches/switcher/latest/`](../../patches/switcher/latest) (`00` to `13`, `seams.list`, `NOTES.md`).
- **Catalog:** `patches/catalog/<tag>.json` (upstream SHA, patch hashes, patched files and their hashes, targets).
- **Scripts:** `scripts/upstream.sh`, `scripts/seams.sh`, `scripts/patcher.sh`, `scripts/smoke.sh`; described in [`../../docs/scripts.md`](../../docs/scripts.md).
- **Workflow:** [`.github/workflows/upstream-drift.yml`](../../.github/workflows/upstream-drift.yml) and [`scripts/drift.sh`](../../scripts/drift.sh).

## How a version bump works

1. **The drift issue arrives.** The `upstream-drift` workflow runs `scripts/drift.sh`, which opens one GitHub issue per newer `proton-pass@X.Y.Z` tag, assigned to the owner, and reminds at most every 84 hours until the pin catches up. The issue closes itself when `PROTON_MAX_REF` reaches that version. Triggers, issue lifecycle, throttling and tests are described once, in [`ci.md`](./ci.md#upstream-drift-watcher); they are not repeated here.
2. **Confirm the tag.** `scripts/upstream.sh [--newest]` lists the tags newer than the pin (read-only; exit 1 when the list cannot be fetched). `drift.sh` uses it, and you can run it by hand.
3. **Read the upstream change** for the areas the patches touch (see the checklist, section "Read the upstream change").
4. **Check the seams.** `scripts/patcher.sh run <new tag> --force` clones the new tag, runs `apply.sh` (`git apply --3way`) and `seams.sh`. A patch that no longer applies or an anchor in `seams.list` that no longer matches fails loudly. A new tag newer than the pin needs `PROTON_ALLOW_UNTESTED=1` until its catalog entry exists.
5. **Fix the patches** under `patches/switcher/latest/`, never in `up/`. Re-run until `run` is green: seams, unit tests, build and the manifest assertions in `smoke.sh`.
6. **Walk the checklist below** for every patch and every whole-set item. This is the step that catches behaviour a green build does not.
7. **Freeze and write the catalog entry.** Before editing any patch under `patches/switcher/latest/` for the new tag, copy the current working set to a frozen per-ref directory: `cp -a patches/switcher/latest patches/switcher/<old-tag>` (skip if it already exists). Then add `patches/catalog/<new tag>.json` only after `run` is green: the new upstream SHA, every patch hash (resolved from `patches/switcher/<new-tag>/` if present, else `latest/`), the patched files with their hashes and the supported targets. A patch edit without a catalog update is rejected, and `scripts/patcher.sh verify <tag>` must pass. See `maintainer/shipped/productpass.md`.
8. **Bump the pin.** Set `PROTON_MAX_REF` in `config/fork.conf` to the new tag and update every place that names the old version (CI, docs, `AGENT.md`, `README.md`).
9. **Release identity.** Set `FORK_RELEASE_TAG` in `config/release.conf` to `fork-<new upstream version>-rN` in the release commit only; every other commit stays `fork-dev`. Tag and release only when the user asks ([`releases.md`](./releases.md), [`../agents/git.md`](../agents/git.md)).

## Checklist for every new upstream version

Copy this section into the working notes of the version bump and tick it item by item. Every item is answered with evidence (a diff line, a test name, a command result), not with "looks fine".

### Read the upstream change

- [ ] Read the release notes of every tag between the old pin and the new one, security fixes first.
- [ ] Diff old pin to new tag for each file a patch changes: the paths in [`seams.list`](../../patches/switcher/latest/seams.list) and the file lists below.
- [ ] Diff the areas the patches lean on without changing them: `packages/pass/lib/auth/` (`session.ts`, `service.ts`, `lock/`), `packages/pass/lib/api/`, `applications/pass-extension/src/app/worker/` (storage, channel, auth service), the extension manifest templates and the webpack config.
- [ ] Note any upstream change to `ForkType`, `consumeFork`, `resumeSession`, `logout`, `onLogoutFailure`, `onLogoutComplete`, `onSessionPersist` or `onForkConsumeStart`; the fork wraps all of them.
- [ ] Note whether upstream finished or removed the multi-session code the fork builds on (the unused switch service and session list context). If it did, stop and decide with the user before patching on top.

### Seams

- [ ] `scripts/seams.sh` is green. For every anchor that moved or vanished, find the new location, then update `seams.list` (anchors are semantic `grep -E` strings, never line numbers).
- [ ] No anchor was loosened just to pass. A weaker anchor that matches unrelated code is treated as a failure.
- [ ] `scripts/apply.sh --check` is clean without conflict markers; a patch that applied only through the 3-way merge is re-read by eye.

### Whole-set checks (every version)

**Encryption**

- [ ] Saved entries in `switch:sessions` are still byte-for-byte the `EncryptedAuthSession` objects upstream persists in `ps`. Nothing in the fork decrypts, re-encrypts or re-derives a key.
- [ ] `encryptPersistedSessionWithKey`, `sessionBlobCryptoHelper` and `digestSession` are unchanged by any patch; compare their upstream diff for new fields. A new secret field must live inside the encrypted blob, not on the outer object the registry copies and patches.
- [ ] The registry `patch` operation (token refresh) still rewrites only token fields and leaves the encrypted blob untouched.

**Lock adapters**

- [ ] No patch modifies a lock adapter (`packages/pass/lib/auth/lock/`). New or changed lock modes, adapters or `LockMode` values are read in the upstream diff and tested with a parked account.
- [ ] A resumed account still comes back locked: the `forceLock` flag, `resumeSession` options, `clientLocked`, `authStore.getLocked()` and the resume-lock call on the API client behave as before.
- [ ] A worker restart between parking one account and resuming another cannot resume the target unlocked (the `forceLock` marker is written before `ps` points at the target).
- [ ] Each saved account keeps its own lock. A switch uses the target account's lock, and the active account's lock is the one in force.

**Manifest, CSP and permissions**

- [ ] No patch touches a manifest, the CSP, `permissions`, `host_permissions` or `externally_connectable` (no patch file path is a manifest file). Release identity is applied by the packaging overlay, never by patched source.
- [ ] Diff the old and new upstream manifest templates and the built `manifest.json` for every target: permissions, host permissions, CSP, `externally_connectable`, content scripts, web accessible resources. Record each change and its effect on the fork.
- [ ] The fork's own network calls (patch `05`, GitHub API reads) still work under the upstream CSP and host permissions without any manifest change. If upstream tightens them, the check shows its error in the Releases tab and the change is reviewed; permissions are never widened to make a patch work.
- [ ] The `smoke.sh` manifest assertions pass (name, version, manifest version 3, key for Chrome, background entry per target) and the built version equals the catalog `manifestVersion`.

**Token handling**

- [ ] Access and refresh tokens are stored only in extension `storage.local`, in the same plaintext-in-storage shape as upstream's `ps`; no new storage location, no log line, no message payload, no URL carries a token.
- [ ] Refresh-token rotation still keeps the registry current: the active account is copied into the registry before it is parked, and a refresh of a saved account patches the registry entry, so a stale refresh token is never kept.
- [ ] The skip-refresh flags (`skipRefreshSetSessionForUID` and the per-UID set) are still cleared on a failed refresh and on every path that ends an operation.
- [ ] `scripts/revocation.sh` and any new script still never print or save a token.

**Session revocation**

- [ ] Every sign-out path (current account, another account, sign out all) still revokes the server session with upstream `logout` or the account's own stored tokens (`sideEffects: false` for other accounts).
- [ ] A revoke that fails stays queued and is retried at worker start and when the connection returns; the 7-day drop and its notice still apply. If upstream wires `onLogoutFailure`, reconcile it with the fork queue instead of running two retry mechanisms.
- [ ] A saved account whose server session was revoked elsewhere is removed with a notice on resume, never retried forever.
- [ ] Sign out all clears the registry and then runs the full upstream logout; a signed-out account is removed from the registry before its revoke is sent.

**Messages and storage**

- [ ] The four fork message types (`AUTH_ACCOUNT_ADD`, `AUTH_ACCOUNT_SWITCH`, `AUTH_ACCOUNT_LOGOUT`, `AUTH_SESSIONS`) stay in `FORK_SWITCHER_MESSAGES`, are rejected from content scripts and web pages, and stay covered by the origin check; compare upstream's `channel.ts` and `strictOriginCheck`.
- [ ] A fork while authenticated is still rejected with upstream's `CONFLICT`, except the one-shot, flow-bound Add-account fork (state, tab id, five-minute expiry, cleared before consumption).
- [ ] Storage keys `switch:sessions`, `switch:sessions:corrupt`, `switch:progress`, `switch:add-intent` and `forceLock` do not collide with new upstream keys, and upstream's logout storage clear still keeps `switch:sessions` and `switch:add-intent`.

**Build and supply chain**

- [ ] New or changed dependencies in the lockfile and `package.json` files that patch `01` edits are reviewed; the install-time registry patch (`00`) still applies and `.npmrc` is restored.
- [ ] `build-info.json`, `checksums.sha256` and the `SOURCE_DATE_EPOCH` build date stay reproducible; run the build twice and compare.

### Per-patch entries

One entry per file in `patches/switcher/latest/`. Answer every bullet for each patch on every new version.

#### `00-install-registry.patch`

- **Changes:** `.npmrc` only; points `@protontech` packages at the public npm registry. Install-time only; `install.sh` applies it and restores `.npmrc` afterwards.
- **Security and behaviour:** the registry must never be a private or third-party host. It does not ship in the build.
- [ ] `.npmrc` upstream is unchanged or the patch is rebased; the restored `.npmrc` matches upstream afterwards.
- [ ] Every `@protontech` package resolves from the public registry for the new lockfile; any package that cannot is reported, not substituted.

#### `01-multi-sessions-store.patch`

- **Changes:** `packages/pass/lib/auth/multiSessions.ts` (registry keyed by `UserID`, serialized write queue, pending revokes, corruption quarantine), `accountLabel.ts`, their specs, the `package.json` export `./lib/auth/multiSessions` and the `switch:sessions` entries in `types/worker/state.ts`.
- **Security and behaviour:** this is where session secrets live. It owns encryption-envelope reuse, plaintext token exposure in storage, stale-write protection and revoke queue state.
- [ ] `EncryptedAuthSession` shape and `session.ts` helpers are unchanged, or every new field is handled as the encryption checklist requires.
- [ ] One entry per `UserID`; duplicates collapse to the most recently used on `hydrate()`.
- [ ] Writes stay serialized; a `put` that started before a `remove` or `clear` of the same account is discarded.
- [ ] An unreadable `switch:sessions` value is moved to `switch:sessions:corrupt`, never overwritten, with a one-time notice.
- [ ] Pending-revoke queue API (`queueRevoke`, `pendingRevokes`, `dropRevoke`) and the unit tests in `multiSessions.spec.ts` pass; the anchors `MULTI_SESSIONS_KEY`, `MULTI_SESSIONS_CORRUPT_KEY` and `let queue: Promise<void>` still match.
- [ ] The new `package.json` export does not widen what other packages can import beyond the fork.

#### `02-switch-service.patch`

- **Changes:** `applications/pass-extension/src/app/worker/services/auth/auth.service.ts` (park, resume, switch, add account, sign out current and others, sign out all, revoke retry, switch progress, one-shot add intent), its two specs, and `src/lib/auth/multi-sessions.ts`.
- **Security and behaviour:** the largest patch and the highest risk. It wraps upstream login, logout, resume and fork consumption, so any change to those upstream flows lands here first.
- [ ] Park copies `ps` into the registry before local sign-out; teardown reuses upstream `onLogoutComplete`; `booted` is reset so the next login boots a fresh vault.
- [ ] Resume succeeds only when the auth store ends with the target `UserID` and the client is not in an error state; a failed switch resumes the previous account, never leaving the extension half-switched.
- [ ] Locked resumes stay locked (`forceLock`, `clientLocked`, `authStore.getLocked()`); a fork login that ends locked does not boot past the lock screen.
- [ ] The Add-account intent is one-shot with a five-minute expiry, bound to fork state and tab id, cleared on success, reauth, failure and tab close; any other fork gets `CONFLICT`.
- [ ] All account operations stay on one serialized queue; the `accountEpoch` guard still discards stale writes after a sign-out.
- [ ] Sign-out paths revoke and retry as in the session revocation checklist; `retryPendingRevokes` runs at start and on reconnect.
- [ ] `switch:progress` is written during a switch, expires after 60 seconds and is cleared when the switch ends.
- [ ] Anchors `parkActiveAccount`, `resumeAccount`, `addTabListener`, `invalidUserID`, `revokeStoredSessions`, `retryPendingRevokes`, `accountEpoch` and the specs `auth.service.spec.ts`, `auth.switch.spec.ts` pass.

#### `03-switch-messages.patch`

- **Changes:** `src/types/messages.ts` (the four fork message types in `FORK_SWITCHER_MESSAGES`) and `src/app/worker/channel.ts` (registration and origin restriction), plus `channel.fork.spec.ts`.
- **Security and behaviour:** the only new message surface. It must stay reachable from extension pages only.
- [ ] Each fork message is rejected from a content script or web page origin (`channel.fork.spec.ts`: "from a content script on a web page is unauthorized").
- [ ] `strictOriginCheck` still lists the fork messages and upstream did not move the check; `externally_connectable` is unchanged.
- [ ] Message payloads stay minimal: `AUTH_ACCOUNT_SWITCH` carries a `userID`, `AUTH_ACCOUNT_LOGOUT` carries `all` or a `userID`, and no message carries a token or session blob.

#### `04-switch-ui.patch`

- **Changes:** `PassCoreContext.ts`, `SessionsProvider.tsx`, `ExtensionCore.tsx`, `ExtensionClient.tsx`, `SwitchProgressOverlay.tsx`, `useExtensionClientInit.ts`, `MenuDropdown.tsx`, `MenuUserPanel.tsx`, `SettingsTabs.tsx`, `Views/Accounts.tsx` and `src/tests/fork-accounts.spec.tsx`.
- **Security and behaviour:** popup switcher, Accounts tab, switch overlay, live account list. Clients only send a message and render; they never hold another account's session.
- [ ] Upstream's `Account` submenu, `Sign out` and the external account link keep their stock behaviour except where the fork documents a difference; `Sign out` goes through `AUTH_ACCOUNT_LOGOUT`.
- [ ] Per-account sign-out asks for confirmation naming the account; `Sign out all` uses the same confirmation dialog.
- [ ] After a switch the client re-runs the init handshake (`useExtensionClientInit`) and the settings page does not stay on the lock screen; the unlock provider wiring is intact.
- [ ] The account list re-reads on mount, on `switch:sessions` storage changes and on auth-store changes.
- [ ] `canSwitchAccounts` is on for `chrome` and `firefox` only; Safari keeps the stock UI.
- [ ] Anchors `useAllSessions`, `signOutAccount?`, `Add account`, `AccountSwitcher`, `Sign out all`, `ConfirmationPrompt`, `<SwitchProgressOverlay />` match, and `fork-accounts.spec.tsx` passes.

#### `05-release-notice.patch`

- **Changes:** `forkReleases.ts` (+ spec), `Views/Releases.tsx`, `ReleaseNotice.tsx`, `Views/Sidebar.tsx`, `tools/env.ts`, `webpack.config.ts`, `packages/pass/globals.d.ts` and `packages/pass/lib/auth/switch.ts`.
- **Security and behaviour:** the only patch with network access of its own (read-only GitHub API calls for the fork status file, upstream tags and fork releases) and the only one that edits build defines.
- [ ] `parseForkStatus` still rejects the whole file on an unknown key, a wrong type, oversize text, an invalid tag or a link that is not `https` and under the fork or upstream URL prefixes; a status stored by an older build is re-validated on read.
- [ ] The baked `FORK_RELEASE_TAG` (`DEV_RELEASE_TAG` is `fork-dev`) comes only from `config/release.conf`; the webpack and `env.ts` defines still work with the new upstream webpack config.
- [ ] The three fetches (fork status file, upstream `proton-pass@` tags, fork releases) go to `api.github.com` only, send only an `Accept` header and no credential or session data, run only when the check is enabled or forced from the Releases tab (at most once a day), and never throw: a failure is stored and shown in the Releases tab. They work under the upstream CSP and host permissions without a manifest change (see the manifest checklist).
- [ ] A development build shows no update or security notice; a release at or below `security.blockAtOrBelow` shows the security notice.
- [ ] The upstream tag lookup still filters `proton-pass@X.Y.Z` tags only and compares versions numerically; the "newer upstream" notice logic is correct for the new version.
- [ ] Anchors `parseForkStatus`, `DEV_RELEASE_TAG` and `forkReleases.spec.ts` pass; `fork-status.json` at the repo root still validates against the parser.

#### `09-decision-free.patch`

- **Changes:** `accountLabel.ts` (+ spec), `multiSessions.ts`, `switch.ts`, `Accounts.tsx`, `SettingsTabs.tsx`, `SwitchProgressOverlay.tsx`, `MenuDropdown.tsx`, `MenuUser.tsx`, `MenuUserPanel.tsx`, `fork-accounts.spec.tsx` and `auth.switch.spec.ts`.
- **Security and behaviour:** lock state is shown from saved `lockMode`, the account header opens the switch list, and settings shows switch progress instead of the blank lock page. Patch 13 shows the full email. No new network calls.
- [ ] Two accounts with the same display name stay distinguishable by email.
- [ ] The header opens the account list, and a single saved account offers Manage accounts.
- [ ] During a switch, an unauthorized settings page shows `settings-switch-progress` instead of the blank lock page.
- [ ] Anchors `maskParkedEmail`, `Manage accounts` and `settings-switch-progress` pass.

#### `10-release-status.patch`

- **Changes:** `forkReleases.ts` (+ spec), `releaseStatus.spec.ts`, `ReleaseNotice.tsx`, `ReleaseGate.tsx`, `Main.tsx`, `SettingsTabs.tsx`, `Views/Releases.tsx`, `webpack.config.ts` and `globals.d.ts`.
- **Security and behaviour:** release builds fetch the live status file even when update checks are off. Severity decides the notice. High and critical flags hide vault contents. A bad signature or failed fetch keeps the last accepted flag.
- [ ] A version 1 flag without severity still parses as medium.
- [ ] An unknown severity rejects the whole file.
- [ ] Development builds make no security request and are not flagged.
- [ ] Anchors `checkForkSecurity`, `requiresUpdate` and `release-required-update` pass.

#### `07-revocation-stability.patch`

- **Changes:** `multiSessions.ts` (+ spec), `auth.service.ts`, `auth.alarms.ts`, `auth.switch.spec.ts`, `messages.ts`, `channel.fork.spec.ts`, `Accounts.tsx`, `SessionsProvider.tsx`, `ExtensionCore.tsx`, `switch.ts` and `fork-accounts.spec.tsx`.
- **Security and behaviour:** records every hard logout before revoke, retries queued revokes with backoff, keeps failed rows, limits manual revoke, and shows pending rows only in settings. Copy token stays limited to `fork-dev` and is answered by the worker.
- [ ] A hard logout records the active session by `UID` before `logout`, and a successful revoke drops that record.
- [ ] Automatic retries respect `nextAttemptAt`, and a record older than 7 days becomes `failed` instead of being dropped.
- [ ] `AUTH_REVOKE_RETRY` refuses a fourth manual attempt within 24 hours without an API call, and content-script origins stay unauthorized.
- [ ] `AUTH_SESSIONS` returns revocation rows without tokens. Pending rows are omitted from the popup switcher.
- [ ] Anchors `scheduleRevokeRetry`, `manualRevoke`, `REVOKE_RETRY_ALARM` and `AUTH_REVOKE_RETRY` pass.

#### `11-session-keep.patch`

- **Changes:** `auth.service.ts`, `auth.alarms.ts`, `auth.switch.spec.ts`, `auth.service.integration.spec.ts`, `Lobby.tsx`, `SettingsTabs.tsx` and `AccountSwitchList.tsx`.
- **Security and behaviour:** refreshes saved token sessions with that account's own tokens, removes only the account Proton reports inactive, and offers the other saved accounts on the popup, expanded popup, and settings lock screens behind `Switch account`. Cookie sessions are not refreshed this way. No tokens are logged.
- [ ] A parked token refresh writes rotated tokens only for that account.
- [ ] An inactive or unauthorized refresh removes only that account, and an offline failure leaves it in the list.
- [ ] The lock screens can switch to another saved account, and the target keeps its own lock.
- [ ] Anchors `keepSessionsAlive`, `SESSION_KEEP_ALARM` and `account-switch-list` pass.

#### `13-account-stability.patch`

- **Changes:** `popup.html`, `Popup.scss`, `Main.tsx`, `popup.ts` (+ spec), `AccountSwitchList.tsx`, `AccountSwitchPanel.tsx`, `Lobby.tsx`, `LobbyContent.tsx`, `SettingsTabs.tsx`, `Settings.scss`, `Accounts.tsx`, `AccountSecurity.tsx`, `Releases.tsx`, `ReleaseNotice.tsx`, `ReleaseGate.tsx`, `forkReleases.ts` (+ spec), `fork-accounts.spec.tsx`, `auth.service.ts`, `auth.switch.spec.ts`, `accountBusy.ts` and `spotlight.ts`. Applied after `08-account-security.patch`.
- **Security and behaviour:** a toolbar popup stays on the compact layout and sizes itself from the viewport. The larger-window tab fills the window and shows the desktop sidebar at the large breakpoint. The add-account intent is stored under `switch:add-intent` and is still one-shot, bound to fork state and tab id, with a five-minute expiry. A leftover fork during the short settle window closes that tab and does not consume a second login. A switch refreshes the target token session before resume. Cookie sessions stay outside that refresh. Settings uses the same lobby unlock as the popup, so a locked account asks for that account's PIN or password. The unlock form and the other-account list are not shown together. Copy token stays on `fork-dev` only. The settings page asks for the optional `clipboardWrite` permission when it is missing, then writes with the clipboard API and falls back to the page copy Proton already uses. Other accounts show the lock timeout with the same labels as the Security tab. The Releases tab shows check times in the browser's local timezone. One security banner spans the popup and settings. High and critical flags hide search, the item list, and the vault sidebar. Copy token hydrates the saved-account registry before reading a session, and asks for clipboard access on the Accounts tab when `clipboardWrite` is missing. No tokens are logged.
- [ ] A toolbar popup does not shrink below 600×430, and a tab wider than a Chromium action popup fills the window.
- [ ] A toolbar popup does not mount the desktop sidebar. The larger-window tab mounts it at the large breakpoint.
- [ ] An add-account fork after a worker restart is still treated as an add while the stored intent matches.
- [ ] A switch to a refreshable parked session stays on that account.
- [ ] A locked settings page shows that account's display name and full email with its PIN or password form, and the other accounts appear only after `Switch account`. The chooser shows each saved account's name and full email. The settings lobby uses a centered column that grows with the page.
- [ ] Copy token on a `fork-dev` build writes the token block to the clipboard, including after the worker has restarted and the registry is not yet hydrated. If `clipboardWrite` is missing, the Accounts tab asks for that access in the same dialog pattern as sign-out. A failed clipboard API write falls back to the page copy, and the button changes to Copied only after a write succeeds.
- [ ] The popup and settings show one security banner. A high or critical flag hides search, the item list, and the vault sidebar.
- [ ] Other accounts on the Security tab show a 600 second lock timeout as `10 minutes`.
- [ ] Anchors `resolvePopupLayout`, `switch:add-intent`, `isAccountSettling`, `shouldShowPopupSidebar`, `renderAccountGate` and `account-switch-panel` pass.

#### `08-account-security.patch`

- **Changes:** `multiSessions.ts` (+ spec), `switch.ts`, `state.ts`, `settings.ts`, `auth.service.ts`, worker auth specs, `Security.tsx`, `AccountSecurity.tsx`, `Accounts.tsx`, `forkReleases.ts` (+ spec), `ReleaseNotice.tsx` and `Releases.tsx`.
- **Security and behaviour:** clipboard auto-clear is stored per `UserID`. Lock mode and lock timeout stay inside each account session. Autofill, theme, and the pause list stay global and survive a switch while another account remains. A leftover auto-lock alarm cannot lock the current account. Ordinary update checks are on by default and can be turned off on the Releases tab. A second account shows a one-time prompt to set a lock, and the lock stays optional.
- [ ] Clipboard auto-clear written for one account does not change another account.
- [ ] A switch keeps global settings, and a new account starts with clipboard auto-clear unset.
- [ ] The Security tab edits the active account only, and other accounts offer Switch to edit.
- [ ] Anchors `MULTI_SESSIONS_SETTINGS_KEY`, `keepSettings`, `AccountSecurityHeader` and `release-consent` pass.

#### `12-account-ops.patch`

- **Changes:** `auth.service.ts`, `accountBusy.ts`, `spotlight.ts` and `Accounts.tsx`.
- **Security and behaviour:** onboarding navigation is skipped while a switch or add is running, a successful add closes that login tab, and Copy token renders only when the baked tag is `fork-dev`.
- [ ] A switch or add does not navigate a tab to `/onboarding.html#/welcome`.
- [ ] A successful add closes the login tab.
- [ ] A non-dev build does not render Copy token, and the worker refuses `AUTH_COPY_TOKEN`.
- [ ] Anchors `isAccountBusy` and `setAccountBusy` pass.

#### `06-reproducible-build.patch`

- **Changes:** `packages/pack/lib/config.ts` only; the baked build date is read from `SOURCE_DATE_EPOCH`.
- **Security and behaviour:** reproducibility only; no runtime behaviour change beyond the date string.
- [ ] The anchor `SOURCE_DATE_EPOCH` matches; upstream did not add another date source to the bundle.
- [ ] Two builds of the same commit on different machines produce identical `checksums.sha256`.

### When a run fails (recovery)

Contributor-only recovery; keep it out of `docs/*`. Full plan: [`../shipped/productpass.md`](../shipped/productpass.md).

- A stale `up/` (wrong ref or upstream SHA) is detected by `verify_catalog`. Replace it with consent: `scripts/setup.sh <tag> -y` or `scripts/patcher.sh run <tag> -y` (or `--force`). Non-interactive runs need `-y` or `--force`.
- Missing seams or anchors: `scripts/seams.sh` prints each missing file or anchor. Update the anchor in `patches/switcher/latest/seams.list` semantically, never by line number, then run `scripts/seams.sh` again.
- Missing files or source drift: compare the printed path with the catalog `files` list, restore with `scripts/revert.sh`, then `scripts/apply.sh`. Do not hand-merge generated output.
- `no test results detected`: confirm vitest ran and the log parser found counts, then re-run `scripts/smoke.sh`. If `up/` is incomplete, rebuild with `scripts/patcher.sh run proton-pass@1.46.0 --force`.
- Prefer a fresh clone over patching `up/` by hand: `scripts/revert.sh` restores tracked files to the pinned upstream state.
- Environment problems: `scripts/doctor.sh` reports git, Node 26.15.0+, pnpm and optional check tools.

### Verify and finish

- [ ] `scripts/patcher.sh run <new tag> --force --silent -t chrome` and `-t firefox` are green: seams, unit tests, build, manifest assertions.
- [ ] `scripts/patcher.sh verify <new tag>` passes against the new catalog entry (SHA, patch hashes, source hashes).
- [ ] `scripts/smoke.sh` is green on its own after the last patch edit; `scripts/drifttest.sh` passes if `drift.sh` changed.
- [ ] The built extension is loaded and tested by hand with two accounts: add, switch, lock and unlock after a switch, sign out another account offline then online, sign out the current account, sign out all. Record the run under [`../smoke/`](../smoke/README.md).
- [ ] `config/fork.conf` bumped, every old-version string replaced (`rg -n -uu "proton-pass@<old version>"` and the workflow file), `fork-status.json` and the docs that name the version updated.
- [ ] `config/release.conf` set only in the release commit; the release waits for the user's green light.
- [ ] The drift issue for this version closes after the pin bump; if it does not, read why before closing it by hand.

### Adding an entry for a new patch

A new patch `NN-name.patch` adds its entry under "Per-patch entries" in the same change that adds the patch. The entry has the same four parts:

1. **Changes:** every file the patch touches, in one line.
2. **Security and behaviour:** which of encryption, lock adapters, manifest and permissions, token handling, session revocation, messages and storage, or the build it can affect, in one or two lines.
3. **Checks:** one checkbox per invariant the patch relies on, each naming the upstream function, flag, key or test that proves it.
4. **Anchors and tests:** the `seams.list` anchors it adds and the specs that cover it.

Add any invariant that is new to the whole-set section too, and update the patch tables in [`../../docs/seams.md`](../../docs/seams.md), [`switcher.md`](./switcher.md) and `AGENT.md` in the same change. Changing an existing patch updates its entry.

## Cross-links

- Drift workflow and issue lifecycle: [`ci.md`](./ci.md#upstream-drift-watcher).
- Scripts: [`../../docs/scripts.md`](../../docs/scripts.md).
- Patch design and anchors: [`../../docs/seams.md`](../../docs/seams.md), [`switcher.md`](./switcher.md).
- Threats and controls: [`../../docs/threats.md`](../../docs/threats.md), [`../../docs/security.md`](../../docs/security.md).
- First-release checks: [`../phases/checklist.md`](../phases/checklist.md).
- Release and tag process: [`releases.md`](./releases.md).

## Change discipline

Update this page in the same change that adds or alters a patch, a script in the bump flow or the pin process. A version bump that skips an item records why.
