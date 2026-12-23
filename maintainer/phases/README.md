# Phases

> **Skim:** Index of open plans. Contributor-only. Current focus: [`../focus.md`](../focus.md). Landed product work: [`../shipped/productpass.md`](../shipped/productpass.md).

## Open phase docs

| Order | Phase doc | Covers | Status |
|-------|-----------|--------|--------|
| 1 | [`checklist.md`](./checklist.md) | One-time first-release checklist | Automated checks done. Manual browser checks done. Banner/release commit wait for the release step |
| 2 | [`buildrelease.md`](./buildrelease.md) | Reproducible builds, tag rules, release artifacts | Partial. Local build identity is in place; tag-triggered zip workflow is next |
| 3 | [`status.md`](./status.md) | Status file validation and advisory signing | Schema and notices implemented. Offline status-signing key still open |
| 4 | [`ci.md`](./ci.md) | CI hardening | Verify, drift, osv, and fork-status checks exist. Repository protection stays user-side |
| 5 | [`firefox.md`](./firefox.md) | Firefox build, manual smoke, signed distribution | Builds pass. Manual smoke done. Signed `.xpi` and update channel open |
| 5a | [`distribution.md`](./distribution.md) | Install channels, same-id constraint, claims to think twice about | Open discussion. Zip drafts near term; stores blocked while Proton id is required |
| 6 | [`identity.md`](./identity.md) | Extension id / name / packaging overlay | Keep Proton id for add-account handoff. Overlay blocked by that |
| 7 | [`longtail.md`](./longtail.md) | Scanners, install trust, upstream bump rehearsal | Partial |
| 8 | [`1.46.0.md`](./1.46.0.md) | Upstream bump to 1.46.0 | Pin, catalog, builds, and owner smoke are done. Release pipeline in progress. |
| — | [`pending.md`](./pending.md) | Carried-over items and the four upgrades | Trimmed tracker |
| — | [`questions.md`](./questions.md) | Q1 to Q13 | All decided |
| — | [`rollout.md`](./rollout.md) | Phase 0 to Phase 6 dependencies | Historical rollout map |
| — | [`queue.md`](./queue.md) | Current work order | Active |

The permanent per-version checklist for every new upstream tag lives in [`../systems/upstream.md`](../systems/upstream.md).

## Folded into shipped

Finished product slice docs were folded into [`../shipped/productpass.md`](../shipped/productpass.md). The historical issue map is [`../shipped/issuemap.md`](../shipped/issuemap.md).

## Slice format

Each open slice has a goal, scope, files touched, acceptance / verify steps and a status. Statuses: Not started · Open · Partial · Implemented · Decided · Done.

## Lifecycle

1. Scope from [`../focus.md`](../focus.md).
2. Work through every slice of the active phase doc; nothing is skipped.
3. When a slice lands, add a record under [`../shipped/`](../shipped/README.md) and set its status here and in the phase doc.
4. Fold durable behaviour into [`../systems/`](../systems/README.md).
5. Never commit, tag or release without the user's explicit go-ahead ([`../agents/rules.md`](../agents/rules.md)).
6. Keep priority docs free of commit hashes and of “current HEAD / next tag” claims that go stale on the next change.
