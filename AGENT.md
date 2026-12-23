# AGENT.md — Proton Pass multi-account fork (chat starter)

New agent chats: read this, then follow the links. Do **not** treat this file as a second control plane — detail lives under [`maintainer/`](maintainer/README.md).

## First reads

1. [`maintainer/agents/rules.md`](maintainer/agents/rules.md) — ground rules and working rules (no commit or push unless asked).
2. [`maintainer/focus.md`](maintainer/focus.md) — what comes first.
3. [`maintainer/shipped/productpass.md`](maintainer/shipped/productpass.md) — the current workstream.
4. [`maintainer/agents/onboarding.md`](maintainer/agents/onboarding.md) — reading order and a trace of one build.

Then open only the doc for the slice you are working on. Check [`maintainer/shipped/`](maintainer/shipped/README.md) before re-implementing anything.

## What this repo is

An unofficial, GPL-3.0, **patches-only** fork of the Proton Pass browser extension. It adds a built-in multi-account switcher by applying small numbered patches to a pinned upstream checkout. Nothing from upstream is stored here.

- **Upstream:** `ProtonMail/WebClients`, tag `proton-pass@1.46.0`, commit `f3dd084bcdceaae3e6d6101a2bd08d7e9168fdf5` (`f3dd084`).
- **Guarantee:** the multi-account feature must not weaken upstream's session, fork, storage or manifest protections. Evidence: [`docs/security.md`](docs/security.md), [`docs/threats.md`](docs/threats.md).
- **Targets:** Chrome (Chromium) is the tested target. Firefox builds and passes tests; its temporary-add-on smoke is done. Safari is on hold and unsupported.
- **Not affiliated with Proton.** See [`NOTICE.md`](NOTICE.md); vulnerabilities go through [`SECURITY.md`](SECURITY.md).

## Where we are

- **Pin:** the value of `PROTON_MAX_REF` in [`config/fork.conf`](config/fork.conf). Do not bump it until a later tag has a green `scripts/patcher.sh run`.
- **Patches:** `patches/switcher/latest/` is the working set. A frozen copy lives under `patches/switcher/<pin>/`. `scripts/patcher.sh view` prints the note for a catalog tag.
- **Release tag:** the value baked into a build is `FORK_RELEASE_TAG` in [`config/release.conf`](config/release.conf). Stable tags are `fork-<upstream>`. Development tags are `fork-<upstream>-rN`. See [`docs/fork-status.md`](docs/fork-status.md).
- **Still open:** tag-triggered release artifacts, then an explicit release request. Do not commit, push, tag, or publish unless asked.
- **Later:** signed Firefox distribution, offline `fork-status.json` signing, and user-side repository protection. Upstream bumps wait for an explicit go-ahead.

Do not re-litigate closed items. Prefer a fresh chat over replaying a long thread. Do not put the current `main` commit hash or “next tag” claims in priority docs; they go stale.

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
| `patches/switcher/latest/07-revocation-stability.patch` | Record hard logouts, retry revokes, and keep pending rows |
| `patches/switcher/latest/08-account-security.patch` | Clipboard auto-clear per account, Security tab, lock prompt |
| `patches/switcher/latest/09-decision-free.patch` | Lock badge, account header switch list, settings switch progress |
| `patches/switcher/latest/10-release-status.patch` | Severity banners and a required update for high and critical flags |
| `patches/switcher/latest/11-session-keep.patch` | Parked token refresh, inactive-session removal, lock-screen switching |
| `patches/switcher/latest/12-account-ops.patch` | Skip onboarding during a switch or add; Copy token only in `fork-dev` |
| `patches/switcher/latest/13-account-stability.patch` | Popup layout, settings unlock, sign-out dialogs |
| `patches/switcher/latest/seams.list` | Semantic anchors grepped before every build |
| `patches/catalog/proton-pass@1.46.0.json` | Pins the upstream SHA and every patch hash; a tag is supported only if its catalog exists |
| `scripts/patcher.sh` | Canonical CLI: `list`, `view`, `verify`, `run` ([`docs/scripts.md`](docs/scripts.md)) |
| `scripts/smoke.sh` | verify, vitest, production build, manifest assertions |
| `scripts/env.sh` | Sourced shared environment (not a CLI) |
| `scripts/setup.sh`, `install.sh`, `apply.sh`, `revert.sh` | Clone, install, apply patches, restore `up/` |
| `scripts/seams.sh` | Greps the anchors in `seams.list` |
| `scripts/upstream.sh` | Lists upstream tags newer than `PROTON_MAX_REF`; used by `upstream-drift` |
| `scripts/drift.sh`, `scripts/drifttest.sh` | Upstream drift issue watcher and its offline tests |
| `scripts/forkstatus.sh`, `scripts/forkstatustest.sh` | Status-file lockout check and its offline tests |
| `scripts/revocation.sh` | Manual revocation check against `GET /core/v4/users`; never prints tokens |
| `scripts/lib/common.sh`, `scripts/lib/logging.sh` | `[patcher]` output helpers; run logs and summary parser |
| `config/fork.conf` | `PROTON_MAX_REF`, the newest validated release |
| `config/release.conf` | `FORK_RELEASE_TAG` baked into the build (`fork-dev` for development builds) |
| `fork-status.json` | Release and security status read by the extension's notices |
| `fork-status.ack` | Same-change acknowledgement for a status update that newly hides the vault for the latest published release |
| `up/` | **Generated.** Disposable shallow checkout of upstream; never edit, never commit |
| `versions/<tag>/<target>/` | Built extension plus `build-info.json` (gitignored) |
| `logs/` | Full run logs (gitignored) |
| `docs/` | User and auditor docs ([`docs/README.md`](docs/README.md)); every script is in [`docs/scripts.md`](docs/scripts.md), every path in [`docs/tree.md`](docs/tree.md) |
| `maintainer/` | Control plane (below) |
| `.github/workflows/` | `verify.yml`, `upstream-drift.yml`, `fork-status.yml`, `osv-scan.yml` ([`maintainer/systems/ci.md`](maintainer/systems/ci.md)) |
| `README.md`, `NOTICE.md`, `SECURITY.md`, `LICENSE`, `assets/` | Public front door, attribution, reporting policy, GPL-3.0, logo |

## Build

Node 26.15.0 and pnpm 12 are required. Patches in `patches/switcher/latest/` are the source of truth.

```bash
COREPACK_HOME=$HOME/.corepack scripts/patcher.sh run proton-pass@1.46.0              # Chrome
COREPACK_HOME=$HOME/.corepack scripts/patcher.sh run proton-pass@1.46.0 -t firefox   # Firefox
scripts/patcher.sh list
scripts/patcher.sh view
scripts/patcher.sh verify proton-pass@1.46.0
```

Output lands in `versions/proton-pass@1.46.0/<target>/`; the full log in `logs/run-<timestamp>.log`. Add `-s` for stages and a summary only. Firefox manual test: `about:debugging#/runtime/this-firefox`, "Load Temporary Add-on", `versions/proton-pass@1.46.0/firefox/manifest.json`.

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
- Do not change upstream defaults silently; list the difference under [behaviour changes](maintainer/shipped/productpass.md) and in [`docs/decisions.md`](docs/decisions.md).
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
