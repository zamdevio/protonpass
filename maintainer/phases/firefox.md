# Firefox build

> **Skim:** Firefox target build, the manual smoke test, and signed distribution.

**Status:** builds and passes tests; manual test pending. **Related:** [`pending.md`](./pending.md) (items 1 and 5) · [`../../docs/scripts.md`](../../docs/scripts.md) · [`rollout.md`](./rollout.md)

## Slices

| Slice | Goal | Status |
|-------|------|--------|
| **FF-1** | Build the Firefox target of the pinned tag. | Builds and passes tests (CI matrix includes firefox). |
| **FF-2** | Load the Firefox build by hand and test the switcher. | Pending (user). |
| **FF-3** | Signed Firefox package and an update manifest. | Open. After rollout Phase 4; waits on D-1 and Q10 for the ID. |
| **FF-4** | Update channel for Firefox. | Open. After rollout Phase 5. |

### FF-1: Firefox build

- **Goal:** Build the Firefox target of the pinned tag.
- **Scope:** `scripts/patcher.sh run proton-pass@1.45.0 -t firefox`.
- **Files touched:** `patches/switcher/`, catalog target list.
- **Acceptance / verify:** Build and tests green; snapshot in `versions/proton-pass@1.45.0/firefox/`.
- **Status:** Builds and passes tests (CI matrix includes firefox).

### FF-2: Firefox manual smoke test

- **Goal:** Load the Firefox build by hand and test the switcher.
- **Scope:** `about:debugging#/runtime/this-firefox` → "Load Temporary Add-on" → `versions/proton-pass@1.45.0/firefox/manifest.json`.
- **Files touched:** None (manual).
- **Acceptance / verify:** Add, switch and sign out work with two accounts; record in [`../smoke/runs/`](../smoke/runs/README.md).
- **Status:** Pending (user).

### FF-3: Firefox signed .xpi and `updates.json`

- **Goal:** Signed Firefox package and an update manifest.
- **Scope:** Needs Mozilla/AMO credentials; `update_url` goes in the packaging overlay. Pending item 5.
- **Files touched:** Packaging overlay (planned `scripts/package.sh`).
- **Acceptance / verify:** Signed .xpi installs in Firefox.
- **Status:** Open. After rollout Phase 4; waits on D-1 and Q10 for the ID.

### FF-4: Self-hosted signed updates for Firefox

- **Goal:** Update channel for Firefox.
- **Scope:** Upgrade C in [`pending.md`](./pending.md).
- **Files touched:** Packaging overlay, `updates.json`.
- **Acceptance / verify:** Firefox updates from the hosted manifest.
- **Status:** Open. After rollout Phase 5.
