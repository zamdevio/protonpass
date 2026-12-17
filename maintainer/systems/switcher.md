# Sessions and switcher

> **Skim:** Map of the multi-account switcher: which patch owns what, and where state lives.

**Source:** tables copied verbatim from [`docs/seams.md`](../../docs/seams.md), which stays the audit reference (exact anchors and design notes).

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
| `07-revocation-stability.patch` | revocation store, worker retries, Accounts tab | Record every hard logout, retry with backoff, keep failed rows, and show pending rows in settings |
| `09-decision-free.patch` | account labels, switch list, settings progress | Show lock state, open the switch list from the account header, and show switch progress. Patch 13 shows the full email and display name. |
| `10-release-status.patch` | release status notices | Severity banners, and a required update for high and critical flags |
| `11-session-keep.patch` | worker refresh, lock screens, switch list | Refresh parked token sessions, remove an inactive account, and switch from the lock screens |
| `12-account-ops.patch` | account operation guards | Skip onboarding during a switch or add, close the add-account login tab, and keep Copy token in development builds |
| `08-account-security.patch` | per-account settings, Security tab, Releases toggle | Clipboard auto-clear per account, ordinary update checks, and one lock prompt. Applied after `12-account-ops.patch`. |
| `13-account-stability.patch` | `popup.html`, `Popup.scss`, `Main.tsx`, `popup.ts`, `AccountSwitchPanel.tsx`, `Lobby.tsx`, `LobbyContent.tsx`, `SettingsTabs.tsx`, `auth.service.ts`, `accountBusy.ts`, `spotlight.ts`, `ReleaseNotice.tsx`, `ReleaseGate.tsx`, `Sidebar.tsx`, `Accounts.tsx` | Toolbar popup stays compact and sizes itself from the viewport. The larger-window tab shows the desktop sidebar at the large breakpoint. Stored add-account intent, leftover-tab close, a token refresh before a stale switch resumes, and the same per-account unlock on settings. Sign out all and the revocation explainer use the confirmation dialog. One security banner spans the popup. High and critical flags hide the vault sidebar and search. Copy token hydrates the saved-account registry before reading a session, and asks for clipboard access on Accounts when that permission is missing. The Releases tab shows times in the local timezone. Applied after `08-account-security.patch`. |


### State

| State | Where | Owner |
| --- | --- | --- |
| Active session | in-memory `authStore` + `ps` in `storage.local` | upstream, unchanged |
| Saved accounts | `switch:sessions` in `storage.local` | `multiSessions.ts` |
| Per-account clipboard | `switch:settings` in `storage.local` | `multiSessions.ts` |
| Vault data | worker Redux store, mirrored to clients | upstream, unchanged |
| Account list in UI | `SessionsProvider` | read-only view of the worker registry |

The worker owns every account operation. Clients only send a message and render the result.


## Where to read next

- Design, registry API and worker operations: [`docs/seams.md`](../../docs/seams.md).
- Threats and controls: [`docs/threats.md`](../../docs/threats.md).
- Anchors grepped before every build: [`patches/switcher/latest/seams.list`](../../patches/switcher/latest/seams.list) via `scripts/seams.sh`.
- Account security behaviour: [`../shipped/productpass.md`](../shipped/productpass.md). Empty-state and inactive-session behaviour is recorded in [`../shipped/productpass.md`](../shipped/productpass.md) and [`../shipped/productpass.md`](../shipped/productpass.md).

---

**Related:**
- [`revocationqueue.md`](./revocationqueue.md)
- [`../agents/onboarding.md`](../agents/onboarding.md)
