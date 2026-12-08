# Threat model

This document describes the security assumptions and controls introduced by the multi-account switcher. It is not a claim that the fork is flawless; the limits are stated explicitly.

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
- Safari (unverified, on hold: macOS 13+, native wrapper, no test machine); Firefox is enabled but its manual smoke test is pending,
- third-party dependencies beyond their pinned versions.

## Assets

| Asset | Where it lives | Protection |
| --- | --- | --- |
| Active session | in-memory `authStore`, mirrored to `ps` in `storage.local` | Upstream `EncryptedAuthSession` envelope |
| Saved sessions | `switch:sessions` in `storage.local`, one entry per `UserID` | Same upstream envelope, copied unchanged from `ps` |
| Lock configuration | stored with each account's session | Upstream lock adapters; every resume of a saved account (switch, sign-out fallback, failed add rollback) locks it like a browser start, and a newly added account keeps its own lock |
| Account list | worker registry, mirrored to UI by message | Metadata only: `DisplayName`, `PrimaryEmail`, `UserID`, `UID`, `lastUsedAt` |
| Build artifacts | `versions/<tag>/<target>/` and CI artifacts | `checksums.sha256`, `build-info.json`, catalog hashes |

## Trust boundaries

- **Browser extension origin**: `browser.storage.local` is isolated to this extension. Web pages and other extensions cannot read it through normal APIs.
- **Worker vs. UI**: the UI never mutates sessions. It sends `AUTH_ACCOUNT_ADD`, `AUTH_ACCOUNT_SWITCH`, `AUTH_ACCOUNT_LOGOUT` and `AUTH_SESSIONS`; the worker validates every request.
- **Upstream Proton**: login, refresh, revoke and user lookup are upstream's APIs. This fork does not add endpoints or change their payloads.
- **Build inputs**: upstream tag `proton-pass@1.45.0` plus the catalogued patches. The catalog pins the upstream commit and every patch hash.

## Threats and controls

| Category | Threat | Control in this fork | Status |
| --- | --- | --- | --- |
| Session isolation | One account's tokens leak into another account's session | `authStore` is cleared before every switch; `onSessionRefresh` and `onSessionPersist` are UID/account-epoch guarded; `setSession` only writes truthy fields | Implemented; audited through r18 |
| Session isolation | A signed-out account is restored | `clear()`/`remove()` are serialized; `blocked` prevents in-flight writes; `onLogoutComplete` preserves only what switching needs | Implemented; audited through r18 |
| Authentication boundary | A second account is added without authorization | `AUTH_ACCOUNT_ADD` creates a one-shot intent bound to fork state, tab ID and a five-minute expiry; `onForkConsumeStart` only relaxes `CONFLICT` for that exact intent | Implemented; selector binding is a documented residual risk |
| Authentication boundary | Reuse of an add intent | Intent is nulled before consumption; cancel, failure, reauth and error all clear it | Implemented; audited through r18 |
| Token lifecycle | Rotated refresh tokens are lost for parked accounts | `onSessionRefresh` patches the registry before writing `ps`; both writes are guarded by UID and account epoch. A refresh during an account operation is held in memory and applied to that account's registry entry afterwards | Implemented; audited through r18 |
| Token lifecycle | A revoked account remains usable | Failed resume with an invalid session removes the entry and notifies; `signOutAccount` revokes with that account's own tokens | Implemented; audited through r18 |
| Session lifecycle | Interrupted switch leaves half-switched state | Operations are serialized; `switchAccount` rolls back to the previous account; both accounts' blobs are restored on failure | Implemented; audited through r18 |
| Worker restart | In-memory state is lost | Registry and active `ps` live in `storage.local`; `hydrate()` and `sync()` run on init | Implemented; audited through r18 |
| UI state integrity | Cached vault data survives an account switch | Worker reboots its store on a switch; `AUTH_CHANGED` re-initializes clients on a real UID change | Implemented; audited through r18 |
| UI state integrity | UI acts on a session the worker has not activated | The switcher only calls worker messages; worker validates the target before activating | Implemented; audited through r18 |
| Storage safety | Saved accounts are lost or duplicated | Registry is keyed by `UserID`; duplicate entries collapse on load; persist writes are serialized | Implemented; audited through r18 |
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
| Passkey coexistence | Correct WebAuthn routing | Not modified; relies on upstream per-session routing | Unchanged upstream behavior |
| Passkey coexistence | Correct RP ID mapping | Not modified; relies on upstream | Unchanged upstream behavior |
| Passkey coexistence | No shared passkey store | Not modified; relies on upstream | Unchanged upstream behavior |
| Passkey coexistence | No passkey overwrite across accounts | Not modified; relies on upstream | Unchanged upstream behavior |
| Passkey coexistence | No passkey autofill bleed-through | Not modified; relies on upstream | Unchanged upstream behavior |

## Assumptions
## Assumptions

- The browser profile and extension storage are protected by the operating system and browser.
- The Proton backend authenticates and issues tokens correctly.
- The user does not run a compromised or modified build of this extension.
- The upstream tag `proton-pass@1.45.0` is the reviewed baseline.
- A script compromise on a Proton origin covered by `externally_connectable` is outside this fork's threat model, because upstream already trusts those origins.

## Non-goals

- Securing the Proton backend or account infrastructure.
- Replacing upstream's encryption or lock adapters.
- Supporting Firefox or Safari account switching in v1.
- Protecting against a full compromise of the browser profile or the extension's own context.
- Compatibility with older builds of this fork; there is no migration layer.

## Residual risks

- The fork persists token sets for every saved account, increasing the blast radius of a local profile compromise. This is the intended feature, not a protection change.
- The add intent is bound to fork state, tab ID and expiry, but not to the fork selector, which Proton assigns when the login tab is created.
- The shared `SessionsProvider` filter (`useAvailableSessions`, `UserID` instead of `LocalID`) lives in a package also used by web and desktop. Those targets are not built here, so it requires cross-target verification.
- Whether Proton invalidates the previous refresh token on rotation was not verified; the token-lifecycle fix assumes it does.
- `verify_source` checks the patched files only; it does not hash upstream files or dependency lockfile integrity beyond `--frozen-lockfile`.
- No independent third-party penetration test has been performed.
- A Proton security release needs a new validated catalog before this fork follows it.

## How each claim is checked

| Claim | Check |
| --- | --- |
| Registry serialization and clear race | `pnpm --filter @proton/pass exec vitest run lib/auth/multiSessions` |
| Account operations and lifecycle | `pnpm --filter proton-pass-extension exec vitest run src/app/worker/services/auth` |
| Security-relevant code anchors | `scripts/seams.sh` |
| Catalog hashes and pinned upstream commit | `scripts/patcher.sh verify` |
| Reproducible build | `scripts/patcher.sh run proton-pass@1.45.0` plus CI |

## Testing strategy

- Unit tests: `packages/pass/lib/auth/multiSessions.spec.ts` (8 tests) cover storage, deduplication, persistence, refresh patching, account removal and the clear-vs-hydrate race.
- Worker tests: `auth.service.spec.ts` and `auth.service.integration.spec.ts` (126 tests).
- Seam verification: `scripts/seams.sh` checks the semantic anchors in `patches/switcher/seams.list` before building.
- Build: `scripts/smoke.sh` runs tests, builds and asserts the manifest.
- Adversarial review: three independent audits were run against authentication, lifecycle/concurrency and supply-chain isolation. Findings were fixed and re-audited until the last audit returned `NOT DISPROVED`.

## Versioning and change control

- Baseline: `proton-pass@1.45.0`, commit `dff435a6bfd387b7b70b5303427751a4dc291b74`.
- Patches are numbered and applied with `git apply --3way`.
- `patches/catalog/proton-pass@1.45.0.json` pins the upstream commit and every patch hash.
- `config/fork.conf` sets the newest validated release.
- `scripts/patcher.sh run <tag>` reproduces the build; CI runs it on every push and pull request.
- A new upstream tag is patchable only after a catalog entry is added and a full run is green.

## References

- [security.md](./security.md) — guarantee, evidence and residual risks
- [seams.md](./seams.md) — patch design and exact anchors
- [decisions.md](./decisions.md) — design decisions
- [troubleshooting.md](./troubleshooting.md) — known issues and fixes
- [SECURITY.md](../SECURITY.md) — vulnerability reporting
