# Security notes

This fork changes how sessions are stored and switched. Read this before using it with vaults that matter.

## Session data

### What upstream does

Upstream `persistSession()` calls `encryptPersistedSessionWithKey()` (`packages/pass/lib/auth/session.ts`). It produces an `EncryptedAuthSession`:

- `keyPassword`, `offlineKD` and `sessionLockToken` are encrypted into `blob` with the account's client key (AES-GCM), with a SHA-256 integrity digest. The JSON they came from is not otherwise stored.
- The remaining fields — `UID`, `UserID`, `LocalID`, `AccessToken`, `RefreshToken`, cookies flag, lock mode and user labels — stay as plaintext JSON around that blob.
- The result is written to `browser.storage.local` under `ps`.

That is upstream's design, not ours.

### What this fork adds

`switch:sessions` holds one of those **same** `EncryptedAuthSession` objects per saved account, copied from the blob upstream has already encrypted. We do not introduce a second encryption scheme, and we do not store the master-password-derived fields outside the encrypted blob.

Consequences:

- The additional accounts are persistent across browser restarts. That is the point of the feature, and it means a local profile compromise exposes the same fields the active `ps` already exposes.
- Tokens in every saved account are plaintext inside extension storage, exactly as in upstream's active session. Anyone with local access to the browser profile can read them.
- The `blob` fields that enable offline unlock are still encrypted with the account's client key and integrity-checked on resume.
- `browser.storage.local` is isolated to this extension's origin. Web pages and other extensions cannot read it through normal APIs; the threat is local/profile compromise or a compromise of this extension's own code.

### What this fork does not do

- It does not send session data anywhere. The only new network calls are the same upstream login, revoke and refresh calls; revoking a removed account uses that account's own tokens and `sideEffects: false`.
- It does not store a second copy of the master password or offline verifier.
- It does not change upstream's lock adapters. One lock configuration follows the active account.

### Practical advice

- Use a browser profile you control, with OS-level login.
- Review `patches/switcher/*.patch` before trusting a build.
- Remove an account with its red sign-out icon if you stop using it; that revokes the server session where possible and drops its stored blob.
- If an account was signed out or its session revoked on Proton's side, its saved blob will fail to resume. Remove and re-add it.
- Report security issues in this fork to this repository, not to Proton.

## Add-account authorization

`Add account` is a one-time authorization, not a time window:

1. The worker builds the fork and opens its tab, then records the fork `state` and tab ID.
2. When the fork returns, the worker checks that the state and tab match and that the intent hasn't expired (five minutes).
3. The intent is cleared immediately, before the fork is consumed.
4. The one-shot flag is consumed by `onForkConsumeStart` and cleared again on success, reauth and error.

A fork that doesn't match that exact flow still gets upstream's `CONFLICT` response. There is no reusable "add" window left open after a login.

## Supply chain

The catalog pins the upstream commit and the sha256 of every patch. `git apply --3way` refuses a patch that no longer applies, so an upstream rename can't silently ship a half-patched extension.

Each build also produces `checksums.sha256` for every artifact in `versions/<tag>/`, plus `build-info.json` with the upstream commit, applied patches and build time. The `verify` GitHub Actions workflow rebuilds from a clean checkout on every push and pull request and publishes those files as an artifact. To check a build locally:

```bash
cd versions/<tag>
sha256sum -c checksums.sha256
```

The repository publishes patches and the builder, not a redistributed upstream checkout or a signed extension bundle.

## Audit follow-up

The table below records the adversarial cases raised during review and how they are handled.

| Case | Handling |
| --- | --- |
| Add account, only the intended flow | The worker builds the fork, records its state and tab ID, and clears the intent as soon as that fork arrives. A fork without a matching intent gets upstream's `CONFLICT`. |
| Repeated add attempts | A second Add account replaces the pending intent; the first tab's fork no longer matches its state and is rejected. |
| Cancel login | Closing the fork tab removes the intent and one-shot flag immediately via `browser.tabs.onRemoved`. |
| Login failure | The fork handler clears the intent and flag in its catch block, and resumes the previously active account. |
| Account switching | `switchAccount` checks the target exists, parks the active account, then resumes the target; the active UID must match before success. |
| Refresh-token rotation | onSessionRefresh binds to the refresh event UID, never re-reads ps blindly, and skips both writes if that UID is no longer active after an await. A refresh for A can no longer put A tokens into B session. |
| Overlapping refresh and switch | `onSessionPersist` uses the same active-UID guard, so a late write from the old account can't clobber the new account's `ps`. |
| Concurrent switches and forks | All account operations, including every fork consumption, run through one serialized queue. The switching flag is held for the whole operation so upstream local clear preserves ps. |
| Account removal | Removes the registry entry, revokes that session with its own tokens where possible, and clears ps if it still held that account. A late onSessionPersist only re-adds accounts still active or still registered, so a signed-out account cannot resurrect. |
| Browser restart | `ps` and the registry both live in `storage.local`; `ps` is always written last, so the active session is the freshest copy. A worker restart resumes it through the normal upstream path. |
| Worker terminates mid-switch | The target blob is already in `ps` and the registry; the next init resumes that account rather than a stale one. |

### Accepted risk

The add intent is bound to fork state, tab ID and a five-minute expiry, but not to the fork selector. Proton assigns the selector when the login tab is created, so the worker cannot know it in advance. A script compromise on the Proton origin that opened the tab could read the state from its own URL and present a fork. That origin is already trusted by upstream externally_connectable, so a full compromise there is outside this fork threat model.

### Verification against upstream drift

scripts/patcher.sh run now enforces the catalog upstream commit after cloning, then hash-checks the patched source tree against the catalog before the build. build-info.json records the measured commit, not the catalog claim. The CI workflow reproduces the same sequence from a clean checkout.

### What is still not proven

- No independent third-party audit or penetration test has been performed.
- The encrypted blob's key is fetched from Proton using the account's stored tokens, so a full compromise of this extension's context could still reach any parked account. This is the same trust boundary as upstream's active session.
- Browser-specific edge cases outside Chrome builds are out of scope for v1.
