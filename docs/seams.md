# Seams

Every change is a small patch in `patches/switcher/`. `scripts/verify-seams.sh` greps the semantic anchors in `patches/switcher/seams.list` before any build, so a renamed anchor fails loudly.

## Patches

| Patch | Files | Purpose |
| --- | --- | --- |
| `00-install-registry.patch` | `.npmrc` | `@protontech` → public npm (install-time only) |
| `01-multi-sessions-store.patch` | `packages/pass/lib/auth/multiSessions.ts` (+ spec), `package.json` export, `types/worker/state.ts` | Saved-account registry keyed by `UserID` |
| `02-switch-service.patch` | `.../worker/services/auth/auth.service.ts`, `src/lib/auth/multi-sessions.ts` | Worker account operations: add, switch, sign out |
| `03-switch-messages.patch` | `src/types/messages.ts`, `packages/pass/lib/auth/fork.ts` | `AUTH_ACCOUNT_SWITCH`, `AUTH_ACCOUNT_LOGOUT`, `AUTH_SESSIONS`, `switch` fork marker |
| `04-switch-ui.patch` | `PassCoreContext.ts`, `SessionsProvider.tsx`, `ExtensionCore.tsx`, `ExtensionClient.tsx`, `MenuDropdown.tsx`, `SettingsTabs.tsx`, `Views/Accounts.tsx` | Popup buttons, settings Accounts tab, live account list |

## How it works

### State

| State | Where | Owner |
| --- | --- | --- |
| Active session | in-memory `authStore` + `ps` in `storage.local` | upstream, unchanged |
| Saved accounts | `switch:sessions` in `storage.local` | `multiSessions.ts` |
| Vault data | worker Redux store, mirrored to clients | upstream, unchanged |
| Account list in UI | `SessionsProvider` | read-only view of the worker registry |

The worker owns every account operation. Clients only send a message and render the result.

### Registry (`multiSessions.ts`)

- One entry per **`UserID`**. `UID` and `LocalID` both change each time the same account signs in, so neither can identify an account. Keying by `UserID` also stops two accounts from overwriting each other if they're ever given the same `LocalID`.
- Each entry is the account's `EncryptedAuthSession`, using the same encryption envelope as `ps`. Nothing is decrypted or re-encrypted here.
- `hydrate()` collapses duplicates left by older builds, keeping the most recently used entry.
- API: `hydrate`, `list`, `put`, `get`, `remove`, `clear`.

### Worker operations (`auth.service.ts`)

- **`saveAccount`**: `onSessionPersist` copies every persisted blob into the registry, so a newly added account shows up there.
- **`parkActiveAccount`**: copies `ps` into the registry, then signs out locally (no revoke) using upstream's own `onLogoutComplete` teardown. Token refreshes only update `ps`, so copying it first keeps the stored refresh token current. Proton rotates refresh tokens, so a stale one gets the session rejected — this was the session-loss bug. The teardown also sets `booted = false`, which makes the next login boot a fresh vault for every open client.
- **`resumeAccount`**: writes the saved blob to `ps` and runs upstream's `resumeSession`. It succeeds only if the auth store ends up with that `UserID` and the client isn't in an error state.
- **Switch**: park → resume the target. If that fails, park again and resume the previous account, so the extension is never left half-switched.
- **Add account**: `AUTH_ACCOUNT_ADD` makes the worker build the fork (`ForkType.LOGIN`, the same type as upstream's web "Add account") and open the tab itself. It records the fork state and tab ID as a **one-shot** intent with a five-minute expiry. When that exact fork returns, the intent is cleared before consumption and a one-shot flag tells `onForkConsumeStart` to park the active account instead of throwing `CONFLICT`. The flag is cleared on success, reauth and failure. Any other fork still gets `CONFLICT`. Upstream `consumeFork` then logs in, persists and boots the new account; if it fails, the previous account is resumed.
- **Sign out (active)**: removes the account from the registry, revokes it with upstream `logout`, then resumes the next saved account in order. If no saved account resumes, it falls back to the extension's normal signed-out state.
- **Sign out (other account)**: removes the entry and revokes that session with its own stored tokens (best effort).
- **Sign out all**: clears the registry, then runs a full upstream logout.
- All account operations go through one serialized queue, so rapid clicks can't interleave.
- `onLogoutComplete` always keeps `switch:sessions`. During a switch it also keeps `ps`, because the next account is written there while upstream's asynchronous storage clear may still be running.

### UI

- **Popup**: the sidebar user panel has a switch button that opens the saved-account list and `Add account`. The `Account` submenu is back to upstream (`Account settings`, `Sign out`). Upstream `Sign out` now goes through `AUTH_ACCOUNT_LOGOUT`.
- **Settings**: the external-link `Account` tab is now a normal `Accounts` tab. The active row links to `account.proton.me`. Other rows have `Switch`. Every row has a red per-account sign-out. The tab also has `Add account` and a two-step `Sign out all`.
- `ExtensionCore` re-reads the account list on mount, whenever `switch:sessions` changes (`storage.onChanged`), and on every auth-store change, so open popup and settings pages update without a reload.
- Vault data follows the active account because the worker reboots its store. When the active UID changes, `useExtensionClientInit` runs the same init handshake a freshly opened popup or settings page does, which re-hydrates that client from the worker. The settings page no longer stays on the lock screen after a switch.

## Limits

- The switcher is enabled through `canSwitchAccounts` (`chrome` and `firefox`); Safari keeps the stock UI.
- Extension settings and the lock mode are part of upstream's per-session teardown, so they follow the active account.
- An account whose server session was revoked elsewhere can't be resumed. Remove it with its red sign-out icon, then add it again.
