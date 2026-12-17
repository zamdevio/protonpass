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

## Flag, promote, and unflag

1. Flag: commit an updated `fork-status.json` on `main` with `security.blockAtOrBelow`, `severity`, `message`, and `url`. If the change newly makes the latest published release require an update, add `fork-status.ack` in the same change with the same `blockAtOrBelow`, the severity, and a reason. Sign the status file as `fork-status.json.sig` once the offline key exists. `scripts/forkstatus.sh` is the check. `main` must require the `fork-status` workflow before that check can stop a direct push.
2. Promote: ship the fixed release, then publish `fork-status.json` with that release through `scripts/releaseartifacts.sh`. The packaged copy names the release tag it belongs to.
3. Unflag: commit a status file that removes or raises `blockAtOrBelow` after the fixed release is the one users should install. Old tags stay.

Honest limit: a compromised build can ignore its own checker. The banner protects users of
intact old builds; the GitHub advisory remains the reliable channel.

---

**Related:**
- [`../shipped/productpass.md`](../shipped/productpass.md) — severity banners, required updates, and the status file shipped with a tagged release
- [`../shipped/productpass.md`](../shipped/productpass.md) — BH-3 consent prompt, BH-8 banner is not a hard gate
- [`../shipped/issuemap.md`](../shipped/issuemap.md) — C-3, B-3, V-5
- [`../../fork-status.json`](../../fork-status.json)
- [`../../SECURITY.md`](../../SECURITY.md)
