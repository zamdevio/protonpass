# Release checklist

> **Skim:** The one-time checklist for the first proper release, done after every other phase is finished: clear out stale docs, refresh the docs and the root `README.md`, run the stale-name, link and filename checks, confirm the docs match the behaviour, remove the 🚧 banner, and run hard checks of every patch against the pinned upstream version. The permanent per-version checklist for later releases is [`../systems/upstream.md`](../systems/upstream.md).

**Status:** not started. Runs last, after every other phase doc. **Related:** [`README.md`](./README.md) (phase order) · [`fixrelease.md`](./fixrelease.md) (release, FR-7) · [`../systems/upstream.md`](../systems/upstream.md) (per-patch and whole-set checklist) · [`../systems/releases.md`](../systems/releases.md) · [`../agents/rules.md`](../agents/rules.md) (README rules) · [`../../AGENT.md`](../../AGENT.md#readme-rules) · [`../focus.md`](../focus.md) · [`../decisions.md`](../decisions.md) (settled decisions)

This phase happens once, for the first proper release. Later releases and every new upstream version use [`../systems/upstream.md`](../systems/upstream.md) instead, which stays in place.

## Rules

- **Exception:** if any phase changes something security-relevant that the README already claims, fix that claim in the same commit; do not wait for this phase.
- The README describes shipped, verified behaviour, never planned behaviour.
- Work CL-1 to CL-5 and CL-7, then close CL-6 in the release commit. The user's green light comes before any tag ([`../systems/releases.md`](../systems/releases.md)).
- Doc edits stay uncommitted until the user says go; commits are authored and signed as described in [`../agents/git.md`](../agents/git.md).

## Slices

| Slice | Goal | Status |
|-------|------|--------|
| **CL-1** | Clear out stale docs: handoff notes, superseded plans, relocation notes and anything that describes a state that no longer exists. | Not started. |
| **CL-2** | Check every `README.md` claim against what actually shipped and remove anything untrue; refresh the README. | Not started. |
| **CL-3** | Refresh `docs/` to match the final behaviour, especially security and the threat model, including `docs/capabilities.md` statuses. | Not started. |
| **CL-4** | Check that the docs match the actual behaviour: run the documented commands and flows and compare. | Not started. |
| **CL-5** | Run the stale-name search, the other-project-name search, the link check and the filename-reference check. | Not started. |
| **CL-6** | Make sure the README follows its rules, then remove the 🚧 banner at release time. | Not started. |
| **CL-7** | Hard checks of every patch in `patches/` against the pinned upstream version (final section). | Not started. |

### CL-1: Clear out stale docs

- **Goal:** No doc describes a state that no longer exists.
- **Scope:** Every file under `maintainer/`, `docs/` and the root docs. Candidates: the handoff and "Where we are" sections of [`../../AGENT.md`](../../AGENT.md) and [`../focus.md`](../focus.md); the "Earlier index" section of [`README.md`](./README.md); the relocation notes ("relocated verbatim", "Where the former `PLAN.md` went") in `maintainer/`; phase and slice statuses that no longer match; superseded plans in [`../shipped/`](../shipped/README.md) that nothing links to. Delete or fold into the doc that owns the fact; never leave two descriptions of one thing.
- **Files touched:** Any doc found stale.
- **Acceptance / verify:** Every handoff, status and "current" statement matches `git log` and the code; no doc links only to a deleted target; the phase index and `focus.md` list every phase doc exactly once.
- **Status:** Not started.

### CL-2: README claims against shipped behaviour

- **Goal:** Check every README claim against what actually shipped and remove anything untrue.
- **Scope:** Every statement in `README.md` about the switcher, revocation, per-account security, Firefox, builds, releases and compatibility, compared with the code, [`../shipped/`](../shipped/README.md) and the other phase docs. Refresh the layout table, the quick start, the release section and the link to [`../../docs/capabilities.md`](../../docs/capabilities.md).
- **Files touched:** `README.md`.
- **Acceptance / verify:** Each claim is backed by shipped code or a shipped record; untrue claims are removed or corrected; the layout table lists every top-level path that exists.
- **Status:** Not started.

### CL-3: `docs/` refresh

- **Goal:** Refresh `docs/` to match the final behaviour, especially security and the threat model.
- **Scope:** [`../../docs/`](../../docs/README.md): overview, security, threats, setup, scripts, tree, troubleshooting and capabilities. Every status in `docs/capabilities.md` (Shipped, In progress, Planned) is set from the finished phases.
- **Files touched:** `docs/*.md`.
- **Acceptance / verify:** `docs/security.md` and `docs/threats.md` describe the shipped protections and open risks; no doc describes superseded behaviour; `docs/capabilities.md` has no Planned or In progress item left that has shipped.
- **Status:** Not started.

### CL-4: Docs match behaviour

- **Goal:** The documented commands, flows and numbers are the ones the code produces.
- **Scope:** Run the one-command build from [`../../docs/setup.md`](../../docs/setup.md), each command in [`../../docs/scripts.md`](../../docs/scripts.md) (`--help` text, flags, exit codes, log and output paths, environment overrides), the troubleshooting entries, and the two-account walkthrough in [`../../docs/auditguide.md`](../../docs/auditguide.md) in a loaded build. Compare the patch tables in [`../../docs/seams.md`](../../docs/seams.md), [`../systems/switcher.md`](../systems/switcher.md) and [`../../AGENT.md`](../../AGENT.md) with the files in `patches/switcher/` and the catalog.
- **Files touched:** Any doc that disagrees with the behaviour.
- **Acceptance / verify:** Every documented command runs as written; every documented flag, exit code, key, timeout and default matches the code; a record of the run is added under [`../smoke/`](../smoke/README.md).
- **Status:** Not started.

### CL-5: Stale-name, other-project-name, link and filename checks

- **Goal:** Run the stale-name search, the other-project-name search, the link check and the filename-reference check.
- **Scope:** The whole repository except generated `up/`. Stale names include every renamed or deleted file (the former root `PLAN.md`, hyphenated file names, merged docs). No other project's name appears anywhere. Filenames under `maintainer/` and `docs/` contain no hyphens unless necessary, and every reference to a file name resolves to a file that exists.
- **Files touched:** Any doc with a stale name or a broken link.
- **Acceptance / verify:** The link check reports 0 broken links (relative links and anchors); the stale-name and other-project-name searches return 0 matches; `find docs maintainer -name '*-*'` returns nothing unless justified in the doc that owns the file.
- **Status:** Not started.

### CL-6: README rules and the 🚧 banner

- **Goal:** Make sure the README follows its rules, then remove the construction banner once the release criteria are met.
- **Scope:** The README rules in [`../../AGENT.md`](../../AGENT.md#readme-rules) and [`../agents/rules.md`](../agents/rules.md): present tense, no `v1` or "later" labels, no slice or issue IDs, no "placeholder" wording. Then the 🚧 banner at the top of `README.md` and the in-development note next to the capabilities link. Release criteria: FR-7 in [`fixrelease.md`](./fixrelease.md) (the next `fork-1.45.0-rN`, annotated signed tag and changelog entry), Q2, Q3 and Q12 decided, CL-1 to CL-5 and CL-7 done, and the user's green light; the release process is in [`../systems/releases.md`](../systems/releases.md).
- **Files touched:** `README.md`, `docs/`, `SECURITY.md`, `NOTICE.md`.
- **Acceptance / verify:** `rg -n -i "later|placeholder|\bv1\b"` over the user-facing docs returns no rule violations; no slice IDs outside `maintainer/`; the banner and the in-development note are removed in the release commit and nowhere else.
- **Status:** Not started.

## Hard patch checks against upstream 1.45.0

### CL-7: Every patch against the pinned upstream version

- **Goal:** Before the first proper release, prove that each patch in `patches/switcher/` does what its docs say to the pinned upstream (`proton-pass@1.45.0`, commit `dff435a`, `PROTON_MAX_REF` in [`config/fork.conf`](../../config/fork.conf)) and nothing more.
- **Scope:** The seven patch files, the catalog [`patches/catalog/proton-pass@1.45.0.json`](../../patches/catalog/proton-pass@1.45.0.json), `seams.list`, and the whole-set and per-patch checklist in [`../systems/upstream.md`](../systems/upstream.md). This is the first full pass of that checklist; later versions repeat it there.
- **Files touched:** Patches and the catalog only if a check fails; otherwise only a run record under [`../smoke/`](../smoke/README.md).
- **Acceptance / verify:** Every row below is ticked with evidence, and the build and smoke runs are green for Chrome and Firefox.
- **Status:** Not started.

**Setup (once):**

- [ ] Fresh `up/` at the pin: `scripts/setup.sh proton-pass@1.45.0 --force`, and `git -C up rev-parse HEAD` equals the catalog `upstreamSha`.
- [ ] `scripts/patcher.sh verify proton-pass@1.45.0` passes (SHA, patch hashes, source hashes).

**Per patch.** For each patch, read the full diff against the pinned upstream, confirm the effect column and the checks below, and record the answer.

| Patch | What it changes | Security and behaviour effect to confirm | Hard checks |
|-------|-----------------|------------------------------------------|-------------|
| `00-install-registry.patch` | `.npmrc` | Install-time only: `@protontech` packages come from the public npm registry; nothing ships in the build. | Applies cleanly; `.npmrc` is restored after `install.sh`; the hash equals the catalog. |
| `01-multi-sessions-store.patch` | `multiSessions.ts`, `accountLabel.ts` and specs, `packages/pass/package.json` export, `types/worker/state.ts` | Registry keyed by `UserID`; entries are the unmodified `EncryptedAuthSession` objects; serialized writes; corruption quarantine; pending-revoke queue. No new decryption. | Applies cleanly; `multiSessions.spec.ts` and `accountLabel.spec.ts` pass; anchors `MULTI_SESSIONS_KEY`, `MULTI_SESSIONS_CORRUPT_KEY`, `let queue: Promise<void>` match; hash equals the catalog. |
| `02-switch-service.patch` | `auth.service.ts`, `auth.service.spec.ts`, `auth.switch.spec.ts`, `src/lib/auth/multi-sessions.ts` | Park, resume, switch, add account, sign out (current, other, all), revoke retry, switch progress. Locked resumes stay locked; Add-account is one-shot; failed switch restores the previous account. | Applies cleanly with no 3-way fallback; both specs pass; anchors `parkActiveAccount`, `resumeAccount`, `retryPendingRevokes`, `accountEpoch` match; hash equals the catalog. |
| `03-switch-messages.patch` | `src/types/messages.ts`, `src/app/worker/channel.ts`, `channel.fork.spec.ts` | Four message types, accepted from extension pages only. | `channel.fork.spec.ts` passes (content script, spoofed origin and foreign extension are all unauthorized); anchors `AUTH_ACCOUNT_ADD`, `FORK_SWITCHER_MESSAGES`, `strictOriginCheck` match; hash equals the catalog. |
| `04-switch-ui.patch` | `PassCoreContext.ts`, `SessionsProvider.tsx`, `ExtensionCore.tsx`, `ExtensionClient.tsx`, `SwitchProgressOverlay.tsx`, `useExtensionClientInit.ts`, `MenuDropdown.tsx`, `MenuUserPanel.tsx`, `SettingsTabs.tsx`, `Views/Accounts.tsx`, `fork-accounts.spec.tsx` | Popup switcher, Accounts tab, switch overlay, live account list; upstream `Sign out` goes through the worker; clients hold no other account's session. | `fork-accounts.spec.tsx` passes; anchors `useAllSessions`, `Add account`, `Sign out all`, `<SwitchProgressOverlay />` match; manual two-account run (add, switch, sign out) matches the docs; hash equals the catalog. |
| `05-release-notice.patch` | `forkReleases.ts` and spec, `Views/Releases.tsx`, `ReleaseNotice.tsx`, `Views/Sidebar.tsx`, `tools/env.ts`, `webpack.config.ts`, `globals.d.ts`, `lib/auth/switch.ts` | Baked release tag; strict `fork-status.json` validation; read-only GitHub API calls; no manifest or permission change. | `forkReleases.spec.ts` passes; `fork-status.json` at the repo root validates with `parseForkStatus`; a `fork-dev` build shows no notice; the built bundles contain `FORK_RELEASE_TAG`; the fetches work under the unchanged CSP; hash equals the catalog. |
| `06-reproducible-build.patch` | `packages/pack/lib/config.ts` | Build date from `SOURCE_DATE_EPOCH`; no runtime behaviour change. | Two builds of the same commit give identical `checksums.sha256`; anchor `SOURCE_DATE_EPOCH` matches; hash equals the catalog. |

**Whole set:**

- [ ] The whole-set checks in [`../systems/upstream.md`](../systems/upstream.md) are answered for 1.45.0: encryption, lock adapters, manifest, CSP and permissions, token handling, session revocation, messages and storage, build and supply chain. The built `manifest.json` for Chrome and Firefox is diffed against the manifest the upstream build produces without patches; permissions, CSP and `externally_connectable` are identical.
- [ ] `scripts/apply.sh --check` is clean on the fresh `up/` and `scripts/seams.sh` is green.
- [ ] Hash match: for every patch, `sha256sum patches/switcher/<file>` equals the `sha256` for that file in the catalog, and every `sourceHashes` entry matches the patched file in `up/`.
- [ ] Smoke and build: `scripts/patcher.sh run proton-pass@1.45.0 --force --silent -t chrome` and `-t firefox` are green (seams, unit tests, build, manifest assertions), and `scripts/smoke.sh` is green on its own.
- [ ] Reproducibility: two builds of the same commit produce identical checksums.
- [ ] Any difference found is fixed in the patch, the catalog hash is updated only after a green `run`, and the run is recorded under [`../smoke/`](../smoke/README.md).

---

**Related:**
- [`../systems/upstream.md`](../systems/upstream.md) — the permanent checklist this phase runs once
- [`fixrelease.md`](./fixrelease.md) — release FR-7
- [`../systems/releases.md`](../systems/releases.md)
