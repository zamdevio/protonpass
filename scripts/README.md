# Fork scripts

Patches and scripts live **outside** `up/` so a re-clone never loses them.

## Canonical CLI

```bash
scripts/patcher.sh list
scripts/patcher.sh verify proton-pass@1.45.0
scripts/patcher.sh run proton-pass@1.45.0 [--force] [-s|--silent] [-t chrome|firefox|safari]
```

A tag is supported only when `patches/catalog/<tag>.json` exists. The catalog pins the upstream SHA and patch hashes; `run` re-checks the SHA after clone and hash-checks the patched source tree before building. `run` performs clone → install → patch → verify → test → build → snapshot in `versions/<tag>/<target>/`.

Full reference: [`maintainer/systems/scripts.md`](../maintainer/systems/scripts.md).

## Scripts

| Script | Purpose |
| --- | --- |
| `patcher.sh` | `list | verify | run` — the whole pipeline from one supported tag. |
| `setup.sh [ref] [--list] [--force]` | Shallow clone at a tag, commit or HEAD. |
| `install.sh` | Apply the registry patch, install with all required pnpm flags, restore `.npmrc`. |
| `apply.sh [--check]` | `git apply --3way` every numbered patch; `00-*` are install-time only. |
| `seams.sh` | Grep semantic anchors from `patches/switcher/seams.list`. |
| `smoke.sh [--skip-tests] [--skip-build]` | verify → vitest → build → manifest assertions. |
| `revert.sh [--dry-run]` | Restore tracked files in `up/`; patches untouched. |
| `env.sh` | Sourced shared environment, not a CLI. |

Every CLI script accepts `-h/--help`.

## Compatibility gate

`config/fork.conf` declares only `PROTON_MAX_REF`. A tag is patchable only if `patches/catalog/<tag>.json` exists; the catalog also pins the upstream commit and every patch hash. Newer tags are refused unless `PROTON_ALLOW_UNTESTED=1`. Add a catalog entry only after `patcher.sh run <tag>` is green.

## Environment overrides

| Variable | Default |
| --- | --- |
| `UP_DIR` | `<root>/up` |
| `NODE_BIN`, `PNPM_BIN`, `GIT_BIN` | resolved from `PATH`; node 26 is required |
| `CLONE_URL` | `https://github.com/ProtonMail/WebClients.git` |
| `PROTON_REF`, `PROTON_FORCE` | auto-pick catalog tag, `0` |
| `CATALOG_DIR`, `PATCH_DIR`, `VERSIONS_DIR` | under the repo root |
| `FORK_ROOT`, `FORK_CONF` | repo root, `config/fork.conf` |
| `SKIP_TESTS`, `SKIP_BUILD` | `0` |
| `FORK_DIM`, `FORK_PREFIX`, `NO_COLOR` | `0`, `patcher`, unset |

Output uses a shared `[patcher]` prefix with colours when attached to a terminal. Set `FORK_DIM=1` to dim pnpm/webpack output; log files stay plain text. `FORK_PREFIX` and `NO_COLOR` control the style.

Missing tools produce an explicit install hint. `PNPM_CONFIG_ALLOW_UNUSED_PATCHES=true` is set internally for every pnpm call.

## Release identity

`config/release.conf` sets `FORK_RELEASE_TAG`, the tag baked into the build. It is read from the file only; a `FORK_RELEASE_TAG` in the environment is ignored. `fork-dev` marks a development build: the Releases tab says so, and update and security notices are off. Any other value must match `fork-<upstream version>-rN`, and `smoke.sh` checks that it is present in the built bundles.

`smoke.sh` sets `SOURCE_DATE_EPOCH` to the upstream commit time, so the build date baked by `06-reproducible-build.patch` is the same on every machine. `versions/<tag>/<target>/build-info.json` records `forkTag`, `forkCommit` and `forkDirty`.
