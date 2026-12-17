# Identity and distribution

> **Skim:** Extension id, name, and packaging. Hard constraint: Proton’s id is required for add-account handoff.

**Status:** keep Proton’s extension id. Packaging overlay / “own id” stays blocked by that constraint. Broader install options: [`distribution.md`](./distribution.md).
**Related:** [`distribution.md`](./distribution.md) · [`firefox.md`](./firefox.md) · [`questions.md`](./questions.md) · [`../../NOTICE.md`](../../NOTICE.md)

## Hard rule

Proton’s account pages target Proton’s extension id for fork / add-account login. Builds that change the Chrome `key` or Firefox gecko id lose that handoff. **Do not switch to a new id** unless the owner accepts broken add-account (or a new handoff exists).

Same id also means this build cannot run beside the store Proton Pass copy.

## Slices

| Slice | Goal | Status |
|-------|------|--------|
| **ID-1** | Keep Proton’s name, icons, Chrome `key`, and Firefox gecko id so add-account works | Decided (Q10). Reinforced by the handoff constraint |
| **ID-2** | Packaging overlay for a distinct release identity | Open / likely blocked while ID-1 stands |
| **ID-3** | AMO signing and public artifact policy | Open. See [`distribution.md`](./distribution.md) |

Unpacked and zip builds keep Proton’s id on purpose. Store publishing that needs “your own keys and a non-Proton name” conflicts with ID-1; that conflict is documented in [`distribution.md`](./distribution.md), not papered over.
