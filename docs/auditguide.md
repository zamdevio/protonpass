# 5-minute security audit guide

For reviewers who want to check the fork's claims without reading every patch.
Everything here is verifiable from the pinned source.

## 1. What changed, in one line each

| Patch | Files | What it does |
| --- | --- | --- |
| `01-multi-sessions-store` | `packages/pass/lib/auth/multiSessions.ts` (+ spec), `packages/pass/package.json`, `packages/pass/types/worker/state.ts` | Registry of saved accounts in `browser.storage.local`, keyed by `UserID`, with a serialized queue. |
| `02-switch-service` | `auth.service.ts` (+ spec), `lib/auth/multi-sessions.ts` | Worker account operations: add, switch, sign out, refresh/persist guards. |
| `03-switch-messages` | `types/messages.ts` | New internal message types. |
| `04-switch-ui` | popup/settings UI, `SessionsProvider`, `MenuDropdown`, `MenuUserPanel` | Switcher UI. Sends messages only. |
| `05-release-notice` | `forkReleases.ts` (+ spec), Releases tab, popup notice, `tools/env.ts`, `webpack.config.ts`, `globals.d.ts`, `switch.ts` | Opt-in update notice and the build tag. |

## 2. Storage map

All storage is the extension's own origin. Nothing is written to the page
context.

| Location | Key | Writer | Reader |
| --- | --- | --- | --- |
| `browser.storage.local` | `switch:sessions` | `multiSessions` (worker) | worker registry, popup/settings via `AUTH_SESSIONS`, Accounts "Copy token" |
| `browser.storage.local` | `switch:settings` | `multiSessions` (worker) | active account clipboard auto-clear, Security tab via `AUTH_SESSIONS` |
| `browser.storage.local` | `ps` | upstream, plus `resumeAccount` / `parkActiveAccount` | upstream boot, refresh/persist guards |
| `browser.storage.local` | `forceLock` | worker lock paths | upstream `shouldForceLock` |
| `browser.storage.session` | session keys | upstream, `onLoginComplete` | upstream boot |
| extension-page `localStorage` | `fork::releases::v1` | Releases tab / popup notice | Releases tab / popup notice |

`switch:sessions` entries are byte-for-byte upstream `EncryptedAuthSession`
objects: the same AES-GCM blob and digest that upstream keeps in `ps`. The
plaintext JSON around the blob (`UID`, `UserID`, `AccessToken`, `RefreshToken`,
lock fields) is upstream's own layout. See `docs/security.md` for the
implications.

## 3. Network egress

- No patch adds or changes an API endpoint, header or payload for Proton
  traffic.
- The only new outbound request is the opt-in release check
  (`applications/pass-extension/src/lib/forkReleases.ts`): `fetch` to
  `api.github.com` for the fork release list, `fork-status.json` and Proton's
  `proton-pass@` tags. It runs only when the user enabled it in
  Settings → Releases or pressed "Check now". It sends no session data.
- Revoking a removed account uses that account's own tokens with
  `sideEffects: false`.

## 4. Reviewer checklist

```bash
export PATH="/path/to/node26/bin:$PATH"
scripts/patcher.sh verify proton-pass@1.45.0       # patch hashes vs catalog
(source scripts/env.sh && verify_source proton-pass@1.45.0)  # tree vs source hashes
scripts/seams.sh                                   # 41 anchors still present
pnpm --filter @proton/pass exec vitest run lib/auth/multiSessions
pnpm --filter proton-pass-extension exec vitest run src/app/worker/services/auth src/lib/forkReleases.spec.ts
```

Then read the diff itself, smallest first:

```bash
git -C up diff HEAD -- packages/pass/lib/auth/multiSessions.ts
git -C up diff HEAD -- applications/pass-extension/src/app/worker/services/auth/auth.service.ts
```

Questions worth asking while reading `auth.service.ts`:

- Can one account's tokens be written into another account's `ps` or registry
  entry? (Look for UID and `accountEpoch` checks around every `await`.)
- Can a signed-out account be restored? (Look at `clear`/`remove` versus
  queued `put`.)
- Can a lock be skipped when an account is activated? (Every `resumeAccount`
  call passes `forceLock`; the add path uses upstream's `clientLocked`.)
- Is the add-account authorization one-shot and bound to the flow? (State,
  tab ID, five-minute expiry, cleared on consume/cancel/failure.)

## 5. Fork vs browser profiles vs stock extension

| | Stock extension (one account) | Multiple browser profiles | This fork |
| --- | --- | --- | --- |
| Memory isolation | One worker | Full OS process isolation per profile | One worker holds every saved session |
| Storage at rest | One session, OS/browser profile | One session per profile | Several token sets in one `storage.local` |
| Lock enforcement | Per profile session | Per profile | Per account at resume; one auth store at a time |
| Phishing surface | Extension origin | Extension origin per profile | Same extension origin, more accounts behind it |
| Update latency | Store updates | Store updates | Manual, pinned to a validated upstream tag |
| Failure blast radius | One account | One account per profile | A profile compromise reaches every saved account |

Be honest about the last row: browser profiles are stronger against local
compromise because each profile is a separate OS-level process with its own
storage. This fork trades some of that isolation for convenience. That is the
intended feature, and it is listed as a residual risk.

## 6. What this guide does not prove

- No third-party penetration test exists.
- Safari is unsupported and unverified; Firefox passes the tests but its manual
  smoke test is pending.
- The token-rotation behavior of Proton's backend is assumed, not verified.
- The registry keeps plaintext tokens next to encrypted blobs, as upstream
  already does for the active session.
