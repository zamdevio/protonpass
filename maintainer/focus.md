# Focus

Single map for agents. Specs stay in sibling `maintainer/phases/*.md` files; this file **orders**
them and says what may run in parallel.

## Handoff (2026-12-08) — read this first

- **Branch:** `main` in `/workspace/review/protonpass` @ `b1ac4e1`, the signed merge commit of `fix/phase1-clear`, pushed to GitHub. `fix/phase1-clear` is deleted locally and on GitHub. Nothing is tagged or released. Commit author: `zamdevio <me@zamdev.io>`.
- **Phase index (order, status, slices):** [`phases/README.md`](./phases/README.md).
- **Past results:** [`shipped/status20261208.md`](./shipped/status20261208.md) (released through `fork-1.45.0-r34`) · [`shipped/phase1fixes.md`](./shipped/phase1fixes.md) (committed, merged and pushed) · run records [`smoke/runs/README.md`](./smoke/runs/README.md).
- **Top priority:** keep parked token sessions alive, remove an inactive session from the saved list, and let the lock screens switch accounts ([`phases/sessionkeep.md`](./phases/sessionkeep.md)). The detailed order is [`phases/queue.md`](./phases/queue.md). Manual browser checks stay on hold until those slices are built.
- **Settled decisions:** [`decisions.md`](./decisions.md) lists every decision the owner has settled, with its date and source.
- **Restructure (done):** it landed in the merge `b1ac4e1` (root `AGENT.md`, `maintainer/agents/`, hyphen-free file names, this file, separate phase docs).
- **Holds:** every release waits for the user green light. Of Q1 to Q13, Q4 is decided (2026-12-08) and the other twelve are open ([`phases/questions.md`](./phases/questions.md)).
- **Build:** `COREPACK_HOME=$HOME/.corepack scripts/patcher.sh run proton-pass@1.45.0` (add `-t firefox`). Cheap checks: `bash -n scripts/*.sh scripts/lib/*.sh` and `shellcheck`.

---

## Rules (always)

- **Max 3 focus slots** (table below). Do not start a fourth vertical without closing or pausing one.
- **Do not pull a later map row forward** unless the user reorders this file.
- Each landed slice: docs first → commit when asked → `scripts/patcher.sh run` green. Author `zamdevio <me@zamdev.io>`.
- Landed → [`shipped/README.md`](./shipped/README.md). Design → [`systems/`](./systems/README.md).
- **No commit, push, tag, merge or release unless the user explicitly asks for that exact action** ([`agents/git.md`](./agents/git.md)).
- Every phase doc and slice in [`phases/`](./phases/README.md) is worked through with nothing missed or skipped. Update the status in the phase doc and in this file in the same change.
- **Exception:** if any phase changes something security-relevant that the README already claims, fix that claim in the same commit; do not wait for the release checklist ([`phases/checklist.md`](./phases/checklist.md)).

### Post-merge workflow (official)

(1) Finish the current restructure (root AGENT.md singular, maintainer/agents/ lowercase plural, hyphen-free filenames, focus.md, separate phase docs in maintainer/phases/). (2) Merge branch fix/phase1-clear into main with a clean, proper commit message. (3) Push to GitHub. (4) After that, use focus.md as the intermediary guide for agents to continue implementation — every phase doc and slice in maintainer/phases/ must be worked through with nothing missed or skipped.

---

## Focus now (max 3)

| Slot | Vertical | Status | Plan |
|------|----------|--------|------|
| 1 | Session keepalive | **Planned.** Refresh parked token sessions, remove an inactive session from the saved list, then add account switching to the lock screens. Manual browser checks stay on hold until the rebuild | [`phases/sessionkeep.md`](./phases/sessionkeep.md) |
| 2 | Lock-screen account switching | **Planned.** Popup, expanded `popup.html`, and settings lock screens should switch to another saved account when one remains | [`phases/sessionkeep.md`](./phases/sessionkeep.md) |
| 3 | Held manual checks | **On hold.** Browser checks wait until SK-5 rebuilds Chrome and Firefox. The detailed order is in [`phases/queue.md`](./phases/queue.md) | [`phases/queue.md`](./phases/queue.md) |

Revocation slice order (reordered 2026-12-08): RS-1 record and sign-out path, RS-2 worker retries, RS-3 7-day flip to failed, RS-4 manual revoke (worker side, 3 per rolling 24 hours), RS-5 settings UI built once, RS-6 explainer, RS-7 Recent sign-outs, RS-8 close the offline bug end to end, RS-9 package patch 07.

**Next up after the slots:** per-account security (draft, [`phases/peraccountsecurity.md`](./phases/peraccountsecurity.md)), Firefox signed distribution ([`phases/firefox.md`](./phases/firefox.md)), and tooling discussion TL-6 ([`phases/tooling.md`](./phases/tooling.md)). Revocation, decision-free automation, release status, and the patch-apply recovery are implemented locally. **Last:** the one-time release checklist ([`phases/checklist.md`](./phases/checklist.md)): stale docs, refreshed docs, link and filename checks, the 🚧 banner, and hard checks of every patch against the pinned upstream. Every later upstream version uses the permanent checklist in [`systems/upstream.md`](./systems/upstream.md). **Blocked on the user:** Q1 to Q3 and Q5 to Q13 ([`phases/questions.md`](./phases/questions.md); Q4 is decided).

---

<a id="workstream-order"></a>

> **Skim:** What to work on first and how the two "Phase" numberings differ.

**Source:** relocated verbatim from the former root `PLAN.md` ("Workstream order: revocation stability first") on 2026-12-08; nothing was reworded.

**Workstream order: revocation stability first**

Tracked in [`maintainer/phases/revocationstability.md`](./phases/revocationstability.md).

1. **Revocation stability (first).** Every sign-out, of the current account and of other
   accounts, records the server revoke before it is sent and retries it in the background
   with backoff. The signed-out account stays visible in Settings -> Accounts as "Pending
   revocation" (hidden from the popup switcher, no Switch button). After 7 days it turns
   "Revocation failed" with a manual Revoke button, limited to 3 tries per day. This
   includes the confirmed bug where signing out the current account while offline never
   retries. It completes and extends C-4 and BH-7.
2. **Everything else in this plan (after revocation is solid).** The remaining issuemap
   items, the per-account security settings plan (patch 08) and the open questions Q1-Q13
   are listed with checkboxes in the same doc.

"Phase 1" and "Phase 2" inside that doc are this workstream's phases and are separate from
the "Phased rollout" below.

---

**Related:**
- [`revocationstability.md`](./phases/revocationstability.md)
- [`peraccountsecurity.md`](./phases/peraccountsecurity.md) — draft plan for patch 08
- [`rollout.md`](./phases/rollout.md)
