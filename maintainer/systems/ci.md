# CI

> **Skim:** Workflows that exist now and the hardening plan.

**Source:** relocated verbatim from the former root `PLAN.md` ("CI hardening") on 2026-12-08; nothing was reworded. The "Current workflows" table is new.

## Current workflows

| File | Trigger | Role |
|------|---------|------|
| [`verify.yml`](../../.github/workflows/verify.yml) | push, pull request, manual | Rebuilds the validated build from a clean checkout for `chrome` and `firefox`, uploads the reproduced extension, and compares checksums from a second runner |
| [`release.yml`](../../.github/workflows/release.yml) | push of a `fork-*` tag | Builds Chrome and Firefox zips with `INSTALL.md`, attests provenance, and opens a draft prerelease. Gated by the `release` environment. See [`releases.md`](./releases.md) |
| [`upstream-drift.yml`](../../.github/workflows/upstream-drift.yml) | daily at 06:17 UTC (14:17 MYT), manual (`dry_run`), push to `main` touching `config/fork.conf` | Keeps one GitHub issue per unhandled upstream Pass release; see [Upstream drift watcher](#upstream-drift-watcher) |
| [`fork-status.yml`](../../.github/workflows/fork-status.yml) | push, pull request, manual | Validates `fork-status.json` and fails a change that newly hides the vault for the latest published fork release unless `fork-status.ack` names that threshold, severity, and reason. See [`docs/fork-status.md`](../../docs/fork-status.md). `main` must require this check before a direct push is blocked. |
| [`osv-scan.yml`](../../.github/workflows/osv-scan.yml) | weekly, manual | Informational upstream lockfile advisory report. Findings do not fail the job. |


## CI hardening

- Pin all actions by SHA with version comments; Dependabot for `github-actions`.
- Top-level `permissions: contents: read`; `persist-credentials: false`.
- Release job alone gets `contents: write`, `id-token: write`, `attestations: write`.
- Jobs: build matrix (chrome, firefox), reproducibility double build, shellcheck, actionlint,
  zizmor, gitleaks, scheduled osv-scanner (informational) and CodeQL (JavaScript) on the
  patched tree.
- Delete the `if: false` Safari job; Safari status lives in the docs.
- `upstream-drift.yml` keeps `issues: write`; the new-tag branch also runs the patcher in dry
  run and attaches the failing seam diff (item B).

## Upstream drift watcher

### Purpose

Tell the owner when Proton ships a Pass release newer than the fork's validated baseline, once per version, without spamming, and stay loud when the check itself breaks. The fork patches are anchored to one pinned upstream commit, so a new upstream tag (above all a security release) means the patches must be re-validated; until then users stay on an older Proton base.

### Status

- **Lifecycle:** `evolving`. Redesigned 2026-12-08 (phase slice [CI-6](../phases/ci.md)); the first design ran daily with `|| true` and commented on the same issue every day.
- **Fixes two weak spots of the first version:** (1) the same comment was posted every day while a release was unhandled; (2) `scripts/upstream.sh --newest || true` hid lookup failures, so a broken lookup showed a green run and a release could be missed.

### Scope

- **In scope:** detecting newer `proton-pass@X.Y.Z` tags, the drift issue lifecycle, owner notification.
- **Out of scope:** downloading or building the new tag, changing patches, bumping `PROTON_MAX_REF` (all manual).

### Primary artifacts

- [`.github/workflows/upstream-drift.yml`](../../.github/workflows/upstream-drift.yml): triggers, permissions, one job.
- [`scripts/drift.sh`](../../scripts/drift.sh): all the logic (lookup retries, issue lifecycle, run summary).
- [`scripts/drifttest.sh`](../../scripts/drifttest.sh): offline tests with a stub `gh` and a stub tag lister.
- [`scripts/upstream.sh`](../../scripts/upstream.sh): lists tags newer than `PROTON_MAX_REF` (interface unchanged); [`config/fork.conf`](../../config/fork.conf) holds the pin.

### Triggers

| Trigger | When | Notes |
|---------|------|-------|
| `schedule` | `17 6 * * *`: daily 06:17 UTC = 14:17 MYT (UTC+8) | Detection is daily so a release is seen within a day. |
| `workflow_dispatch` | manual | Input `dry_run` (boolean, default false): computes everything, prints it to the job summary, writes nothing to GitHub. |
| `push` to `main`, `paths: config/fork.conf` | after a pin bump | Closes the matching issue right after the bump instead of waiting for the next daily run. |

The job has `concurrency: upstream-drift` (`cancel-in-progress: false`, so two runs never create duplicate issues), `timeout-minutes: 10`, and `permissions: contents: read, issues: write` only. Actions stay pinned to commit SHAs and checkout uses `persist-credentials: false`. Node 26.15.0 is still installed because `scripts/upstream.sh` sources `scripts/env.sh`, which requires Node 26.15.0 or later in the 26 line, and pnpm or corepack.

### Notifications

GitHub-only; **no mail secrets, no SMTP, no third-party mail action.**

- Every new drift issue is **assigned to `zamdevio`** and its body **@mentions `@zamdevio`**. The assignment and the mention are made by `github-actions[bot]`, and both make GitHub email the owner.
- Every reminder comment starts with `@zamdevio`, so each reminder is a fresh notification.
- The daily "Last checked" edit is an issue edit and notifies nobody.
- When the lookup still fails after its retries, the job fails red. GitHub emails the person who last edited the cron schedule when a scheduled run fails.
- The owner needs email notifications on in GitHub settings for **Participating and @mentions** and for **Actions** failed workflows (on "Send notifications for failed workflows only" is fine). Without them the issue is still created, but no email arrives.

### Flow

1. `scripts/drift.sh` reads `PROTON_MAX_REF` and calls `scripts/upstream.sh`. A failed lookup is retried 3 times after sleeping 10 s, 30 s and 60 s; if the 4th attempt fails the job exits non-zero (red) and the summary says `FAILED`. "Lookup failed" is never confused with "no newer tags" (exit 0, empty output).
2. Every tag is checked against `^proton-pass@[0-9]+\.[0-9]+\.[0-9]+$` before it is used in any issue text; anything else aborts the run.
3. It lists issues labelled `upstream-drift` (all states) and reads the hidden marker `<!-- upstream-drift:proton-pass@X.Y.Z -->` in each body. Issues are never matched by title.
4. It acts on the newest version (below), then closes every other open drift issue.
5. It writes `$GITHUB_STEP_SUMMARY` on every run: pinned version, newest upstream, versions behind, action taken, checked-at time (UTC).

### Issue lifecycle (one issue per upstream version)

| Situation | Action |
|-----------|--------|
| Newest version has no issue | Create the `upstream-drift` label if missing, open the issue, assign `zamdevio`, @mention `@zamdevio`. The body has the newest version, every version newer than the pin, the upstream tag link, the tag date (best effort, GitHub-hosted upstream only), versions behind, the three manual steps, `Last checked: <UTC>` and "informational; nothing downloaded or merged". |
| Issue open, still unhandled | Daily: edit only the `Last checked` line (silent). At most every 84 hours (3.5 days), measured from creation or the last comment containing `<!-- upstream-drift:reminder -->`: one short reminder comment that @mentions the owner (days open, pin, versions behind). |
| A newer version appears while an older issue is open | The new issue is opened first, then the old one gets "Superseded by `X` (#N)" and is closed. At most one drift issue stays open. |
| Pin reaches or passes an issue's version (push or daily) | Comment "Resolved: pin bumped to `<PROTON_MAX_REF>` in `<short sha>`" and close. |
| Issue closed by hand while the version is still above the pin | Left closed; not reopened and no replacement for that version. A newer version still opens a new issue. |
| Up to date | Nothing, apart from closing resolved issues. |
| `dry_run` | Everything is computed and printed (job summary and log lines `[dry run] would run: gh ...`); no GitHub write is made. |

### Considered and skipped

- **Patch-break preview job** (try the patch set on the new tag and list failing patches): slower, downloads and runs upstream code in CI, and a maintenance cost; the issue already lists the manual `patcher.sh run <tag> --force` step.
- **Keepalive** (stop GitHub disabling the schedule after 60 days without repository activity): the repository is active; a daily run summary and the failure email are enough.
- **SMTP or mail-action step:** would put a long-lived mail credential in CI of a security fork; GitHub's own notifications cover the need.

### Tests

`scripts/drifttest.sh` runs `drift.sh` offline against a stub `gh` and stub tag lister: up to date, new version (assignee, mention, marker, all versions, link), silent edit, reminder throttling at 84 hours, supersede ordering, pin-bump close, hand-closed respected, retry/backoff and red exit on lookup failure, malformed tag rejected, dry run writes nothing. Run it after any change to the script; `actionlint` and `shellcheck` must stay clean.

### Cross-links

- [`../../docs/scripts.md`](../../docs/scripts.md): `drift.sh`, `drifttest.sh`, `upstream.sh`.
- [`upstream.md`](./upstream.md): how a version bump uses the drift issue.
- [`../phases/ci.md`](../phases/ci.md): slice CI-6.

### Change discipline

Update this section in the same change that alters the workflow or `scripts/drift.sh`.

---

**Related:**
- [`build.md`](./build.md)
- [`releases.md`](./releases.md)
- [`../phases/rollout.md`](../phases/rollout.md) — Phase 2 build and release plumbing
