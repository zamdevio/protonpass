# Status and advisory pipeline

> **Skim:** Rollout Phase 3: validation of `fork-status.json`, the consent prompt, the advisory flow behind the banner, tag grammar.

**Status:** one slice implemented locally, others open or blocked. Depends on R-1 and rollout Phase 2. **Related:** [`../systems/advisory.md`](../systems/advisory.md) · [`releasestatus.md`](./releasestatus.md) · [`rollout.md`](./rollout.md) · [`issuemap.md`](./issuemap.md)

The dedicated follow-up for severity banners, required updates, and the status file shipped with a tagged release is [`releasestatus.md`](./releasestatus.md).

## Slices

| Slice | Goal | Status |
|-------|------|--------|
| **ST-1** | `fork-status.json` is validated only for `version === 1`. `message`/`url` types are unchecked (a non-string message crashes the popup render); links are not required to be https; any host is accepted. | Implemented locally. |
| **ST-2** | The update and security check is off by default, so the compromised-build banner never reaches users who did not find the toggle. Also three unauthenticated GitHub API calls per check (60 requests/hour/IP shared limit). | Implemented locally. Update checks stay off until a one-time Yes or No answer. Security notices stay independent of that choice. |
| **ST-3** | The advisory path is undefined: nothing ties a GitHub security advisory to `fork-status.json`; the status file is read from the default branch with no signature, so repo compromise or a bad commit spoofs a banner. | Decided 2026-12-14. High and critical flags need an offline signature. Until that key exists, an unsigned file does not raise those severities. |
| **ST-4** | The parser accepts `-stable[.N]` tags that are never issued; `r1` does not exist; the reset rule on upstream bumps is undefined. | Implemented locally. The parser accepts `fork-<upstream>-rN` only. |

### ST-1: C-3: strict `fork-status.json` validation

- **Goal:** `fork-status.json` is validated only for `version === 1`. `message`/`url` types are unchecked (a non-string message crashes the popup render); links are not required to be https; any host is accepted.
- **Scope:** Issue-map fix: Strict schema parse: strings with max length, `blockAtOrBelow` must match the tag grammar, URLs must be `https://github.com/zamdevio/protonpass/...` (or upstream repo for `sunset`). Reject the whole file on any violation and show "status unavailable".
- **Files touched:** Touches: 05
- **Acceptance / verify:** Acceptance: Malformed file never renders; spec green
- **Status:** Implemented locally.

### ST-2: B-3: consent prompt for update and security notices

- **Goal:** The update and security check is off by default, so the compromised-build banner never reaches users who did not find the toggle. Also three unauthenticated GitHub API calls per check (60 requests/hour/IP shared limit).
- **Scope:** Issue-map fix: One-time consent prompt on first popup open ("Check GitHub once a day for fork updates and security notices? Sends your IP to api.github.com"). Default selection: none; choose Yes or No. Collapse to one request for a combined status file. (Behaviour change BH-3; decision Q5.)
- **Files touched:** Touches: 05
- **Acceptance / verify:** Acceptance: Zero requests until consent
- **Status:** Implemented locally. Update checks stay off until a one-time Yes or No answer.

### ST-3: V-5: advisory pipeline and signed status file

- **Goal:** The advisory path is undefined: nothing ties a GitHub security advisory to `fork-status.json`; the status file is read from the default branch with no signature, so repo compromise or a bad commit spoofs a banner.
- **Scope:** Issue-map fix: Advisory runbook (below); status file signed with an offline ed25519 key, public key baked into builds, detached `fork-status.json.sig` checked before use (decision Q9).
- **Files touched:** Touches: 05, docs
- **Acceptance / verify:** Acceptance: Tampered status shows nothing
- **Status:** Decided. High and critical flags need an offline signature. Until that key exists, an unsigned file does not raise those severities.

### ST-4: V-4: tag grammar cleanup

- **Goal:** The parser accepts `-stable[.N]` tags that are never issued; `r1` does not exist; the reset rule on upstream bumps is undefined.
- **Scope:** Issue-map fix: Define in docs/release-process.md; drop the `stable` grammar and use GitHub's pre-release flag as the "stable" signal (the check already filters `prerelease`).
- **Files touched:** Touches: 05, docs
- **Acceptance / verify:** Acceptance: Grammar and docs agree
- **Status:** Implemented locally. The parser accepts `fork-<upstream>-rN` and rejects unused `-stable` tags. A new upstream version starts again at `r1`. Historical tags stay as published.
