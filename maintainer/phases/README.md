# Phases

> **Skim:** Index of every plan, in phase order, with status and slices. Contributor-only; not user docs. Current focus: [`../focus.md`](../focus.md).

## Phase order

| Order | Phase doc | Covers | Slices | Status |
|-------|-----------|--------|--------|--------|
| 1 | [`revocationstability.md`](./revocationstability.md) | Revocation stability: every sign-out records and retries its server revoke; Recent sign-outs | RS-1 to RS-9 (9) | Implemented locally. The real offline browser check stays for the later manual pass |
| 2 | [`fixrelease.md`](./fixrelease.md) | Fix and release of `fix/phase1-clear` (`fork-dev`): commits, pull request, merge, push, release r35 | FR-1 to FR-7 (7) | Committed, merged into `main` and pushed (`b1ac4e1`, signed); no pull request; release r35 open |
| 3 | [`decisionfree.md`](./decisionfree.md) | Decision-free fixes: issue map items no open question blocks | DF-1 to DF-12 (12) | Partial. DF-4 guard is implemented locally; DF-5 timing is logged; DF-10 tag grammar is implemented locally |
| 3a | [`sessionkeep.md`](./sessionkeep.md) | Keep parked token sessions alive, remove an inactive session from the list, and switch accounts from the lock screens | SK-1 to SK-5, LS-1 to LS-3 (8) | Implemented locally. Chrome and Firefox builds passed. Manual browser checks are ready for the user |
| 4 | [`peraccountsecurity.md`](./peraccountsecurity.md) | Per-account security settings (patch 08) | PAS-0 to PAS-7 (8) | Implemented locally. The live two-account check stays for the later manual pass |
| 5 | [`firefox.md`](./firefox.md) | Firefox build, manual smoke test, signed distribution | FF-1 to FF-4 (4) | Builds and passes tests; manual test pending |
| 6 | [`buildrelease.md`](./buildrelease.md) | Build and release plumbing (rollout Phase 2) | BP-1 to BP-5 (5) | Partial. Tag rules are decided; artifacts wait for a draft release |
| 7 | [`status.md`](./status.md) | Status and advisory pipeline (rollout Phase 3) | ST-1 to ST-4 (4) | ST-4 tag grammar is implemented locally |
| 7a | [`releasestatus.md`](./releasestatus.md) | Release status, `fork-status.json`, tagged-release status artifacts, severity banners and required updates for compromised builds | RSF-1 to RSF-7 (7) | Implemented locally. |
| 8 | [`behaviour.md`](./behaviour.md) | Behaviour changes BH-1 to BH-12 (rollout Phase 4) | BH-S1 to BH-S12 (12) | Implemented locally, except live checks held for the later manual pass |
| 9 | [`identity.md`](./identity.md) | Identity and distribution (rollout Phase 5) | ID-1 to ID-3 (3) | Decided. Personal-use fork, and Proton's extension ID stays for now |
| 10 | [`longtail.md`](./longtail.md) | Long tail (rollout Phase 6) | LT-1 to LT-4 (4) | Partial. LT-4 drift check rehearsed; `proton-pass@1.46.0` is now published (issue #1) |
| 10a | [`1.46.0.md`](./1.46.0.md) | Upstream bump to `proton-pass@1.46.0` (issue #1) | UV-0 to UV-13 (14) | Planning only. No code or patch changes yet; pin stays at 1.45.0 |
| 10b | [`patchperref.md`](./patchperref.md) | Patch layout: per-ref directories + `latest/` | PL-1 to PL-5 (5) | Implemented (layout + script resolution); doc sweeps partial |
| 11 | [`ci.md`](./ci.md) | CI hardening | CI-1 to CI-6 (6) | Partial. CI-5 separate-runner comparison is implemented locally; repository protection stays a user-side step |
| 12 | [`tooling.md`](./tooling.md) | Tooling and script recovery (stale `up/`, failed runs, seam maintenance) | TL-1 to TL-8 (8) | Implemented locally. TL-6 keeps the current safe default and does not add `--fresh` |
| — | [`decisionblocked.md`](./decisionblocked.md) | Decision-blocked fixes: items waiting on Q1 to Q13 | DC-1 to DC-11 (11) | Q1 to Q13 are decided. Release artifacts and repository settings stay later |
| 13 (last) | [`checklist.md`](./checklist.md) | One-time pre-release checklist for the first proper release: clear stale docs, refresh README and `docs/`, link and filename checks, docs match behaviour, remove the 🚧 banner, hard checks of every patch against the pinned upstream | CL-1 to CL-7 (7) | Not started |

The permanent per-version checklist (every new upstream version, one entry per patch) is not a phase: it lives in [`../systems/upstream.md`](../systems/upstream.md). [`checklist.md`](./checklist.md) runs it once, in full, for the first release.

The order follows the workstream order in [`../focus.md`](../focus.md): revocation stability first, then everything else. The rollout numbering (Phase 0 to Phase 6) is in [`rollout.md`](./rollout.md).

## Trackers

| Doc | Role |
|-----|------|
| [`rollout.md`](./rollout.md) | Phase 0 to Phase 6 with dependencies |
| [`issuemap.md`](./issuemap.md) | Every tracked issue with evidence, fix, tests, acceptance; severity counts |
| [`pending.md`](./pending.md) | Carried-over work items; status of the four upgrades |
| [`questions.md`](./questions.md) | Q1 to Q13; all decided |
| [`../decisions.md`](../decisions.md) | Settled decisions, with date, status and source |
| [`queue.md`](./queue.md) | Current order: docs refresh, then the held manual checks, then fixes, then release steps |

## Slice format

Each slice has a goal, scope, files touched, acceptance / verify steps and a status. Statuses: Not started · Open · Partial · Implemented locally (uncommitted) · Blocked on a question · Done.

## Lifecycle

1. Scope from [`../focus.md`](../focus.md).
2. Work through every slice of the active phase doc; nothing is skipped.
3. When a slice lands, add a record under [`../shipped/`](../shipped/README.md) and set its status here and in the phase doc.
4. Fold durable behaviour into [`../systems/`](../systems/README.md).
5. Never commit, tag or release without the user's explicit go-ahead ([`../agents/rules.md`](../agents/rules.md)).

New phase docs follow the slice format above.

---

## Earlier index of this folder (2026-12-08, before the phase split)

> **Skim:** Plans still ahead and the trackers that drive them. Contributor-only; not user docs.

## Start here

| Doc | Role |
|-----|------|
| [`../focus.md`](../focus.md) | **What comes first** and how the two "Phase" numberings differ |
| [`revocationstability.md`](./revocationstability.md) | **Current workstream:** every sign-out records and retries its server revoke |
| [`peraccountsecurity.md`](./peraccountsecurity.md) | Per-account clipboard settings (patch 08), implemented locally |
| [`rollout.md`](./rollout.md) | Phase 0 to Phase 6 with dependencies |
| [`issuemap.md`](./issuemap.md) | Every tracked issue with evidence, fix, tests, acceptance; severity counts |
| [`behaviour.md`](./behaviour.md) | BH-1 to BH-12: deliberate differences from upstream |
| [`pending.md`](./pending.md) | Carried-over work items; status of the four upgrades |
| [`questions.md`](./questions.md) | Q1 to Q13; all decided |

## Lifecycle

1. Scope from [`../focus.md`](../focus.md). One workstream at a time.
2. When a slice lands, add a record under [`../shipped/`](../shipped/README.md) and tick the item here.
3. Fold durable behaviour into [`../systems/`](../systems/README.md).
4. Never commit, tag or release without the user's explicit go-ahead ([`../agents/rules.md`](../agents/rules.md)).
