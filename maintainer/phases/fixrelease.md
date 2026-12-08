# Fix and release: `fix/phase1-clear` (`fork-dev`)

> **Skim:** The local Phase 1 fixes, how they become commits, a pull request, the merge into `main`, the push, and the next release.

**Status:** fixes implemented locally, nothing committed. **Branch:** `fix/phase1-clear`.
**Related:** [`../shipped/phase1fixes.md`](../shipped/phase1fixes.md) · [`../systems/releases.md`](../systems/releases.md) · [`rollout.md`](./rollout.md) · [`../focus.md`](../focus.md) (post-merge workflow)

## Slices

| Slice | Goal | Status |
|-------|------|--------|
| **FR-1** | Land the Phase 1 fixes (C-1 to C-6, B-4, B-11, R-1, S-1 and the partial items) on `fix/phase1-clear`. | Implemented locally, uncommitted; needs the user green light. |
| **FR-2** | Development builds are marked as development builds; `config/release.conf` is the only source of `FORK_RELEASE_TAG`. | Implemented locally (R-1). |
| **FR-3** | One logical change set per commit: fixes, release config, patch 06, docs. | Not started. Needs the user to ask for commits. |
| **FR-4** | Review the branch and get `verify.yml` green for Chrome and Firefox. | Not started. Needs the user. |
| **FR-5** | Merge `fix/phase1-clear` into `main` with a clean, proper commit message. | Not started. Needs the user. |
| **FR-6** | Push `main` after the merge. | Not started. Needs the user. |
| **FR-7** | First release under the new tag rules. | Blocked on Q2, Q3, Q12 and the user green light. |

### FR-1: Phase 1 fixes in the working tree

- **Goal:** Land the Phase 1 fixes (C-1 to C-6, B-4, B-11, R-1, S-1 and the partial items) on `fix/phase1-clear`.
- **Scope:** Everything listed as implemented in [`../shipped/phase1fixes.md`](../shipped/phase1fixes.md). Local and uncommitted.
- **Files touched:** Patches 01 to 06, scripts, workflows, docs (see the shipped record).
- **Acceptance / verify:** All 258 tests pass and the smoke test passes (reported 2026-12-08). Green `scripts/patcher.sh run proton-pass@1.45.0`.
- **Status:** Implemented locally, uncommitted; needs the user green light.

### FR-2: Release identity `fork-dev`

- **Goal:** Development builds are marked as development builds; `config/release.conf` is the only source of `FORK_RELEASE_TAG`.
- **Scope:** R-1. `release.conf` stays `fork-dev` until a release commit.
- **Files touched:** `config/release.conf`, `scripts/smoke.sh`, `scripts/patcher.sh`.
- **Acceptance / verify:** The Releases tab shows "Development build"; update and security notices are off for `fork-dev`.
- **Status:** Implemented locally (R-1).

### FR-3: Split into focused commits

- **Goal:** One logical change set per commit: fixes, release config, patch 06, docs.
- **Scope:** Refresh catalog hashes and `seams.list` in the same commit as the patch they belong to.
- **Files touched:** All modified files on the branch.
- **Acceptance / verify:** `git status` clean after the commits; each commit builds green.
- **Status:** Not started. Needs the user to ask for commits.

### FR-4: Open a pull request and pass CI

- **Goal:** Review the branch and get `verify.yml` green for Chrome and Firefox.
- **Scope:** No tag and no release in this slice.
- **Files touched:** `.github/workflows/verify.yml`.
- **Acceptance / verify:** CI green on the PR.
- **Status:** Not started. Needs the user.

### FR-5: Merge into `main`

- **Goal:** Merge `fix/phase1-clear` into `main` with a clean, proper commit message.
- **Scope:** Step 2 of the post-merge workflow in [`../focus.md`](../focus.md).
- **Files touched:** Repository history.
- **Acceptance / verify:** `main` contains the branch; no history rewrite.
- **Status:** Not started. Needs the user.

### FR-6: Push to GitHub

- **Goal:** Push `main` after the merge.
- **Scope:** Step 3 of the post-merge workflow.
- **Files touched:** Remote `origin`.
- **Acceptance / verify:** GitHub shows the merged commits.
- **Status:** Not started. Needs the user.

### FR-7: Release `fork-1.45.0-r35`

- **Goal:** First release under the new tag rules.
- **Scope:** Rollout Phase 1 ([`rollout.md`](./rollout.md)). Depends on Q2, Q3 and Q12 (tag scheme).
- **Files touched:** `config/release.conf`, changelog.
- **Acceptance / verify:** Annotated signed tag; changelog entry.
- **Status:** Blocked on Q2, Q3, Q12 and the user green light.
