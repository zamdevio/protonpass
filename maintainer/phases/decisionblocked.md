# Decision-blocked fixes

> **Skim:** Issue-map items that wait on an open question (Q1 to Q13). Decide first, then implement.

**Status:** blocked on the user, except DC-1 (B-1, Copy token): its question Q4 is decided on 2026-12-08, and DC-1 is implemented locally. **Related:** [`questions.md`](./questions.md) · [`issuemap.md`](./issuemap.md) · [`behaviour.md`](./behaviour.md)

## Slices

| Slice | Goal | Status |
|-------|------|--------|
| **DC-1** | "Copy token" copies UID, access and refresh token of any saved account, including PIN-locked ones, in one click: no lock check, no reauth, no clipboard auto-clear; `JSON.parse` is unguarded. It shipped in r31/r32 for manual revocation checks and is in public releases. | Implemented locally. Copy token renders only when the baked tag is `fork-dev`, the worker refuses it otherwise, and release smoke rejects the label in a non-dev dist. |
| **DC-2** | After sign-in "Unlock with" is None (upstream default). With several accounts the vault of every saved account is one click from open, and N token sets sit in storage. Auto-lock never runs without a lock. | Blocked on Q7. |
| **DC-3** | The update and security check is off by default, so the compromised-build banner never reaches users who did not find the toggle. Also three unauthenticated GitHub API calls per check (60 requests/hour/IP shared limit). | Blocked on Q5. |
| **DC-4** | Clipboard auto-clear default is "Never" (upstream default). | Blocked on Q7 (lock prompt mentions the clipboard default); PAS-Q3. |
| **DC-5** | Switching takes 5-12 s with a "Decrypting your data" screen each time: the switch parks the active account (full `stateDestroy`, logout teardown) and boots the target from scratch. | Blocked on Q13. |
| **DC-6** | A new `rN` tag is cut for every commit, including docs and CI changes (r34 says "no new build was produced"). Users with an identical extension see "update available"; the number does not mean the extension changed. 34 releases in about 30 hours. | Blocked on Q12. |
| **DC-7** | 33 of 34 tags are lightweight and unsigned (only `r19` is annotated and signed); 7 early commits are unsigned; no tag protection ruleset. | Blocked on Q11. |
| **DC-8** | No release artifacts, no provenance, no CHANGELOG file; release notes exist only as GitHub release bodies. | Blocked on Q8. |
| **DC-9** | The advisory path is undefined: nothing ties a GitHub security advisory to `fork-status.json`; the status file is read from the default branch with no signature, so repo compromise or a bad commit spoofs a banner. | Blocked on Q9. |
| **DC-10** | Builds use Proton's name, icons, Chrome `key` and Firefox gecko id (`78272b6f...@proton.me`). The extension cannot coexist with the Web Store copy; Proton's account pages' `externally_connectable` targets this ID; the README uses Proton's logo; NOTICE says publishing needs your own name and keys. | Blocked on Q1, Q10. |
| **DC-11** | No CodeQL, zizmor, gitleaks, osv in CI; Dependabot security updates disabled; no branch protection or rulesets; secret scanning and push protection are enabled. | Blocked on Q11. |

### DC-1: B-1

- **Goal:** "Copy token" copies UID, access and refresh token of any saved account, including PIN-locked ones, in one click: no lock check, no reauth, no clipboard auto-clear; `JSON.parse` is unguarded. It shipped in r31/r32 for manual revocation checks and is in public releases.
- **Scope:** Issue-map fix: Remove it from release builds. Keep revocation verification as a dev-only build flag (`FORK_DEV_TOOLS=1`, separate artifact name, never attached to a release) or a documented DevTools snippet. Smoke test asserts the string is absent from release dist.
- **Files touched:** Touches: 04, `smoke.sh`
- **Acceptance / verify:** Tests: Dist grep test; spec that the Accounts view renders no token action in release mode Acceptance: `grep -r "Copy token" dist` is empty on release builds; changelog records a `Security` entry
- **Status:** Implemented locally. Copy token renders only when the baked tag is `fork-dev`. The worker refuses the request otherwise. `smoke.sh` rejects the label in a non-dev dist. Dev builds keep the action for revocation checks.

### DC-2: B-2

- **Goal:** After sign-in "Unlock with" is None (upstream default). With several accounts the vault of every saved account is one click from open, and N token sets sit in storage. Auto-lock never runs without a lock.
- **Scope:** Issue-map fix: Keep the upstream default. Add a one-time prompt after "Add account" and when the Accounts tab first lists more than one account: "Several accounts are saved on this device. Set a PIN or password lock?" with "Set lock" and "Not now". Show a lock-state badge per row. (Behaviour change BH-2.)
- **Files touched:** Touches: 04
- **Acceptance / verify:** Tests: Component test: prompt shows once per account and is dismissible Acceptance: Prompt appears on the second account only
- **Status:** Blocked on Q7.

### DC-3: B-3

- **Goal:** The update and security check is off by default, so the compromised-build banner never reaches users who did not find the toggle. Also three unauthenticated GitHub API calls per check (60 requests/hour/IP shared limit).
- **Scope:** Issue-map fix: One-time consent prompt on first popup open ("Check GitHub once a day for fork updates and security notices? Sends your IP to api.github.com"). Default selection: none; choose Yes or No. Collapse to one request for a combined status file. (Behaviour change BH-3; decision Q5.)
- **Files touched:** Touches: 05
- **Acceptance / verify:** Tests: Spec: no network before consent; one request after Acceptance: Zero requests until consent
- **Status:** Blocked on Q5.

### DC-4: B-8

- **Goal:** Clipboard auto-clear default is "Never" (upstream default).
- **Scope:** Issue-map fix: Keep upstream default; mention in the lock prompt. No code change.
- **Files touched:** Touches: -
- **Acceptance / verify:** Tests: - Acceptance: Documented
- **Status:** Blocked on Q7 (lock prompt mentions the clipboard default); PAS-Q3.

### DC-5: B-9

- **Goal:** Switching takes 5-12 s with a "Decrypting your data" screen each time: the switch parks the active account (full `stateDestroy`, logout teardown) and boots the target from scratch.
- **Scope:** Issue-map fix: Measure the stages first (park, resume, boot, decrypt) with timing logs in a dev build. Then decide: keep the safe full reboot and show progress ("Switching to <email>"), or cache the parked account's decrypted state in memory (a security trade-off; needs its own threat entry). Default: keep the reboot, add a progress state.
- **Files touched:** Touches: 02, 04
- **Acceptance / verify:** Tests: Timing assertion in a dev build Acceptance: Switch shows a labelled progress state; time per stage recorded
- **Status:** Blocked on Q13.

### DC-6: V-1

- **Goal:** A new `rN` tag is cut for every commit, including docs and CI changes (r34 says "no new build was produced"). Users with an identical extension see "update available"; the number does not mean the extension changed. 34 releases in about 30 hours.
- **Scope:** Issue-map fix: New rule: an `rN` tag only when extension output changes (patches, catalog, build scripts, pinned deps). Docs/CI commits stay untagged.
- **Files touched:** Touches: docs/release-process.md
- **Acceptance / verify:** Tests: CI check: tag requires a changed `checksums.sha256` Acceptance: Next two docs-only commits get no tag
- **Status:** Blocked on Q12.

### DC-7: V-2

- **Goal:** 33 of 34 tags are lightweight and unsigned (only `r19` is annotated and signed); 7 early commits are unsigned; no tag protection ruleset.
- **Scope:** Issue-map fix: Annotated, SSH-signed tags (`git tag -s`), `.github/allowed_signers` published, ruleset forbidding tag delete/force-update and requiring signed commits on `main`.
- **Files touched:** Touches: repo settings (user), docs
- **Acceptance / verify:** Tests: `git tag -v` in the release workflow Acceptance: Release workflow fails on an unsigned tag
- **Status:** Blocked on Q11.

### DC-8: V-3

- **Goal:** No release artifacts, no provenance, no CHANGELOG file; release notes exist only as GitHub release bodies.
- **Scope:** Issue-map fix: `CHANGELOG.md`; tag-triggered workflow builds Chrome and Firefox, attaches zip + `checksums.sha256` + `build-info.json`, runs `actions/attest-build-provenance`, creates a draft release that the user publishes.
- **Files touched:** Touches: workflows, docs
- **Acceptance / verify:** Tests: workflow dry run Acceptance: `gh attestation verify` passes on the zip
- **Status:** Blocked on Q8.

### DC-9: V-5

- **Goal:** The advisory path is undefined: nothing ties a GitHub security advisory to `fork-status.json`; the status file is read from the default branch with no signature, so repo compromise or a bad commit spoofs a banner.
- **Scope:** Issue-map fix: Advisory runbook (below); status file signed with an offline ed25519 key, public key baked into builds, detached `fork-status.json.sig` checked before use (decision Q9).
- **Files touched:** Touches: 05, docs
- **Acceptance / verify:** Tests: Spec: bad signature rejected Acceptance: Tampered status shows nothing
- **Status:** Blocked on Q9.

### DC-10: D-1

- **Goal:** Builds use Proton's name, icons, Chrome `key` and Firefox gecko id (`78272b6f...@proton.me`). The extension cannot coexist with the Web Store copy; Proton's account pages' `externally_connectable` targets this ID; the README uses Proton's logo; NOTICE says publishing needs your own name and keys.
- **Scope:** Issue-map fix: Packaging overlay (P-5): own name, own Chrome key, own gecko id, own icon. Spike first: confirm the sign-in handoff works with a new ID (Q10).
- **Files touched:** Touches: new `scripts/package.sh`
- **Acceptance / verify:** Tests: Manifest assertion in smoke Acceptance: Release manifest has no Proton key or id
- **Status:** Blocked on Q1, Q10.

### DC-11: N-1

- **Goal:** No CodeQL, zizmor, gitleaks, osv in CI; Dependabot security updates disabled; no branch protection or rulesets; secret scanning and push protection are enabled.
- **Scope:** Issue-map fix: Add scheduled CodeQL (JS) on the patched tree, zizmor/actionlint/gitleaks on PRs, enable Dependabot security updates, add a ruleset (see Q11).
- **Files touched:** Touches: workflows, repo settings (user)
- **Acceptance / verify:** Tests: - Acceptance: Jobs green
- **Status:** Blocked on Q11.
