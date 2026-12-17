# Rules

> **Skim:** Ground rules for every change, then working rules for agents.

**Source:** relocated verbatim from the former root `PLAN.md` ("Ground rules") on 2026-12-08; nothing was reworded. The "Working rules for agents" section is new.

## Ground rules

- Never treat a release as final until the user gives the green light.
- Patches in `patches/switcher/` are the source of truth. `up/` is generated.
- Never delete or weaken an upstream code path to make a fork feature work.
- Do not change upstream defaults silently. A fork behaviour that differs from
  upstream (a prompt, a new default) is listed under "Behaviour changes" and
  documented in `docs/decisions.md`.
- Patches do not touch `manifest.json`, CSP, permissions or
  `externally_connectable`. Release identity (name, key, gecko id, `update_url`)
  is applied by a packaging-time overlay, never by the patched source (P-5).
- Chrome (Chromium: Chrome, Edge, Brave) is the tested target. Firefox builds
  and passes tests; temporary-add-on smoke is done. Safari is on hold,
  unverified and unsupported (macOS 13+, native Xcode wrapper, Mac test machine).
- No legacy or backward-compat layer.
- Commits are authored `zamdevio <me@zamdev.io>` and SSH-signed. Release tags
  are annotated and SSH-signed (P-3).
- Docs-only and CI-only changes do not get a release tag (P-2).
- Node 26.14.0 is required (CI pins the same version).

## Working rules for agents

- **Do not commit, push, tag, release or change anything on GitHub unless the user explicitly asks for that exact action.** Leave edits unstaged in the working tree. Do not stash, reset or clean.
- Edit patches under `patches/switcher/`, never `up/` (generated). After a patch edit, update `patches/catalog/<tag>.json` hashes only after a green `scripts/patcher.sh run`.
- Never print, log or commit a token. `scripts/revocation.sh` takes tokens as input and never echoes them.
- User-facing text (`README.md`, `docs/`, `SECURITY.md`, `NOTICE.md`) is written in the present tense, with no `v1` or "later" labels, no slice IDs, and no "placeholder" wording. Slice IDs (C-1, B-9, Q4 and so on) live under `maintainer/`.
- Priority maintainer docs (`focus.md`, `phases/queue.md`, `phases/README.md`, root `AGENT.md`) must not name the current `main` commit hash, “HEAD is …”, or a speculative next fork tag. Point at `config/release.conf`, `config/fork.conf`, or “the latest published release” instead.
- **Exception:** if any phase changes something security-relevant that the README already claims, fix that claim in the same commit; do not wait for the release checklist ([`../phases/checklist.md`](../phases/checklist.md)).
- **Upstream versions and patches:** any work on a new upstream version, and any new or changed patch, follows [`../systems/upstream.md`](../systems/upstream.md). A new patch adds its entry there in the same change.
- Keep `maintainer/` as the control plane: plans in [`../phases/`](../phases/README.md), system maps in [`../systems/`](../systems/README.md), landed records in [`../shipped/`](../shipped/README.md), run records in [`../smoke/`](../smoke/README.md).
- When behaviour or a path changes, update the doc that describes it in the same change.

---

**Related:**
- [`architecture.md`](./architecture.md) — product, goal, maintainer, layout, runtime
- [`../phases/questions.md`](../phases/questions.md) — decisions still waiting on the user
