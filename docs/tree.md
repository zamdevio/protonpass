# File tree

> **Skim:** What every file and folder in this repository is for, and who reads it. Every script, with its flags and examples, is explained in [`scripts.md`](./scripts.md).

## Top level

| Path | What it is | Who reads it |
|------|-----------|--------------|
| [`README.md`](../README.md) | Install, quick start, layout, release and compatibility notes. | Everyone |
| [`LICENSE`](../LICENSE) | GNU GPL v3. | Everyone |
| [`NOTICE.md`](../NOTICE.md) | States that this is an independent, unofficial fork of Proton's open source code, and credits it. | Everyone |
| [`SECURITY.md`](../SECURITY.md) | How to report a vulnerability in this fork. | Reporters |
| [`AGENT.md`](../AGENT.md) | Short map and first reads for an agent or contributor starting a new chat. | Contributors, agents |
| [`fork-status.json`](../fork-status.json) | Small file the built extension reads from GitHub to show update and security notices. Schema: [`docs/fork-status.md`](./fork-status.md). | Maintainers |
| `fork-status.ack` | Present only in a change that newly hides the vault for the latest published release. Names the threshold, severity, and reason. | Maintainers |
| [`assets/`](../assets) | Proton Pass logo and wordmark used by the README. | - |
| [`packaging/`](../packaging) | `INSTALL.md` — only packaging doc; ships in every release zip and in the generated release body. | Everyone who installs a release zip |
| [`config/`](../config) | `fork.conf` pins the newest validated Proton release (`PROTON_MAX_REF`); `release.conf` sets the fork release tag baked into a build. | Maintainers |
| [`patches/`](../patches) | The fork itself. `switcher/<tag>/` holds the frozen patches, `seams.list`, and `NOTES.md` for that tag. `switcher/latest/` is the working set while the current pin is being edited. `catalog/` holds one JSON file per supported Proton tag, pinning the upstream commit and every patch hash. `scripts/patcher.sh view` prints the note for a tag. | Auditors, maintainers |
| [`scripts/`](../scripts) | Shell tools that fetch, patch, verify, build and check the fork. Every script is documented in [`scripts.md`](./scripts.md). | Everyone who builds |
| [`docs/`](.) | User and auditor documentation (this folder). | Users, auditors |
| [`maintainer/`](../maintainer/README.md) | Planning, system maps and agent workflow. | Maintainers, agents |
| [`.github/workflows/`](../.github/workflows) | CI: `verify.yml` rebuilds from a clean checkout; `release.yml` attaches Chrome and Firefox zips on a `fork-*` tag; `upstream-drift.yml` watches for new Proton releases; `fork-status.yml` checks `fork-status.json`; `osv-scan.yml` reports upstream lockfile advisories. | Maintainers |

### Generated folders (not committed)

These are listed in `.gitignore`. They appear on your machine after you build and never in the repository.

| Path | What appears there |
|------|--------------------|
| `up/` | A throwaway shallow checkout of Proton's `WebClients` at the pinned tag, with the patches applied. Safe to delete; the scripts recreate it. |
| `versions/<tag>/<target>/` | The built extension for each tag and browser target, with `checksums.sha256` and `build-info.json`. |
| `logs/` | One log file per script run. |

## `docs/`

| File | What it covers |
|------|----------------|
| [`README.md`](./README.md) | Index of this folder. |
| [`overview.md`](./overview.md) | What the fork does and why patching works. |
| [`setup.md`](./setup.md) | Requirements, one-command build, loading the extension. |
| [`security.md`](./security.md) | The security guarantee, evidence and residual risks. |
| [`threats.md`](./threats.md) | Threat model: assets, boundaries, controls, non-goals. |
| [`auditguide.md`](./auditguide.md) | Five-minute reviewer walkthrough. |
| [`seams.md`](./seams.md) | Patch-by-patch design and exact anchors. |
| [`decisions.md`](./decisions.md) | Design decisions and the reason for each. |
| [`troubleshooting.md`](./troubleshooting.md) | Known errors and fixes. |
| [`dualinstance.md`](./dualinstance.md) | Why this repository exists. |
| [`capabilities.md`](./capabilities.md) | What the fork delivers and the status of each capability. |
| [`scripts.md`](./scripts.md) | Every script in `scripts/`: what it does and when to run it, plus the patcher CLI (`list`, `view`, `verify`, `run`), catalog, logs, release identity and environment overrides. The only scripts document. |
| [`tree.md`](./tree.md) | This guide. |

## `maintainer/`

Contributor and agent material. Start at [`maintainer/README.md`](../maintainer/README.md).

| Path | What it is for |
|------|----------------|
| [`focus.md`](../maintainer/focus.md) | What is being worked on right now. It sits at the top of `maintainer/`, not in `phases/`. |
| [`agents/`](../maintainer/agents/README.md) | Rules, architecture, git workflow and onboarding for agents and new contributors. |
| [`phases/`](../maintainer/phases/README.md) | One plan per phase of work, with slices and status, listed in phase order. `checklist.md` is the one-time checklist for the first proper release. |
| [`systems/`](../maintainer/systems/README.md) | How each subsystem is wired today: switcher, build, CI, releases, revocation queue, advisory pipeline. `upstream.md` is the version bump process and the permanent checklist for every new upstream version. |
| [`shipped/`](../maintainer/shipped/README.md) | Dated record of what landed, so finished work is not redone. |
| [`smoke/`](../maintainer/smoke/README.md) | Records of test runs (`runs/`), scrubbed of tokens and vault content. |
| [`temp/`](../maintainer/temp/.gitkeep) | Local scratch space. Contents stay untracked. |

## Related

- [`scripts.md`](./scripts.md): every script, how to run it, and the reference.
- [`../maintainer/systems/upstream.md`](../maintainer/systems/upstream.md): how a new upstream version is handled.
