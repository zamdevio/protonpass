# Maintainer directory

> **Skim:** Contributor-only planning and system maps. **`docs/`** is for users and auditors; **`maintainer/`** is the control plane for agents and maintainers. Root [`AGENT.md`](../AGENT.md) is the entry point.

## Layout

| Need | Where |
|------|-------|
| **Who we are, rules, how to start** | [`agents/README.md`](./agents/README.md) |
| **What to build next** | [`focus.md`](./focus.md) |
| **What not to redo** | [`shipped/README.md`](./shipped/README.md) |
| **How subsystems wire** | [`systems/README.md`](./systems/README.md) |
| **Test run records** | [`smoke/README.md`](./smoke/README.md) |
| **Local scratch** | `temp/` (untracked). Release zip scratch may live under `temp/release-*/` |

## Entrypoints

| Doc | Role |
|-----|------|
| [`shipped/productpass.md`](./shipped/productpass.md) | Landed multi-account product work for the current pin |
| [`phases/queue.md`](./phases/queue.md) | Current work order |
| [`phases/checklist.md`](./phases/checklist.md) | One-time first-release checklist |
| [`systems/releases.md`](./systems/releases.md) | Tag scheme, artifacts, provenance |
| [`systems/upstream.md`](./systems/upstream.md) | Version bump end to end; permanent per-patch checklist |
| [`phases/firefox.md`](./phases/firefox.md) | Signed Firefox distribution (open) |
| [`phases/questions.md`](./phases/questions.md) | Q1 to Q13 decisions |
| [`decisions.md`](./decisions.md) | Settled decisions with date and source |

## Freshness

Priority docs must not bake in the current `main` commit hash or a speculative next fork tag. Prefer `config/fork.conf`, `config/release.conf`, and “the latest published release”.

## Where the former `PLAN.md` went

The root `PLAN.md` was split on 2026-12-08. Finished product slice docs later folded into [`shipped/productpass.md`](./shipped/productpass.md). The historical issue map is [`shipped/issuemap.md`](./shipped/issuemap.md).

The scripts reference is [`docs/scripts.md`](../docs/scripts.md).
