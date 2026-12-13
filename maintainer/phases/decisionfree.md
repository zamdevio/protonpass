# Decision-free fixes

> **Skim:** Issue-map items that no open question blocks. Each slice quotes the issue map for goal, fix, files and acceptance.

**Status:** partial. Automated slices are implemented locally. DF-4 has the planned switch and add guard; the live tab check stays for the later manual batch. DF-5 records add-account timing in the worker log; the live cause check stays for that batch. DF-10 tag grammar is implemented locally. **Related:** [`issuemap.md`](./issuemap.md) · [`../shipped/phase1fixes.md`](../shipped/phase1fixes.md) (the "Skipped" list) · [`questions.md`](./questions.md)

Items that wait on a decision are in [`decisionblocked.md`](./decisionblocked.md).

## Slices

| Slice | Goal | Status |
|-------|------|--------|
| **DF-1** | The 549 added lines of switch logic have no tests: `switchAccount`, `signOutAccount`, `parkActiveAccount`, `resumeAccount`, `saveAccount`, add-account fork path, `copyTokens`, release notice components. Coverage of `auth.service.ts` + `forkReleases.ts` is 36% (upstream code included). The test "never flags a build with an unknown tag" encodes R-1. | Implemented locally. Line coverage of `auth.service.ts` and `forkReleases.ts` is 80.2%. |
| **DF-2** | Parked-account rows show the full email and no lock state. | Implemented locally. Masked email, reveal on click, lock badge. |
| **DF-3** | Confirmed live: with two accounts the popup menu has a "Switch account" submenu; the account header is still plain text and with one account only "Add account" appears. Switching depends on the submenu or Settings -> Accounts. | Implemented locally. Header opens the account list. |
| **DF-4** | Onboarding tabs: sign-in leaves two extra tabs; adding account B opened the onboarding new-account page; one plain switch opened a "Thank you for installing" tab. Upstream opens `/onboarding.html#/welcome` when an `account.proton.me/auth-ext` tab messages the worker while a session exists (`ACCOUNT_EXTENSION`, `spotlight.ts` L69-96). Hypothesis for the switch case: a leftover Proton account tab re-fires that message when the switch makes `authStore.hasSession()` true again. Not yet attributed. | Implemented locally. Onboarding navigation is skipped while a switch or add is running, and a successful add closes the login tab. Live tab check stays for the later batch. |
| **DF-5** | The add-account login tab sat on "Loading..." for about 1 minute. | Partial. The worker logs how long add-account fork consume takes. The live cause check stays for the later batch. |
| **DF-6** | Builds are not bit-reproducible: `DATE_VERSION` is the build time (7 bundles differ per build); `builtAt` is in `build-info.json`; CI uses floating `node-version: '26'`. | Implemented locally. Two Chrome builds matched. CI pins Node 26.14.0 and pnpm 12.25.1 and compares a second build. |
| **DF-7** | `build-info.json` records only the upstream tag and sha. It has no fork tag, no fork commit, no patch hashes, no tool versions, so an artifact cannot be traced to a release. `verify_source` hashes patched files only. | Implemented locally. Snapshot records fork identity, patch hashes, tool versions, patched-file hash and full source-tree hash. |
| **DF-8** | `patcher.sh` `run` case: duplicate `-h\|--help` is unreachable; actionlint flags `if: false` in `verify.yml`. | Implemented locally. Help case is reachable. The disabled Safari job is removed and Safari stays documented as on hold. |
| **DF-11** | Upstream lockfile has 26 packages with advisories (cross-spawn CRITICAL on Windows batch spawn, dompurify HIGH not reachable, react-router ReDoS, tar, minimatch, xlsx, others in build tooling). None introduced by the fork. | Implemented locally. Weekly informational osv-scanner workflow added. |
| **DF-12** | Open settings pages flash a blank lock page and reload during a switch. | Implemented locally. Settings shows switch progress instead of the blank lock page, then reloads once. Manual flash check stays for the later batch. |
| **DF-9** | Install uses `--trust-lockfile --ignore-scripts` and rewrites the `@protontech` scope to public npm (packages are published by Proton's `protontech-npm-bot`; lockfile integrity is still enforced). Four `@tpe/*` lockfile entries carry sha1 integrity (upstream). | Implemented locally. Residual risk documented in `docs/security.md`. Install logs resolved `@protontech` integrity values. |
| **DF-10** | The parser accepts `-stable[.N]` tags that are never issued; `r1` does not exist; the reset rule on upstream bumps is undefined. | Implemented locally. Tags stay `fork-<upstream>-rN`, unused stable grammar is rejected, and the index resets to `r1` on an upstream bump. |

### DF-1: T-1

- **Goal:** The 549 added lines of switch logic have no tests: `switchAccount`, `signOutAccount`, `parkActiveAccount`, `resumeAccount`, `saveAccount`, add-account fork path, `copyTokens`, release notice components. Coverage of `auth.service.ts` + `forkReleases.ts` is 36% (upstream code included). The test "never flags a build with an unknown tag" encodes R-1.
- **Scope:** Issue-map fix: Add a worker-level suite with an in-memory storage and fake api: switch, rollback, sign-out (active/non-active/all), add intent, refresh during switch, lock after switch (`forceLock`). Add a `patcher.sh`-built smoke test for the tag.
- **Files touched:** Touches: new spec file, 02, 05
- **Acceptance / verify:** Tests: (is the fix) Acceptance: Fork switch code at or above 80% lines; suite runs in `smoke.sh`
- **Status:** Implemented locally. Measured line coverage of `auth.service.ts` and `forkReleases.ts` is 80.2% with the worker and release specs.

### DF-2: B-5

- **Goal:** Parked-account rows show the full email and no lock state.
- **Scope:** Issue-map fix: Add a lock badge from `lockMode` in the entry metadata. Mask parked-account emails only in a way that keeps accounts distinguishable (first two characters plus the domain, reveal on click); see B-11. (BH-5)
- **Files touched:** Touches: 01 (metadata), 04
- **Acceptance / verify:** Tests: Component test Acceptance: Two accounts with the same display name stay distinguishable
- **Status:** Implemented locally. Parked emails are masked, reveal on click, and show a lock badge.

### DF-3: B-6

- **Goal:** Confirmed live: with two accounts the popup menu has a "Switch account" submenu; the account header is still plain text and with one account only "Add account" appears. Switching depends on the submenu or Settings -> Accounts.
- **Scope:** Issue-map fix: Make the header a button that opens the same account list (and a "Manage accounts" entry when there is one account). (BH-1)
- **Files touched:** Touches: 04
- **Acceptance / verify:** Tests: Component test Acceptance: Popup switches accounts in two clicks from the header
- **Status:** Implemented locally. The account header opens the switch list, and one account shows Manage accounts.

### DF-4: B-7

- **Goal:** Onboarding tabs: sign-in leaves two extra tabs; adding account B opened the onboarding new-account page; one plain switch opened a "Thank you for installing" tab. Upstream opens `/onboarding.html#/welcome` when an `account.proton.me/auth-ext` tab messages the worker while a session exists (`ACCOUNT_EXTENSION`, `spotlight.ts` L69-96). Hypothesis for the switch case: a leftover Proton account tab re-fires that message when the switch makes `authStore.hasSession()` true again. Not yet attributed.
- **Scope:** Issue-map fix: Step 1: repeat sign-in and a switch on a stock 1.45.0 build and with no Proton tab open. Step 2: if fork-caused, suppress `navigateToOnboarding` while `switching` is true and close the login tab after a successful add.
- **Files touched:** Touches: 02 if fork
- **Acceptance / verify:** Tests: Spec: `ACCOUNT_EXTENSION` during `switching` does not navigate Acceptance: Zero extra tabs on switch
- **Status:** Implemented locally. Onboarding navigation is skipped while a switch or add is running, and a successful add closes the login tab. The live tab check stays for the later batch. Stock-build attribution is still a manual check.

### DF-5: B-12

- **Goal:** The add-account login tab sat on "Loading..." for about 1 minute.
- **Scope:** Issue-map fix: Attribute with a timing log: Proton's page, the fork request, or `onForkConsumeStart`. If fork-side, show a progress notice in the popup.
- **Files touched:** Touches: 02 if fork
- **Acceptance / verify:** Tests: Manual Acceptance: Cause recorded
- **Status:** Partial. The worker logs `add-account fork finished in <ms>`. The live cause check stays for the later batch.

### DF-6: R-2

- **Goal:** Builds are not bit-reproducible: `DATE_VERSION` is the build time (7 bundles differ per build); `builtAt` is in `build-info.json`; CI uses floating `node-version: '26'`.
- **Scope:** Issue-map fix: `DATE_VERSION` and `SOURCE_DATE_EPOCH` from the upstream commit date; drop `builtAt` from the checksummed set; pin Node 26.14.0 and the pnpm version. CI builds twice and compares `checksums.sha256`.
- **Files touched:** Touches: `smoke.sh`, `verify.yml`
- **Acceptance / verify:** Tests: CI job Acceptance: Two builds produce identical checksums
- **Status:** Implemented locally. Two Chrome builds produced identical checksums. `builtAt` stays outside the checksummed set. CI pins Node 26.14.0 and pnpm 12.25.1.

### DF-7: R-3

- **Goal:** `build-info.json` records only the upstream tag and sha. It has no fork tag, no fork commit, no patch hashes, no tool versions, so an artifact cannot be traced to a release. `verify_source` hashes patched files only.
- **Scope:** Issue-map fix: Record `forkTag`, `forkCommit`, `upstreamSha`, patch hashes, node/pnpm versions; add a full-tree hash of `up/` after patching.
- **Files touched:** Touches: `patcher.sh`
- **Acceptance / verify:** Tests: Spec on the JSON shape Acceptance: `build-info.json` identifies the release
- **Status:** Implemented locally. `build-info.json` records `forkTag`, `forkCommit`, `upstreamSha`, patch hashes, node and pnpm versions, `sourceTreeHash` and `fullTreeHash`. The snapshot step rejects a missing field.

### DF-8: S-2

- **Goal:** `patcher.sh` `run` case: duplicate `-h\|--help` is unreachable; actionlint flags `if: false` in `verify.yml`.
- **Scope:** Issue-map fix: Move `-h\|--help` before the catch-all; delete the Safari job (documented as on hold).
- **Files touched:** Touches: scripts, workflows
- **Acceptance / verify:** Tests: shellcheck and actionlint in CI Acceptance: Both clean
- **Status:** Implemented locally. Help is handled before the catch-all. The Safari job is removed; Safari remains on hold in `docs/security.md`.

### DF-11: S-4

- **Goal:** Upstream lockfile has 26 packages with advisories (cross-spawn CRITICAL on Windows batch spawn, dompurify HIGH not reachable, react-router ReDoS, tar, minimatch, xlsx, others in build tooling). None introduced by the fork.
- **Scope:** Issue-map fix: Scheduled osv-scanner job (informational) with an allowlist note; track in the status doc.
- **Files touched:** Touches: workflows
- **Acceptance / verify:** Tests: - Acceptance: Weekly report
- **Status:** Implemented locally. `.github/workflows/osv-scan.yml` runs weekly and writes an informational report. Findings do not fail the job.

### DF-12: B-10

- **Goal:** Open settings pages flash a blank lock page and reload during a switch.
- **Scope:** Issue-map fix: Broadcast a "switching" state so open pages show the progress state instead of the lock page, then reload once.
- **Files touched:** Touches: 02, 04
- **Acceptance / verify:** Tests: Manual Acceptance: No blank lock flash
- **Status:** Implemented locally. Open settings pages show the switch progress state instead of the blank lock page, then reload once. The live flash check stays manual.

### DF-9: S-3

- **Goal:** Install uses `--trust-lockfile --ignore-scripts` and rewrites the `@protontech` scope to public npm (packages are published by Proton's `protontech-npm-bot`; lockfile integrity is still enforced). Four `@tpe/*` lockfile entries carry sha1 integrity (upstream).
- **Scope:** Issue-map fix: Keep, document in `docs/security.md`; verify the registry patch hash in the catalog (already) and log the resolved integrity of rewritten packages. Revisit `--trust-lockfile` when pnpm exposes a narrower flag.
- **Files touched:** Touches: docs
- **Acceptance / verify:** Tests: - Acceptance: Documented residual risk
- **Status:** Implemented locally. Residual risk is documented, and install logs the resolved integrity of rewritten `@protontech` packages.

### DF-10: V-4

- **Goal:** The parser accepts `-stable[.N]` tags that are never issued; `r1` does not exist; the reset rule on upstream bumps is undefined.
- **Scope:** Issue-map fix: Define in docs/release-process.md; drop the `stable` grammar and use GitHub's pre-release flag as the "stable" signal (the check already filters `prerelease`).
- **Files touched:** Touches: 05, docs
- **Acceptance / verify:** Tests: `forkReleases.spec.ts` Acceptance: Grammar and docs agree
- **Status:** Implemented locally. The parser accepts `fork-<upstream>-rN` and rejects unused `-stable` tags.
