<div align="center">
  <img src="./assets/proton-pass.svg" width="72" height="72" alt="Proton Pass logo" />

  <h1>Proton Pass · multi-account fork</h1>

  [![License: GPL-3.0](https://img.shields.io/badge/License-GPL--3.0-blue.svg)](./LICENSE)
  [![Node.js 26.15](https://img.shields.io/badge/node-26.15-339933?logo=node.js&logoColor=white)](https://nodejs.org/)
  [![pnpm 12](https://img.shields.io/badge/pnpm-12-F69220?logo=pnpm&logoColor=white)](https://pnpm.io/)
  [![TypeScript](https://img.shields.io/badge/TypeScript-3178C6?logo=typescript&logoColor=white)](https://www.typescriptlang.org/)
  [![Webpack](https://img.shields.io/badge/webpack-5-8DD6F9?logo=webpack&logoColor=black)](https://webpack.js.org/)
  [![Vitest](https://img.shields.io/badge/Vitest-5-729B1B?logo=vitest&logoColor=white)](https://vitest.dev/)
  [![Chrome extension](https://img.shields.io/badge/target-Chrome-4285F4?logo=googlechrome&logoColor=white)](https://developer.chrome.com/docs/extensions/)
  [![Firefox extension](https://img.shields.io/badge/target-Firefox-FF7139?logo=firefoxbrowser&logoColor=white)](https://extensionworkshop.com/)

  <p><strong>Pin · patch · verify · ship</strong></p>
  <p>
    A reproducible build pipeline for the official Proton Pass extension source, patched with a built-in account switcher. Release-tag pinned, shallow cloned, re-appliable in one command.
  </p>
  <p>
    <a href="#quick-start">Quick start</a> ·
    <a href="#layout">Layout</a> ·
    <a href="./docs/scripts.md">Scripts</a> ·
    <a href="./docs/overview.md">Docs</a>
  </p>
</div>

---

Proton Pass can switch accounts on web, Android, and iOS — but the browser extension still signs you out first. Upstream left the capability unfinished. This fork implements switching in the worker and popup, stores each account's session separately, and keeps upstream's lock adapters. Each saved account keeps its own lock, and a resumed account comes back locked.

What the fork delivers today: [docs/capabilities.md](docs/capabilities.md).

| Guarantee | How |
| --- | --- |
| **Stable baseline** | Pinned to a published `proton-pass@x.y.z` tag, never main HEAD |
| **No full git needed** | `--depth=1 --filter=blob:none --sparse`, 1 tag, one app cone |
| **Disposable checkout** | `up/` can be deleted; patches and scripts live outside it |
| **Drift fails loudly** | `git apply --3way` + semantic anchor grep before any build |
| **Version gate** | `config/fork.conf` caps the newest validated release; support itself comes from the catalog |
| **Security guarantee** | Multi-account support does not weaken upstream's session, fork, storage or manifest protections — see [docs/security.md](./docs/security.md) |
| **Smoke before snapshot** | verify → unit tests → production build → manifest assertions |

## Install

Requires **Node.js 26.15.0**, **pnpm 12**, **git**, and network access to GitHub and the public npm registry.

```bash
git clone https://github.com/zamdevio/protonpass.git
cd protonpass
```

Override any tool path without editing files:

```bash
NODE_BIN=/path/to/node26 PNPM_BIN=/path/to/pnpm UP_DIR=/path/to/checkout scripts/setup.sh
```

Missing tools fail with an explicit hint instead of a silent fallback.

## Quick start

```bash
scripts/setup.sh --list              # list release tags, mark supported vs newer
scripts/setup.sh                     # auto-pick newest supported tag
scripts/install.sh                   # dependencies (all upstream quirks handled)
scripts/apply.sh                     # apply our numbered patches
scripts/smoke.sh                     # verify + tests + build + manifest assertions
```

Print the note stored with the current pin, then build and snapshot the result:

```bash
scripts/patcher.sh view
scripts/patcher.sh view proton-pass@1.46.0
scripts/patcher.sh run proton-pass@1.46.0
# -> versions/proton-pass@1.46.0/<target>/ (flat build + build-info.json)
# add --silent for stages + summary only; full output goes to logs/
```

`view` is read-only. It prints the note beside that version's patches and does not clone, install, test, or build.

Load `up/applications/pass-extension/dist` unpacked, or point your existing extension folder at it. Keep the Web Store copy uninstalled to avoid ID conflicts.

## Layout

| Path | Role |
| --- | --- |
| `scripts/` | `patcher.sh` CLI (`list`, `view`, `verify`, `run`) plus setup, install, patch, verify, smoke, revert; shared helpers in `lib/` |
| `patches/switcher/latest/` | Numbered, one-concern patches, `seams.list` semantic anchors, and `NOTES.md` (working set) |
| `patches/switcher/<tag>/` | Frozen patch snapshot, `seams.list`, and `NOTES.md` for a validated upstream tag (reproducibility). `scripts/patcher.sh view <tag>` prints that note |
| `patches/catalog/` | Per-tag JSON pinning upstream SHA and every patch hash |
| `config/fork.conf` | `PROTON_MAX_REF`, the newest validated release |
| `config/release.conf` | `FORK_RELEASE_TAG`, the release tag baked into the build (`fork-dev` for development builds) |
| `up/` | Disposable shallow checkout of `ProtonMail/WebClients` |
| `versions/<tag>/<target>/` | Flat built extension + `build-info.json` for instant rollback |
| `docs/` | Overview, seams, setup, security, threats, audit guide, decisions, troubleshooting, and the origin story (`dualinstance.md`); index in [`docs/README.md`](./docs/README.md) |
| `maintainer/` | Contributor and agent control plane: agents, phases, systems, shipped records, smoke runs, and local scratch space; script reference in `docs/scripts.md` |
| `AGENT.md` | Repository map and first reads for a new agent chat |
| `CHANGELOG.md` | Release notes, one section per tag |
| `LICENSE` | GNU GPL v3.0 |
| `NOTICE.md` | Attribution and the unofficial-fork notice |
| `SECURITY.md` | How to report a vulnerability in this fork |
| `fork-status.json` | Status file the release build reads from GitHub |
| `logs/` | Full script logs, generated locally and not committed |
| `ref/` | Local reference copies used while the switcher was wired |
| `assets/` | Proton Pass icon/wordmark used by this README |
| `packaging/` | `INSTALL.md` — only packaging doc; ships in every release zip and in the generated release body |

A tour of every file and folder is in [`docs/tree.md`](./docs/tree.md); each script is explained in [`docs/scripts.md`](./docs/scripts.md).

## Releases

A stable release uses the tag `fork-<upstream>`. Development releases use `fork-<upstream>-rN`. The latest published release is on the [releases page](https://github.com/zamdevio/protonpass/releases). Earlier releases are kept as history rather than rewritten. The tag baked into a local build is the value in [`config/release.conf`](./config/release.conf).

Tagged releases attach Chrome and Firefox zips that include [`packaging/INSTALL.md`](./packaging/INSTALL.md), plus checksums and build info. The zip is a convenience build; `scripts/patcher.sh run` stays the trusted path. Draft releases need the owner's approval before they become the latest published release.

Release builds check GitHub once a day for urgent security notices from [`fork-status.json`](./fork-status.json). That check stays on. Ordinary update notices are on by default and can be turned off in Settings → Releases. The schema and the failure cases are in [docs/fork-status.md](./docs/fork-status.md).

Every release is built by `scripts/patcher.sh run` from the pinned upstream commit. `scripts/patcher.sh view` prints the note stored with that version's patches. [docs/scripts.md](./docs/scripts.md) describes the catalog, source hashes and CI verification.

## Compatibility gate

`config/fork.conf` declares the newest fully validated release:

```bash
PROTON_MAX_REF=proton-pass@1.46.0
```

- `setup.sh` with no ref picks the newest tag that has a catalog entry.
- Tags without a catalog are listed as `[older - untested]` or `[NEWER - unsupported]`.
- Explicit newer refs fail unless `PROTON_ALLOW_UNTESTED=1`.
- A tag is supported only when `patches/catalog/<tag>.json` exists; the catalog pins the upstream commit and every patch hash. `config/fork.conf` only sets the maximum validated version.
- Add a catalog entry only after `scripts/patcher.sh run <new-tag>` is green. After that, `scripts/patcher.sh view <new-tag>` prints the note stored with that tag.

## Patch seams

Applied by `scripts/apply.sh` in catalog order. `08-account-security.patch` is applied after `12-account-ops.patch`:

| # | File | Purpose | Status |
| --- | --- | --- | --- |
| 00 | `.npmrc` | `@protontech` → public npm (install-time only) | done |
| 01 | `multiSessions.ts`, `accountLabel.ts`, specs, package exports, storage type | Registry keyed by `UserID`, pending revokes, account labels | done |
| 02 | `auth.service.ts` + extension storage singleton, specs | Add/switch/sign-out, token refresh, revoke retry, switch progress | done |
| 03 | `types/messages.ts`, `worker/channel.ts`, spec | Four worker message types, accepted from extension pages only | done |
| 04 | UI providers, popup switcher, settings `Accounts` tab, switch overlay | Add/switch/sign-out controls, confirmations and live account list | done |
| 05 | `forkReleases.ts`, Releases tab, popup notice, build defines | Baked release tag, validated `fork-status.json`, update and security notices | done |
| 06 | `packages/pack/lib/config.ts` | Build date from `SOURCE_DATE_EPOCH` | done |
| 07 | revocation store, worker retries, Accounts tab | Record hard logouts, retry revokes, and show pending rows | local |
| 08 | per-account settings, Security tab, Releases toggle | Clipboard auto-clear per account, ordinary update checks, one lock prompt | local |
| 09 | account labels, switch list, settings progress | Show lock state, open the switch list from the account header, and show switch progress | local |
| 10 | release status notices | Severity banners, and a required update for high and critical flags | local |
| 11 | session keepalive and lock-screen switching | Refresh parked token sessions and switch accounts from lock screens | local |
| 12 | account operation guards | Skip onboarding during a switch or add, and keep Copy token in development builds | local |
| 13 | account stability | Compact toolbar popup, larger-window layout, settings unlock and chooser, and sign-out dialogs | local |

Full evidence, exact anchors and design notes are in [`docs/seams.md`](./docs/seams.md).

Read [`docs/auditguide.md`](./docs/auditguide.md) for a short reviewer walkthrough, [`docs/security.md`](./docs/security.md) for the security guarantee and residual risks, [`docs/threats.md`](./docs/threats.md) for the threat model, and [`SECURITY.md`](./SECURITY.md) to report a vulnerability.

Why this repository exists, and what it replaces, is in [`docs/dualinstance.md`](./docs/dualinstance.md).

## Environment overrides

| Variable | Default |
| --- | --- |
| `UP_DIR` | `<root>/up` |
| `NODE_BIN`, `PNPM_BIN`, `GIT_BIN` | resolved from `PATH` |
| `CLONE_URL` | `https://github.com/ProtonMail/WebClients.git` |
| `PROTON_REF`, `PROTON_FORCE` | auto-pick supported tag, `0` |
| `PROTON_ALLOW_UNTESTED` | `0` |
| `SKIP_TESTS`, `SKIP_BUILD` | `0` |
| `FORK_ROOT`, `FORK_CONF`, `PATCH_DIR`, `VERSIONS_DIR` | paths under repo root |

See [`docs/scripts.md`](./docs/scripts.md) for the full script reference.

## Why this is safe to patch now

Upstream history shows the switch service has had **no functional change since 2024-10-12**; later commits are mechanical refactors only. `SessionsProvider` has only chore commits, and the 2026 Proton Pass roadmap does not list account switching. Multi-account is available in Proton's other clients, so it is not a paid-tier differentiator — the extension work is simply orphaned. A fork that patches the released source is the practical route.

## Troubleshooting

| Symptom | Cause / fix |
| --- | --- |
| `Cannot find module .../utilities/repo-rules` | Upstream dropped `utilities/` from the tree; keep `--ignore-scripts` (baked into `install.sh`) |
| `pkg.protontech.ch` connection timeout | Private registry unreachable; `00-install-registry.patch` points `@protontech` at public npm (integrities verified identical) |
| `ERR_PNPM_UNUSED_PATCH` | Sparse checkout leaves upstream patches unused; `PNPM_CONFIG_ALLOW_UNUSED_PATCHES=true` is set internally |
| `ERR_PNPM_META_FETCH_FAIL` on `@tpe/*` | Private registry for unrelated apps; `--trust-lockfile` skips the policy sweep |
| `pnpm-lock.yaml` shows huge diff | Plain `pnpm i` prunes it to the sparse cone; always use `scripts/install.sh` with `--frozen-lockfile` |
| Patch fails to apply | Upstream drift; inspect the failing anchor in `seams.list` before bumping `PROTON_MAX_REF` |

## License

This fork is licensed under the **GNU GPL v3.0** (see [`LICENSE`](./LICENSE)), the same license as the upstream Proton Pass source it modifies. It is an independent, unofficial fork and is not affiliated with Proton AG. See [`NOTICE.md`](./NOTICE.md) for trademarks, what is and isn't redistributed, and the security caveats.
