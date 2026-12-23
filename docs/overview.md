# Overview

The reason this repository exists in the first place is in [dualinstance.md](./dualinstance.md).

Goal: patch the official Proton Pass extension source so it has a built-in account switcher.

- Add an account once; it stays in a reusable list, no password prompt on later use.
- Each account's encrypted session is stored separately, keyed by `UserID`.
- Lock adapters stay upstream's. Each saved account keeps its own lock, and a resumed account comes back locked.
- Clipboard auto-clear is stored per account. Autofill, theme, and the pause list stay shared and survive a switch.
- No per-account extension replica and no hand-patched minified `background.js`.

Success means two accounts addable from the popup, switchable in one click, both surviving a browser restart, with one supported tag reproducing the whole build.

## Why patch now instead of waiting for upstream

Upstream history says this is orphaned work, not a feature about to ship:

| File | Functional history | Since then |
| --- | --- | --- |
| `packages/pass/lib/auth/switch.ts` | Created 2024-09-10; last functional change 2024-10-12 (`DisplayName` fallback) | 2026-08 and 2026-10 mechanical refactors only |
| `packages/pass/components/Core/SessionsProvider.tsx` | — | 2026 chore commits only (knip, dependency cleanup) |

The 2026 Proton Pass roadmap lists folders, SSH agent, biometric unlock, iFrame autofill, URL matching and offline mode — not account switching. Multi-account is available on web, Android and iOS, so it is not a paid-tier differentiator; the extension work is simply unfinished. UserVoice still carries a July 2026 request for an extension account menu.

## What already exists upstream

The capability is in the source and merely never wired:

| Thing | Location | State |
| --- | --- | --- |
| `ForkType.SWITCH = '1'` | `packages/shared/lib/authentication/fork/constants.ts` | defined, zero callers in pass |
| `createAuthSwitchService` | `packages/pass/lib/auth/switch.ts` | complete service, never instantiated (not needed: the worker handles switching directly) |
| `getActiveSessions(api)` | `packages/pass/lib/auth/session.ts` | available |
| `SessionsProvider` / `useAvailableSessions` | `packages/pass/components/Core/SessionsProvider.tsx` | context exists, value hardcoded `[]` |
| `onForkConsumeStart` guard | `applications/pass-extension/src/app/worker/services/auth/auth.service.ts` | exact `CONFLICT` throw seen in the UI |
| `requestFork({ forkType })` | `applications/pass-extension/src/lib/hooks/useRequestFork.tsx` | accepts `forkType` already |

So the work is wiring, not invention. The genuinely new component is per-account persistence.

## Current status

- Baseline: `proton-pass@1.46.0`, commit `f3dd084bcdceaae3e6d6101a2bd08d7e9168fdf5`.
- Install, build and both vitest subsets are green.
- The numbered patches, including per-account clipboard settings, are catalogued and reproducible via `scripts/patcher.sh run proton-pass@1.46.0`. `scripts/patcher.sh view proton-pass@1.46.0` prints the note stored with those patches.
- The full run is green: seams, unit tests and the production build for each target, snapshotted in `versions/proton-pass@1.46.0/<target>/`.
- The popup shows `Add account` next to a `Switch account` dropdown; `settings.html` has a normal `Accounts` tab with the saved list, `Add account`, `Sign out` and `Sign out all`; see [seams.md](./seams.md). The threat model is in [threats.md](./threats.md).
