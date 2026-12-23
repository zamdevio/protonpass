# Focus

Single map for agents. Open plans stay in [`phases/`](./phases/README.md). This file **orders** the work and says what may run in parallel.

## Freshness

Priority docs (`focus.md`, `phases/queue.md`, `phases/README.md`, `AGENT.md`) must stay current without baking in values that rot:

- Do **not** name the current `main` commit hash, “HEAD is …”, or “last commit …”
- Do **not** pin a specific fork release tag as “the next release” unless that exact tag is the active release commit in `config/release.conf`
- Prefer “the value in `config/release.conf`”, “the pin in `config/fork.conf`”, and “the latest published release on GitHub”
- Upstream pin SHAs belong in the catalog and in systems docs that describe the pin, not in the handoff blurb

## Handoff — read this first

- **Branch:** `main`. Product work for the current pin is in the working tree until the owner asks for a commit. Author: `zamdevio <me@zamdev.io>`.
- **Pin:** the value of `PROTON_MAX_REF` in [`../config/fork.conf`](../config/fork.conf).
- **Baked tag:** the value of `FORK_RELEASE_TAG` in [`../config/release.conf`](../config/release.conf).
- **Phase index:** [`phases/README.md`](./phases/README.md).
- **Landed product work:** [`shipped/productpass.md`](./shipped/productpass.md). Older snapshots: [`shipped/README.md`](./shipped/README.md).
- **Top priority:** finish the release docs refresh and the tag-triggered release workflow, then cut a release only after an explicit release request.
- **Settled decisions:** [`decisions.md`](./decisions.md). Q1 to Q13 are decided ([`phases/questions.md`](./phases/questions.md)).
- **Build:** `COREPACK_HOME=$HOME/.corepack scripts/patcher.sh run <pin>` (add `-t firefox`). Cheap checks: `bash -n scripts/*.sh scripts/lib/*.sh` and `shellcheck`.

---

## Rules (always)

- **Max 3 focus slots** (table below). Do not start a fourth vertical without closing or pausing one.
- **Do not pull a later map row forward** unless the user reorders this file.
- Each landed slice: docs first → commit when asked → `scripts/patcher.sh run` green. Author `zamdevio <me@zamdev.io>`.
- Landed → [`shipped/README.md`](./shipped/README.md). Design → [`systems/`](./systems/README.md).
- **No commit, push, tag, merge or release unless the user explicitly asks for that exact action** ([`agents/git.md`](./agents/git.md)).
- Every remaining phase doc in [`phases/`](./phases/README.md) is worked through with nothing missed or skipped. Update the status in the phase doc and in this file in the same change.
- **Exception:** if any phase changes something security-relevant that the README already claims, fix that claim in the same commit; do not wait for the release checklist ([`phases/checklist.md`](./phases/checklist.md)).

---

## Focus now (max 3)

| Slot | Vertical | Status | Plan |
|------|----------|--------|------|
| 1 | Maintainer docs freshen | **Done for this pass.** Finished phases folded into `shipped/`; open ones trimmed; stale HEAD/tag claims scrubbed from priority docs | [`phases/queue.md`](./phases/queue.md) |
| 2 | Tag release workflow | **Done for this pass.** `release.yml` + `packaging/INSTALL.md` pack Chrome and Firefox zips onto a draft release | [`systems/releases.md`](./systems/releases.md) |
| 3 | Release cut | **Waiting.** Release commit (`config/release.conf`), changelog, annotated signed tag, owner promotes the draft | [`phases/checklist.md`](./phases/checklist.md) |

**Manual browser checks:** done for the 1.46.0 Chrome/Edge and Firefox builds, including multi-account use.

**Next up after the slots:** finish the 1.46.0 release pipeline, then distribution discussion ([`phases/distribution.md`](./phases/distribution.md)), signed Firefox if AMO allows Proton’s id, the offline status-signing key, and user-side repository settings. The pin bump itself is in [`phases/1.46.0.md`](./phases/1.46.0.md).

---

<a id="workstream-order"></a>

> **Skim:** What to work on first and how the two "Phase" numberings differ.

**Source:** relocated from the former root `PLAN.md` ("Workstream order: revocation stability first") on 2026-12-08.

**Workstream order**

1. **Revocation stability first** — landed; see [`shipped/productpass.md`](./shipped/productpass.md) and [`systems/revocationqueue.md`](./systems/revocationqueue.md).
2. **Everything else in the plan after that** — release plumbing, distribution, and long-tail items remain in [`phases/`](./phases/README.md).

The "Phased rollout" numbering (Phase 0 to Phase 6) is in [`phases/rollout.md`](./phases/rollout.md) and is separate from any older workstream phase labels.

---

**Related:**
- [`shipped/productpass.md`](./shipped/productpass.md)
- [`phases/rollout.md`](./phases/rollout.md)
- [`phases/queue.md`](./phases/queue.md)
