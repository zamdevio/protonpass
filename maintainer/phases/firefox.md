# Firefox build

> **Skim:** Firefox target build, manual smoke, and signed distribution.

**Status:** builds and passes tests; manual temporary-add-on smoke is done. Signed distribution and the update channel stay open.
**Related:** [`pending.md`](./pending.md) · [`identity.md`](./identity.md) · [`../systems/releases.md`](../systems/releases.md)

## Slices

| Slice | Goal | Status |
|-------|------|--------|
| **FF-1** | Build the Firefox target of the pinned tag | Done. CI matrix includes firefox |
| **FF-2** | Load the Firefox build by hand and test the switcher | Done |
| **FF-3** | Signed Firefox package and an update manifest | Open. Needs Mozilla/AMO credentials and a packaging overlay |
| **FF-4** | Self-hosted signed updates for Firefox | Open. After FF-3 |

### FF-3: Firefox signed `.xpi` and `updates.json`

- **Goal:** Signed Firefox package and an update manifest.
- **Scope:** Mozilla/AMO credentials; `update_url` in the packaging overlay. Planned `scripts/package.sh`.
- **Acceptance / verify:** Signed `.xpi` installs in Firefox without a temporary add-on.
- **Status:** Open. Waits on the identity decision to keep Proton's gecko id for now (Q10).

### FF-4: Self-hosted signed updates

- **Goal:** Update channel for Firefox.
- **Scope:** Hosted `updates.json` plus the signed package from FF-3.
- **Acceptance / verify:** Firefox updates from the hosted manifest.
- **Status:** Open.
