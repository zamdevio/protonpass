# Onboarding

> **Skim:** Reading order and a trace of one build for a new agent or contributor.

## Reading order

1. [`AGENT.md`](../../AGENT.md) — repository map and commands.
2. [`architecture.md`](./architecture.md) and [`rules.md`](./rules.md) — goal and ground rules.
3. [`../focus.md`](../focus.md) — what comes first.
4. [`../phases/revocationstability.md`](../phases/revocationstability.md) — the current workstream.
5. [`../systems/switcher.md`](../systems/switcher.md) then [`../../docs/seams.md`](../../docs/seams.md) — how the patches wire together.
6. [`../shipped/README.md`](../shipped/README.md) — what is already done; check before re-implementing.

## Trace one build

```txt
scripts/patcher.sh run proton-pass@1.45.0 [-t chrome|firefox]
  → catalog check (patches/catalog/<tag>.json: upstream SHA + patch hashes)
  → setup.sh   shallow clone of ProtonMail/WebClients into up/
  → install.sh registry patch 00, pnpm install, restore .npmrc
  → apply.sh   git apply --3way patches 01–06
  → seams.sh   grep anchors from patches/switcher/latest/seams.list
  → smoke.sh   verify → vitest → production build → manifest assertions
  → snapshot   versions/<tag>/<target>/ + build-info.json
```

The release tag baked into the build comes from `config/release.conf` ([`../systems/build.md`](../systems/build.md)).

## Before you change anything

- [ ] The change is scoped in a phase doc under [`../phases/`](../phases/README.md).
- [ ] It is not already recorded under [`../shipped/`](../shipped/README.md).
- [ ] The patch, `seams.list` anchor and catalog hash move together.
- [ ] The doc that describes the behaviour is updated in the same change.
