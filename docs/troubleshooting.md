# Troubleshooting

| Symptom | Cause / fix |
| --- | --- |
| `Cannot find module .../utilities/repo-rules/src/enforce-pnpm/run.ts` | Upstream removed `utilities/` from the tree. `install.sh` uses `--ignore-scripts`. |
| `pkg.protontech.ch` connection timeout | Private registry unreachable from this host. `00-install-registry.patch` repoints `@protontech` to public npm; all pinned versions and sha512 hashes were verified identical. |
| `ERR_PNPM_UNUSED_PATCH` | Sparse checkout leaves 8 upstream `patchedDependencies` unused. Every pnpm call sets `PNPM_CONFIG_ALLOW_UNUSED_PATCHES=true`. |
| `ERR_PNPM_META_FETCH_FAIL` on `@tpe/*` or `@proton-docs/*` | Private registries for unrelated apps. `--trust-lockfile` skips the 3940-entry policy sweep. |
| `pnpm-lock.yaml` shows a huge diff after install | Plain `pnpm i` prunes it to the sparse cone. Always use `scripts/install.sh` with `--frozen-lockfile`. |
| `No projects matched the filters` | The extension package is named `proton-pass-extension`, not `@proton/pass-extension`. |
| `vitest` path `lib/auth/switch` matches nothing | There is no `switch.spec.ts`; use `lib/auth/multiSessions` and `lib/auth/session`. |
| `Catalog verification failed: hash drift` | A patch was edited without updating `patches/catalog/<tag>.json`. Recompute `sha256sum` and bump the catalog only after a green run. |
| `no catalog entry for '<tag>'` | The tag is unsupported. Add a catalog entry only after verifying patches against that tag. |
| Patch fails to apply | Upstream drift. Inspect the failing anchor in `seams.list`; do not hand-merge generated output. |
| Type error `Cannot find module '@proton/pass/lib/auth/multiSessions'` | `packages/pass/package.json` has an explicit exports map; seam 1 adds the export entry. |
| `preinstall` failure when running `pnpm run ...` directly | pnpm's dependency check triggers upstream `preinstall`; harmless for `tsc`/`vitest`, but use the scripts for installs. |
| `Unable to sign in to Proton Pass. Invalid refresh token` on `Add account` | `ForkType.SWITCH` is for switching an *existing* session; a new login must use `ForkType.LOGIN` (as upstream's web "Add account" does). Also clear the auth store, session storage and API state before consuming a switch-marked fork, or the previous account's tokens survive `setSession`. Both are fixed in patches 02 and 04. |
| Logged-out accounts disappear after a failed `Add account` | A failed fork calls `authService.logout({ soft: true })`; `onLogoutComplete` now preserves the `switch:sessions` registry. |
| Summary reports `0 test files / 0 tests passed` despite green tests | vitest wraps counts in ANSI codes; the log parser now strips them and **fails the run** if no test results are found. |
| Switch menu shows no accounts | The menu requires `canSwitchAccounts` (Chrome/Firefox) and reads from `AUTH_SESSIONS`; check that `SessionsProvider` is mounted in `ExtensionCore` and that the worker registered the handler. |
| Same account appears several times | Older builds keyed by `LocalID`/`UID`. The registry is now keyed by `UserID` and collapses old duplicates on load. |
| "It seems you are already logged in" on Add account | The one-shot add intent expired (five minutes), was already used, or the fork was started from a Proton page rather than the Add account button. Click Add account again. |
| Settings page shows the lock screen after a switch | Fixed by re-running the client init handshake on account change. If it persists, reload the page once and check the worker log for `[AuthService]` errors. |
| Switching lands on the sign-in screen | The stored refresh token was stale. The active `ps` is now copied into the registry before every switch. An account revoked elsewhere must be removed and re-added. |
| Popup shows the previous account's items | The worker must reboot its store; switching parks the active account (`booted = false`) so the next login boots and re-hydrates every client. |
| Switching twice quickly leaves a broken session | Fixed by the serialized activation queue and rollback; check that patch 02 is applied. |
