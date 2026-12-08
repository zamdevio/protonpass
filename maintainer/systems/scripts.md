# Scripts

> **Skim:** Patcher CLI, other scripts, catalog format, output and logs, environment overrides. Moved from `docs/scripts.md` on 2026-12-08; the short version is [`scripts/README.md`](../../scripts/README.md).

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
| `seams.sh` | Grep semantic anchors from `seams.list`. |
| `smoke.sh [--skip-tests] [--skip-build]` | verify → vitest → build → manifest assertions. |
| `revocation.sh [--refresh] [--uid <UID> \| --uid=<UID>] [--access-token <token>] [--refresh-token <token>] [--user-id <UserID>] [--file <path> \| <path> \| -]` | Manual revocation check: calls `GET /core/v4/users` with the access token. `--refresh` also tests the refresh token (rotates it on success). Input, in order of precedence: flags; a file (`--file`, positional, or `-` for stdin) with `KEY=VALUE`, `KEY: VALUE` or `KEY VALUE` lines and case-insensitive key aliases, such as the Accounts → "Copy token" block; the environment variables `PP_UID`, `PP_ACCESS_TOKEN`, `PP_REFRESH_TOKEN`, `PP_USER_ID`; with none of these, the block pasted on stdin. Flags override file values field by field. Exit codes: 0 valid, 1 rejected, 2 usage error, 3 network error. Never prints or saves tokens. Examples: `scripts/revocation.sh --uid "$PP_UID" --access-token "$PP_ACCESS_TOKEN"` (flags), `PP_UID=... PP_ACCESS_TOKEN=... scripts/revocation.sh` (environment), `scripts/revocation.sh token.txt` or `scripts/revocation.sh --file token.txt` (file), `scripts/revocation.sh` then paste and Ctrl-D (stdin). Environment variables or a file keep tokens out of shell history and `ps`. |
| `upstream.sh [--newest]` | Lists upstream `proton-pass@` tags newer than `PROTON_MAX_REF` (read-only, always exits 0). Used by the `upstream-drift` workflow. |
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

`versions/<tag>/<target>/` contains the built extension flat, with `checksums.sha256` (`manifest.json`, `background.js`, `popup.js`, `assets/`, …) plus `build-info.json` with the tag, target, upstream SHA, applied patches and build time. No nested `dist/` directory.

Every `run` writes the complete output to `logs/run-<timestamp>.log`. Normal mode mirrors it live; `-s/--silent` shows six stage lines, a summary (test counts, build time, manifest) and, on failure, the relevant error lines. `LOG_DIR` / `LOG_FILE` override the destination.

The summary parser strips ANSI colour codes before reading vitest counts and **fails the run** if it finds zero test files or zero passing tests — a green-looking run with unparsed results can never be reported as success.

pnpm's upstream `preinstall` check is disabled via `--config.verify-deps-before-run=false`, so the known missing `utilities/` script no longer produces a false failure. 

## Shared helpers and output

`scripts/lib/common.sh` owns the `[patcher]` prefix, colours and the `log` / `step` / `ok` / `warn` / `fail` helpers. `scripts/lib/logging.sh` owns run logs and the summary parser. Set `FORK_DIM=1` to dim pnpm/webpack output on a terminal, `FORK_PREFIX` to rename the prefix and `NO_COLOR=1` to turn colours off.

## Release identity

`config/release.conf` sets `FORK_RELEASE_TAG`, the tag baked into the build. It is read from the file only; a `FORK_RELEASE_TAG` in the environment is ignored. `fork-dev` marks a development build: the Releases tab says so, and update and security notices are off. Any other value must match `fork-<upstream version>-rN`, and `smoke.sh` checks that it is present in the built bundles.

`smoke.sh` sets `SOURCE_DATE_EPOCH` to the upstream commit time, so the build date baked by `06-reproducible-build.patch` is the same on every machine. `versions/<tag>/<target>/build-info.json` records `forkTag`, `forkCommit` and `forkDirty`.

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

---

**Related:**
- [`build.md`](./build.md)
- [`revocationqueue.md`](./revocationqueue.md) — what `revocation.sh` verifies
- [`../../docs/setup.md`](../../docs/setup.md)
