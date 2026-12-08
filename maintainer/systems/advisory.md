# Status and advisory pipeline

> **Skim:** How a security advisory turns into the in-extension banner through `fork-status.json`.

**Source:** relocated verbatim from the former root `PLAN.md` ("Advisory flow that drives the banner") on 2026-12-08; nothing was reworded.

## Advisory flow that drives the banner

1. Report arrives (SECURITY.md) or a scan finds an issue.
2. Open a private GitHub security advisory on the fork; assign the affected tag range.
3. Fix on a branch; release the fixed `rN` (pre-release, then promoted).
4. When the fix is promoted, publish the advisory and update `fork-status.json` in the
   same step: `security.blockAtOrBelow` = the last affected tag, `message` (280 characters
   at most), `url` = the advisory URL on github.com/zamdevio/protonpass. Sign the file (Q9).
5. Removing the flag later is a second status commit. Old tags stay.

Honest limit: a compromised build can ignore its own checker. The banner protects users of
intact old builds; the GitHub advisory remains the reliable channel.

---

**Related:**
- [`../phases/behaviour.md`](../phases/behaviour.md) — BH-3 consent prompt, BH-8 banner is not a hard gate
- [`../phases/issuemap.md`](../phases/issuemap.md) — C-3, B-3, V-5
- [`../../fork-status.json`](../../fork-status.json)
- [`../../SECURITY.md`](../../SECURITY.md)
