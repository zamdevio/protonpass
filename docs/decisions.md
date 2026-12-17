# Decisions

| Decision | Reason |
| --- | --- |
| Pin a published `proton-pass@x.y.z` tag, never main HEAD | HEAD was a mid-restructure commit with missing `utilities/`, `ci/` and `tests/`; a tag is a reproducible, released base. |
| Shallow, blobless, sparse clone (`--depth=1`) | No full git history needed; one app cone is enough to build. |
| Patches and scripts outside `up/` | A re-clone must never destroy our work. |
| Small unified diffs, not full patched files | Reviewable, minimal footprint, and `git apply --3way` survives upstream refactors. Full-file replacement would break on a single reformat. |
| Per-tag JSON catalog with patch sha256s and upstream SHA | "Supported" becomes cryptographic, not a guess from version numbers. Unknown tags fail immediately. |
| Flat `versions/<tag>/<target>/` with `build-info.json` | One directory per tag and target is directly loadable; no nested `dist/`. |
| `--ignore-scripts` | Upstream `utilities/` is absent from the tree, so `preinstall` cannot run. |
| `--frozen-lockfile` | Plain `pnpm i` rewrites the lockfile to the sparse cone. |
| `PNPM_CONFIG_ALLOW_UNUSED_PATCHES=true` | The sparse checkout leaves 8 upstream patches unused, which pnpm 12 treats as a hard error. |
| `--trust-lockfile` | Four lockfile entries belong to unreachable private registries and are unrelated to pass. |
| `@protontech` registry → public npm | Every pinned package is on npmjs with identical sha512 integrity. |
| Lock config follows the auth store | Upstream lock adapters depend on flat auth-store keys. Each saved account keeps its own lock; a switch resumes it locked rather than copying the previous account's state. |
| Chromium first, then Firefox; Safari on hold | `browser.storage.session` semantics differ across browsers. Firefox builds and is gated by a capability flag; Safari needs a native wrapper and a Mac. |
| Per-account sign-out and sign-out-all | Both are available in the settings Accounts tab. |
| Popup switcher lives in the sidebar user panel | Keeps the Account submenu upstream and makes switching visible without opening it. |
| Label saved accounts `DisplayName — PrimaryEmail` | Both fields are already in `LocalSessionResponse`; no new payload needed. |
| Gate the new menu entries with `canSwitchAccounts` | Firefox is enabled explicitly; Safari stays gated until its target is supported. |
| Use `ForkType.LOGIN` for `Add account` | Upstream's own account dropdown does the same; `ForkType.SWITCH` expects an existing session and produces `Invalid refresh token` on a fresh login. |
| Clear auth store / session storage / API state on a switch fork | `setSession` only overwrites truthy fields, so stale tokens would leak from the previous account. |
| Preserve `switch:sessions` on soft logout | A failed fork triggers a soft logout; saved accounts must survive it. |
| Clear the auth store before switching accounts | `setSession` only writes truthy fields; stale tokens/cookies otherwise break the resumed session. |
| Sign out removes the active account and auto-activates the next one in order | No prompt; if none remain, the extension falls back to its no-account state. |
| `Sign out all` uses the same confirmation dialog as a single sign-out | It clears the registry and performs a full logout. |
| Settings `Accounts` tab replaces the external-link `Account` tab | Active row opens `account.proton.me`; other rows switch locally. Header controls removed. |
| Popup switcher is beside the account name | Both actions are visible without opening the Account submenu. |
| Key saved accounts by `UserID` | `UID` and `LocalID` both change on every sign-in; keying by either created duplicate rows. |
| Park the active account before a switch or "Add account" | Copies `ps` (fresh refresh token) to the registry, then reuses upstream's logout teardown so the worker reboots the vault for the next account. |
| No client-side state resets | Clients re-hydrate from the worker on boot (upstream `stateHydrate`); the account list refreshes from `storage.onChanged`. |
| Worker-owned one-shot add intent | Bound to fork state and tab ID, five-minute expiry, cleared on use, cancel, failure and success. The intent is stored in `switch:add-intent` so a worker restart during login still recognizes that fork. A leftover fork in the short settle window after a successful add closes that tab and does not consume another login. |
| Extension popup follows the window | A toolbar popup uses the compact vault layout and stays at least 600×430. The larger-window tab fills the window and shows the desktop sidebar at the large breakpoint. The popup is sized from the viewport. |
| Re-run the client init handshake when the active account changes | Reuses upstream's hydration path; avoids client-side state resets that fought with it. |
| Serialize account operations and measure the resulting source tree | Rapid clicks cannot interleave; catalog source hashes prove the reviewed patches were applied. |
| Per-account sign out with a red icon | Removes that account only; active accounts revoke and auto-activate the next one. |
| Implement switch/sessions via worker messages, not local UI state | The worker owns the encrypted registry; the popup only renders it. |
| Refresh saved token sessions every 12 hours | Proton refreshes when an access token expires and a request uses that session. A parked account makes no requests, and an unused account can become inactive after several days. Twelve hours keeps the session in use inside that window. The 7-day value is the revoke retry window, not the session lifetime. |
| Do not refresh parked cookie sessions with keepalive | A cookie refresh is tied to the browser cookie session and could disturb the active account. |
| Remove only the inactive account | An inactive or unauthorized session is removed by `UserID`. Other saved accounts stay, and the next saved account resumes when the active session is the one that died. |
| Switch accounts from lock and signed-out screens | The popup, the expanded `popup.html` view, and the settings page unlock the active account with that account's own PIN or password. Other saved accounts stay behind `Switch account` until the user opens that list. A switch uses the existing worker message, and the target resumes with its own lock. |
| Store clipboard auto-clear per account | Lock mode and auto-lock stay inside each account session. Only clipboard auto-clear is stored in `switch:settings`, keyed by `UserID`. Autofill, theme, and the pause list stay global and survive a switch. |
| Ordinary update checks default on | Ordinary update notices are on by default and can be turned off in Settings → Releases. Security notices for release builds stay on and are independent of that toggle. |
| Prompt once for a lock | A second saved account shows a one-time prompt to set a lock. A lock is not forced, and Proton's default of no lock stays. |
