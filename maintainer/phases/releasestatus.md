# Release status and compromised builds (workstream)

> **Skim:** Dedicated phase for release updates, `fork-status.json`, the status file shipped with a tagged release, and the banners or required update that keep a compromised build from staying in use.

**Status:** implemented locally. No release is cut from this document. Signing uses a baked public key when one is published; until then an unsigned file cannot raise high or critical.
**Branch:** `main` (working tree).
**Related:** [`status.md`](./status.md) · [`buildrelease.md`](./buildrelease.md) · [`fixrelease.md`](./fixrelease.md) · [`../systems/releases.md`](../systems/releases.md) · [`../systems/advisory.md`](../systems/advisory.md) · [`questions.md`](./questions.md) (Q3, Q5, Q6, Q8, Q9) · [`../../fork-status.json`](../../fork-status.json)

This phase owns the user-facing release and security notices. Tag naming, signing, and artifact publishing stay in [`buildrelease.md`](./buildrelease.md) and [`../systems/releases.md`](../systems/releases.md). The older status slices ST-1 to ST-4 stay the record of what already landed or is still blocked; this phase is the place that finishes the compromised-build path.

## Why this is its own phase

A compromised or withdrawn release must be visible to someone who never opens Settings, and a severe case must not depend on that person choosing to update. The current check is off by default, `fork-status.json` is only `{ "version": 1 }`, and a flagged build is described as a banner rather than a severity-based response.

## Current behaviour (verified)

- `fork-status.json` at the repository root is fetched from `main` through the GitHub contents API. The parser accepts version 1, an optional security block, and an optional sunset block.
- `security.blockAtOrBelow` flags a release build whose tag is at or below that tag. Development builds are not flagged.
- The update and security check is off until the user enables it in Settings → Releases.
- A flagged build can show a notice. The earlier behaviour note says the banner is not a hard gate. Q6 is still open.
- The status file is not signed. Q9 is still open.
- Tagged releases currently have no attached status artifact.

## Target design

### Status sources

- `fork-status.json` on `main` stays the live control file, so a bad release can be flagged without waiting for every user to install a new build.
- Each tagged release also publishes `fork-status.json` with the artifacts, plus `fork-status.json.sig` once signing is in place. The published copy is the status that belonged to that release. The live file on `main` can later flag that release.
- A client uses the live file for current notices. A missing, malformed, or unsigned live file does not clear a previously accepted security flag.

### Severity

| Severity | User effect |
| --- | --- |
| `low` | Dismissible notice that a newer release exists or that this build has a minor issue. Vault use stays available. |
| `medium` | Non-dismissible banner naming the affected build, the reason, and the release to install. Vault use stays available. |
| `high` | Non-dismissible banner, and vault use is blocked until this build is newer than the flagged range. The banner, the advisory link, and the update instructions stay visible. |
| `critical` | Same required update as `high`, and the banner states that the installed build is compromised. |

A version 1 file with `blockAtOrBelow` and no severity is treated as `medium`, so an older flag still shows a banner.

### Who gets the notice

Security status is checked for release builds even when the optional update check is off. Ordinary "a newer release exists" notices can stay behind the existing opt-in. Development builds show neither a security flag nor a required update.

The check uses one request for the live status file. Release-list lookup stays separate and is only needed for the ordinary update notice.

### Signing

The live status file and the copy attached to a release are signed with an offline key. The public key is baked into the build. A bad signature is treated as no new status, and the last accepted security flag stays in force.

### Release artifact

A tagged release includes the Chrome and Firefox builds, checksums, build info, the status file, and its signature. The status file in the artifact names the release tag it belongs to, so a replaced artifact can be compared with the tag.

## Slices

| Slice | Goal | Status |
| --- | --- | --- |
| **RSF-1** | Extend the status schema with `severity`, `action`, `releaseTag`, and signature metadata, while still accepting a version 1 file. | Implemented locally. |
| **RSF-2** | Check security status for release builds without requiring the optional update toggle. Keep ordinary update notices on the existing opt-in. | Implemented locally. |
| **RSF-3** | Show the severity banner in the popup and settings. Low stays dismissible. Medium, high, and critical stay visible. | Implemented locally. |
| **RSF-4** | For `high` and `critical`, block vault use until the installed build is outside the flagged range. Keep the banner and update instructions available. | Implemented locally. |
| **RSF-5** | Verify the detached signature before accepting a status file. Reject a bad signature and keep the last accepted security flag. | Implemented locally. Verification runs when a public key is baked in. |
| **RSF-6** | Publish `fork-status.json` and its signature with each tagged release artifact, and document the flag, promote, and unflag steps. | Implemented locally. `scripts/releaseartifacts.sh` packages the status file and includes a signature when one exists. |
| **RSF-7** | Tests: malformed file, bad signature, each severity, development builds ignored, last accepted flag kept after a failed fetch. | Implemented locally. |

### RSF-1: status schema

- **Goal:** A maintainer can name the affected tag range, the severity, and the required action.
- **Scope:** Accept `severity` of `low`, `medium`, `high`, or `critical`. Accept `action` of `notice`, `banner`, or `require-update`. Reject unknown values with the rest of the file. A missing severity on a version 1 security block means `medium` and `banner`.
- **Files touched:** `forkReleases.ts`, `fork-status.json`, patch 05 or a later patch if 07 is already closed.
- **Acceptance / verify:** A valid severity parses. An unknown severity rejects the whole file. A version 1 flag still parses.
- **Status:** Implemented locally.

### RSF-2: security check reach

- **Goal:** A compromised-build notice reaches a release build whose user never enabled update checks.
- **Scope:** Release builds fetch the live status file on the existing daily interval. The optional toggle continues to control ordinary update notices only. No request is made from a development build for this security check.
- **Files touched:** `forkReleases.ts`, Releases settings, popup notice path.
- **Acceptance / verify:** A flagged release build shows the security state while update checks are off. A development build does not.
- **Status:** Implemented locally.

### RSF-3: severity banners

- **Goal:** The notice matches the severity.
- **Scope:** Popup and settings show the message, the affected range, and the advisory link. Low can be dismissed until the status changes. Medium and above cannot be dismissed.
- **Files touched:** `ReleaseNotice.tsx`, Releases view.
- **Acceptance / verify:** Each severity renders the matching notice. A dismiss of a low notice does not hide a later medium or higher flag.
- **Status:** Implemented locally.

### RSF-4: required update

- **Goal:** A high or critical flag stops continued vault use of the affected build.
- **Scope:** While the installed release is inside the flagged range, vault views show the required-update state instead of item contents. Unlocking does not bypass it. The user can still read the banner and open the advisory or release link.
- **Files touched:** popup and settings client gate, `forkReleases.ts`.
- **Acceptance / verify:** A high or critical flag hides vault contents on the affected build. A build newer than `blockAtOrBelow` is not blocked. Medium does not block vault use.
- **Status:** Implemented locally.

### RSF-5: signed status

- **Goal:** A replaced or forged status file cannot create or clear a security flag.
- **Scope:** Check `fork-status.json.sig` against the baked public key before use. The signed bytes are the exact file bytes.
- **Files touched:** `forkReleases.ts`, build define for the public key, docs.
- **Acceptance / verify:** A tampered file shows no new notice and leaves the previous security flag in place.
- **Status:** Implemented locally. Verification runs when `FORK_STATUS_PUBLIC_KEY` is set.

### RSF-6: release artifact status

- **Goal:** Each tagged release carries the status file that belongs to it.
- **Scope:** The release artifact set includes `fork-status.json` and `fork-status.json.sig`. The runbook covers publishing a flag on `main`, shipping the fixed release, and clearing a flag later.
- **Files touched:** release workflow or packaging step, [`../systems/advisory.md`](../systems/advisory.md), [`../systems/releases.md`](../systems/releases.md).
- **Acceptance / verify:** A dry-run artifact set contains the status file and signature. The documented steps match the files the extension reads.
- **Status:** Implemented locally. Dry run: `scripts/releaseartifacts.sh --dry-run`.

### RSF-7: tests

- **Goal:** The status path fails closed.
- **Scope:** Specs for schema rejection, signature rejection, severity rendering, required-update gating, development-build exclusion, and retention of the last accepted flag.
- **Files touched:** `forkReleases.spec.ts` and UI specs.
- **Acceptance / verify:** The listed cases pass in the extension test subset.
- **Status:** Implemented locally.

## Decisions recorded for this phase (2026-12-12)

These follow the request for a dedicated release-status phase. They do not publish a release.

1. Security notices for release builds do not depend on the optional update toggle.
2. Severity decides the response: notice, banner, or required update.
3. High and critical flags require an update before vault use continues.
4. The live status file stays on `main`, and each tagged release also carries its own status file.
5. Status files are signed before they are trusted.

## Risks

| Risk | Mitigation |
| --- | --- |
| A compromised build can ignore its own checker. | The banner and required update protect intact older builds. The published advisory remains the record outside the extension. |
| A required update could hide the reason the build stopped. | The banner and links stay visible while vault contents are blocked. |
| An unsigned or unreachable status file could clear a flag. | A failed fetch or bad signature keeps the last accepted security flag. |
| A hard gate on a false flag could block a good build. | Only a signed status file can raise severity to high or critical. |

## Open questions

- Q5, Q6, and Q9 remain listed in [`questions.md`](./questions.md). This phase records the intended security behaviour above. Ordinary update-notice defaults can stay as they are until those questions are confirmed against this design.
- Q3 still decides how older `r2` to `r34` tags are marked once the banner can flag a range.

---

**Related:**
- [`status.md`](./status.md)
- [`../systems/advisory.md`](../systems/advisory.md)
- [`../focus.md`](../focus.md)
