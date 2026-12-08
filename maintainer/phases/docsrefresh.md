# Docs refresh

> **Skim:** The final phase: refresh `README.md` and `docs/` so they describe the shipped behaviour, run the stale-name and link checks, and remove the 🚧 banner once the release criteria are met.

**Status:** not started. Runs last, after every other phase doc. **Related:** [`README.md`](./README.md) (phase order) · [`fixrelease.md`](./fixrelease.md) (release, FR-7) · [`../agents/rules.md`](../agents/rules.md) (README rules) · [`../../AGENT.md`](../../AGENT.md#readme-rules) · [`../focus.md`](../focus.md)

## Rules

- **Exception:** if any phase changes something security-relevant that the README already claims, fix that claim in the same commit; do not wait for this phase.
- The README describes shipped, verified behaviour, never planned behaviour.

## Slices

| Slice | Goal | Status |
|-------|------|--------|
| **DR-1** | Check every README claim against what actually shipped and remove anything untrue. | Not started. |
| **DR-2** | Refresh `docs/` to match the final behaviour, especially security and the threat model. | Not started. |
| **DR-3** | Run the stale-name search, the other-project-name search and the link check. | Not started. |
| **DR-4** | Make sure the README follows its rules: present tense, no "later" or "placeholder" wording. | Not started. |
| **DR-5** | Remove the 🚧 banner once the release criteria are met. | Not started. |

### DR-1: README claims against shipped behaviour

- **Goal:** Check every README claim against what actually shipped and remove anything untrue.
- **Scope:** Every statement in `README.md` about the switcher, revocation, per-account security, Firefox, builds and releases, compared with the code, [`../shipped/`](../shipped/README.md) and the other phase docs.
- **Files touched:** `README.md`.
- **Acceptance / verify:** Each claim is backed by shipped code or a shipped record; untrue claims are removed or corrected.
- **Status:** Not started.

### DR-2: `docs/` refresh

- **Goal:** Refresh `docs/` to match the final behaviour, especially security and the threat model.
- **Scope:** [`../../docs/`](../../docs/README.md): overview, security, threats, setup and troubleshooting.
- **Files touched:** `docs/*.md`.
- **Acceptance / verify:** `docs/security.md` and `docs/threats.md` describe the shipped protections and open risks; no doc describes superseded behaviour.
- **Status:** Not started.

### DR-3: Stale-name, other-project-name and link checks

- **Goal:** Run the stale-name search, the other-project-name search and the link check.
- **Scope:** The whole repository except generated `up/`. Stale names include old file names from before the hyphen-free rename and the former root `PLAN.md`. No other project's name appears anywhere.
- **Files touched:** Any doc with a stale name or a broken link.
- **Acceptance / verify:** Link check reports 0 broken links; stale-name and other-project-name searches return 0 matches.
- **Status:** Not started.

### DR-4: README rules

- **Goal:** Make sure the README follows its rules: present tense, no "later" or "placeholder" wording.
- **Scope:** The README rules in [`../../AGENT.md`](../../AGENT.md#readme-rules) and [`../agents/rules.md`](../agents/rules.md): present tense, no `v1` or "later" labels, no slice or issue IDs, no "placeholder" wording.
- **Files touched:** `README.md`, `docs/`, `SECURITY.md`, `NOTICE.md`.
- **Acceptance / verify:** `rg -n -i "later|placeholder|\bv1\b"` over the user-facing docs returns no rule violations; no slice IDs outside `maintainer/`.
- **Status:** Not started.

### DR-5: Remove the 🚧 banner

- **Goal:** Remove the construction banner once the release criteria are met.
- **Scope:** The 🚧 banner at the top of `README.md`. Release criteria: FR-7 in [`fixrelease.md`](./fixrelease.md) (`fork-1.45.0-r35`, annotated signed tag and changelog entry), with Q2, Q3 and Q12 decided and the user green light; the release process is in [`../systems/releases.md`](../systems/releases.md).
- **Files touched:** `README.md`.
- **Acceptance / verify:** The release is out and the user has given the green light; the banner is removed in the same change.
- **Status:** Not started.
