# Architecture

Control-plane map of the repository. **Source of truth** for layout and boundaries. Phasing lives in [`../phases/`](../phases/README.md); per-subsystem detail in [`../systems/`](../systems/README.md).

---

## 1. Product

What this repository is and the guarantee it makes.

**Source:** three files of this folder that described the project, the maintainer and the identity of release builds, folded in on 2026-12-08 (sections 1, 2 and 6); nothing was reworded.

> Sources: scan report (`protonpass-scan-report.md`, 2026-12-08), live Chrome test (2026-12-08), release history via `gh release list` (read-only).

Repo: `zamdevio/protonpass` - upstream pinned at `proton-pass@1.45.0`
(commit `dff435a6bfd387b7b70b5303427751a4dc291b74`).


## Goal

A reproducible, patch-based multi-account switcher for the Proton Pass browser
extension, with the guarantee: **the multi-account feature must not weaken
upstream Proton Pass security guarantees.** The guarantee is backed by repeated
adversarial audits and automated scans, not by a claim that the fork is flawless.

---

## 2. Maintainer

Who owns the fork and how commits and tags are attributed.

- **Repository:** `zamdevio/protonpass` on GitHub, an unofficial GPL-3.0 patches-only fork of the Proton Pass browser extension. It is not affiliated with Proton (see [`NOTICE.md`](../../NOTICE.md)).
- **Owner and release authority:** the user. A release is never final until the user gives the green light.
- **Commit author:** `zamdevio <me@zamdev.io>`, SSH-signed. Release tags are annotated and SSH-signed (item P-3 in the [issue map](../phases/issuemap.md); the process is in [`releases.md`](../systems/releases.md)).
- **Security reports:** follow [`SECURITY.md`](../../SECURITY.md).
- **Agents:** may research, edit the working tree and propose changes. Commits, pushes, tags and releases need an explicit request ([`rules.md`](./rules.md)).

---

## 3. Repository topology

```text
protonpass/
├── patches/switcher/latest/     00–06 numbered patches + seams.list anchors   (source of truth)
├── patches/catalog/      per-tag JSON: upstream SHA + every patch hash
├── scripts/              patcher.sh (list | verify | run), setup, install, apply, seams, smoke, revert,
│                         revocation, upstream; shared helpers in lib/ (common.sh, logging.sh)
├── config/               fork.conf (PROTON_MAX_REF), release.conf (FORK_RELEASE_TAG baked into the build)
├── up/                   generated shallow checkout of ProtonMail/WebClients; never edit, never commit
├── versions/<tag>/<target>/  built extension + build-info.json (gitignored)
├── logs/                 full run logs (gitignored)
├── docs/                 user and auditor docs
├── maintainer/           control plane: agents, phases, systems, shipped, smoke, temp
└── .github/workflows/    verify.yml, upstream-drift.yml
```

| Layer | Owns | Does not |
|-------|------|----------|
| `patches/switcher/latest/` | Every change to upstream source, as small unified diffs | Manifest, CSP, permissions, `externally_connectable` |
| `scripts/patcher.sh` | Clone, install, apply, verify, test, build, snapshot, from one supported tag | Choosing a release tag (that is `config/release.conf`) |
| `up/` | Nothing durable: it is regenerated | Being edited by hand |
| `maintainer/` | Plans, maps, records | Product code |

Patch ownership of upstream files is listed in [`../systems/switcher.md`](../systems/switcher.md) and [`../../docs/seams.md`](../../docs/seams.md).

---

## 4. Runtime: worker, registry and accounts

Summary of [`../../docs/seams.md`](../../docs/seams.md), which keeps the detail.

- **The worker owns every account operation.** Clients (popup, settings) only send a message and render the result.
- **State locations:** the active session is upstream's in-memory `authStore` plus `ps` in `storage.local`, unchanged. Saved accounts live in `switch:sessions` in `storage.local`, owned by `multiSessions.ts`. The account list in the UI is `SessionsProvider`, a read-only view of the worker registry.
- **Registry key:** one entry per `UserID`; `UID` and `LocalID` change on every sign-in. Each entry is the account's `EncryptedAuthSession` in the same envelope as `ps`. Writes run one at a time in call order.
- **Switch:** `parkActiveAccount` (copy `ps` into the registry, sign out locally without a revoke) then `resumeAccount` (write the saved blob to `ps`, run upstream `resumeSession`). If the resume fails, the previous account is resumed, so the extension is never left half-switched.
- **Add account:** `AUTH_ACCOUNT_ADD` builds a fork with `ForkType.LOGIN` and opens the tab; a one-shot intent with a five-minute expiry binds it to that fork.
- **Sign out:** removes the account from the registry, revokes it with upstream `logout`, resumes the next saved account. Signing out another account queues its revoke. "Sign out all" clears the registry and runs a full upstream logout. The revoke queue is mapped in [`../systems/revocationqueue.md`](../systems/revocationqueue.md); the planned redesign is [`../phases/revocationstability.md`](../phases/revocationstability.md).
- **Messages:** `AUTH_ACCOUNT_ADD`, `AUTH_ACCOUNT_SWITCH`, `AUTH_ACCOUNT_LOGOUT`, `AUTH_SESSIONS`, accepted from extension pages only (patch 03).

---

## 5. Hard product rules

Short form; the full list is [`rules.md`](./rules.md).

1. Patches are the source of truth; `up/` is generated.
2. Never delete or weaken an upstream code path to make a fork feature work.
3. Patches never touch `manifest.json`, CSP, permissions or `externally_connectable`.
4. A release is never final until the user gives the green light.

---

## 6. Identity of release builds

Name, keys and icon of distributed zips, and why patches never touch the manifest.

Release zips carry a distinct name ("Pass Multi-Account (unofficial, based on Proton
Pass)"), their own Chrome `key` and Firefox gecko id, and their own icon. These are
applied by `scripts/package.sh` as a manifest overlay after the build, so patches
still never touch the manifest. The private key stays offline. Changing the ID
changes the extension's storage origin: current users must sign in again. Personal
builds from `patcher.sh run` keep Proton's ID (documented collision with the Web Store
copy). See Q1 and Q10.

---

**Related:**
- [`rules.md`](./rules.md) — ground rules
- [`git.md`](./git.md) — commit, push, tag and branch policy
- [`onboarding.md`](./onboarding.md) — reading order and a trace of one build
- Root [`AGENT.md`](../../AGENT.md) — repository map for a new agent chat

---

## Earlier headers and cross-links of the folded files

Kept so no line of the folded files is lost. Links point to the files as they are named now.

### From the project file

# Project identity
> **Skim:** What this repository is and the guarantee it makes.
**Source:** relocated verbatim from the former root `PLAN.md` (title block and "Goal") on 2026-12-08; nothing was reworded.

**Related:**
- [`rules.md`](./rules.md) — ground rules
- [the maintainer file](./architecture.md#2-maintainer) — who maintains it and how work is signed
- [`AGENT.md`](../../AGENT.md) — repository map for new agents

### From the maintainer file

# Maintainer identity
> **Skim:** Who owns the fork and how commits and tags are attributed.
**Source:** assembled from the former `PLAN.md` ground rules and `NOTICE.md`; no new facts.

**Related:**
- [`rules.md`](./rules.md)
- [release build file](./architecture.md#6-identity-of-release-builds) — identity of distributed builds

### From the release build file

# Identity of release builds
> **Skim:** Name, keys and icon of distributed zips, and why patches never touch the manifest.
**Source:** relocated verbatim from the former root `PLAN.md` ("Identity of release builds") on 2026-12-08; nothing was reworded. Proposal status is unchanged.

**Related:**
- [`../systems/releases.md`](../systems/releases.md)
- [`../phases/questions.md`](../phases/questions.md) — Q1 and Q10
- Duplicate heading of that file, `Identity of release builds`.
- Duplicate heading of that file, `Identity of release builds`.

### Earlier index of this folder

# Agent docs

> **Skim:** Who the project is, who maintains it, and the rules every agent works under. This folder holds the agent-facing docs.

| Page | What it covers |
|------|----------------|
| [`architecture.md`](./architecture.md) | What the repository is, the guarantee it makes, upstream pin, owner, commit and tag attribution, name, keys and icon of distributed builds |
| [`rules.md`](./rules.md) | Ground rules and working rules for agents |
| [`git.md`](./git.md) | Commit, push, tag and branch policy |
| [`onboarding.md`](./onboarding.md) | Reading order and a trace of one build |
| Root [`AGENT.md`](../../AGENT.md) | Entry point for a new agent chat |
