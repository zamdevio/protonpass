# AGENT.md — Proton Pass multi-account fork (chat starter)

New agent chats: read this, then follow the links. Do **not** treat this file as a second control plane — detail lives under [`maintainer/`](maintainer/README.md).

## First reads

1. [`maintainer/agents/rules.md`](maintainer/agents/rules.md) — ground rules and working rules (no commit or push unless asked).
2. [`maintainer/focus.md`](maintainer/focus.md) — what comes first.
3. [`maintainer/phases/revocationstability.md`](maintainer/phases/revocationstability.md) — the current workstream.
4. [`maintainer/agents/onboarding.md`](maintainer/agents/onboarding.md) — reading order and a trace of one build.

Then open only the doc for the slice you are working on. Check [`maintainer/shipped/`](maintainer/shipped/README.md) before re-implementing anything.

## What this repo is

An unofficial, GPL-3.0, **patches-only** fork of the Proton Pass browser extension. It adds a built-in multi-account switcher by applying small numbered patches to a pinned upstream checkout. Nothing from upstream is stored here.

- **Upstream:** `ProtonMail/WebClients`, tag `proton-pass@1.45.0`, commit `dff435a6bfd387b7b70b5303427751a4dc291b74` (`dff435a`).
- **Guarantee:** the multi-account feature must not weaken upstream's session, fork, storage or manifest protections. Evidence: [`docs/security.md`](docs/security.md), [`docs/threats.md`](docs/threats.md).
- **Targets:** Chrome (Chromium) is the tested target. Firefox builds and passes tests; its manual smoke test is pending. Safari is on hold and unsupported.
- **Not affiliated with Proton.** See [`NOTICE.md`](NOTICE.md); vulnerabilities go through [`SECURITY.md`](SECURITY.md).

## Where we are (2026-12-08 handoff)

- **Released:** `fork-1.45.0-r34` = `main` HEAD `39658e8` ([`maintainer/shipped/status20261208.md`](maintainer/shipped/status20261208.md)).
- **Local branch:** `fix/phase1-clear` carries uncommitted Phase 1 fixes (C-1 to C-6, B-4, B-11, R-1, S-1, S-2, D-2, D-3 and parts of B-9/B-10, R-2/R-3), patch `06-reproducible-build.patch` and `config/release.conf`. Nothing is committed, pushed, tagged or released: [`maintainer/shipped/phase1fixes.md`](maintainer/shipped/phase1fixes.md).
- **Next workstream:** revocation stability, planned in full and not yet coded ([`maintainer/phases/revocationstability.md`](maintainer/phases/revocationstability.md)).
- **After that:** per-account security settings, a draft ([`maintainer/phases/peraccountsecurity.md`](maintainer/phases/peraccountsecurity.md)); the Firefox smoke test; then commits and a PR.
- **Decisions:** Of Q1 to Q13, Q4 is decided (2026-12-08) and the other twelve are open ([`maintainer/phases/questions.md`](maintainer/phases/questions.md)). No release tag until Q2, Q3 and Q12 are decided and the user gives the green light.

Do not re-litigate closed items. Prefer a fresh chat over replaying a long thread.

## Repository map

| Path | Role |
|------|------|
| `patches/switcher/latest/00-install-registry.patch` | `.npmrc`: `@protontech` to public npm (install-time only) |
| `patches/switcher/latest/01-multi-sessions-store.patch` | Registry keyed by `UserID`, pending revokes, account labels |
| `patches/switcher/latest/02-switch-service.patch` | Worker operations: add, switch, sign out, revoke retry, switch progress |
| `patches/switcher/latest/03-switch-messages.patch` | Four worker message types, extension pages only |
| `patches/switcher/latest/04-switch-ui.patch` | Popup switcher, settings `Accounts` tab, switch overlay |
| `patches/switcher/latest/05-release-notice.patch` | Baked release tag, `fork-status.json` validation, Releases tab and notices |
| `patches/switcher/latest/06-reproducible-build.patch` | Build date from `SOURCE_DATE_EPOCH` |
| `patches/switcher/latest/seams.list` | Semantic anchors grepped before every build |
| `patches/catalog/proton-pass@1.45.0.json` | Pins the upstream SHA and every patch hash; a tag is supported only if its catalog exists |
| `scripts/patcher.sh` | Canonical CLI: `list`, `verify`, `run` ([`docs/scripts.md`](docs/scripts.md)) |
| `scripts/smoke.sh` | verify, vitest, production build, manifest assertions |
| `scripts/env.sh` | Sourced shared environment (not a CLI) |
| `scripts/setup.sh`, `install.sh`, `apply.sh`, `revert.sh` | Clone, install, apply patches, restore `up/` |
| `scripts/seams.sh` | Greps the anchors in `seams.list` |
| `scripts/upstream.sh` | Lists upstream tags newer than `PROTON_MAX_REF`; used by `upstream-drift` |
| `scripts/drift.sh`, `scripts/drifttest.sh` | Upstream drift issue watcher and its offline tests |
| `scripts/revocation.sh` | Manual revocation check against `GET /core/v4/users`; never prints tokens |
| `scripts/lib/common.sh`, `scripts/lib/logging.sh` | `[patcher]` output helpers; run logs and summary parser |
| `config/fork.conf` | `PROTON_MAX_REF`, the newest validated release |
| `config/release.conf` | `FORK_RELEASE_TAG` baked into the build (`fork-dev` for development builds) |
| `fork-status.json` | Release and security status read by the extension's notices |
| `up/` | **Generated.** Disposable shallow checkout of upstream; never edit, never commit |
| `versions/<tag>/<target>/` | Built extension plus `build-info.json` (gitignored) |
| `logs/` | Full run logs (gitignored) |
| `docs/` | User and auditor docs ([`docs/README.md`](docs/README.md)); every script is in [`docs/scripts.md`](docs/scripts.md), every path in [`docs/tree.md`](docs/tree.md) |
| `maintainer/` | Control plane (below) |
| `.github/workflows/` | `verify.yml`, `upstream-drift.yml` ([`maintainer/systems/ci.md`](maintainer/systems/ci.md)) |
| `README.md`, `NOTICE.md`, `SECURITY.md`, `LICENSE`, `assets/` | Public front door, attribution, reporting policy, GPL-3.0, logo |

## Build

Node 26.14.0 and pnpm 12 are required. Patches in `patches/switcher/latest/` are the source of truth.

```bash
COREPACK_HOME=$HOME/.corepack scripts/patcher.sh run proton-pass@1.45.0              # Chrome
COREPACK_HOME=$HOME/.corepack scripts/patcher.sh run proton-pass@1.45.0 -t firefox   # Firefox
scripts/patcher.sh list
scripts/patcher.sh verify proton-pass@1.45.0
```

Output lands in `versions/proton-pass@1.45.0/<target>/`; the full log in `logs/run-<timestamp>.log`. Add `-s` for stages and a summary only. Firefox manual test: `about:debugging#/runtime/this-firefox`, "Load Temporary Add-on", `versions/proton-pass@1.45.0/firefox/manifest.json`.

Cheap checks that need no build:

```bash
bash -n scripts/*.sh scripts/lib/*.sh
shellcheck scripts/*.sh scripts/lib/*.sh
```

## Ground rules

Full text: [`maintainer/agents/rules.md`](maintainer/agents/rules.md).

- A release is never final until the user gives the green light.
- Patches are the source of truth; `up/` is generated.
- Never delete or weaken an upstream code path to make a fork feature work.
- Do not change upstream defaults silently; list the difference under [behaviour changes](maintainer/phases/behaviour.md) and in [`docs/decisions.md`](docs/decisions.md).
- Patches never touch `manifest.json`, CSP, permissions or `externally_connectable`. Release identity is a packaging-time overlay ([`maintainer/agents/architecture.md`](maintainer/agents/architecture.md#6-identity-of-release-builds)).
- No legacy or backward-compatibility layer.
- Docs-only and CI-only changes get no release tag.
- Never print or commit a token.

## Control plane

| Path | Role |
|------|------|
| [`maintainer/agents/`](maintainer/agents/README.md) | Architecture, git policy, rules, onboarding |
| [`maintainer/phases/`](maintainer/phases/README.md) | Focus, workstreams, issue map, rollout, open questions; [`checklist.md`](maintainer/phases/checklist.md) is the one-time checklist for the first proper release |
| [`maintainer/systems/`](maintainer/systems/README.md) | How subsystems wire: switcher, revocation queue, release, build, advisory, CI; [`upstream.md`](maintainer/systems/upstream.md) is the permanent checklist for every new upstream version and every new or changed patch |
| [`maintainer/shipped/`](maintainer/shipped/README.md) | Landed records, including work that is local and uncommitted |
| [`maintainer/smoke/`](maintainer/smoke/README.md) | Dated test run records |
| [`maintainer/temp/`](maintainer/temp/.gitkeep) | Local scratch space. Contents stay untracked |
| `maintainer/temp/check.md` | Local manual-check list. This file stays untracked. |

There is no root `PLAN.md`. It was split into the folders above on 2026-12-08; the section-by-section map is in [`maintainer/README.md`](maintainer/README.md).

## README rules

For `README.md`, `docs/`, `SECURITY.md` and `NOTICE.md`:

- No `v1` or "later" labels and no slice or issue IDs (C-1, B-9, Q4 and so on) outside `maintainer/phases/`. Records relocated from the old plan keep their IDs under `maintainer/shipped/` and `maintainer/smoke/`.
- Present tense.
- The 🚧 banner, and the in-development note beside the capabilities link in `README.md`, are the only not-ready signals.
- No "placeholder" wording.

## Git

**Do not commit, push, tag or release unless the user explicitly asks for that exact action.** Leave changes unstaged. Commits are authored `zamdevio <me@zamdev.io>` and SSH-signed; release tags are annotated and signed ([`maintainer/agents/git.md`](maintainer/agents/git.md)). When a commit is requested: one logical change set per commit, and split the branch into focused commits (fixes, release config, patch 06, docs) with refreshed catalog hashes and `seams.list`.

The official post-merge workflow (finish the restructure, merge `fix/phase1-clear` into `main`, push, then continue through every phase doc and slice) is in [`maintainer/focus.md`](maintainer/focus.md#post-merge-workflow-official).
