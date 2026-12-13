# Identity and distribution

> **Skim:** Rollout Phase 5: own name, keys and icon for release builds, signing, artifact policy.

**Status:** open, blocked on Q1 and Q10. Depends on rollout Phase 2. **Related:** [`../agents/architecture.md`](../agents/architecture.md) · [`rollout.md`](./rollout.md)

## Slices

| Slice | Goal | Status |
|-------|------|--------|
| **ID-1** | Builds use Proton's name, icons, Chrome `key` and Firefox gecko id (`78272b6f...@proton.me`). The extension cannot coexist with the Web Store copy; Proton's account pages' `externally_connectable` targets this ID; the README uses Proton's logo; NOTICE says publishing needs your own name and keys. | Decided. The fork stays personal-use, and Proton's extension ID stays for now. |
| **ID-2** | Release zips carry their own name, Chrome key, gecko id and icon, applied after the build. | Open. |
| **ID-3** | Sign the Firefox package with Mozilla and set the public artifact policy. | Open. |

### ID-1: D-1: extension identity and distribution

- **Goal:** Builds use Proton's name, icons, Chrome `key` and Firefox gecko id (`78272b6f...@proton.me`). The extension cannot coexist with the Web Store copy; Proton's account pages' `externally_connectable` targets this ID; the README uses Proton's logo; NOTICE says publishing needs your own name and keys.
- **Scope:** Issue-map fix: Packaging overlay (P-5): own name, own Chrome key, own gecko id, own icon. Spike first: confirm the sign-in handoff works with a new ID (Q10).
- **Files touched:** Touches: new `scripts/package.sh`
- **Acceptance / verify:** Tests: Manifest assertion in smoke Acceptance: Release manifest has no Proton key or id
- **Status:** Decided 2026-12-14. The fork stays personal-use, and Proton's extension ID stays for now.

### ID-2: Packaging overlay

- **Goal:** Release zips carry their own name, Chrome key, gecko id and icon, applied after the build.
- **Scope:** See [`../agents/architecture.md`](../agents/architecture.md) section 6.
- **Files touched:** Planned `scripts/package.sh`.
- **Acceptance / verify:** Release manifest has no Proton key or id.
- **Status:** Open.

### ID-3: AMO signing and public artifact policy

- **Goal:** Sign the Firefox package with Mozilla and set the public artifact policy.
- **Scope:** Rollout Phase 5.
- **Files touched:** Packaging overlay.
- **Acceptance / verify:** Signed package.
- **Status:** Open.
