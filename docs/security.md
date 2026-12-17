# Security

The full threat model is in [threats.md](./threats.md).

## The guarantee

**The multi-account feature must not weaken the security guarantees of the upstream Proton Pass extension.** It adds one capability — switching between saved sessions — without changing the mechanisms upstream uses to protect those sessions.

This is a design guarantee, not a claim that the fork is flawless. It is backed by the controls below and by three independent audits whose findings were fixed before release. What cannot be proven is the absence of every future defect; see "Residual risk" at the end.

| Upstream guarantee | How it is preserved |
| --- | --- |
| Session secrets are encrypted with the account's client key | Saved entries are byte-for-byte `EncryptedAuthSession` objects copied from upstream's `ps`. `keyPassword`, `offlineKD` and `sessionLockToken` stay inside the same AES-GCM blob with its integrity digest. No second encryption scheme and no master-password material outside that blob. |
| A fork while authenticated is rejected | Still throws upstream's `CONFLICT`. The only exception is a one-shot, flow-bound Add-account fork created by this worker. |
| Extension storage is isolated to the extension origin | `browser.storage.local` remains the only persistence location. No page or other extension can read it through normal APIs. |
| Permissions, CSP, manifest and `externally_connectable` are unchanged | No patch touches those files. No new external listeners are added. |
| Crypto primitives and lock adapters are unchanged | No patch modifies `sessionBlobCryptoHelper`, `digestSession`, or any lock adapter. Each saved account keeps its own lock, and the active account's lock is the one in force. Clipboard auto-clear is stored per account and is not a lock secret. |
| Sessions can be revoked and invalid sessions fail closed | Signing out revokes the session and drops its blob; a resume that reports an invalid session removes that account with a notification. A hard logout whose revoke does not succeed stays queued and is retried. After 7 days the row becomes failed and stays until a manual revoke succeeds or the server returns 401. Saved token sessions are refreshed with that account's own tokens about every 12 hours, and sooner when the worker starts, so a parked account stays usable. The refresh writes rotated tokens only for that account. Cookie sessions are not refreshed this way. An inactive or unauthorized session removes only that account. The popup lock screen, the expanded popup, and the settings page unlock the active account with that account's own PIN or password, and can switch to another saved account from `Switch account`. The target keeps its own lock. Copy token is available only when the baked tag is `fork-dev`. A switch or add does not navigate a tab to onboarding, and a successful add closes that login tab. |
| Builds come from reviewed source | The catalog pins the upstream commit and patch hashes. `run` re-checks the commit after cloning and hash-checks the patched source tree before building. |

## Session data

Upstream `persistSession()` calls `encryptPersistedSessionWithKey()` (`packages/pass/lib/auth/session.ts`). It removes `keyPassword`, `offlineKD` and `sessionLockToken` from the outer object, encrypts them into `blob` with the account's client key, and adds a SHA-256 digest. The remaining fields — `UID`, `UserID`, `LocalID`, `AccessToken`, `RefreshToken`, cookies flag, lock mode and user labels — stay as plaintext JSON around that blob. That is upstream's design.

Our registry (`switch:sessions`) holds one of those same objects per saved account. Consequences:

- The additional accounts persist across browser restarts. That is the feature.
- Tokens are plaintext inside extension storage, exactly as in upstream's active `ps`. A local profile compromise exposes them. We have not added a weaker scheme, but we have increased the number of token sets at rest.
- The client key for a parked account is fetched from Proton using that account's stored tokens when it resumes. A full compromise of this extension's own context could therefore reach any parked account. This is the same trust boundary upstream has for its active session.
- No session data is sent anywhere new. The only network calls are upstream's login, revoke and refresh calls; revoking a removed account uses that account's own tokens with `sideEffects: false`.

## Authentication boundary

Add-account authorization is **one-shot**, not a time window:

1. The worker builds the fork with `ForkType.LOGIN`, opens its tab, and records the fork state and tab ID.
2. When that exact fork returns, the worker checks state, tab ID and a five-minute expiry, then clears the intent before consumption.
3. Closing the tab invalidates it via `browser.tabs.onRemoved`. Success, failure, reauth and error all clear the one-shot flag.
4. Any other fork while signed in still gets upstream's `CONFLICT`.

All account operations — switches, sign-outs and every fork consumption — run through one serialized queue. `switching` is held while a switch parks and resumes accounts, so the local clear preserves `ps` while the next account is being activated. Sign-out operations deliberately run with `switching` off so `ps` is removed during the logout itself.

Token refresh is bound to the refresh event's UID: a refresh for account A cannot write A's tokens into account B's session, even if a switch completes while the callback is awaiting storage. Persist writes are guarded by the active user ID, so a late write cannot clobber the new account or resurrect a signed-out one.

## Supply chain

The catalog pins the upstream commit and every patch hash. `git apply --3way` refuses a patch that no longer applies. `run` enforces the upstream commit **after cloning**, then hash-checks the patched source tree against the catalog before building. `build-info.json` records the measured commit. Each build writes `checksums.sha256`; the CI workflow reproduces the sequence from a clean checkout.

`smoke.sh` sets `SOURCE_DATE_EPOCH` to the upstream commit time, and two builds of the same patched tree write the same `checksums.sha256`. Source-tree hashes remain the proof that the reviewed patches produced the build.

## Audit findings that were fixed

Three independent read-only audits were run against authentication, lifecycle/concurrency and supply-chain isolation. Findings that changed the code:

- A refresh for A could overwrite B's `ps` and registry after a switch — fixed by UID-bound refresh handling.
- Upstream's fire-and-forget logout could clear `ps` mid-switch — fixed by holding `switching` for the whole operation.
- A late persist could re-add a signed-out account — fixed by the active/known-account guard.
- Invalid-session removal could delete a healthy account on a global inactive flag — fixed by user-ID attribution.
- Concurrent forks outside the queue, hydrate races, partial `AUTH_CHANGED` re-init, and background sign-out leaving `ps` behind — all fixed.
- The upstream commit was previously not enforced after cloning — fixed after the supply-chain audit.

Follow-up fixes for the second audit:

- `clear()` now awaits an in-flight `hydrate()` before emptying the registry, so a stale snapshot cannot resurrect signed-out accounts. A regression test covers the race.

- Cancelled login tabs now invalidate the pending authorization immediately.
- Account removal no longer leaves `ps` pointing at the removed account.
- `clear()` waits for an in-flight `hydrate()` before emptying the registry, so a stale snapshot cannot resurrect removed accounts.
- Token refresh and persist writes are guarded by the active user ID, so a refresh or save that finishes after a switch cannot overwrite the new account's session or resurrect a signed-out one.
- Invalid-session removal is attributed to a specific user ID instead of global API state.
- The add intent is still one-shot and bound to fork state and tab ID.

Follow-up fixes for the third audit:

- `clear()` now runs through the same serialized queue as `put`, `patch`, `remove` and `get`, so an in-flight write can no longer overwrite a cleared registry. A regression test covers the race.
- `onLogoutComplete` now awaits `storage.local.clear()`, reducing the window in which a late persist can resurrect a signed-out account.
- The clear path still preserves `switch:sessions` and `ps` while switching, so the next account can be written without racing the teardown.

Follow-up fixes for the fourth audit:

- `onSessionRefresh` no longer trusts a post-await `ps` read: it binds to the refresh event UID, patches the registry only after the UID is still active, and sets a one-shot `skipRefreshSetSessionForUID` flag so the core cannot write a stale refresh result into another account's session.
- `onSessionPersist` uses the same active/known-account guard before writing `ps`.

Follow-up fixes for the fifth audit:

- `onSessionRefresh` now uses an account epoch: if an account change starts while it is awaiting storage, the rotated tokens are not written to `ps` or the registry, and the core's unconditional `authStore.setSession()` is made a no-op for that UID.
- `onSessionPersist` captures the same epoch before writing the registry and skips the `ps` write if it changed.
- `parkActiveAccount`, `switchAccount`, the active sign-out branch, sign-out-all and the add-account fork now bump the epoch and hold `switching` for the whole operation.
- `onLogoutComplete` awaits `storage.local.clear()`, reducing the window in which a late persist can resurrect a signed-out account.

Follow-up fixes for the sixth audit:

- `multiSessions` now serializes every operation through one queue. `clear()` can no longer be overwritten by an in-flight `put`/`patch`/`remove`, so a signed-out account cannot be resurrected. A regression test covers the race.
- `onLogoutComplete` now awaits `storage.local.clear()`.

Follow-up fixes for the seventh audit:

- `clear()` now blocks new writes at call time, before queueing, and keeps the block until its storage write completes. An in-flight `put`, `patch` or `remove` can no longer resurrect a signed-out account.
- The adversarial audit's clear-overwrite finding is closed.

Follow-up fixes for the ninth audit:

- `onSessionRefresh` now performs a pre-write epoch check before writing `ps`, and a final check after. If a switch lands during those writes, the stale refresh returns instead of overwriting the active account's session.
- `switchAccount` re-writes the target account's blob to `ps` after resume, so a refresh that completed during the switch cannot leave `ps` pointing at the old account.

Follow-up fixes for the tenth audit:

- `onSessionRefresh` now guards the `ps` write before and after it, and sets the one-shot skip flag on every guarded return. If a switch lands during the write, it restores the active account's blob instead of leaving a stale session.
- `switchAccount` re-writes the target account's blob to `ps` after resume, so a refresh that completed during the switch cannot leave `ps` pointing at the old account.
- `onSessionPersist` uses the same active/known-account guard before writing `ps`.

Follow-up fixes for the eleventh audit:

- `switching` is held for the whole operation and cleared before the final `authStore.setSession`, so the worker now broadcasts the completed account change to open clients. Clients no longer stay on the previous account.
- `switchAccount`, `resumeAccount`, `signOut` (single and all) and the add-account fork all emit that terminal broadcast.
- The adversarial audit's suppressed-`AUTH_CHANGED` finding is closed.

Follow-up fixes for the twelfth audit:

- A same-account switch no longer leaves `switching` stuck true: it is cleared before the final `authStore.setSession`, so `AUTH_CHANGED` is broadcast and open clients update.
- `Sign out all` now runs with `switching = false`, so `onLogoutComplete` removes `ps` instead of preserving it. The active session is revoked and cleared.
- `Sign out all` also bumps `accountEpoch`, so an in-flight persist cannot resurrect the removed accounts.

Follow-up fixes for the thirteenth audit:

- `onLogoutComplete` now awaits `storage.session.clear()` as well as `storage.local.clear()`.
- `verify_source` declares its failure array before use and fails on untracked source files.

Follow-up fixes from the handoff review:

- Both `storage.session.clear()` calls (`onLogoutComplete`, `onSessionInvalid`) are awaited, so a switch cannot read memory-session data that is still being cleared.
- The Safari `refreshCredentials` message that upstream sends from `onSessionRefresh` is restored, on the accepted-refresh path only, with a seam anchor. A stale refresh for a switched-away account is never sent to the native app.
- A refresh that lands while an account operation is running is no longer dropped. Refresh tokens rotate, so dropping it could leave a stored blob holding a dead token. The rotated tokens are held in worker memory and written into that account's registry entry (never into `ps` for another account) when the operation saves or resumes it. Whether Proton invalidates the previous refresh token on rotation was not verified against the backend; the fix assumes it does.
- `verify_source` reports suspicious untracked files instead of crashing.

The shared `useAvailableSessions` filter now compares `UserID` instead of `LocalID`. That package is also used by the web and desktop apps, which are not built here, so this change is unverified outside the extension (see `docs/threats.md`).

Follow-up fixes from the next audit:

- Adding an account no longer boots past a lock the fork login raised (session lock, offline password lock, desktop lock or a missing scope such as an extra password): it stays on the lock screen like upstream.
- Before `ps` is pointed at an account being resumed with `forceLock`, the `forceLock` flag is written, so a worker restart mid-switch cannot resume it unlocked.


- While a switch or add is in progress, `onLogoutComplete` preserves the `forceLock` flag together with `ps`, so a worker restart in that window resumes the old account under the same lock state it had before the operation.
- The failed Add-account rollback resumes the previous account with `forceLock` too, so a locked account cannot be reopened without its secret by making the add fail.
- Add-account no longer copies the previous account's lock fields onto the new account; the new account keeps its own lock like a fresh upstream login.
- Switching to a saved account resumes it with `forceLock`, so an account with a PIN or password stays locked until the user authenticates it. Previously a switch could open a locked parked account without its secret.
- Signing out the active account resumes the next saved account the way a browser start would: it keeps its own lock configuration and is locked until the user authenticates. It no longer inherits the departing account's unlocked state.
- The suppression of the core's post-refresh `setSession` is tracked per UID, so interleaved refreshes for two accounts cannot clear each other's flag.
- `verify_source` also fails on assume-unchanged files, skip-worktree files that exist on disk, and ignored files under source directories. It still hashes only the patched files.
- Registry writes carry an epoch guard that runs when the queued write executes. A persist issued before a sign-out can no longer re-add the signed-out account after the clear.

The exact adversarial-case list for each release is in that release's notes on the [releases page](https://github.com/zamdevio/protonpass/releases).

## Residual risk

- No independent third-party penetration test has been performed.
- Install keeps `--frozen-lockfile --ignore-scripts --trust-lockfile` and rewrites the `@protontech` scope to public npm. Lockfile integrity is still enforced. Lifecycle scripts are skipped, so a compromised package cannot run install scripts here. `--trust-lockfile` skips pnpm's lockfile policy check; revisit it when pnpm exposes a narrower flag. Four upstream `@tpe/*` lockfile entries still carry sha1 integrity. The registry patch hash is pinned in the catalog. Install logs the resolved integrity of rewritten `@protontech` packages.
- A weekly informational osv-scanner job reports advisories in the pinned upstream lockfile. The report does not fail the build. Known findings stay upstream advisories; the fork does not add those packages. No allowlist hides a finding from the report.
- The add intent is bound to fork state, tab ID and expiry, but not to the fork selector, which Proton assigns when the login tab is created. A script compromise on the Proton origin that opened the tab could read the state from its own URL. That origin is already trusted by upstream's `externally_connectable` list, so a full compromise there is outside this fork's threat model.
- The Firefox build passes the same unit tests as Chrome, but its manual smoke test is still pending. Safari is on hold and unverified: it needs macOS 13+, a native Xcode wrapper and a Mac test machine, and keeps the stock UI.
- Release builds fetch `fork-status.json` for security notices even when the optional update check is off. That request contacts `api.github.com` and reveals the user's IP and that they run this fork. Development builds do not make this security request.
- The ordinary release check is on by default and can be turned off in Settings → Releases. It makes one request for GitHub's latest published fork release. A 404 means no release is published yet. A network failure keeps the last known release and reports that GitHub is unreachable. It never downloads or installs anything. Release security notices do not depend on that toggle.
  - `fork-status.json` at the repository root can flag a compromised build range (`security.blockAtOrBelow`, with a message, link, severity and action) or announce a sunset once upstream ships multi-account.
  - A missing severity on a version 1 flag is treated as medium: a banner that cannot be dismissed, with vault use still available. Low is dismissible. High and critical hide vault contents, including search and the vault sidebar, until the installed build is newer than the flagged range. The banner and update link stay visible.
  - When a public key is baked into the build, the status file is accepted only with a valid `fork-status.json.sig`. A bad signature or failed fetch keeps the last accepted security flag. An unsigned file cannot raise high or critical.
  - This is an advisory: a compromised build could ignore it, so a GitHub security advisory should accompany it.
  - A newer upstream tag is only reported; nothing is downloaded.
- The guarantee is not proven. Adversarial audits keep finding new issues, so treat it as a design goal backed by the controls above.
- A Proton security release needs a new validated catalog before this fork follows it.
