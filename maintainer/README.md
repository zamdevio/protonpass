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
| **Manual checks still to run** | Local list in `temp/check.md`. The file stays untracked. |

## Entrypoints

| Doc | Role |
|-----|------|
| [`phases/revocationstability.md`](./phases/revocationstability.md) | Current workstream |
| [`phases/issuemap.md`](./phases/issuemap.md) | All tracked issues |
| [`phases/questions.md`](./phases/questions.md) | Decisions waiting on the user |
| [`decisions.md`](./decisions.md) | Settled decisions, with date, status and source |
| [`systems/releases.md`](./systems/releases.md) | Release and tag proposal |
| [`phases/releasestatus.md`](./phases/releasestatus.md) | Release status, compromised-build banners, and required updates |
| [`phases/sessionkeep.md`](./phases/sessionkeep.md) | Parked-session keepalive, inactive-session removal, and lock-screen switching |
| [`phases/queue.md`](./phases/queue.md) | Detailed work order for the next slices |
| [`shipped/phase1fixes.md`](./shipped/phase1fixes.md) | Phase 1 fixes, committed, merged and pushed |
| [`phases/checklist.md`](./phases/checklist.md) | One-time checklist for the first proper release |
| [`systems/upstream.md`](./systems/upstream.md) | Version bump end to end; permanent per-patch and whole-set checklist for every new upstream version |

## Where the former `PLAN.md` went

The root `PLAN.md` was split on 2026-12-08. Every line was relocated; nothing was dropped.

| Former section | Now |
|----------------|-----|
| Title block, Goal | [`agents/architecture.md`](./agents/architecture.md#1-product) |
| Workstream order | [`focus.md`](./focus.md) |
| Ground rules | [`agents/rules.md`](./agents/rules.md) |
| Status, Done | [`shipped/status20261208.md`](./shipped/status20261208.md) |
| Verified clean (scan) | [`smoke/runs/20261208scanclean.md`](./smoke/runs/20261208scanclean.md) |
| Live browser test, two-account results | [`smoke/runs/20261208chromelive.md`](./smoke/runs/20261208chromelive.md) |
| Issue map, Summary counts | [`phases/issuemap.md`](./phases/issuemap.md) |
| Behaviour changes | [`phases/behaviour.md`](./phases/behaviour.md) |
| Release and tag process: Scheme, Tags and signing, Artifacts, Changelog | [`systems/releases.md`](./systems/releases.md) |
| Single source of truth, Reproducibility | [`systems/build.md`](./systems/build.md) |
| Identity of release builds | [`agents/architecture.md`](./agents/architecture.md#6-identity-of-release-builds) |
| Advisory flow | [`systems/advisory.md`](./systems/advisory.md) |
| CI hardening | [`systems/ci.md`](./systems/ci.md) |
| Pending / planned, Four upgrades | [`phases/pending.md`](./phases/pending.md) |
| Phased rollout | [`phases/rollout.md`](./phases/rollout.md) |
| Open questions | [`phases/questions.md`](./phases/questions.md) |

The scripts reference is [`docs/scripts.md`](../docs/scripts.md).
