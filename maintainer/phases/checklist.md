# Release checklist

> **Skim:** One-time checklist for the first proper release. Later releases use [`../systems/upstream.md`](../systems/upstream.md).

**Status:** automated checks done. Owner confirmed Chrome/Edge and Firefox, including multi-account use. Changelog is in. The release pipeline is in progress.
**Related:** [`../focus.md`](../focus.md) · [`queue.md`](./queue.md) · [`../systems/releases.md`](../systems/releases.md) · [`../agents/rules.md`](../agents/rules.md)

## Rules

- If a change is security-relevant and the README already claims it, fix that claim in the same change.
- The README describes shipped, verified behaviour.
- Doc edits stay uncommitted until the owner says go; commits are authored and signed as in [`../agents/git.md`](../agents/git.md).

## Slices

| Slice | Goal | Status |
|-------|------|--------|
| **CL-1** | Clear stale docs | Done for the product-pass fold into `shipped/` |
| **CL-2** | README claims match shipped behaviour | Done for the current tree; release commit may still adjust release wording |
| **CL-3** | Refresh `docs/` for final behaviour | Done for the current product pass; keep in sync when release artifacts land |
| **CL-4** | Docs match behaviour | Commands and help checked. Loaded two-account walkthrough done by the owner |
| **CL-5** | Stale-name, link, and filename checks | Done |
| **CL-6** | README rules; remove construction / in-development framing at release time | Active-development banner removed. Release commit still sets the baked tag |
| **CL-7** | Hard checks of every patch against the pinned upstream | Automated checks done. Browser checks done |

## Before the release commit

- [x] `config/release.conf` holds the release tag the owner asked for (`fork-<upstream>` or `fork-<upstream>-rN`)
- [x] `CHANGELOG.md` has a section for that tag
- [ ] Tag-triggered workflow can attach Chrome and Firefox zips with `INSTALL.md`
- [ ] Owner gives an explicit release request before any tag or publish

## Hard patch checks

Setup and per-patch checks for the current pin are recorded under [`../smoke/runs/`](../smoke/runs/README.md). The permanent checklist for later upstream tags is [`../systems/upstream.md`](../systems/upstream.md).
