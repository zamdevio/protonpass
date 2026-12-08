# Scripts

## Patcher CLI

`scripts/patcher.sh <command> [arguments]` is the canonical entry point.

| Command | Purpose |
| --- | --- |
| `list` | List tags with a catalog entry. Tags without one are unsupported. |
| `verify [tag]` | Verify catalog hashes and the pinned upstream commit (default: current `up/` tag). |
| `run <tag> [--force] [-s] [-t target]` | Full pipeline, then a snapshot in `versions/<tag>/<target>/`. `-s/--silent` prints only stages, a summary and errors. `-t/--target` selects `chrome` (default), `firefox` or `safari`; the catalog lists which targets a tag supports. |

Only tags with a catalog entry are patchable. The catalog upstream SHA is enforced after clone, and the patched source tree is hash-checked before the build. `run` refuses a tag newer than `PROTON_MAX_REF` unless `PROTON_ALLOW_UNTESTED=1`.

## Other scripts

| Script | Purpose |
| --- | --- |
| `setup.sh [ref] [--list] [--force]` | Shallow clone at a tag, commit or HEAD. |
| `install.sh` | Apply the registry patch, install with all required pnpm flags, restore `.npmrc`. |
| `apply.sh [--check]` | `git apply --3way` numbered patches; `00-*` are install-time only. |
| `verify-seams.sh` | Grep semantic anchors from `seams.list`. |
| `smoke.sh [--skip-tests] [--skip-build]` | verify → vitest → build → manifest assertions. |
| `update.sh [ref]` | Alias for `patcher.sh run`. |
| `check-token.sh [--refresh] [file]` | Manual revocation check: reads a block from Accounts → "Copy token" and calls `GET /core/v4/users` with the access token. `--refresh` also tests the refresh token (rotates it on success). Never prints or saves tokens. |
| `check-upstream.sh [--newest]` | Lists upstream `proton-pass@` tags newer than `PROTON_MAX_REF` (read-only, always exits 0). Used by the `upstream-drift` workflow. |
| `revert.sh [--dry-run]` | Restore tracked files in `up/`; patches untouched. |
| `env.sh` | Sourced shared environment; not a CLI. |

## Catalog

`patches/catalog/<tag>.json` is the source of truth for support:

```json
{
  "tag": "proton-pass@1.45.0",
  "upstreamSha": "dff435a6bfd387b7b70b5303427751a4dc291b74",
  "manifestVersion": "1.45.0",
  "verifiedAt": "2026-12-07",
  "patches": [
    { "file": "00-install-registry.patch", "sha256": "..." }
  ]
}
```

The catalog pins the upstream commit and every patch hash. A patch edit without a catalog update is rejected. Full patched source files are deliberately **not** stored: the small diffs are reviewable and survive upstream refactors via `git apply --3way`.

## Output and logs

`versions/<tag>/` contains the built extension flat, with `checksums.sha256` (`manifest.json`, `background.js`, `popup.js`, `assets/`, …) plus `build-info.json` with the tag, upstream SHA, applied patches and build time. No nested `dist/` directory.

Every `run` writes the complete output to `logs/run-<timestamp>.log`. Normal mode mirrors it live; `-s/--silent` shows six stage lines, a summary (test counts, build time, manifest) and, on failure, the relevant error lines. `LOG_DIR` / `LOG_FILE` override the destination.

The summary parser strips ANSI colour codes before reading vitest counts and **fails the run** if it finds zero test files or zero passing tests — a green-looking run with unparsed results can never be reported as success.

pnpm's upstream `preinstall` check is disabled via `--config.verify-deps-before-run=false`, so the known missing `utilities/` script no longer produces a false failure. 

## Shared helpers and output

`scripts/lib/common.sh` owns the `[patcher]` prefix, colours and the `log` / `step` / `ok` / `warn` / `fail` helpers. `scripts/logging.sh` owns run logs and the summary parser. Set `FORK_DIM=1` to dim pnpm/webpack output on a terminal, `FORK_PREFIX` to rename the prefix and `NO_COLOR=1` to turn colours off.

## Environment overrides

| Variable | Default |
| --- | --- |
| `UP_DIR` | `<root>/up` |
| `NODE_BIN`, `PNPM_BIN`, `GIT_BIN` | resolved from `PATH` |
| `CLONE_URL` | `https://github.com/ProtonMail/WebClients.git` |
| `PROTON_REF`, `PROTON_FORCE` | newest catalog tag, `0` |
| `FORK_DIM`, `FORK_PREFIX`, `NO_COLOR` | `0`, `patcher`, unset |
| `PROTON_ALLOW_UNTESTED` | `0` |
| `CATALOG_DIR`, `PATCH_DIR`, `VERSIONS_DIR` | under the repo root |
| `FORK_ROOT`, `FORK_CONF` | repo root, `config/fork.conf` |
| `SKIP_TESTS`, `SKIP_BUILD` | `0` |
