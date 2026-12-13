# Open questions

> **Skim:** Q1 to Q13. Every question has a recorded decision as of 2026-12-14.

**Source:** relocated from the former root `PLAN.md` ("Open questions") on 2026-12-08. Decisions recorded on 2026-12-14 are in [`../decisions.md`](../decisions.md).

## Decisions

- **Q1.** Personal-use fork. Packaged builds are not published as a Proton product. **Decided 2026-12-14.**
- **Q2.** Keep `fork-<upstream>-rN`. **Decided 2026-12-14.**
- **Q3.** Reset to `r1` on each upstream bump. Leave `r2` through `r34` as they are, and flag a bad tag through `fork-status.json`. **Decided 2026-12-14.**
- **Q4.** Copy token never appears in release builds; it exists only in `fork-dev` builds. **Decided 2026-12-08.**
- **Q5.** Keep update checks off by default. Ask once, with no preselected answer. Security notices for release builds stay independent of that toggle. **Decided 2026-12-14.**
- **Q6.** Keep the severity design: low dismissible, medium banner, high or critical require an update. No blanket hard gate. **Decided 2026-12-14.**
- **Q7.** Prompt once to set a lock when a second account is added. Do not force a lock, and do not change Proton's default of no lock. **Decided 2026-12-14.**
- **Q8.** Publish zips with provenance through a draft release that the owner approves. Release artifacts wait for an actual release. **Decided 2026-12-14.**
- **Q9.** Sign `fork-status.json` with an offline key before treating high or critical flags as authoritative. Until that key exists, an unsigned file does not raise those severities. No private key is stored in the repository. **Decided 2026-12-14.**
- **Q10.** Keep Proton's extension ID for now. **Decided 2026-12-14.**
- **Q11.** Protect `main` and `fork-*` tags, require signed commits, and enable Dependabot security updates. Changing those repository settings stays a user-side step. **Decided 2026-12-14.**
- **Q12.** Docs-only and CI-only commits get no new `rN` tag. **Decided 2026-12-14.**
- **Q13.** Keep the full reboot on switch, with the existing progress state. Do not cache decrypted vault state. **Decided 2026-12-14.**

---

**Related:**
- [`rollout.md`](./rollout.md)
- [`revocationstability.md`](./revocationstability.md) — its own questions
- [`peraccountsecurity.md`](./peraccountsecurity.md) — PAS-Q1 to PAS-Q8
