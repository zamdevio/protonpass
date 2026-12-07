<div align="center">
  <img src="./assets/proton-pass.svg" width="72" height="72" alt="Proton Pass logo" />

  <h1>Proton Pass · multi-account fork</h1>

  [![License: GPL-3.0](https://img.shields.io/badge/License-GPL--3.0-blue.svg)](./LICENSE)
  [![Node.js 26](https://img.shields.io/badge/node-26-339933?logo=node.js&logoColor=white)](https://nodejs.org/)
  [![pnpm 12](https://img.shields.io/badge/pnpm-12-F69220?logo=pnpm&logoColor=white)](https://pnpm.io/)
  [![TypeScript](https://img.shields.io/badge/TypeScript-3178C6?logo=typescript&logoColor=white)](https://www.typescriptlang.org/)
  [![Webpack](https://img.shields.io/badge/webpack-5-8DD6F9?logo=webpack&logoColor=black)](https://webpack.js.org/)
  [![Vitest](https://img.shields.io/badge/Vitest-5-729B1B?logo=vitest&logoColor=white)](https://vitest.dev/)
  [![Chrome extension](https://img.shields.io/badge/target-Chrome-4285F4?logo=googlechrome&logoColor=white)](https://developer.chrome.com/docs/extensions/)

  <p><strong>Pin · patch · verify · ship</strong></p>
  <p>
    A reproducible build pipeline for the official Proton Pass extension source, patched with a built-in account switcher. Release-tag pinned, shallow cloned, re-appliable in one command.
  </p>
  <p>
    <a href="#quick-start">Quick start</a> ·
    <a href="#layout">Layout</a> ·
    <a href="./scripts/README.md">Scripts</a> ·
    <a href="./docs/overview.md">Docs</a>
  </p>
</div>

---

**Keywords:** Proton Pass multiple accounts, Proton Pass account switcher, Proton Pass browser extension multi-account, switch between Proton Pass accounts without signing out.

Proton Pass can switch accounts on web, Android, and iOS — but the browser extension still signs you out first. The capability is already in the upstream source (`ForkType.SWITCH`, `createAuthSwitchService`, `SessionsProvider`) and simply never wired up. This fork wires it, stores each account's session separately, and keeps one global lock policy.

| Guarantee | How |
| --- | --- |
| **Stable baseline** | Pinned to a published `proton-pass@x.y.z` tag, never main HEAD |
| **No full git needed** | `--depth=1 --filter=blob:none --sparse`, 1 tag, one app cone |
| **Disposable checkout** | `up/` can be deleted; patches and scripts live outside it |
| **Drift fails loudly** | `git apply --3way` + semantic anchor grep before any build |
| **Version gate** | `config/fork.conf` caps the newest auto-picked patchable release |
| **Smoke before snapshot** | verify → unit tests → production build → manifest assertions |

## Install

Requires **Node.js 26**, **pnpm 12**, **git**, and network access to GitHub and the public npm registry. No `mise` required.

```bash
git clone <this-repo> protonpass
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

One command does the whole thing and snapshots the result:

```bash
scripts/patcher.sh run proton-pass@1.45.0
# -> versions/proton-pass@1.45.0/ (flat build + build-info.json)
# add --silent for stages + summary only; full output goes to logs/
```

Load `up/applications/pass-extension/dist` unpacked, or point your existing extension folder at it. Keep the Web Store copy uninstalled to avoid ID conflicts.

## Layout

| Path | Role |
| --- | --- |
| `scripts/` | `patcher.sh` CLI plus setup, install, patch, verify, smoke, revert; shared helpers in `lib/` |
| `patches/switcher/` | Numbered, one-concern patches + `seams.list` semantic anchors |
| `patches/catalog/` | Per-tag JSON pinning upstream SHA and every patch hash |
| `config/fork.conf` | `PROTON_MAX_REF` and supported-ref allowlist |
| `up/` | Disposable shallow checkout of `ProtonMail/WebClients` |
| `versions/<tag>/` | Flat built extension + `build-info.json` for instant rollback |
| `docs/` | Overview, seams, setup, scripts, security, decisions, troubleshooting, and the origin story (`dual-instance.md`) |
| `assets/` | Proton Pass icon/wordmark used by this README |

## Compatibility gate

`config/fork.conf` declares the newest fully validated release:

```bash
PROTON_MAX_REF=proton-pass@1.45.0
```

- `setup.sh` with no ref picks the newest tag that has a catalog entry.
- Tags without a catalog are listed as `[older - untested]` or `[NEWER - unsupported]`.
- Explicit newer refs fail unless `PROTON_ALLOW_UNTESTED=1`.
- A tag is supported only when `patches/catalog/<tag>.json` exists; the catalog pins the upstream commit and every patch hash. `config/fork.conf` only sets the maximum validated version.
- Add a catalog entry only after `scripts/patcher.sh run <new-tag>` is green.

## Patch seams

Applied in order by `scripts/apply.sh`:

| # | File | Purpose | Status |
| --- | --- | --- | --- |
| 00 | `.npmrc` | `@protontech` → public npm (install-time only) | done |
| 01 | `packages/pass/lib/auth/multiSessions.ts` | Saved-account registry keyed by `UserID` | done |
| 02 | `packages/pass/lib/auth/switch.ts` | Instantiate the existing switch service | done |
| 03 | `types/messages.ts`, `lib/auth/fork.ts` | Switch / sign-out / sessions messages, `switch` fork marker | done |
| 04–05 | `.../worker/services/auth/auth.service.ts` | Park → resume switching, add account, sign-out with auto-switch | done |
| 06 | `PassCoreContext.ts` + `ExtensionCore.tsx` | `addAccount` / `switchAccount` callbacks | done |
| 07 | `SessionsProvider.tsx` | Sessions context mounted and fed from the worker | done |
| 08 | `MenuDropdown.tsx`, `Views/Accounts.tsx`, `SettingsTabs.tsx` | Popup buttons + settings `Accounts` tab, sign-out flows | done |

Full evidence, exact anchors and design notes are in [`docs/seams.md`](./docs/seams.md).

Read [`docs/security.md`](./docs/security.md) before using saved accounts with important vaults.

Why this repository exists, and what it replaces, is in [`docs/dual-instance.md`](./docs/dual-instance.md).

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

See [`scripts/README.md`](./scripts/README.md) for the full script reference.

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
