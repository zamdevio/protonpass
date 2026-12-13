# Per-account security settings: implementation plan

> **Implemented locally** on 2026-12-14 as `patches/switcher/08-account-security.patch`. The live two-account check stays on the held manual list. Copied from the working drafts on 2026-12-08, with only the two cross-references above rewritten.

Repo: `/workspace/review/protonpass`, branch `fix/phase1-clear` (uncommitted), upstream `proton-pass@1.45.0` (dff435a), patches `patches/switcher/00-06`, patched tree in `up/`.
Status: plan only. No code, patch, tag or GitHub change comes with this document.
Related items: B-2 (lock prompt), B-8 (clipboard default), Q7, Q13 in [`questions.md`](./questions.md) and [`issuemap.md`](./issuemap.md); C-1, C-4, C-5 in [`../shipped/phase1fixes.md`](../shipped/phase1fixes.md).

File references are relative to `up/` and were read on this branch. "Verified" means read in code. "Hypothesis" means the code allows it but a test or live run has not confirmed it.

## Slices

Added 2026-12-08. The slices are PAS-0 to PAS-7 from the checklist in [`revocationstability.md`](./revocationstability.md) ("Per-account security settings plan (patch 08)"). Detail is in the numbered sections of this document.

| Slice | Goal | Detail | Status |
|-------|------|--------|--------|
| **PAS-0** | Reproduction run with logging for the inconsistent lock (H1-H5) | [1.3](#13-likely-causes-of-the-inconsistent-lock-ranked-none-proven) | Held for the later manual pass |
| **PAS-1** | Store: `switch:settings` keyed by `UserID`, queue integration, validation, second quarantine key | [2. Storage design](#2-storage-design) | Implemented locally |
| **PAS-2** | Worker: settings service split, `keepSettings`, awaited clears, `reload()`, alarm guard | [4. Switching](#4-switching) | Implemented locally |
| **PAS-3** | UI: Security tab header for the active account, other accounts read-only with "Switch to edit" | [3. Security tab UI](#3-security-tab-ui) | Implemented locally |
| **PAS-4** | Migration of the shared clipboard value to every saved account | [5. Migration](#5-migration) | Implemented locally |
| **PAS-5** | Sign-out and cleanup rules, orphan cleanup | [6. Sign-out and cleanup](#6-sign-out-and-cleanup) | Implemented locally |
| **PAS-6** | Patch 08, seams, catalog, docs, threat model | [7. Patch placement](#7-patch-placement) | Implemented locally |
| **PAS-7** | Live two-account test and retest of the "lock sometimes works" scenario | [8.5 Manual live test](#85-manual-live-test-two-accounts-chrome-or-edge-build-fork-dev) | Held for the later manual pass |

## 0. Summary of the design

- **Most of the requested state is already per account.** The lock mode, lock timeout, last-extend time, the lock token and the desktop/biometric lock fields live inside each account's `EncryptedAuthSession`, which is the same record `switch:sessions` stores per account. The fork does not copy them.
- **Only the clipboard auto-clear value is global.** It lives in the shared `settings` key, and that key is wiped on every switch. This is the real defect and the real new storage.
- **New store:** one key, `switch:settings`, a map keyed by `UserID`, owned by the existing registry store so it reuses the C-1 ticket queue. Schema version 1 holds `clipboard` only, and is extendable.
- **Lock changes stay upstream's job.** Creating, deleting, unlocking and changing the timeout of a lock all call Proton's API with the active session and need that account's PIN or password. The Security tab therefore edits the active account only. Other accounts are shown read-only with a "Switch to edit" button.
- **Switching keeps the existing rule:** every resume passes `forceLock: true`, so an account that has a lock always opens on its lock screen. An account with no lock opens directly, which is why the tab shows each account's lock state.
- **Migration:** the shared clipboard value is copied once to every saved account. The global key stays for non-security preferences and is no longer wiped on a switch or when another account is signed out.
- **Patch placement:** a new `08-account-security.patch`. Patches 01-06 keep their hashes.

## 1. Current state (verified in code)

### 1.1 Where each setting lives today

| Setting | Stored where | Scope | Server side | Reference |
| --- | --- | --- | --- | --- |
| Lock mode ("Unlock with") | `lockMode` field of the session JSON (`ps`, and the account's entry in `switch:sessions`); in-memory `authStore`; mirrored into Redux `settings.lockMode` at hydration | **Per account** | Session lock exists server-side per API session (`pass/v1/user/session/lock/check`); local mode is a cache that `checkSessionLock` corrects when online | `packages/pass/lib/auth/session.ts` L28-30, L66-76 (`SESSION_KEYS`); `store.ts` L139-141; `hydrate.saga.ts` L98-100 |
| Lock timeout (auto-lock after) | `lockTTL` in the same session JSON; Redux `settings.lockTTL` | **Per account** | Server keeps `UnlockedSecs`; local value is a mirror | `lock/session/adapter.ts` create/check; `reducers/settings.ts` L40 (`lockTTL` is *not* in `EXCLUDED_SETTINGS_KEYS`, L53) |
| Last extend time, retry count | `lockLastExtendTime`, `unlockRetryCount` in the session JSON | **Per account** | none | `service.ts` L580-585 (`syncLock`) |
| PIN lock token | `sessionLockToken`, inside the AES-GCM `blob` | **Per account**, encrypted | server verifies the PIN and returns the token | `session.ts` L45, L58; `lock/session/adapter.ts` `getPersistedToken` |
| Desktop/biometric lock | `desktopLockVerifier`, `desktopLockUserIdentifier` in the session JSON (extension uses `LockMode.DESKTOP`; `LockMode.BIOMETRICS` is desktop/web only) | **Per account** | desktop app holds the key | `session.ts` L46-47, L65-66; `LockSetup.tsx` L37-45 |
| Password lock material | `offlineKD` (encrypted), `offlineConfig`, `offlineVerifier` | **Per account** | none (offline gate) | `store.ts` `setSession` |
| Clipboard auto-clear | Redux `settings.clipboard.timeoutMs`, proxied to the global `settings` key in `storage.local` | **Global**, and wiped on switch | none | `reducers/settings.ts` L29; `worker/services/settings.ts` L25-38; `selectors/settings.ts` L32 |
| Other proxied preferences (autofill, autosave, theme, pause list, ...) | same global `settings` key | **Global**, wiped on switch | locale only | `reducers/settings.ts` L61-71 |
| Auto-lock timer | one browser alarm, `alarm::session-lock`, owned by the active account | Global alarm object, active account only | none | `auth.alarms.ts` L30, L140-148 |
| Clipboard clear timer | one alarm `clipboard::clear`; the copied value is kept in worker memory | Global | none | `lib/clipboard/service.ts`; `worker/services/clipboard.ts` L122-129 |
| `forceLock` flag | `storage.local` key `forceLock` | Global, not tied to an account | none | `auth.utils.ts` L8-35; `auth.service.ts` L275, L311, L411 |

Default for clipboard when the value is unset is "Never": `ClipboardSettings.tsx` L22 maps `undefined` to `TTL_NEVER`, and `ClipboardProvider.tsx` L78-82 shows a first-copy prompt when it is `undefined`.

### 1.2 What removes the `settings` key (`worker/services/settings.ts` L21)

`clear` at L20-23 removes the `settings` key. Its only caller is `onLogoutComplete` at `auth.service.ts` L302 (`void ctx.service.settings.clear()`). `onLogoutComplete` runs for every local teardown:

1. `parkActiveAccount` (L681-692), which every switch calls. Therefore **every switch wipes the global settings**.
2. Signing out the active account (`signOutAccount`, L817-880), after which the next saved account is resumed.
3. Sign out all, session-invalid failures, and any upstream logout.

The same function then runs `storage.local.clear({ preserve })` at L304-312. The preserve list holds `features`, `pass::qa`, `switch:sessions`, `switch:sessions:corrupt`, `switch:progress`, and `ps` plus `forceLock` while switching. `settings` is not in it, so the key is removed twice. The core settings service also drops its in-memory copy on `clear` (`lib/settings/service.ts` L28-31).

After a switch, the next boot calls `getSettings()` (`worker/store/index.ts` L109 -> `settings.resolve()`), which fails to read the key and falls back to `getInitialSettings()` (`lib/settings/service.ts` L38-43). The cache (`state`, `snapshot`, `salt`) is also gone, so the Redux settings come from defaults plus authStore values. `boot.saga.ts` L99-101 then writes those defaults back to the `settings` key. Consequence (code reading, not yet confirmed live): **a clipboard choice, and every other proxied preference, resets to its default each time you switch or sign out the active account**.

### 1.3 Likely causes of the inconsistent lock (ranked, none proven)

The previous report called the settings mix the likely cause. Reading the code, the picture is more specific.

- **H1. The lock really differs per account and nothing shows it.** After sign-in "Unlock with" is None (B-2), and the Security tab only shows the active account. An account with a PIN asks for it on every switch (`resumeAccount(userID, true)`, `auth.service.ts` L783, L797, L869; `service.ts` L237-239); an account without a lock never does. From the tab this looks like "sometimes works". Cheapest to confirm: record each account's lock mode before the test.
- **H2. Stale persisted lock fields from lost writes (C-1).** A lock created or extended on the active account is saved through `onSessionPersist` -> `multiSessions.put`. Before the C-1 fix, a queued put could be dropped, so the registry copy kept the old `lockMode`. A switch resumes from that copy: with a stale `NONE` the account opens without a prompt unless the online check (`service.ts` L244-256) catches it. The live test ran before the C-1 fix, so this needs a retest on this branch.
- **H3. A stale auto-lock alarm.** `alarm::session-lock` is one alarm for the whole worker. `clearAutoLock` runs unawaited (`void`, `auth.service.ts` L315) and the listener at L1158-1165 locks *whichever account is active when it fires* and sets the global `forceLock`. If the alarm of account A survives or is re-created around a switch, B is locked early; if A's clear lands after B's boot sets its own alarm, B never auto-locks. Timing dependent, which fits "sometimes".
- **H4. The global `forceLock` flag.** It is preserved across a switch (L311) and set by the startup handler, the alarm and `onLocked`. It is not tied to an account, so it only means "lock whatever is resumed next". It is correct for switching today (every resume forces it) but it cannot express "this account is locked, that one is not" after a worker restart mid-switch.
- **H5. Settings reset (section 1.2) read as a lock problem.** The clipboard and other settings reset on every switch, so the tab changes between accounts for a reason that is not the lock.

The plan below removes H3 and H5 by construction, makes H1 visible, and puts a test around H2 and H4. Step 0 of the delivery order is a reproduction run with logging before any fix is accepted.

## 2. Storage design

### 2.1 Keys

| Key | Value | Written by |
| --- | --- | --- |
| `switch:sessions` (existing) | accounts, tokens, lock fields, pending revokes | `multiSessions.ts` |
| `switch:settings` (new) | `AccountSettingsPayload` | `multiSessions.ts` (same store) |
| `switch:settings:corrupt` (new) | raw unreadable value, kept like `switch:sessions:corrupt` | `multiSessions.ts` |
| `settings` (existing, global) | non-security preferences only; `clipboard` and `lockTTL` are no longer written to it | `worker/services/settings.ts` |

All three new/kept keys are added to the `storage.local.clear({ preserve })` list in `onLogoutComplete` and to `StorageData` in `types/worker/state.ts`, next to `switch:sessions`.

### 2.2 Schema

```ts
type AccountSettingsEntry = {
    clipboard?: { timeoutMs: ClipboardTTL };   // absent = never chosen (upstream "ask on first copy")
    updatedAt: number;                          // ms; informational
};
type AccountSettingsPayload = {
    version: 1;
    migrated?: true;                            // set once the shared value has been copied (section 5)
    accounts: Record<string /* UserID */, AccountSettingsEntry>;
};
```

Why one key and not `switch:settings:<UserID>`: one hydrate, one quarantine key for corruption, one `clear`, one place for orphan cleanup, and no key enumeration (`storage.local` has no prefix query without reading everything). Entries are tiny; write amplification is irrelevant.

Why a separate key and not a field on each `switch:sessions` entry: token refreshes rewrite `switch:sessions` constantly. A `put` replaces the entry object (`multiSessions.ts` L195), so a settings field on it would be dropped by an older build and could be lost to any writer that does not carry it. A separate key also leaves rollback trivial (section 5.3).

Lock values are not duplicated. `toMetadata` (`multiSessions.ts` L71-81) gains read-only `lockMode` and `lockTTL` copied from the session it already receives, so the Security tab can show a lock badge per saved account without new storage. They are display hints, never authority (section 2.5).

### 2.3 Validation (on read and on write)

- The payload must be an object with `version === 1` and an `accounts` object; anything else is quarantined (section 5.4).
- Keys are validated: non-empty string, at most 128 characters, and not `__proto__`, `constructor` or `prototype`. The map is built into a `Map` or a null-prototype object so a hostile key cannot pollute it.
- Each entry is validated field by field. `clipboard.timeoutMs` must be one of the `ClipboardTTL` values (`-1`, `15000`, `60000`, `120000`). An invalid entry is dropped and the rest are kept (a bad entry must not wipe the other accounts' settings). `updatedAt` must be a finite number or is replaced.
- Unknown fields are removed on write. A cap of 50 accounts bounds the size.
- On read, entries whose `UserID` is not in the registry and is not the active account are dropped (orphan cleanup, section 6.3).

### 2.4 Write queue (reuse of the C-1 design)

The settings map is a second payload inside `createMultiSessionsStore`, so it shares `run`, the `ticket` counter, `clearedAt` and `removedAt` (`multiSessions.ts` L101-119). New methods:

- `getSettings(userID)` -> entry or `undefined`, through `run`, after hydration.
- `setSettings(userID, patch, guard?)` takes a ticket at call time, returns early if `cancelled(userID, at)` or if `guard()` is false when the write runs, then updates the in-memory map and persists `switch:settings`. A write for a `UserID` that is neither in the registry nor the active account is ignored, so an in-flight edit cannot resurrect a signed-out account.
- `remove(userID)` also deletes that account's settings entry and persists both keys; `clear()` empties both. Both keep the existing rule that they win over every write called before them.
- `hydrate()` loads both keys in one queued task.

Crash safety: `switch:sessions` is written first, `switch:settings` second. A crash between them leaves an orphan settings entry, which the next hydrate drops.

### 2.5 At-rest protection and what is stored

- Tokens are plaintext in `storage.local`; only `keyPassword`, `offlineKD` and `sessionLockToken` are inside the AES-GCM blob (`docs/threats.md` L28-31). Per-account settings sit at the same level as the session JSON fields (`lockMode`, `lockTTL`), also plaintext. They are preferences, not secrets, so they get no extra encryption.
- Never stored in `switch:settings`: PIN, password, any hash or verifier, lock token, key material. A test asserts the serialized payload contains only the whitelisted keys.
- Integrity: a local attacker who can edit `storage.local` can already edit `lockMode` in `ps`. The control stays upstream's: on resume `checkSessionLock` compares the server's lock with the local mode and forces the session lock if they differ (`service.ts` L244-256). That check needs the network. Offline the local mode is trusted, exactly as upstream. This is documented as a residual limit in `docs/threats.md`; the fork does not add a new integrity mechanism.

### 2.6 What upstream keeps doing

| Concern | Owner |
| --- | --- |
| Registering a lock, the PIN code, unlock attempts, the 3-attempt logout, the server TTL, forced lock on the server | Upstream (`lock/session/*`, `service.ts`) |
| Persisting `lockMode`, `lockTTL`, token into the session JSON | Upstream (`persistSession`, `syncLock`) |
| Copying that session JSON into the registry | Fork (`saveAccount` in `auth.service.ts`, already in patch 02) |
| Clipboard auto-clear value per account, its load on switch | Fork (new) |
| Showing the active account's controls | Upstream components, reused |
| Showing a summary of the other accounts | Fork (new) |

## 3. Security tab UI

### 3.1 Behaviour

- The tab keeps upstream's three panels (`LockSettings`, `ExtraPassword`, `Clipboard`) in `Views/Security.tsx` L10-17. They read the Redux state of the **active** account.
- **Edit scope: active account only.** Lock create/delete/unlock needs the PIN or password of that account and calls the API with that account's session. Editing another account's lock would mean building a second authenticated flow outside upstream's lock service, with no way to verify the PIN safely. The clipboard value could be edited for any account (it is local), but a second edit path for one control costs more than it saves; it is listed as an open question.
- A new fork component `AccountSecurityHeader` renders above the panels:
  - A line naming the account: `Security settings for <email>` using `getAccountLabel` (email first, name beside it, same helper the Accounts tab uses). The active-account marker matches the Accounts tab.
  - A short note: `Lock, auto-lock and clipboard settings belong to each account. Changing them here affects only <email>.`
- Under the panels, `OtherAccountsSecurity` lists the other saved accounts, one row each: email, lock badge (`No lock`, `PIN`, `Password`, `Desktop biometrics`), auto-lock time, clipboard value, and a `Switch to edit` button that calls `switchAccount(UserID)`. Rows are read-only. The lock badge comes from the registry metadata (section 2.2); the clipboard value from the `switch:settings` entry through the existing `AUTH_SESSIONS` payload, which gains an optional `security` object per session.
- While `switch:progress` is set, the tab renders the existing overlay (patch 04) and the panels stay mounted but disabled, so a half-loaded account's controls cannot be edited.
- With one account the header still names it and the other-accounts list is hidden.

### 3.2 Reused upstream components

`SettingsPanel` (title, subtitle), `LockSetup` and `LockTTLField` through `LockSettings`, `ClipboardSettings`, `Banner`, `ConfirmationPrompt` (switch confirmation if needed), `useAllSessions`, `useAuthStore`, `usePassCore().switchAccount`, `getAccountLabel`. Upstream panel titles ("Unlock with", "Clear clipboard after") are shared with web/desktop, so the fork does not edit them; the header supplies the account name. The only upstream-file hunk is two lines in `Security.tsx` (import and element).

## 4. Switching

### 4.1 Load path

1. The switch runs unchanged: `switchAccount` -> `parkActiveAccount` -> `resumeAccount(userID, true)`.
2. `onLogoutComplete` keeps the global `settings` key and `switch:settings` when `switching` is true, or when the registry still has at least one account (sign-out of the active account while others remain). It clears the global key only when no saved account remains (sign out all, last account), after removing that account's settings entry. It drops the in-memory settings copy through a new `settings.reload()` (an in-process `state.delete(-1)` on the core service map, `lib/settings/service.ts` L19-21), so account A's clipboard cannot be served from memory to B.
3. On boot, `hydrate.saga` calls `getSettings()` -> `settings.resolve()`. The extension settings service now builds the result as: global `settings` JSON + defaults, then the active account's `switch:settings` entry for the security keys (`clipboard`). The active account is `authStore.getUserID()`, which `resumeSession` has already set.
4. `onSettingsUpdated` -> `settings.sync(update)` splits the update: `clipboard` goes to `setSettings(userID, ...)`, the rest to the global key. The `userID` is captured when `sync` starts and checked again after each await (`authStore.getUserID() === userID`), the same pattern as `refreshSession`. A late write for the previous account lands in that account's slot or is dropped, never in the new account's.
5. Content scripts and pages get the merged `ProxiedSettings` in the init payload and `SETTINGS_UPDATE` broadcast, as today. When nobody is signed in, `resolve()` returns the global key only (no clipboard override).

### 4.2 Locked accounts

- Every resume in the fork passes `forceLock: true`, and `login` honours it whenever the target's own `lockMode` is not `NONE` (`service.ts` L237-239). A PIN, password or desktop-biometric account therefore opens on its lock screen after every switch, including a switch back to the account the user just left. No new prompt code is needed. The plan adds tests that pin this behaviour (section 8).
- An account whose `lockMode` is `NONE` opens directly. That is the upstream default and the B-2 decision (prompt when a second account is added). The Security tab summary makes the state visible.
- The `forceLock` flag stays global. Making it per-account touches six upstream sites (`auth.utils.ts`, `activation.ts`, `auth.service.ts` L275, L311, L411, L1163, alarm listener) and is not needed for correctness: its only meaning is "lock whichever account is resumed next", and the fork resumes one account at a time. The one fork change is H3: the alarm listener (L1158-1165) checks that the active account's `lockLastExtendTime + lockTTL` has actually passed before it force-locks, and otherwise re-arms for the remaining time. That makes a stale alarm from the previous account harmless.
- The `void` calls in `onLogoutComplete` (`clearAutoLock`, `clearAutoResume`, `resetAutoResume`, `settings.clear`) become awaited, so a clear can no longer land after the next account's boot has armed its own alarm.

### 4.3 Clipboard timers carried over

The clear alarm and the copied value are worker-level and are not cleared by a switch. A value copied from account A is still cleared on A's schedule after switching to B; this is the safe behaviour, since the secret is already on the clipboard. A new copy under B calls `autoClear`, which resets the alarm and uses B's value (`lib/clipboard/service.ts` L21-29). A's "Never" (`-1`) leaves no timer. The plan keeps this and adds a test. Noted but out of scope: for delays of one minute or longer the alarm survives a service-worker restart but the in-memory `clipboardValue` does not, so the clear is skipped after a worker restart (upstream behaviour).

### 4.4 Race conditions and how each is handled

| Race | Handling |
| --- | --- |
| Settings edit for A in flight while switching to B | userID captured at call time and re-checked after awaits; ticket and `removedAt` in the store; write goes to A or is dropped |
| Settings edit for A after A is signed out | `setSettings` ignores unknown UserIDs; `remove` wins over earlier writes |
| Stale in-memory settings served to B | `reload()` on every teardown |
| B boots before A's settings write is flushed | reads go through the same queue (`getSettings`), so they see A's write first |
| Worker restart mid-switch | No "active pointer" key exists. The active account is whatever `ps` says, so settings are looked up by that `UserID` on the next boot |
| Stale auto-lock alarm of the previous account | awaited clears plus the elapsed-time check in the alarm listener |
| Two rapid switches | existing `serialize` account queue; settings reads/writes are per `UserID`, so interleaving cannot mix accounts |
| `switch:progress` overlay vs. editing | panels disabled while the overlay is shown |

## 5. Migration

### 5.1 First run

Runs once per worker start, after `multiSessions.hydrate()`, in the auth init path (inside the serialized account queue). Conditions: `switch:settings` is absent or has no `migrated` flag, and the global `settings` JSON has `clipboard.timeoutMs`.

1. Read the global `settings.clipboard`.
2. For every saved account in the registry (and the active account from `ps`), create an entry with that value if the account has no entry yet.
3. Write `switch:settings` with `migrated: true`.
4. Strip `clipboard` and `lockTTL` from the global key on its next `sync` (not as a separate destructive write).

If no global clipboard value exists, the store writes `{ version: 1, migrated: true, accounts: {} }` so the check never repeats. Accounts added later start with no entry (upstream "ask on first copy"), which keeps B-8 unchanged. The global key is not used as a template for new accounts.

Why copy to all accounts: the shared value is what the user saw until now, and the active account is not necessarily the one that set it (the key was reset on every switch). Copying keeps behaviour identical on day one and lets the user diverge per account afterwards.

### 5.2 Other global preferences

Autofill, autosave, theme and the pause list stay in the global key as device-level preferences and are no longer reset by a switch (section 4.1). This is a behaviour change from the current branch and is flagged as an open question.

### 5.3 Rollback

An older build ignores `switch:settings`. The new build does not delete the old global `clipboard` value during migration; it disappears from the global key only the next time settings sync after upgrade. After a rollback the old build re-asks for the clipboard value on first copy. Nothing else breaks: `switch:settings` stays on disk untouched, and a re-upgrade finds `migrated: true` and uses it without reseeding. A downgrade never rewrites `switch:sessions`.

### 5.4 Corrupt data (consistent with C-5)

- Unreadable JSON or a wrong-shape payload: the raw value moves to `switch:settings:corrupt` (kept through logout), the in-memory map starts empty, and a one-time notice reads `Security settings for saved accounts could not be read and were reset. A copy was kept on this device.` Defaults apply (upstream "ask on first copy"); no lock data is affected because it lives in `switch:sessions`.
- A single bad entry is dropped, the others are kept, and the same notice fires once.
- The notice uses the existing `takeCorruption`-style flag and `auth-accounts-unreadable` pattern with a new key `auth-settings-unreadable`.
- A corrupt `switch:settings` never blocks sign-in, switch or unlock.

## 6. Sign-out and cleanup

### 6.1 What each path removes

| Action | Registry entry | `switch:settings` entry | Global `settings` | Other accounts |
| --- | --- | --- | --- | --- |
| Sign out another account | removed | that entry only | untouched | untouched |
| Sign out the active account (others remain) | removed | that entry only | **kept** (was wiped) | untouched |
| Sign out the last account | removed | removed | cleared | n/a |
| Sign out all | `clear()` | `clear()` | cleared | all removed |
| Switch | unchanged | unchanged | **kept** (was wiped) | untouched |
| Session invalid / revoked elsewhere | removed | that entry only | kept if others remain | untouched |

### 6.2 Implementation points

- `signOutAccount` already calls `multiSessions.remove(target)`; because `remove` now deletes the settings entry through the same queue, no call site needs a second call.
- `onLogoutComplete` gets `keepSettings = switching || multiSessions.list().length > 0`; when true it skips `settings.clear()` and adds `'settings'` to the preserve list; always adds `switch:settings` and `switch:settings:corrupt`.
- A removed account's pending revoke (C-4) does not touch settings; its entry is already gone.

### 6.3 Orphans

On hydrate, entries whose `UserID` is not in the registry (and is not the account in `ps`) are dropped and the cleaned map is persisted. This covers a crash between the two writes in section 2.4 and a downgrade that removed accounts.

## 7. Patch placement

New `patches/switcher/08-account-security.patch`. Patches 00-07 and their catalog hashes stay unchanged, the diff of this feature is reviewable alone, and dropping 08 removes the feature. 08 applies on top of 07 and may edit files that 01-04 and 07 create.

| File | Kind | Change |
| --- | --- | --- |
| `packages/pass/lib/auth/multiSessions.ts` (+ `multiSessions.spec.ts`) | fork-owned (01) | settings map, queue integration, validation, migration helper, `lockMode`/`lockTTL` in metadata, orphan cleanup, second quarantine key |
| `packages/pass/lib/auth/switch.ts` | upstream file, already patched (05) | `SwitchableSession` gains optional `lockMode`, `lockTTL`, `security` |
| `packages/pass/types/worker/state.ts` | upstream file, already patched (01) | `switch:settings`, `switch:settings:corrupt` in `StorageData` |
| `applications/pass-extension/src/app/worker/services/settings.ts` | upstream file | split `read`/`sync`/`clear`, add `reload()` (about 30 lines) |
| `applications/pass-extension/src/app/worker/services/auth/auth.service.ts` (+ `auth.switch.spec.ts`) | upstream file, already patched (02) | `keepSettings` logic, preserve list, awaited clears, `reload()` call, migration call, alarm-listener elapsed check, corrupt notice |
| `applications/pass-extension/src/app/pages/settings/Views/Security.tsx` | upstream file | two lines: header and other-accounts list |
| `applications/pass-extension/src/app/pages/settings/Views/AccountSecurity.tsx` (+ `src/tests/fork-security.spec.tsx`) | new fork file | `AccountSecurityHeader`, `OtherAccountsSecurity` |
| `applications/pass-extension/src/types/messages.ts`, `worker/channel.ts` | upstream, patched (03) | no new message; the existing `AUTH_SESSIONS` response carries the extra optional fields; `strictOriginCheck` unchanged |

Rebase cost: three upstream files get new hunks (`settings.ts`, `Security.tsx`, one more region of `auth.service.ts`). `settings.ts` and `Security.tsx` are small and stable upstream; `auth.service.ts` is already the highest-drift file.

`seams.list` additions (semantic anchors, no line numbers):

- `packages/pass/lib/auth/multiSessions.ts` -> `MULTI_SESSIONS_SETTINGS_KEY`
- `packages/pass/lib/auth/multiSessions.ts` -> `setSettings:`
- `applications/pass-extension/src/app/worker/services/settings.ts` -> `reload:`
- `applications/pass-extension/src/app/worker/services/settings.ts` -> `switch:settings` (or the helper name that reads it)
- `applications/pass-extension/src/app/worker/services/auth/auth.service.ts` -> `const keepSettings`
- `applications/pass-extension/src/app/worker/services/auth/auth.service.ts` -> `MULTI_SESSIONS_SETTINGS_KEY`
- `applications/pass-extension/src/app/pages/settings/Views/Security.tsx` -> `AccountSecurityHeader`
- `applications/pass-extension/src/app/pages/settings/Views/AccountSecurity.tsx` -> `OtherAccountsSecurity`

Catalog and docs: `patches/catalog/proton-pass@1.45.0.json` gets the 08 entry (file, sha256) and the new files in `files`; `docs/seams.md` patch table and registry section; README patch table; `docs/threats.md` rows for lock state per account, settings integrity and the new residual limit; `PLAN.md` status for B-2, B-8, Q7, Q13 (switching reboot unchanged, so Q13 stays "keep the full reboot"). `config/release.conf` stays `fork-dev` until the release commit.

## 8. Tests

### 8.1 Unit: `multiSessions.spec.ts`

1. `setSettings` then `getSettings` round-trips; two accounts keep separate values.
2. `put(A); setSettings(A); put(B)` keeps A's settings (the C-1 ordering applies to the second key).
3. `setSettings(A)` queued, then `remove(A)`: stays removed (ticket cancellation). `setSettings(A)` after `remove(A)` is ignored for an unknown account.
4. `clear()` empties both keys; pending revokes are kept (existing rule).
5. Validation: invalid `timeoutMs`, `__proto__` key, oversize map, wrong `version`, non-object entry. A bad entry is dropped and others survive.
6. Unreadable JSON and wrong shape go to `switch:settings:corrupt`; `takeCorruption`-style flag fires once.
7. Orphan entries are dropped on hydrate.
8. Migration: seeds every account once, sets `migrated`, is idempotent, does not run when the global value is absent, does not overwrite an existing entry.
9. The serialized payload contains only whitelisted keys and no token or lock secret.
10. `toMetadata` carries `lockMode` and `lockTTL` and nothing secret.

### 8.2 Worker: `auth.switch.spec.ts` and a new `settings.spec.ts`

1. `sync` writes `clipboard` to the active account's entry and not to the global key; the global key has no `clipboard` or `lockTTL`.
2. `resolve` merges global + the active account's entry; with no session it returns the global value.
3. Switch A -> B: B boots with B's clipboard, A's value is untouched; switching back restores A's value.
4. In-flight `sync` for A while a switch to B starts: A's entry changes, B's does not.
5. `onLogoutComplete` while switching keeps `settings`, `switch:settings`, `switch:settings:corrupt`, `ps`, `forceLock`.
6. Sign out the active account with another saved: global `settings` kept, only that entry removed. Sign out the last account: global cleared. Sign out all: both stores cleared. Sign out another account: only its entry removed.
7. `reload()` drops the in-memory copy (no stale value after switch).
8. Lock behaviour: switching into an account with `lockMode` PIN resumes with `forceLock` and ends locked; into `NONE` it opens; stale registry `lockMode` is corrected when `checkSessionLock` reports a lock (H2); lock creation followed by an immediate switch and back keeps the lock (persist ordering).
9. Alarm: a stale `alarm::session-lock` firing while B (no lock, or lock not yet expired) is active does not lock B (H3); B's alarm survives A's teardown.
10. Clipboard: a pending clear stays after the switch; a copy under B resets it with B's value; `-1` sets no timer.
11. Migration: upgrade from a state with only the global key (and the Phase 1 registry) produces per-account entries for all accounts; rollback fixture (old build ignoring the key) loses nothing else.
12. Corrupt `switch:settings` at boot: sign-in, switch and unlock still work; one notice.

### 8.3 UI: `src/tests/fork-security.spec.tsx`

Header shows the active account's email first; other-account rows show lock badge, timeout and clipboard text; `Switch to edit` calls `switchAccount(UserID)`; panels disabled while `switch:progress` is set; one account hides the list; labels are identical to the Accounts tab.

### 8.4 Existing suites that must stay green

`multiSessions.spec.ts` C-1 cases, `auth.switch.spec.ts` C-1 to C-6, `channel.fork.spec.ts`, `fork-accounts.spec.tsx`, `settings.saga.spec.ts`, `clipboard.spec.ts`, plus `scripts/smoke.sh` for Chrome and Firefox.

### 8.5 Manual live test (two accounts, Chrome or Edge, build `fork-dev`)

Setup: A = account with PIN lock (auto-lock 2 min, clipboard 15 s). B = account with no lock (clipboard 2 min). Note the starting values first (this checks H1).

1. Security tab on A: header names A's email; panels show PIN, 2 min, 15 s. Other-accounts list shows B: No lock, 2 min clipboard.
2. Switch A -> B. Overlay appears; B opens with no prompt; Security tab names B and shows B's values, not A's.
3. Switch B -> A. A opens on the PIN screen; after unlocking, A still shows 15 s and 2 min.
4. Change A's clipboard to 1 min; switch to B and back. A keeps 1 min, B keeps 2 min.
5. Change global behaviour (for example autofill toggle, theme); switch twice. It stays (new behaviour).
6. Copy a password in A (15 s), switch to B immediately; the clipboard is cleared at about 15 s.
7. Wait past A's auto-lock while B is active: B must not lock. Return to A: PIN screen.
8. Set a PIN on B; switch to A and back; B asks for its PIN; A's settings unchanged.
9. Sign out B (confirm). A's settings unchanged; B's entry gone (check `switch:settings` in the extension storage inspector). Add B again: clipboard starts unset.
10. Sign out A while B remains: global preferences from step 5 are still there.
11. Offline: sign out an account with the network off, restore the network; the revoke retry still runs (C-4 regression check) and settings of the remaining account are intact.
12. Corrupt `switch:settings` by hand: reload; notice appears once; sign-in and switch still work; `switch:settings:corrupt` holds the copy.
13. Upgrade rehearsal: install the previous build, set a clipboard value, add a second account, load the new build over it; both accounts show that value; roll back and confirm nothing else is lost.
14. Record each switch's lock outcome in a table to settle H1-H4. Enable application logs on the Support tab during the run.

## 9. Risks, open questions, effort

### 9.1 Risks

| Risk | Mitigation |
| --- | --- |
| The inconsistent lock has a cause outside this design (H1-H5 are not proven) | Step 0 reproduction with logs on this branch before building; the design makes lock state visible and removes H3 and H5 regardless |
| Keeping global settings across a switch changes behaviour (account B inherits A's autofill and theme) | Called out as an open question; one flag (`keepSettings`) reverts it |
| Touching `auth.service.ts` again (highest drift, security critical) | Small, test-covered hunks; seam anchors; full existing C-series specs as the guard |
| The settings service split is on the hot path of every boot | `resolve` falls back to the global value on any read failure, so a bad per-account read never blocks boot |
| Tampering with local `lockMode` | Unchanged upstream control (server check), documented offline limit |
| Awaiting the `void` clears slows teardown | Each is a local storage or alarm call; measured during the live test |
| Content scripts caching the previous account's clipboard value | `SETTINGS_UPDATE` is broadcast after boot, as today; test 3 in 8.2 and live step 3 cover it |

### 9.2 Open questions (answers change the plan)

1. **Other accounts' settings.** Read-only with "Switch to edit" (recommended), or allow inline editing of the clipboard value for non-active accounts?
2. **Non-security preferences.** Keep autofill, theme and pause list global and stop resetting them on a switch (recommended), or make them per account too?
3. **New account default for clipboard.** Unset, so upstream's first-copy prompt applies (recommended, keeps B-8), or default to 2 minutes?
4. **Migration source.** Copy the shared value to every saved account (recommended), or only to the active one?
5. **Rollback mirror.** Accept that a rollback re-asks the clipboard value (recommended), or mirror the active account's value into the old global key for one release?
6. **Locking another account's settings view.** Should the other-accounts list stay hidden while the active account is itself locked?
7. **Alarm guard.** Ship the alarm-listener elapsed-time check only if the reproduction run shows H3, or always (recommended; it is a small guard)?
8. **Q7 prompt.** The "set a lock" prompt after adding a second account (B-2) links to this tab; confirm it ships in the same release.

### 9.3 Effort estimate (one developer, including tests and docs)

| Step | Days |
| --- | --- |
| 0. Reproduction run with logging on this branch (H1-H4) | 0.5 |
| 1. Store: second key, queue integration, validation, migration, spec | 1.5 |
| 2. Worker: settings service split, `keepSettings`, awaited clears, `reload()`, alarm guard, corrupt notice, specs | 1.5 |
| 3. UI: header, other-accounts list, `AUTH_SESSIONS` fields, specs | 1 |
| 4. Patch 08, seams, catalog, docs, threat model | 0.5 |
| 5. Live two-account run (section 8.5) and fixes | 1 |
| **Total** | **about 6 days** |

### 9.4 Delivery order

0. Reproduction and decision on the open questions. 1. Store plus migration (no behaviour change yet). 2. Worker split and `keepSettings` (fixes the settings reset). 3. Alarm guard and awaited clears. 4. UI. 5. Patch 08, seams, catalog, docs. 6. Live test, then retest of the original "lock sometimes works" scenario. Nothing is committed, tagged or pushed until the user asks.
