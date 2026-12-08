# Open questions

> **Skim:** Q1 to Q13: decisions for the user. Q4 is decided (2026-12-08); the other twelve are open.

**Source:** relocated verbatim from the former root `PLAN.md` ("Open questions") on 2026-12-08. Q4 now records its decision of 2026-12-08; nothing else was reworded.

## Open questions

- **Q1.** Is the fork for personal use only (current NOTICE) or published for others? Drives D-1 and Phase 5.
- **Q2.** Keep `fork-<upstream>-rN` (recommended) or move to semver?
- **Q3.** Reset to `r1` on each upstream bump (recommended)? Mark r2-r34 as pre-releases, or leave them untouched and flag affected tags through `fork-status.json` once the banner works?
- **Q4.** Copy token: remove from release builds with a dev-flag build (recommended), remove entirely, or keep behind reauth? **Decided 2026-12-08:** Copy token never appears in release builds; it exists only in `fork-dev` builds.
- **Q5.** Security/update check: stay off by default, one-time consent prompt (recommended), or on by default?
- **Q6.** Flagged builds: non-dismissible banner only (recommended) or a hard gate?
- **Q7.** Lock prompt for multi-account: prompt (recommended), force a lock, or nothing?
- **Q8.** Publish zips with provenance through a draft release that needs approval (recommended)?
- **Q9.** Sign `fork-status.json` with an offline ed25519 key (adds key management) or trust GitHub?
- **Q10.** Accept a new extension ID for release builds (users sign in again; Proton handoff needs a spike)?
- **Q11.** Enable a tag/branch ruleset, required signed commits and Dependabot security updates on the repo?
- **Q12.** Confirm docs-only commits get no tag.
- **Q13.** Switch speed (B-9): keep the safe full reboot with a progress state (recommended), or cache parked accounts' decrypted state in memory for faster switches (new exposure)?

---

**Related:**
- [`rollout.md`](./rollout.md)
- [`revocationstability.md`](./revocationstability.md) — its own questions
- [`peraccountsecurity.md`](./peraccountsecurity.md) — PAS-Q1 to PAS-Q8
