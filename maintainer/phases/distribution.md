# Distribution

> **Skim:** Open discussion of how people get a build without rebuilding from source, what the repo already claims, and what must not be decided lightly. Not a release checklist.

**Status:** open discussion. Zip artifacts via `release.yml` are the near-term path. Signed Firefox and store listings wait on hard constraints below.
**Related:** [`identity.md`](./identity.md) · [`firefox.md`](./firefox.md) · [`questions.md`](./questions.md) · [`../systems/releases.md`](../systems/releases.md) · [`../../NOTICE.md`](../../NOTICE.md) · [`../../packaging/INSTALL.md`](../../packaging/INSTALL.md)

## Hard constraints (think twice)

These are not style preferences. Changing them breaks product behaviour or contradicts published claims.

| Constraint | Why it matters | Where it is claimed / decided |
|------------|----------------|-------------------------------|
| **Same Proton extension id** | Proton account pages hand off “add account” / fork login to the extension id they already trust. A new id does **not** get that handoff, so multi-account add breaks unless Proton’s pages are changed (they will not be for this fork). | Live behaviour; Q10; [`identity.md`](./identity.md); [`../../packaging/INSTALL.md`](../../packaging/INSTALL.md) |
| **Cannot sit beside the store copy** | Same id means the Web Store / AMO Proton Pass and this build fight over one slot. Users must remove or disable the store copy. | README, setup, INSTALL |
| **No upstream source in the git tree** | Repo claim: patches only; `up/` and `versions/` are generated and gitignored. Anyone who builds fetches upstream themselves. | [`../../NOTICE.md`](../../NOTICE.md) |
| **Release zips are still derived builds** | Attaching a zip to a GitHub Release redistributes a **built** extension (patched upstream output), not the upstream git tree. That is different from the “no upstream source in the repo” claim, but it is still distributing Proton-derived binaries. Do not wave that away. | NOTICE “personal use” + this phase |
| **Not a Proton product** | Name, branding, and store text must not imply affiliation or endorsement. | NOTICE, Q1 |
| **Personal-use framing today** | Q1: packaged builds are not published as a Proton product. Store publishing needs its own keys **and** a name that is not Proton’s — which fights the **same-id** constraint above. | Q1, NOTICE |
| **GPL-3.0** | Downstream recipients get source (patches + how to rebuild). Convenience zips do not remove that duty. | LICENSE, NOTICE |
| **Fork-status does not install updates** | Notices only. No silent binary update channel in the extension today. | `docs/fork-status.md` |

**Implication:** “Ship under a new id on the Chrome Web Store / AMO” is not a small packaging tweak. It either breaks add-account or requires a new handoff design that Proton does not provide.

## What already works

| Path | Status | Notes |
|------|--------|-------|
| Build from source (`scripts/patcher.sh run`) | Done | Canonical trusted path |
| Unpacked Chrome / temporary Firefox from local `versions/` | Done | Manual checks done |
| GitHub Release **draft** with Chrome + Firefox zips, checksums, build-info, provenance, body from NOTES+CHANGELOG+INSTALL | Workflow added | Triggered by the pushed `fork-*` tag that matches `config/release.conf`. **Draft prerelease** — owner promotes; not auto-“Latest” |
| `scripts/releasenotes.sh` | Done | Local preview of the exact release body CI will attach |

## Options (open)

### A. GitHub Release zips (recommended near term)

- **What:** Chrome and Firefox zips on each tagged release; `INSTALL.md` inside; draft until the owner publishes.
- **Fits constraints:** Keeps Proton’s id; users drop the store copy; patches remain the source of truth in git; rebuild path stays documented.
- **Tension:** Publishing the zip *is* distributing a Proton-derived binary. Keep NOTICE honest: personal / unofficial convenience build, not “we never redistribute anything.”
- **Do not:** mark every tag Latest automatically; keep draft + owner promote (Q8).

### B. Signed Firefox `.xpi` + self-hosted `updates.json` (next distribution step)

- **What:** Mozilla-signed package that survives restart; optional self-hosted update URL.
- **Fits:** Can keep the same gecko id **if** Mozilla will sign that id for this publisher (unlisted or listed). That is an AMO policy question, not a repo preference.
- **Risk:** If AMO refuses Proton’s id for a third party, Firefox lasting installs are blocked unless add-account is abandoned or redesigned.
- **Chrome:** still no useful sideload auto-update; keep zip.

### C. Chrome Web Store / public AMO listing (later or never)

- **What:** Public store pages, store auto-update.
- **Blocked by:** same-id vs “own name and keys” in NOTICE; trademark; “not a Proton product”; Q1 personal-use.
- **Only reopen if:** willing to lose Proton handoff **or** Proton somehow documents a supported third-party id (unlikely).

### D. CRX / npm / Homebrew

- **CRX:** skipped earlier — no real auto-update for normal Chrome outside the store; pinning Proton’s id needs Proton’s private key.
- **npm / Homebrew:** can only wrap the GitHub zip; they do not install into the browser. Fine as thin fetchers after A exists; not a substitute.

## Honest claim adjustments to consider

Before treating zips as the normal install path, decide whether NOTICE should say something closer to:

- Repo still does **not** vendor upstream source.
- Tagged GitHub Releases **may** attach convenience builds of the patched extension for personal install.
- Store publishing remains out of scope while the build keeps Proton’s id and name.

That is a wording decision for the owner, not something to sneak in.

## Decision log (fill as we decide)

| Topic | Options | Lean | Blocked on |
|-------|---------|------|------------|
| First public install path | A zips / source-only | **A** | Explicit stable release request |
| Auto-publish as Latest | On tag / draft then promote | **Draft then promote** | Owner preference |
| Firefox lasting install | Temp add-on only / AMO unlisted signed / public AMO | Discuss after stable zip | AMO + same-id policy |
| Chrome store | Never / new id | **Never while same id required** | Add-account constraint |
| NOTICE wording for zips | Keep personal-use only / mention convenience zips | Open | Owner |

## Suggested sequence

1. Ship stable (or development) **zip** release via the existing draft workflow; keep Proton’s id.
2. Soften or clarify NOTICE only if the owner wants zips to be a first-class install path.
3. Spike AMO unlisted signing **with Proton’s gecko id**; stop if AMO refuses.
4. Only then discuss FF-3/FF-4 update channel.
5. Leave public stores closed unless the add-account constraint changes.
