# Agents

Guides for humans and coding agents working in this repo.

| Page | What it covers |
|------|----------------|
| [**Architecture**](./architecture.md) | Product and goal, maintainer, repository topology, runtime (worker, registry, accounts), hard product rules, identity of release builds |
| [**Git**](./git.md) | Commit/push gates, author and signing, branches and tags, secrets |
| [**Rules**](./rules.md) | Ground rules and working rules for agents |
| [**Onboarding**](./onboarding.md) | First-day reading order, trace of one build, checklist before you change anything |
| [**Releases**](./releases.md) | How to write `NOTES.md`, `CHANGELOG.md`, and the generated GitHub Release body |
| Root [`AGENT.md`](../../AGENT.md) | Entry point |
| [`../systems/upstream.md`](../systems/upstream.md) | Mandatory checklist for a new upstream version or a new or changed patch (see [Rules](./rules.md)) |

## Control plane

| Layer | Path | Notes |
|-------|------|-------|
| **Source of truth** | `patches/switcher/` | Numbered patches 00–06 and `seams.list`; `up/` is generated |
| **Build** | `scripts/patcher.sh` | `list`, `verify`, `run` |
| **Plans** | `../phases/` | **When** to build what |
| **Maps** | `../systems/` | **How** subsystems wire |
| **Records** | `../shipped/`, `../smoke/` | What landed; dated test runs |
| **User docs** | `../../docs/` | End-user and auditor markdown |
