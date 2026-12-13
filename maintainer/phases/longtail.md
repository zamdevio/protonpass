# Long tail

> **Skim:** Rollout Phase 6: scanners, install trust notes, advisory tracking, upstream bump rehearsal.

**Status:** partial. LT-2 and LT-3 are implemented locally. LT-4 drift detection was rehearsed; the 1.46.0 patch apply waits for that tag. LT-1 stays blocked on Q11. **Related:** [`rollout.md`](./rollout.md) · [`issuemap.md`](./issuemap.md)

## Slices

| Slice | Goal | Status |
|-------|------|--------|
| **LT-1** | No CodeQL, zizmor, gitleaks, osv in CI; Dependabot security updates disabled; no branch protection or rulesets; secret scanning and push protection are enabled. | Decided. Enabling repository protection stays a user-side step. |
| **LT-2** | Install uses `--trust-lockfile --ignore-scripts` and rewrites the `@protontech` scope to public npm (packages are published by Proton's `protontech-npm-bot`; lockfile integrity is still enforced). Four `@tpe/*` lockfile entries carry sha1 integrity (upstream). | Implemented locally with DF-9. |
| **LT-3** | Upstream lockfile has 26 packages with advisories (cross-spawn CRITICAL on Windows batch spawn, dompurify HIGH not reachable, react-router ReDoS, tar, minimatch, xlsx, others in build tooling). None introduced by the fork. | Implemented locally with DF-11. |
| **LT-4** | Rehearse `fork-1.46.0-r1` with the drift bot. | Partial. The drift check ran against current upstream tags. `proton-pass@1.46.0` is not published, so the patch apply for that tag waits. The pin stays `proton-pass@1.45.0`. |

### LT-1: N-1

- **Goal:** No CodeQL, zizmor, gitleaks, osv in CI; Dependabot security updates disabled; no branch protection or rulesets; secret scanning and push protection are enabled.
- **Scope:** Issue-map fix: Add scheduled CodeQL (JS) on the patched tree, zizmor/actionlint/gitleaks on PRs, enable Dependabot security updates, add a ruleset (see Q11).
- **Files touched:** Touches: workflows, repo settings (user)
- **Acceptance / verify:** Tests: - Acceptance: Jobs green
- **Status:** Decided 2026-12-14. Enabling repository protection stays a user-side step.

### LT-2: S-3

- **Goal:** Install uses `--trust-lockfile --ignore-scripts` and rewrites the `@protontech` scope to public npm (packages are published by Proton's `protontech-npm-bot`; lockfile integrity is still enforced). Four `@tpe/*` lockfile entries carry sha1 integrity (upstream).
- **Scope:** Issue-map fix: Keep, document in `docs/security.md`; verify the registry patch hash in the catalog (already) and log the resolved integrity of rewritten packages. Revisit `--trust-lockfile` when pnpm exposes a narrower flag.
- **Files touched:** Touches: docs
- **Acceptance / verify:** Tests: - Acceptance: Documented residual risk
- **Status:** Implemented locally with DF-9.

### LT-3: S-4

- **Goal:** Upstream lockfile has 26 packages with advisories (cross-spawn CRITICAL on Windows batch spawn, dompurify HIGH not reachable, react-router ReDoS, tar, minimatch, xlsx, others in build tooling). None introduced by the fork.
- **Scope:** Issue-map fix: Scheduled osv-scanner job (informational) with an allowlist note; track in the status doc.
- **Files touched:** Touches: workflows
- **Acceptance / verify:** Tests: - Acceptance: Weekly report
- **Status:** Implemented locally with DF-11.

### LT-4: Upstream bump rehearsal

- **Goal:** Rehearse `fork-1.46.0-r1` with the drift bot.
- **Scope:** Rollout Phase 6.
- **Files touched:** `scripts/upstream.sh`, catalog.
- **Acceptance / verify:** Patches apply or the failing seam diff is attached.
- **Status:** Partial. `scripts/upstream.sh` lists no tag newer than `proton-pass@1.45.0`, and `DRY_RUN=1 scripts/drift.sh` reports the pin is up to date. A hand run now prints its summary. The patch apply rehearsal waits until `proton-pass@1.46.0` exists. The pin was not changed.
