# Tooling and script recovery (workstream)

> **Skim:** Patcher and helper-script robustness: stale or drifted `up/`, recovery when a run fails, seam/anchor maintenance, and clearer failure output. Contributor-only.

**Status:** partly implemented (stale-checkout prompt and `-y/--yes` added to `setup.sh`/`patcher.sh`). **Related:** [`issuemap.md`](./issuemap.md) (R-4) · [`../systems/upstream.md`](../systems/upstream.md) · [`../systems/ci.md`](../systems/ci.md)

## Decisions (2026-12-08)

- Script failures are contributor-facing only; they do not reach released users (the README status line covers releases).
- Recovery must prefer a fresh `up/` over hand-merging generated output.
- `patcher.sh run` may prompt on a TTY before replacing a stale `up/`; non-interactive runs require `--force` or `-y/--yes`.
- `PROTON_FORCE=1` and `-y/--yes` both mean "replace `up/` without further confirmation".

## Current behaviour (verified)

- `scripts/setup.sh` dies when `up/` is at a different ref unless `PROTON_FORCE=1`.
- `scripts/patcher.sh run` accepts `--force`, `-s/--silent`, `-t/--target`; it now also accepts `-y/--yes`.
- A stale `up/` (wrong ref or upstream SHA) is detected by `verify_catalog`, but the message only says to re-run setup.
- A real run can fail with missing seams/files and `no test results detected`, with no next step.

## Target design

- Detect a stale or drifted `up/` early and either replace it with consent or print an explicit recovery command.
- Keep the recovery steps in maintainer docs, not in `docs/*`.
- Improve script help and failure output so a failed run names the missing anchor/file and the command to run next.

## Slices

| Slice | Goal | Status |
|-------|------|--------|
| **TL-1** | Stale-checkout handling: TTY prompt plus `-y/--yes`/`--force` (implemented in `setup.sh` and `patcher.sh`). | Implemented locally. |
| **TL-2** | Recovery playbook in maintainer docs: what to do when seams fail, files are missing, or no test results are detected; prefer `setup.sh ... --force` / `-y`. | Open. |
| **TL-3** | Failure output: print missing anchors/files and the suggested next command (`scripts/seams.sh`, `scripts/patcher.sh run <tag> --force`). | Open. |
| **TL-4** | Manual recovery drill on an existing `up/`: verify `revert.sh`, `apply.sh --check`, and `smoke.sh` paths. | Open. |
| **TL-5** | Script help/consistency pass: every script accepts `-h/--help`; document `-y/--yes` and stale-checkout behaviour. | Partial (patcher/setup updated). |
| **TL-6** | Optional: a `--fresh` alias and a non-interactive default that never deletes `up/` without consent. | Open, for discussion. |
| **TL-7** | General script help and consistency: every script accepts `-h/--help`; shared flag parsing; consistent error messages and exit codes. | Open. |
| **TL-8** | Static checks: `bash -n` and `shellcheck` (if available) for all scripts; add a small `scripts/doctor.sh` environment check. | Open. |

### TL-1: stale checkout handling

- **Change:** `scripts/setup.sh` and `scripts/patcher.sh` gain `-y/--yes`; a TTY prompt offers to replace a stale `up/`.
- **Touches:** `scripts/setup.sh`, `scripts/patcher.sh`
- **Tests:** `bash -n`; manual stale-`up/` run.
- **Acceptance:** a stale `up/` is replaced only with consent or an explicit flag, and the existing `PROTON_FORCE=1` path still works.
- **Status:** Implemented locally.

### TL-2: recovery playbook

- **Change:** add a maintainer-only recovery section (this phase and `maintainer/systems/upstream.md`) listing the recovery steps.
- **Touches:** `maintainer/phases/tooling.md`, `maintainer/systems/upstream.md`
- **Tests:** link/path check.
- **Acceptance:** a failed run has a documented next step without touching `docs/*`.
- **Status:** Open.

### TL-3: clearer failure output

- **Change:** make patcher/seam failures name the missing anchor or file and the command to run next.
- **Touches:** `scripts/patcher.sh`, `scripts/seams.sh`, `scripts/lib/logging.sh`
- **Tests:** manual.
- **Acceptance:** a failed seam verification prints the anchor and `scripts/seams.sh`.
- **Status:** Open.

### TL-4: manual recovery drill

- **Change:** document and exercise recovery on an existing `up/` using `revert.sh`, `apply.sh --check`, and `smoke.sh`.
- **Touches:** `maintainer/phases/tooling.md`, `maintainer/systems/upstream.md`
- **Tests:** manual.
- **Acceptance:** recovery steps are verified once and recorded.
- **Status:** Open.

### TL-5: script help and consistency

- **Change:** ensure every script accepts `-h/--help`; document `-y/--yes` and stale-checkout behaviour in maintainer docs.
- **Touches:** `scripts/*.sh`, `maintainer/phases/tooling.md`
- **Tests:** `bash -n`, `shellcheck` if available.
- **Acceptance:** help text is consistent and mentions the new flag.
- **Status:** Partial.

### TL-6: optional non-destructive default

- **Change:** discuss whether the default should never delete `up/` without consent, and whether to add `--fresh`.
- **Touches:** `scripts/setup.sh`, `maintainer/phases/tooling.md`
- **Tests:** n/a.
- **Acceptance:** decision recorded.
- **Status:** Open, for discussion.

### TL-7: general script help and consistency

- **Goal:** every script accepts `-h/--help`; shared flag parsing; consistent error messages and exit codes.
- **Scope:** Issue-map adjacent: keep scripts contributor-friendly without changing user-facing docs.
- **Touches:** `scripts/*.sh`, `maintainer/phases/tooling.md`
- **Tests:** manual `--help` smoke.
- **Acceptance:** help text is consistent across scripts.
- **Status:** Open.

### TL-8: static checks and doctor

- **Goal:** `bash -n` and `shellcheck` (if available) for all scripts; add a small `scripts/doctor.sh` environment check.
- **Scope:** Contributor tooling only.
- **Touches:** `scripts/*.sh`, `maintainer/phases/tooling.md`
- **Tests:** CI or local.
- **Acceptance:** a single command reports missing tools and versions.
- **Status:** Open.

## Risks

- Prompting in CI would hang; the TTY check and `-y/--yes` avoid that.
- Replacing `up/` loses uncommitted debugging changes; `--force` already did this, and the prompt makes it explicit.

## Open questions

- [ ] **TL-Q1** Should non-interactive stale `up/` fail (current) or auto-replace when `PROTON_ALLOW_UNTESTED=1`?
- [ ] **TL-Q2** Should recovery steps live only in maintainer docs, or also in `docs/troubleshooting.md` later? (Current decision: maintainer only.)