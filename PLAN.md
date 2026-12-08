# Proton Pass multi-account fork - plan tracker

Repo: `/home/amf/Tools/protonpass` - upstream pinned at `proton-pass@1.45.0`
(commit `dff435a6bfd387b7b70b5303427751a4dc291b74`).

## Goal

A reproducible, patch-based multi-account switcher for the Proton Pass Chrome
extension, with the guarantee: **the multi-account feature must not weaken
upstream Proton Pass security guarantees.** The guarantee is backed by repeated
adversarial audits, not by a claim that the fork is flawless.

## Ground rules

- Never treat a release as final until the user gives the green light.
- Patches in `patches/switcher/` are the source of truth. `up/` is generated.
- Never delete or weaken an upstream code path to make a fork feature work.
- Do not touch `manifest.json`, CSP, permissions or `externally_connectable`.
  An `update_url` for a signed Firefox build, if ever needed, belongs in a
  packaging-time manifest, not the patched upstream one.
- Chrome (Chromium: Chrome, Edge, Brave) is the tested target. Firefox builds
  and passes tests; its manual smoke test is pending. Safari is on hold,
  unverified and unsupported (macOS 13+, native Xcode wrapper, Mac test machine).
- No legacy or backward-compat layer.
- Commits authored `zamdevio <me@zamdev.io>` and SSH-signed.
- Node 26 is required:
  `export PATH=/home/amf/.local/share/mise/installs/node/26.14.0/bin:$PATH`

## Done

- Multi-account switcher: add, switch, per-account sign-out, sign-out all.
- Docs: README, NOTICE, LICENSE (GPL-3.0), SECURITY.md, `docs/` (overview,
  seams, setup, scripts, security, threats, decisions, troubleshooting,
  dual-instance).
- CI: `.github/workflows/verify.yml` builds and tests Chrome and Firefox.
- P0 security correctness: awaited `storage.session.clear`, restored Safari
  `refreshCredentials`, TDZ in `verify_source`, mid-switch refresh tokens kept
  in memory and applied, cross-target `SessionsProvider` risk documented,
  Safari/Firefox status documented.
- P1 per-target builds: `patcher.sh run <tag> -t chrome|firefox|safari`,
  snapshots in `versions/<tag>/<target>/`, catalog `targets`, target-checked
  `verify_source`.
- P2 Firefox: `canSwitchAccounts` capability flag, switcher ungated on Firefox,
  Firefox production build green.
- Opt-in release notice: Settings -> Releases tab (toggle off by default,
  check now, errors shown, fork and upstream links) plus a once-per-release
  dismissible popup notice. Notice only, never downloads or installs.
  `FORK_RELEASE_TAG` is baked in by the patcher.
- Adversarial audit rounds through r30: lock bypasses (switch, failed add,
  worker restart), per-UID refresh suppression, guarded registry puts,
  stricter `verify_source`, locked-add branch now uses upstream's full
  `clientLocked`.
- Releases `fork-1.45.0` through `fork-1.45.0-r30` (r30 is latest).

## Pending / planned

### 1. Smoke tests (user)

- Chrome: done on Edge and Brave by the user.
- Firefox: load temporarily via `about:debugging#/runtime/this-firefox` ->
  "Load Temporary Add-on" -> `versions/proton-pass@1.45.0/firefox/manifest.json`.
  Unsigned builds cannot be installed permanently; Firefox says "not verified".

### 2. P3 - release artifact (needs green light)

- Attach the CI-built zip to the release, with an in-zip README:
  - install steps (Chrome: developer mode -> load unpacked; Edge/Brave same),
  - tag/commit it was built from, `build-info.json` + `checksums.sha256`,
  - "convenience build" disclaimer (source build via patcher.sh is canonical),
  - update/rollback steps, security note (Chrome/Firefox support status).
- Keep `patcher.sh run` as the canonical trusted path.
- Do not publish a prebuilt artifact for an in-progress security release.

### 3. Release status file (agreed direction, not built yet)

A small `fork-status.json` in the repo, read by the Releases tab:

- `security`: if the running build is at or below a flagged version, show a
  red, non-dismissible "this build is compromised, update now" banner with a
  link. Open decision: banner only, or hard gate blocking normal use
  (recommended: hard gate only for explicitly flagged builds).
- `sunset`: if Proton ships multi-account upstream (or we retire the fork),
  show "this fork is no longer needed" with a link to upstream.
- Honest caveat: a compromised build can ignore its own checker. This is an
  advisory for users of intact old builds; a GitHub security advisory is the
  reliable complement.

### 4. Upstream repo check in the Releases tab

- Read `ProtonMail/WebClients` tags matching `proton-pass@*`, compare with the
  current upstream base, and tell the user when a newer upstream exists.
- Same privacy note as the fork check: `api.github.com`, only when enabled.

### 5. Firefox signed .xpi + updates.json (needs Mozilla credentials)

- Sign via AMO as an unlisted / self-distributed extension.
- Host `updates.json` on GitHub Pages for automatic signed updates.
- Requires the user's Mozilla/AMO account and API credentials.
- `update_url` goes in a packaging-time manifest, not the patched source.

### 6. Chrome CRX packaging (recommended: skip)

- Regular Chrome only auto-updates from the Web Store or enterprise policy,
  so a self-hosted CRX gives no automatic updates.
- A CRX with the pinned ID needs the private key matching the manifest `key`,
  which we do not have.
- Replacing the unpacked folder at the same path already keeps the same ID and
  storage across upgrades.

### 7. Token rotation verification (can't fully verify here)

- Whether Proton invalidates the old refresh token on rotation is server
  behaviour; verifying it needs a live account and network.
- Client-side enforcement is already in place: a refresh landing mid-switch
  is kept and written into that account's registry entry before resume.
- Planned: a unit test simulating a rotation during a switch; keep the
  assumption documented as residual risk.

## Four high-impact upgrades (from the review, to discuss)

Goal: win over security-conscious Proton users by proving zero-trust
verification and painless maintenance, not by adding features. Every ounce of
manual friction and opaque trust should go.

### A. Reproducible CI builds and cryptographic attestations (TODO)

- Make builds bit-for-bit reproducible: strip non-deterministic timestamps and
  metadata from the webpack output, so a local build matches the release
  artifact's SHA-256. Known gap: `build-info.json` records `builtAt`, and
  checksums are informational today.
- Add GitHub Artifact Attestations (`actions/attest-build-provenance`) so users
  can run `gh attestation verify` and confirm the artifact was built on GitHub's
  servers from that commit and upstream tag, never on a local machine.
- Note: `verify_source` hashes the patched files only; a full-tree hash would
  strengthen this.

### B. Automated upstream release and drift bot (DONE: scripts/check-upstream.sh + .github/workflows/upstream-drift.yml)

- Scheduled GitHub Action polling `ProtonMail/WebClients` tags daily for new
  `proton-pass@*` releases.
- On a new tag: run `scripts/patcher.sh` against it in a dry run. If patches
  apply and `smoke.sh` passes, open a PR with the new catalog entry. If
  `seams.list` fails, open an issue with the exact drift diff.

### C. Self-hosted signed extension updates

- Firefox signed `.xpi` + `updates.json` (see item 5 above).
- Chrome CRX (see item 6: recommended skip).

### D. "5-minute security audit" guide and visual architecture (DONE: docs/audit-guide.md)

- `docs/audit-guide.md`: an inline diff-annotated walkthrough of the changed
  lines in patches 01-04, highlighting every `browser.storage` read/write and
  proving no outbound network calls are added except the opt-in release check.
- Side-by-side threat comparison: Official Extension (single account) vs
  multiple browser profiles vs this fork, across memory isolation, storage
  encryption at rest, phishing surface and auto-update latency - honest about
  where browser profiles are still safer (OS-level process isolation).

### 8. Add-account "Please retry" toast (reported by user, fix in progress)

- Shown while the newly added account loads, on Firefox and Edge (not
  target-specific).
- Suspected cause: the add success block dispatched `stateDestroy()` after
  parking had already destroyed the store, cancelling an in-flight boot. The
  cancellation path raises `bootFailure(new Error('Please retry'))`.
- Fix: removed the redundant `stateDestroy` from the add block. Needs a
  retest in Firefox and Edge; if it persists, capture the worker console
  (`[Saga::Boot] boot cancelled`) to identify the remaining source.

### 9. Session revocation verification (user-driven)

- Accounts tab now has a "Copy token" button per account (copies
  `UID`, `UserID`, `AccessToken` / `RefreshToken` from the registry, or `ps`
  for the active one).
- Helper script (not in the repo): `/tmp/opencode/check-token.sh` - paste the
  block and it calls `GET /core/v4/users` with the access token, printing
  HTTP 200 (still valid) or 401 (revoked). `--refresh` also tests the refresh
  token (rotates it on success).
- User steps: copy the token, sign out that account (and "sign out all" for the
  other case), then try the token against the API. If it is rejected, the
  revocation area can be marked verified in `docs/threats.md`.
- Do not mark it verified until the user confirms.

## Suggested order from here

1. User: retest the add-account toast in Firefox and Edge.
2. User: token revocation check (item 9); then mark the threat model verified.
3. Build the status file + security/sunset banners + upstream check.
4. P3 artifact after the green light.
5. Reproducible builds + attestations (A), drift bot (B), audit guide (D).
6. AMO signing (C, Firefox) when credentials are available. Skip CRX.
