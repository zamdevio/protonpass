# Seams

Every change is a small patch in `patches/switcher/latest/`. `scripts/seams.sh` greps the semantic anchors in `patches/switcher/latest/seams.list` before any build, so a renamed anchor fails loudly.

## Patches

| Patch | Files | Purpose |
| --- | --- | --- |
| `00-install-registry.patch` | `.npmrc` | `@protontech` → public npm (install-time only) |
| `01-multi-sessions-store.patch` | `packages/pass/lib/auth/multiSessions.ts` (+ spec), `accountLabel.ts` (+ spec), `package.json` exports, `types/worker/state.ts` | Saved-account registry keyed by `UserID`, pending revokes, account labels |
| `02-switch-service.patch` | `.../worker/services/auth/auth.service.ts` (+ `auth.service.spec.ts`, `auth.switch.spec.ts`), `src/lib/auth/multi-sessions.ts` | Worker account operations: add, switch, sign out, revoke retry, switch progress |
| `03-switch-messages.patch` | `src/types/messages.ts`, `src/app/worker/channel.ts` (+ `channel.fork.spec.ts`) | `AUTH_ACCOUNT_ADD`, `AUTH_ACCOUNT_SWITCH`, `AUTH_ACCOUNT_LOGOUT`, `AUTH_SESSIONS`, restricted to extension pages |
| `04-switch-ui.patch` | `PassCoreContext.ts`, `SessionsProvider.tsx`, `ExtensionCore.tsx`, `ExtensionClient.tsx`, `SwitchProgressOverlay.tsx`, `useExtensionClientInit.ts`, `MenuDropdown.tsx`, `MenuUserPanel.tsx`, `SettingsTabs.tsx`, `Views/Accounts.tsx` (+ `src/tests/fork-accounts.spec.tsx`) | Popup buttons, settings Accounts tab, live account list, switch progress overlay |
| `05-release-notice.patch` | `forkReleases.ts` (+ spec), `Views/Releases.tsx`, `ReleaseNotice.tsx`, `Sidebar.tsx`, `tools/env.ts`, `webpack.config.ts`, `globals.d.ts`, `lib/auth/switch.ts` | Baked release tag, validated `fork-status.json`, update and security notices |
| `06-reproducible-build.patch` | `packages/pack/lib/config.ts` | Build date taken from `SOURCE_DATE_EPOCH` |
| `07-revocation-stability.patch` | `multiSessions.ts` (+ spec), `auth.service.ts`, `auth.alarms.ts`, `auth.switch.spec.ts`, `messages.ts`, `channel.fork.spec.ts`, `Accounts.tsx`, `SessionsProvider.tsx`, `ExtensionCore.tsx`, `switch.ts`, `fork-accounts.spec.tsx` | Record every hard logout, retry with backoff, failed rows, manual Revoke, and pending settings rows |
| `09-decision-free.patch` | `accountLabel.ts` (+ spec), `multiSessions.ts`, `switch.ts`, `Accounts.tsx`, `SettingsTabs.tsx`, `SwitchProgressOverlay.tsx`, `MenuDropdown.tsx`, `MenuUser.tsx`, `MenuUserPanel.tsx`, `fork-accounts.spec.tsx`, `auth.switch.spec.ts`, `forkReleases.coverage.spec.ts` | Parked-account lock badge, account header switch list, settings switch progress, extra sign-out and release tests. Patch 13 shows the full email and display name. |
| `10-release-status.patch` | `forkReleases.ts` (+ spec), `releaseStatus.spec.ts`, `ReleaseNotice.tsx`, `ReleaseGate.tsx`, `Main.tsx`, `SettingsTabs.tsx`, `Views/Releases.tsx`, `webpack.config.ts`, `globals.d.ts` | Severity status schema, security check without the update toggle, severity banners, and required update for high and critical flags |
| `11-session-keep.patch` | `auth.service.ts`, `auth.alarms.ts`, `auth.switch.spec.ts`, `auth.service.integration.spec.ts`, `Lobby.tsx`, `SettingsTabs.tsx`, `AccountSwitchList.tsx` | Refresh saved token sessions, remove an inactive account from the saved list, and switch accounts from the popup, expanded popup, and settings lock screens |
| `12-account-ops.patch` | `auth.service.ts`, `accountBusy.ts`, `spotlight.ts`, `Accounts.tsx` | Skip onboarding navigation during a switch or add, close the add-account login tab after success, and keep Copy token out of non-dev builds |
| `08-account-security.patch` | `multiSessions.ts`, `settings.ts`, `auth.service.ts`, `Security.tsx`, `AccountSecurity.tsx`, `Accounts.tsx`, `forkReleases.ts`, `ReleaseNotice.tsx` | Keep clipboard auto-clear per account, keep global preferences across a switch, guard a leftover auto-lock alarm, and prompt once to set a lock when a second account is present. Ordinary update checks are on by default and can be turned off on the Releases tab. Applied after `12-account-ops.patch`. |
| `13-account-stability.patch` | `popup.html`, `Popup.scss`, `Main.tsx`, `popup.ts` (+ spec), `AccountSwitchList.tsx`, `AccountSwitchPanel.tsx`, `Lobby.tsx`, `LobbyContent.tsx`, `SettingsTabs.tsx`, `Settings.scss`, `Releases.tsx`, `Accounts.tsx`, `AccountSecurity.tsx`, `ReleaseNotice.tsx`, `ReleaseGate.tsx`, `Sidebar.tsx`, `forkReleases.ts`, `fork-accounts.spec.tsx`, `auth.service.ts`, `auth.switch.spec.ts`, `accountBusy.ts`, `spotlight.ts` | Size the toolbar popup from the viewport and keep it compact. The larger-window tab fills the window and shows the desktop sidebar at the large breakpoint. Keep the add-account intent across a worker restart, close leftover login tabs, refresh a parked token session before a switch resumes it, and show the same per-account unlock on settings. The lock screen shows the active account and its PIN or password; the other saved accounts stay hidden until `Switch account`. The chooser can add an account or sign out. Settings lock, switch, and signed-out screens stay in one column. The Releases toggle controls ordinary update checks only. Settings lock, PIN, and sign-in stay in one column. The settings chooser keeps each account on one row, with the wordmark beside the unlock title. Sign out all and the pending-revocation explainer use the sign-out dialog. The settings PIN row stays inside the lock column. One security banner spans the popup and settings. High and critical flags hide search, the item list, and the vault sidebar. Copy token hydrates the saved-account registry before reading a session, and asks for clipboard access on the Accounts tab when that permission is missing. The Releases tab shows times in the local timezone. Applied after `08-account-security.patch`. |

## How it works

### State

| State | Where | Owner |
| --- | --- | --- |
| Active session | in-memory `authStore` + `ps` in `storage.local` | upstream, unchanged |
| Saved accounts | `switch:sessions` in `storage.local` | `multiSessions.ts` |
| Per-account clipboard | `switch:settings` in `storage.local` | `multiSessions.ts` |
| Vault data | worker Redux store, mirrored to clients | upstream, unchanged |
| Account list in UI | `SessionsProvider` | read-only view of the worker registry |

The worker owns every account operation. Clients only send a message and render the result.

### Registry (`multiSessions.ts`)

- One entry per **`UserID`**. `UID` and `LocalID` both change each time the same account signs in, so neither can identify an account. Keying by `UserID` also stops two accounts from overwriting each other if they're ever given the same `LocalID`.
- Each entry is the account's `EncryptedAuthSession`, using the same encryption envelope as `ps`. Nothing is decrypted or re-encrypted here.
- `hydrate()` collapses duplicates left by older builds, keeping the most recently used entry.
- API: `hydrate`, `list`, `put`, `get`, `remove`, `clear`, plus `queueRevoke`, `pendingRevokes`, `dropRevoke` and `takeCorruption`.
- Clipboard auto-clear is stored in `switch:settings`, keyed by `UserID`. Removing an account drops that account's clipboard value.
- Writes run one at a time in call order. Each call records when it was made, so a `put` that started before a `remove` or `clear` of the same account is discarded instead of bringing the account back. Unrelated writes are never dropped.
- An unreadable or wrong-shape `switch:sessions` value is moved to `switch:sessions:corrupt` instead of being overwritten, and the worker shows a one-time notice.

### Worker operations (`auth.service.ts`)

- **`saveAccount`**: `onSessionPersist` copies every persisted blob into the registry, so a newly added account shows up there.
- **`parkActiveAccount`**: copies `ps` into the registry, then signs out locally (no revoke) using upstream's own `onLogoutComplete` teardown. Token refreshes only update `ps`, so copying it first keeps the stored refresh token current. Proton rotates refresh tokens, so a stale one gets the session rejected — this was the session-loss bug. The teardown also sets `booted = false`, which makes the next login boot a fresh vault for every open client.
- **`resumeAccount`**: writes the saved blob to `ps` and runs upstream's `resumeSession`. It succeeds only if the auth store ends up with that `UserID` and the client isn't in an error state.
- **Switch**: park → resume the target. If that fails, park again and resume the previous account, so the extension is never left half-switched.
- **Add account**: `AUTH_ACCOUNT_ADD` makes the worker build the fork (`ForkType.LOGIN`, the same type as upstream's web "Add account") and open the tab itself. It records the fork state and tab ID as a **one-shot** intent with a five-minute expiry. When that exact fork returns, the intent is cleared before consumption and a one-shot flag tells `onForkConsumeStart` to park the active account instead of throwing `CONFLICT`. The flag is cleared on success, reauth and failure. Any other fork still gets `CONFLICT`. Upstream `consumeFork` then logs in, persists and boots the new account; if it fails, the previous account is resumed.
- **Sign out (active)**: removes the account from the registry, revokes it with upstream `logout`, then resumes the next saved account in order. If no saved account resumes, it falls back to the extension's normal signed-out state.
- **Sign out (other account)**: queues a revoke for that session, removes the signed-in entry, then revokes it with its own stored tokens. A revoke that fails stays queued and is retried when the worker starts and when the connection comes back. After seven days the row becomes a failed revocation with a manual Revoke button, limited to 3 tries per rolling 24 hours.
- **Sign out all**: clears the registry, then runs a full upstream logout.
- All account operations go through one serialized queue, so rapid clicks can't interleave.
- A failed token refresh clears its skip flag, so the next refresh of that session is saved to the registry again.
- During a switch the worker writes `switch:progress` (target email, start time). It expires after 60 seconds and is cleared when the switch ends.
- `onLogoutComplete` always keeps `switch:sessions` and `switch:settings`. During a switch, or when another saved account remains, it also keeps the global `settings` key so autofill, theme, and the pause list survive. During a switch it also keeps `ps`, because the next account is written there while upstream's asynchronous storage clear may still be running.
- A leftover auto-lock alarm does not lock the account that is active when it fires if that account has no lock, or if its own auto-lock time has not elapsed.

### UI

- **Popup**: the sidebar user panel has a switch button that opens the saved-account list and `Add account`. The `Account` submenu is back to upstream (`Account settings`, `Sign out`). Upstream `Sign out` now goes through `AUTH_ACCOUNT_LOGOUT`.
- **Settings**: the external-link `Account` tab is now a normal `Accounts` tab. The active row links to `account.proton.me`. Other rows have `Switch`. Each row shows the display name and the full email. Every row has a red per-account sign-out that asks for confirmation. The tab also has `Add account` and `Sign out all`. `Sign out all` opens the same confirmation dialog as a single sign-out. A pending or failed revocation opens that dialog too, with `Close` and `Retry`. The lock and signed-out lobby sit in a centered column that grows with the page up to 32rem. The settings PIN row stays inside that column.
- **Lock screens**: the popup, the expanded `popup.html` view, and the settings page use the same lobby unlock. A PIN-locked account asks for that account's PIN. A password-locked account asks for that account's password. The screen shows that account's display name and full email. Other saved accounts stay behind `Switch account`, and `Back` returns to the unlock form. The chooser lists each saved account with its name and full email. The unlock form and the account list are never on screen together.
- **Switch progress**: popup and settings pages show a full-screen "Switching to …" overlay while `switch:progress` is set.
- `ExtensionCore` re-reads the account list on mount, whenever `switch:sessions` changes (`storage.onChanged`), and on every auth-store change, so open popup and settings pages update without a reload.
- Vault data follows the active account because the worker reboots its store. When the active UID changes, `useExtensionClientInit` runs the same init handshake a freshly opened popup or settings page does, which re-hydrates that client from the worker. The settings page no longer stays on the lock screen after a switch.

## Limits

- The switcher is enabled through `canSwitchAccounts` (`chrome` and `firefox`); Safari keeps the stock UI.
- Lock mode follows the active account, because it lives in that account's session. Clipboard auto-clear follows the active account from `switch:settings`. Autofill, theme, and the pause list stay global and are kept across a switch while another account remains.
- An account whose server session was revoked elsewhere can't be resumed. Remove it with its red sign-out icon, then add it again.
