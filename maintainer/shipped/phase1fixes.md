# Phase 1 fixes: committed, merged and pushed

> **Skim:** What landed from `fix/phase1-clear`. **Committed, merged and pushed:** five signed commits merged into `main` by the signed merge commit `b1ac4e1` and pushed to GitHub. `fix/phase1-clear` is deleted. Nothing here is tagged or released.

**Source:** the implementation record kept next to the plan drafts, copied on 2026-12-08 (one sentence adjusted: the diff file is not in the repository). The former root `PLAN.md` was split into [`../phases/`](../phases/README.md), [`../systems/`](../systems/README.md) and [`../smoke/`](../smoke/README.md); issue IDs below are defined in [`../phases/issuemap.md`](../phases/issuemap.md).


Work started on branch `fix/phase1-clear` in `/workspace/review/protonpass` (from `main` @ 39658e8); it is now on `main` at the signed merge commit `b1ac4e1`, pushed to GitHub. Nothing is tagged or released. The full diff is not part of the repository.

## Implemented

| ID | Change | Covered by |
| --- | --- | --- |
| C-1 (now High) | `multiSessions.ts`: removed the global `generation` counter and the `blocked` set. Each call takes a ticket; a queued write is cancelled only by a later `remove`/`clear` of the same account. Writes run in call order. | `multiSessions.spec.ts` "queued writes (C-1)" (7); `auth.switch.spec.ts` C-1 (2, persist vs refresh, persist vs persist). Both failed on the old store (`phase1-logs/c1-*-before-fix.log`). |
| C-2 | The four switcher messages (`FORK_SWITCHER_MESSAGES`) are added to `strictOriginCheck` in `worker/channel.ts` (patch 03). Seam anchors added. | `channel.fork.spec.ts` (21; 8 failed before the fix, `phase1-logs/c2-before-fix.log`). |
| C-3 | `parseForkStatus` is strict: known keys only, length limit, no control characters, https only with no credentials, repo URL allowlist, `blockAtOrBelow` must parse. A rejected file is rejected whole and clears the stored status; a network error keeps it. A stored status is re-validated. | `forkReleases.spec.ts` rejection cases. |
| C-4 | Revokes for non-active sign-out are queued in the registry (`revokes`) before the entry is removed, retried at worker start and when the connection comes back (single flight), and dropped after 7 days with a notice. `clear()` keeps them. | `multiSessions.spec.ts` "pending revokes" (3); `auth.switch.spec.ts` C-4 (4). |
| C-5 | An unreadable or wrong-shape `switch:sessions` value moves to `switch:sessions:corrupt` (kept through logout), and a one-time notice appears. | `multiSessions.spec.ts` "unreadable registry" (3); `auth.switch.spec.ts` C-5 (2). |
| C-6 | `onSessionRefresh` clears the skip flag when the refresh throws. Also removed the dead `epoch` vars. | `auth.switch.spec.ts` C-6 (1). Written after the fix; the old service can't load the new spec setup. |
| B-4 | The per-account sign-out asks for confirmation, naming the email (with separate text for the active account). | `fork-accounts.spec.tsx`. |
| B-11 | Rows are email first with the name beside it (`accountLabel.ts`), in settings, the popup dropdown and the user panel. "Sign out all" names the count and disarms after 5 s. | `accountLabel.spec.ts` (4); `fork-accounts.spec.tsx` (7 total). |
| B-9 / B-10 (partial) | The worker publishes `switch:progress` (email, start, 60 s TTL); popup and settings show a full-screen "Switching to …" overlay. No timing measurement; the overlay is not checked by hand yet. | `auth.switch.spec.ts` progress (3); `fork-accounts.spec.tsx` overlay. |
| R-1 | `config/release.conf` is the only source of `FORK_RELEASE_TAG` (env value ignored, default `fork-dev`). `assert_release_tag` checks it against the upstream version. `fork-dev` builds are marked as development builds and skip update and security notices. The Releases tab shows "This build". `smoke.sh` greps the bundles for release tags. | `forkReleases.spec.ts` (baked tag, dev build); `smoke.sh` tag check. |
| R-2 (partial) | New patch `06-reproducible-build.patch`: `DATE_VERSION` comes from `SOURCE_DATE_EPOCH`, which `smoke.sh` sets to the upstream commit time. No CI double-build; `builtAt` stays in build-info.json. | Two local chrome builds compared (see the report). |
| R-3 (partial) | build-info.json adds `forkTag`, `forkCommit`, `forkDirty`. | Snapshot from `patcher.sh run`. |
| S-1 | Workflows: actions pinned by SHA (same commits as v4 / v4.6.2), `persist-credentials: false`, `node-version: 26.14.0`, top-level `permissions: contents: read` on verify.yml. zizmor is not added to CI. | Not runnable here (no actionlint or zizmor). |
| S-2 (partial) | `patcher.sh run x --help` prints the help (the case order is fixed). The Safari `if: false` job is kept. | Checked by hand. |
| D-2 / D-3 | README patch table adds 05 and 06 and `config/release.conf`. `docs/seams.md`, `maintainer/systems/scripts.md` and `scripts/README.md` are updated. `PLAN.md` and `docs/threats.md` are replaced by the approved drafts, and the rows above are marked Implemented. | grep for v1/later/placeholder. |

## Skipped (waiting on decisions or out of scope)

B-1 copy token (Q4), B-8 clipboard default, B-2 lock prompt (Q7), B-3 update consent (Q5), Q6 banner vs gate, Q8 draft-release CI, V-5 signed status (Q9), D-1 and Q10 extension ID or overlay, V-2/V-3 rulesets and tags (Q11), Q2/Q3/Q12 tag scheme, Q13 parked caching, and the r35 bump (release.conf stays `fork-dev`). Also skipped: B-5 masking, B-6, B-7 (attribution needs a live test), B-12, V-1, V-4, N-1, S-3, S-4, and R-3 beyond the new build-info fields.

Noted but not changed: in `refreshSession`, `active !== UID` compares a UserID with a UID. This is pre-existing and harmless.

---

**Related:**
- [`../phases/issuemap.md`](../phases/issuemap.md)
- [`../phases/revocationstability.md`](../phases/revocationstability.md) — C-4 is superseded and completed by this workstream
- [`status20261208.md`](./status20261208.md)
