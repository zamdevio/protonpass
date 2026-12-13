# Threat model

This document describes the security assumptions and controls introduced by the multi-account switcher. It is not a claim that the fork is flawless; the limits are stated explicitly.

Last reviewed 2026-12-08 against `main` @ 39658e8 (release `fork-1.45.0-r34`) with secret scanning, shellcheck, semgrep, zizmor, dependency and manifest checks, a manual patch review and a live two-account test. Findings are tracked by ID (C-, B-, R-, S-, V-, D-) in [the issue map](../maintainer/phases/issuemap.md). Rows marked **Open** are known gaps with a planned fix, not controls.

For the guarantee and its evidence, see [security.md](./security.md). For the patch-by-patch design, see [seams.md](./seams.md).

## Scope

In scope:
- the numbered patches under `patches/switcher/`,
- the saved-account registry and account operations in the worker,
- the popup and settings UI that calls them,
- the reproducible build and verification pipeline.

Out of scope:
- Proton Pass upstream security, the Proton backend, and account infrastructure,
- browser sandboxing and extension-platform guarantees,
- Safari (unverified, on hold: macOS 13+, native wrapper, no test machine); Firefox is enabled and builds green, but its manual smoke test is pending,
- third-party dependencies beyond their pinned versions.

## Assets

| Asset | Where it lives | Protection |
| --- | --- | --- |
| Active session | in-memory `authStore`, mirrored to `ps` in `storage.local` | Upstream `EncryptedAuthSession` envelope |
| Saved sessions | `switch:sessions` in `storage.local`, one entry per `UserID` | Same upstream envelope, copied unchanged from `ps` |
| Lock configuration | stored with each account's session | Upstream lock adapters; every resume of a saved account (switch, sign-out fallback, failed add rollback) locks it like a browser start, and a newly added account keeps its own lock |
| Account list | worker registry, mirrored to UI by message | Metadata only: `DisplayName`, `PrimaryEmail`, `UserID`, `UID`, `lastUsedAt`. Stored in plaintext in `storage.local`; shown unmasked in Settings -> Accounts |
| Token sets of saved accounts | `AccessToken` and `RefreshToken` inside each `switch:sessions` entry | Plaintext in `storage.local`, exactly as in upstream's active `ps`; `keyPassword`, `offlineKD` and `sessionLockToken` are in the AES-GCM blob. N saved accounts mean N token sets at rest |
| Clipboard | system clipboard | Upstream clipboard service auto-clears per the active account's setting. A new account starts unset. Copy token exists only in `fork-dev` builds and is refused by the worker otherwise |
| Release status | `fork-status.json` on `main`, read over HTTPS from `api.github.com` | Schema check only (`version === 1`); unsigned (open, V-5) |
| Build artifacts | `versions/<tag>/<target>/` and CI artifacts | `checksums.sha256`, `build-info.json`, catalog hashes |

## Trust boundaries

- **Browser extension origin**: `browser.storage.local` is isolated to this extension. Web pages and other extensions cannot read it through normal APIs.
- **Worker vs. UI**: the UI never mutates sessions. It sends `AUTH_ACCOUNT_ADD`, `AUTH_ACCOUNT_SWITCH`, `AUTH_ACCOUNT_LOGOUT` and `AUTH_SESSIONS`; the worker validates every request. The broker does not yet restrict these four messages to the extension's own origin (open, C-2): content scripts share the extension id.
- **Content scripts vs. worker**: content scripts run in every http(s) frame and share the extension id. Upstream limits sensitive messages with `strictOriginCheck`; the fork's messages are not on that list yet.
- **GitHub vs. extension**: with the opt-in check enabled, the extension trusts the contents of `fork-status.json` and the release list from `api.github.com`.
- **Upstream Proton**: login, refresh, revoke and user lookup are upstream's APIs. This fork does not add endpoints or change their payloads.
- **Build inputs**: upstream tag `proton-pass@1.45.0` plus the catalogued patches. The catalog pins the upstream commit and every patch hash. `pnpm install` runs with `--frozen-lockfile --ignore-scripts --trust-lockfile`, and `00-install-registry.patch` points the `@protontech` scope at public npm.

## Threats and controls

| Category | Threat | Control in this fork | Status |
| --- | --- | --- | --- |
| Session isolation | One account's tokens leak into another account's session | `authStore` is cleared before every switch; `onSessionRefresh` and `onSessionPersist` are UID/account-epoch guarded; `setSession` only writes truthy fields | Implemented; audited through r18 |
| Session isolation | A signed-out account is restored | `clear()`/`remove()` are serialized; `blocked` prevents in-flight writes; `onLogoutComplete` preserves only what switching needs | Implemented; audited through r18 |
| Authentication boundary | A second account is added without authorization | `AUTH_ACCOUNT_ADD` creates a one-shot intent bound to fork state, tab ID and a five-minute expiry; `onForkConsumeStart` only relaxes `CONFLICT` for that exact intent | Implemented; selector binding is a documented residual risk |
| Authentication boundary | Reuse of an add intent | Intent is nulled before consumption; cancel, failure, reauth and error all clear it | Implemented; audited through r18 |
| Token lifecycle | Rotated refresh tokens are lost for parked accounts | `onSessionRefresh` patches the registry before writing `ps`; both writes are guarded by UID and account epoch. A refresh during an account operation is held in memory and applied to that account's registry entry afterwards | Implemented. Registry writes run in call order and only a later `remove` or `clear` of the same account cancels a queued write (C-1). A failed refresh clears its skip flag (C-6). Tests: `multiSessions.spec.ts` "queued writes", `auth.switch.spec.ts` |
| Token lifecycle | A revoked account remains usable | Failed resume with an invalid session removes the entry and notifies; `signOutAccount` revokes with that account's own tokens | Implemented; audited through r18. Revocation is verified by hand against the API for the active-account path only. A failed revoke stays queued and is retried (C-4, see Revocation) |
| Session lifecycle | Interrupted switch leaves half-switched state | Operations are serialized; `switchAccount` rolls back to the previous account; both accounts' blobs are restored on failure | Implemented; audited through r18 |
| Worker restart | In-memory state is lost | Registry and active `ps` live in `storage.local`; `hydrate()` and `sync()` run on init | Implemented; audited through r18 |
| UI state integrity | Cached vault data survives an account switch | Worker reboots its store on a switch; `AUTH_CHANGED` re-initializes clients on a real UID change | Implemented; audited through r18 |
| UI state integrity | UI acts on a session the worker has not activated | The switcher only calls worker messages; worker validates the target before activating | Implemented; audited through r18 |
| Storage safety | Saved accounts are lost or duplicated | Registry is keyed by `UserID`; duplicate entries collapse on load; persist writes are serialized | Implemented. Queued writes are kept (C-1). An unreadable registry is moved to `switch:sessions:corrupt` with a one-time notice instead of being overwritten (C-5). Tests: `multiSessions.spec.ts`, `auth.switch.spec.ts` |
| Manifest and permissions | New permissions or capabilities are introduced | No patch touches `manifest.json`, permissions, CSP or `externally_connectable` | Verified by seam anchors and build |
| Crypto boundaries | Weaker encryption or key reuse | No change to `sessionBlobCryptoHelper`, `digestSession` or lock adapters; entries reuse upstream's envelope | Implemented; unchanged upstream |
| Supply chain | Unreviewed source is built or attested | Catalog pins upstream commit and patch hashes; source tree is hash-checked; CI reproduces from a clean checkout | Implemented; ignored-path attestation is a residual gap |
| Supply chain | Upstream drift silently ships | `git apply --3way` and semantic anchors fail the build before it starts | Implemented |
| Switch logic safety | ForkType switch activated correctly | Worker creates the fork with `ForkType.LOGIN` plus a `switch` marker | Implemented; audited through r18 |
| Switch logic safety | Auth switch service wired correctly | `createAuthSwitchService` is instantiated and bound to the registry | Implemented; audited through r18 |
| Switch logic safety | Sessions provider correctness | `SessionsProvider` is mounted in `ExtensionCore` and fed from `AUTH_SESSIONS` | Implemented; audited through r18 |
| Switch logic safety | No unintended side effects | Account operations are serialized and roll back on failure | Implemented; audited through r18 |
| Switch logic safety | Correct current account pointer | `authStore` and `ps` are updated together on switch | Implemented; audited through r18 |
| Switch logic safety | No stale session pointer | `getPersistedSession`, `onSessionRefresh` and `onSessionPersist` are UID/account-epoch guarded | Implemented; audited through r18 |
| Message origin | A compromised content script lists, switches or signs out saved accounts | External senders are blocked (`allowExternal` lists only `ACCOUNT_*`). `AUTH_ACCOUNT_ADD`, `AUTH_ACCOUNT_LOGOUT`, `AUTH_ACCOUNT_SWITCH` and `AUTH_SESSIONS` are in `strictOriginCheck`, so only extension pages can send them | Implemented (C-2). Test: `channel.fork.spec.ts`; anchored in `seams.list` |
| Clipboard exposure | Copy token puts UID, access and refresh token of any saved account (including locked ones) on the clipboard in one click, with no reauth and no auto-clear | Accounts shows the action only when the baked tag is `fork-dev`, and the worker refuses it otherwise. Release smoke rejects a non-dev dist that still contains the label | Implemented locally (B-1). Dev builds keep it for revocation checks |
| Default lock state | With "Unlock with" = None (upstream default), every saved account's vault opens without a lock and N token sets sit in storage | Lock adapters per account; every resume forces the lock the account has (`forceLock`). Accounts with no lock open directly. A second saved account shows a one-time lock prompt. The lock stays optional | Implemented locally (B-2). The live check stays for the later manual pass |
| Revocation | Offline sign-out leaves its token valid on the server without telling the user | Every hard logout records the revoke first, retries with backoff, and after 7 days keeps a failed row with a manual Revoke limited to 3 tries per rolling 24 hours | Implemented locally. Test: `auth.switch.spec.ts` |
| Status spoofing and validation | A bad or tampered `fork-status.json` shows a fake banner, a phishing link, or crashes the popup | Strict schema: known keys only, length limits, no control characters, `https` links under `https://github.com/zamdevio/protonpass/` (sunset links may also point to `ProtonMail/WebClients`); a bad file is rejected whole and clears the stored status. React renders text; MV3 CSP blocks `javascript:` URLs | Implemented (C-3). Test: `forkReleases.spec.ts`. **Open (V-5):** the file is not signed (decision Q9) |
| Update check integrity | The security banner never fires for patcher-built releases and every release looks newer | `config/release.conf` is the only source of the baked tag; `fork-dev` builds say so and skip update and security notices; `smoke.sh` rejects a tag that does not match the upstream version and checks a release tag is in the bundles | Implemented (R-1). Test: `forkReleases.spec.ts`, `smoke.sh` |
| Update check reach | Users with the check off (the default) never see an ordinary update notice | The first popup asks once, with neither answer preselected. Checks stay off unless the answer is Yes. Release security notices stay independent of that choice | Implemented locally (B-3). A compromised build can ignore its own checker; the GitHub advisory stays the reliable channel |
| Supply chain: release integrity | A tag or release is replaced or forged; an artifact cannot be traced to a commit | Commits are SSH-signed (40 of 47; the 7 earliest are unsigned); `r19` is the only annotated, signed tag; no ruleset or tag protection; `build-info.json` lacks the fork tag and commit | **Open (V-2, V-3, R-3).** Planned: annotated signed tags, tag/branch ruleset, signed-commit requirement, provenance attestation, richer `build-info.json` |
| Supply chain: CI | A mutable action tag or a broad token runs attacker code with write access | Both workflows set `permissions`, pin actions by commit SHA and check out with `persist-credentials: false` | Implemented (S-1). **Open:** zizmor does not run in CI |
| Supply chain: dependencies | Vulnerable upstream packages or an altered registry package | `--frozen-lockfile` integrity check; install scripts disabled; the public-npm packages are published by Proton's bot | Upstream lockfile has 26 packages with advisories, none added by the fork; dompurify (HIGH) is not reachable because upstream never sets `SAFE_FOR_TEMPLATES`. `--trust-lockfile` skips pnpm's lockfile policy checks (S-3, S-4) |
| Reproducibility | A local build cannot be compared to the release | Catalog hashes and `checksums.sha256` | `DATE_VERSION` comes from `SOURCE_DATE_EPOCH`, which `smoke.sh` sets to the upstream commit time (R-2). **Open:** no CI job compares two builds |
| Unexpected tabs | Account operations open tabs the user did not ask for | Onboarding navigation is skipped while a switch or add is running, and a successful add closes that login tab | Implemented locally (B-7). Live tab check stays for the later manual batch |
| Operator error | Wrong account signed out, or all accounts signed out by accident | Per-account sign-out asks for confirmation naming the email; "Sign out all" needs a second click that names the account count and disarms after 5 seconds; rows show the email first | Implemented (B-4, B-11). Test: `fork-accounts.spec.tsx` |
| Passkey coexistence | Correct WebAuthn routing | Not modified; relies on upstream per-session routing | Unchanged upstream behavior |
| Passkey coexistence | Correct RP ID mapping | Not modified; relies on upstream | Unchanged upstream behavior |
| Passkey coexistence | No shared passkey store | Not modified; relies on upstream | Unchanged upstream behavior |
| Passkey coexistence | No passkey overwrite across accounts | Not modified; relies on upstream | Unchanged upstream behavior |
| Passkey coexistence | No passkey autofill bleed-through | Not modified; relies on upstream | Unchanged upstream behavior |

## Assumptions

- The browser profile and extension storage are protected by the operating system and browser.
- The Proton backend authenticates and issues tokens correctly.
- The user does not run a compromised or modified build of this extension.
- The upstream tag `proton-pass@1.45.0` is the reviewed baseline.
- GitHub (account, repository and `api.github.com`) is trusted by the opt-in update check until the status file is signed.
- The user chooses to set an unlock lock; the upstream default is None.
- A script compromise on a Proton origin covered by `externally_connectable` is outside this fork's threat model, because upstream already trusts those origins.

## Non-goals

- Securing the Proton backend or account infrastructure.
- Replacing upstream's encryption or lock adapters.
- Account switching on Safari (on hold). Firefox is supported and builds green; its manual smoke test is pending.
- Protecting against a full compromise of the browser profile or the extension's own context.
- Compatibility with older builds of this fork; there is no migration layer.

## Residual risks

- The fork persists token sets for every saved account, increasing the blast radius of a local profile compromise. This is the intended feature, not a protection change.
- The add intent is bound to fork state, tab ID and expiry, but not to the fork selector, which Proton assigns when the login tab is created.
- The shared `SessionsProvider` filter (`useAvailableSessions`, `UserID` instead of `LocalID`) lives in a package also used by web and desktop. Those targets are not built here, so it requires cross-target verification.
- Whether Proton invalidates the previous refresh token on rotation was not verified; the token-lifecycle fix assumes it does.
- `verify_source` checks the patched files only; it does not hash upstream files or dependency lockfile integrity beyond `--frozen-lockfile`.
- Tokens of every saved account are plaintext in `storage.local` (as upstream's `ps`); registry metadata (email, display name) is plaintext too.
- The default "Unlock with: None" leaves saved accounts open to anyone using the unlocked browser profile.
- A compromised build can ignore its own security check; the check protects users of intact old builds.
- Switching reboots the target account from scratch (5-12 s in the live test). Any future in-memory cache of a parked account's decrypted state would be a new exposure and needs its own entry here.
- Live coverage is partial: Copy token, Sign out all, two non-empty vaults and per-account autofill were not exercised, and the two-account test ran on Chrome only.
- No independent third-party penetration test has been performed.
- A Proton security release needs a new validated catalog before this fork follows it.

## How each claim is checked

| Claim | Check |
| --- | --- |
| Registry serialization and clear race | `pnpm --filter @proton/pass exec vitest run lib/auth/multiSessions` |
| Account operations and lifecycle | `pnpm --filter proton-pass-extension exec vitest run src/app/worker/services/auth` |
| Security-relevant code anchors | `scripts/seams.sh` |
| Catalog hashes and pinned upstream commit | `scripts/patcher.sh verify` |
| Reproducible build | `scripts/patcher.sh run proton-pass@1.45.0` plus CI (planned: double build with identical `checksums.sha256`) |
| Registry never drops a queued write (C-1) | `multiSessions.spec.ts` "queued writes"; worker-level `auth.switch.spec.ts` |
| Switcher messages reject non-extension origins (C-2) | `channel.fork.spec.ts`; `seams.list` anchor |
| Release build has no token-copy action (B-1) | `smoke.sh` rejects `Copy token` in a non-dev `dist/` |
| Baked tag parses (R-1) | `forkReleases.spec.ts`; `smoke.sh` tag check |
| Status file is validated (C-3) | `forkReleases.spec.ts` malformed-file cases |

## Testing strategy

- Unit tests: `packages/pass/lib/auth/multiSessions.spec.ts` (8 tests) cover storage, deduplication, persistence, refresh patching, account removal and the clear-vs-hydrate race.
- Worker tests: `auth.service.spec.ts` and `auth.service.integration.spec.ts` (126 tests). They do not exercise `switchAccount`, `signOutAccount`, `parkActiveAccount`, `resumeAccount`, `saveAccount` or the add-account fork path (T-1); `auth.service.ts` plus `forkReleases.ts` reach 36% statements, upstream code included.
- Seam verification: `scripts/seams.sh` checks 40 semantic anchors before building.
- Build: `scripts/smoke.sh` runs tests, builds and asserts the manifest.
- Automated scans (2026-12-08): gitleaks and trufflehog (no secrets), shellcheck, semgrep, zizmor, actionlint, osv-scanner and web-ext lint; the built manifest is identical to upstream. Raw results are in the scan report.
- Live test (2026-12-08, Chrome): sign-in, add account, four A to B switches, extension reload, per-row sign-out. No console errors or token-like values in the service worker.
- Adversarial review: three independent audits were run against authentication, lifecycle/concurrency and supply-chain isolation. Findings were fixed and re-audited until the last audit returned `NOT DISPROVED`.

## Versioning and change control

- Baseline: `proton-pass@1.45.0`, commit `dff435a6bfd387b7b70b5303427751a4dc291b74`.
- Patches are numbered and applied with `git apply --3way`.
- `patches/catalog/proton-pass@1.45.0.json` pins the upstream commit and every patch hash.
- `config/fork.conf` sets the newest validated release.
- Release tags use `fork-<upstream>-rN`. Proposed rules (see [releases.md](../maintainer/systems/releases.md)): `rN` changes only when extension output changes; the series restarts at `r1` on an upstream bump; tags are annotated and SSH-signed; `config/release.conf` is the single source of the baked tag; releases start as pre-releases and the update check ignores them.
- `scripts/patcher.sh run <tag>` reproduces the build; CI runs it on every push and pull request.
- A new upstream tag is patchable only after a catalog entry is added and a full run is green.

## References

- [security.md](./security.md) — guarantee, evidence and residual risks
- [seams.md](./seams.md) — patch design and exact anchors
- [decisions.md](./decisions.md) — design decisions
- [troubleshooting.md](./troubleshooting.md) — known issues and fixes
- [SECURITY.md](../SECURITY.md) — vulnerability reporting
