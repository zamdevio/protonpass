# Product pass (local)

> **Skim:** Multi-account product work that landed in the working tree for the current pin. Durable wiring lives in [`../systems/`](../systems/README.md). Open release and distribution work stays in [`../phases/`](../phases/README.md).

**State:** Local and uncommitted until the owner asks for a commit. Manual browser checks on Chrome and Firefox are done.

## What landed

| Area | Patches / surface | Notes |
|------|-------------------|-------|
| Revocation stability | `07-revocation-stability.patch` | Pending and failed revoke rows, retries, explainer, recent sign-outs |
| Per-account security | `08-account-security.patch` | Per-account clipboard auto-clear, Security tab, lock prompt once |
| Decision-free UI fixes | `09-decision-free.patch` | Labels, header switch list, settings progress |
| Release status notices | `10-release-status.patch` | Severity banners; high/critical hide the vault |
| Session keepalive | `11-session-keep.patch` | Parked token refresh, inactive removal, lock-screen switch |
| Account operation guards | `12-account-ops.patch` | Skip onboarding during switch/add; Copy token only on `fork-dev` |
| Account stability | `13-account-stability.patch` | Compact popup, settings unlock/chooser, dialogs, Releases local time |

Supporting scripts and CI for this pass include `scripts/revocation.sh`, `scripts/releaseartifacts.sh`, `scripts/forkstatus.sh`, and the `fork-status` workflow.

## Folded phase docs

These long slice docs were folded into this record and removed from `phases/`:

- `revocationstability.md`, `sessionkeep.md`, `peraccountsecurity.md`
- `behaviour.md`, `decisionfree.md`, `decisionblocked.md`
- `releasestatus.md`, `tooling.md`, `patchperref.md`, `fixrelease.md`

The historical issue map moved to [`issuemap.md`](../shipped/issuemap.md).

## Still open (not folded)

- Release checklist and the first stable or development release tag (owner green light)
- Tag-triggered release artifacts (workflow + install guide in the zip)
- Signed Firefox distribution and update channel
- Offline signing key for `fork-status.json`
- User-side repository protection settings
- Upstream bump planning for a newer Proton Pass tag
