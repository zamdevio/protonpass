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
- Account security behaviour: [`../phases/peraccountsecurity.md`](../phases/peraccountsecurity.md). Empty-state and inactive-session behaviour is recorded in [`../phases/behaviour.md`](../phases/behaviour.md) and [`../phases/sessionkeep.md`](../phases/sessionkeep.md).

---

**Related:**
- [`revocationqueue.md`](./revocationqueue.md)
- [`../agents/onboarding.md`](../agents/onboarding.md)
