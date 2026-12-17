# Status and advisory pipeline

> **Skim:** Validation of `fork-status.json`, ordinary update notices, and offline signing for high/critical flags.

**Status:** schema, notices, and vault hide for high/critical are implemented. Offline signing key is still open.
**Related:** [`../systems/advisory.md`](../systems/advisory.md) · [`../shipped/productpass.md`](../shipped/productpass.md) · [`pending.md`](./pending.md)

## Slices

| Slice | Goal | Status |
|-------|------|--------|
| **ST-1** | Strict status schema and safe links | Implemented |
| **ST-2** | Ordinary update notices on by default; security notices independent | Implemented |
| **ST-3** | Offline signature before high/critical are authoritative | Decided. Key not created yet; unsigned file cannot raise those severities |
| **ST-4** | Tag grammar: stable `fork-<upstream>` and development `fork-<upstream>-rN` | Implemented |

### ST-3: Offline status signing

- **Goal:** Sign `fork-status.json` with an offline key. Bake only the public key. Reject a bad signature and keep the last accepted security flag.
- **Acceptance / verify:** High/critical apply only when the signature verifies.
- **Status:** Open. No private key in the repository.
