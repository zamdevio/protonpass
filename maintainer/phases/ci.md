# CI hardening

> **Skim:** Workflow hardening: pinned actions, permissions, scanners, reproducibility double build.

**Status:** partly implemented locally. CI-5 compares checksums from separate runners. CI-3 stays blocked on Q11. **Related:** [`../systems/ci.md`](../systems/ci.md) · [`rollout.md`](./rollout.md) · [`issuemap.md`](./issuemap.md)

## Slices

| Slice | Goal | Status |
|-------|------|--------|
| **CI-1** | Five actions on mutable tags (`@v4`); `verify.yml` has no `permissions:` block and no `persist-credentials: false`. | Implemented locally (zizmor not in CI). |
| **CI-2** | `patcher.sh` `run` case: duplicate `-h\|--help` is unreachable; actionlint flags `if: false` in `verify.yml`. | Implemented locally. |
| **CI-3** | No CodeQL, zizmor, gitleaks, osv in CI; Dependabot security updates disabled; no branch protection or rulesets; secret scanning and push protection are enabled. | Decided. Enabling repository protection stays a user-side step. |
| **CI-4** | Upstream lockfile has 26 packages with advisories (cross-spawn CRITICAL on Windows batch spawn, dompurify HIGH not reachable, react-router ReDoS, tar, minimatch, xlsx, others in build tooling). None introduced by the fork. | Implemented locally. Weekly informational scan added. |
| **CI-5** | A CI job builds twice on separate runners and compares checksums. | Implemented locally. Separate verify jobs build Chrome and Firefox, and a compare job fails when their checksums differ. |
| **CI-6** | Upstream drift watcher: one issue per upstream version, throttled reminders, fail red on lookup errors. | Implemented 2026-12-08. |

### CI-1: S-1

- **Goal:** Five actions on mutable tags (`@v4`); `verify.yml` has no `permissions:` block and no `persist-credentials: false`.
- **Scope:** Issue-map fix: Pin by commit SHA with a version comment; top-level `permissions: contents: read`; `persist-credentials: false`; Dependabot for `github-actions`.
- **Files touched:** Touches: workflows
- **Acceptance / verify:** Tests: zizmor in CI Acceptance: zizmor reports zero high
- **Status:** Implemented locally (zizmor not in CI).

### CI-2: S-2

- **Goal:** `patcher.sh` `run` case: duplicate `-h\|--help` is unreachable; actionlint flags `if: false` in `verify.yml`.
- **Scope:** Issue-map fix: Move `-h\|--help` before the catch-all; delete the Safari job (documented as on hold).
- **Files touched:** Touches: scripts, workflows
- **Acceptance / verify:** Tests: shellcheck and actionlint in CI Acceptance: Both clean
- **Status:** Implemented locally. The disabled Safari job is removed.

### CI-3: N-1

- **Goal:** No CodeQL, zizmor, gitleaks, osv in CI; Dependabot security updates disabled; no branch protection or rulesets; secret scanning and push protection are enabled.
- **Scope:** Issue-map fix: Add scheduled CodeQL (JS) on the patched tree, zizmor/actionlint/gitleaks on PRs, enable Dependabot security updates, add a ruleset (see Q11).
- **Files touched:** Touches: workflows, repo settings (user)
- **Acceptance / verify:** Tests: - Acceptance: Jobs green
- **Status:** Decided 2026-12-14. Enabling repository protection stays a user-side step.

### CI-4: S-4

- **Goal:** Upstream lockfile has 26 packages with advisories (cross-spawn CRITICAL on Windows batch spawn, dompurify HIGH not reachable, react-router ReDoS, tar, minimatch, xlsx, others in build tooling). None introduced by the fork.
- **Scope:** Issue-map fix: Scheduled osv-scanner job (informational) with an allowlist note; track in the status doc.
- **Files touched:** Touches: workflows
- **Acceptance / verify:** Tests: - Acceptance: Weekly report
- **Status:** Implemented locally. Weekly informational scan added.

### CI-5: Reproducibility double build

- **Goal:** A CI job builds twice on separate runners and compares checksums.
- **Scope:** From [`../systems/build.md`](../systems/build.md) (Reproducibility).
- **Files touched:** `.github/workflows/verify.yml`.
- **Acceptance / verify:** Two builds produce identical checksums.
- **Status:** Implemented locally. The verify workflow builds each target on a second runner and compares `checksums.sha256` from the two runners. The same-runner double build stays as an extra check.

### CI-6: Upstream drift watcher redesign

- **Goal:** The daily workflow posted the same comment every day while a release was unhandled, and `|| true` made a failed tag lookup look green.
- **Scope:** One issue per upstream version (label plus hidden marker), assigned to and mentioning the owner; silent daily `Last checked` edit; reminder at most every 84 hours; supersede and auto-close on pin bump; hand-closed issues respected; lookup retried 10 s, 30 s, 60 s then fails red; run summary on every run; manual `dry_run`; trigger on pushes to `config/fork.conf`. Skipped on purpose: patch-break preview job, keepalive, SMTP.
- **Files touched:** `.github/workflows/upstream-drift.yml`, `scripts/drift.sh`, `scripts/drifttest.sh`.
- **Acceptance / verify:** `scripts/drifttest.sh` passes; `actionlint` and `shellcheck` clean; a manual `dry_run` run is green and writes nothing. Design: [`../systems/ci.md`](../systems/ci.md#upstream-drift-watcher).
- **Status:** Implemented 2026-12-08.
