# Why this repository exists: the dual-instance workaround

Proton Pass has no built-in way to stay signed in to two accounts at once in the browser
extension. Signing into a second account means signing out of the first. This repository is
the second attempt at fixing that. The first one used two copies of the extension.

## The first attempt: two installs

The first setup loaded two unpacked copies of the stock Web Store build side by side in one
Chrome window. Each copy had its own extension ID, so its storage was fully separate. One held
the main account with autofill on, and the other held a second account with autofill off.

It worked, but only because of three patches made by hand to the minified `background.js`:

1. **Forwarding.** Proton's sign-in pages only talk to a hardcoded list of extension IDs. The
   copy with the real ID had to forward incoming login forks to the second copy whenever it was
   already signed in.
2. **Dropping the conflict guard.** The second copy had its "already logged in" check removed,
   so it accepted those forwarded forks.
3. **An external-connections change.** The second copy's manifest was set to accept messages
   from any origin.

Each Proton release broke these patches, so every update meant re-applying them by hand. The
operating rules were long: load the second copy first, sign into one account only from its
own toolbar icon, never use "switch account" on the web page, and keep the backup files in case
anything needed rolling back.

## What the workaround taught us

- The capability was mostly already in the upstream source. The account-switch service and the
  session-list context existed but were never connected to anything.
- Each account's encrypted session can be stored separately and keyed by its local account ID.
- Patches belong in small, verifiable diffs, not in edits to minified output.

## What this repository does instead

- Builds from a **pinned upstream release tag**, not from an unpinned branch.
- Keeps every change as a small patch, checked against semantic anchors before the build, with a
  per-tag catalog of hashes.
- Adds account switching **inside one extension**: one login per account, one saved-account list,
  and a single lock policy.
- Makes every update one command: `scripts/patcher.sh run <tag>`. `scripts/patcher.sh view <tag>` prints the note stored with that version's patches.

The original notes are not part of the repository. What is kept here is the reasoning above.
For how the current design works, see [`seams.md`](./seams.md) and [`overview.md`](./overview.md).
