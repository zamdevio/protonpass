# Phased rollout

> **Skim:** Phase 0 to Phase 6, with dependencies. Each phase ends with a user green light.

**Source:** relocated verbatim from the former root `PLAN.md` ("Phased rollout") on 2026-12-08; nothing was reworded. These phases are separate from "Phase 1" and "Phase 2" inside [`revocationstability.md`](./revocationstability.md).

## Phased rollout

Dependencies are explicit; each phase ends with a user green light.

The next work is ordered by the revocation stability workstream: revocation stability
first, then the phases below. See
[Workstream order](../focus.md#workstream-order) and
[`maintainer/phases/revocationstability.md`](./revocationstability.md).

- **Phase 0 - Plan and decisions (docs only).** Adopt this plan and the updated threat model;
  record the untested checks (Copy token, Sign out all, two non-empty vaults, per-account autofill); decide Q1-Q12; attribute B-7 on a stock build.
  No tag (docs only).
- **Phase 1 - Critical fixes (one release, `fork-1.45.0-r35`).** C-2, B-1, R-1, and C-1
  (targeted worker-level test first; the fix is small, so it ships here either way) plus
  their tests (T-1 for those paths), `release.conf`, README row for 05, D-2/D-3 doc fixes.
  Depends on Phase 0 decisions Q4 (decided 2026-12-08) and Q12. First release under the new tag rules; changelog starts.
- **Phase 2 - Build and release plumbing.** R-2, R-3, V-1 enforcement, V-3 workflow (draft
  pre-release + attestation + `release` environment), S-1, S-2, signed tags (V-2) and the
  user-side ruleset (Q11). Depends on Phase 1. The next extension change is released
  through this workflow.
- **Phase 3 - Status and advisory pipeline.** C-3, V-5 (signature, runbook), B-3 consent prompt,
  combined status request, V-4 grammar cleanup. Depends on R-1 and Phase 2. Decisions Q5, Q6, Q9.
- **Phase 4 - Behaviour changes.** B-2, B-4, B-5, B-6, B-7, B-9, B-10, B-11, B-12, C-4, C-5, C-6,
  remaining T-1. The two-account test is done; B-7 and B-9 start with measurement on a stock
  build and a dev build. Depends on Phase 1. Decision Q7.
- **Phase 5 - Identity and distribution.** D-1 spike (handoff with a new ID), packaging
  overlay, AMO signing, public artifact policy. Depends on Phase 2 and Q1, Q10.
- **Phase 6 - Long tail.** N-1 (CodeQL, osv schedule, Dependabot security updates), S-3
  documentation, S-4 tracking, upstream bump rehearsal (`fork-1.46.0-r1`) using the drift bot.

---

**Related:**
- [`focus.md`](../focus.md)
- [`pending.md`](./pending.md)
- [`questions.md`](./questions.md)
