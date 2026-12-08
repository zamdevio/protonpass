# Systems

> **Skim:** Engineering maps: how each subsystem is wired today. Plans for what comes next live in [`../phases/`](../phases/README.md); landed records in [`../shipped/`](../shipped/README.md).

| Doc | Holds |
|-----|-------|
| [`switcher.md`](./switcher.md) | Sessions and switcher: patch ownership, state locations |
| [`revocationqueue.md`](./revocationqueue.md) | How sign-outs are revoked and retried; link to the redesign |
| [`releases.md`](./releases.md) | Tag scheme, signing, artifacts, provenance, changelog (proposal) |
| [`build.md`](./build.md) | `release.conf`, reproducible builds, `build-info.json` |
| [`upstream.md`](./upstream.md) | Version bump end to end and the permanent per-patch security and behaviour checklist for every new upstream version |
| [`advisory.md`](./advisory.md) | Advisory flow behind the `fork-status.json` banner |
| [`ci.md`](./ci.md) | Current workflows and the hardening plan |

Audit-facing references stay in [`../../docs/`](../../docs/README.md): [`seams.md`](../../docs/seams.md), [`security.md`](../../docs/security.md), [`threats.md`](../../docs/threats.md), [`decisions.md`](../../docs/decisions.md).

New system doc: copy [`../templates/system.md`](../templates/system.md).
