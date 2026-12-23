# Scripts

> **Skim:** Every script in [`scripts/`](../scripts), what it does, when you would run it, and one example, then the reference: patcher CLI, catalog and compatibility gate, logs, helpers, release identity and environment overrides. This is the only scripts document. Where files live: [`tree.md`](./tree.md).

Patches and scripts live **outside** `up/`, so a fresh clone of upstream never loses them. All scripts run from the repository root. The build scripts need Node 26.15.0 or later in the 26 line, and pnpm (`upstream.sh` and `drift.sh` source `env.sh` too, so they find that Node as well). Every command-line script accepts `-h` or `--help`. A missing tool produces an explicit install hint.

## Build the fork

| Script | What it does and when to run it | Example |
|--------|--------------------------------|---------|
| `patcher.sh` | The main entry point. `list` shows supported tags, `view` prints the note stored with a version's patches, `verify` checks catalog hashes, `run` clones, patches, tests, builds and saves the result in `versions/`. Use `view` to read the note. Use `run` to produce a build. | `scripts/patcher.sh view proton-pass@1.46.0` and `scripts/patcher.sh run proton-pass@1.46.0 --force --silent -t chrome` |
| `smoke.sh` | Checks seams, runs the unit tests, builds, and checks the built manifest and release tag (verify, then vitest, then build, then manifest assertions). `patcher.sh run` calls it; run it alone after editing a patch. Flags: `--skip-tests`, `--skip-build`. | `scripts/smoke.sh --skip-build` |
| `seams.sh` | Fails if any patch anchor listed in `patches/switcher/latest/seams.list` is missing from `up/`. Run it to see whether a Proton change broke a patch. | `scripts/seams.sh` |

## Steps inside `patcher.sh run`

`run` performs clone, install, patch, verify, test, build and snapshot in that order. You rarely run the steps by hand; they are useful for debugging one stage.

| Script | What it does | Example |
|--------|--------------|---------|
| `setup.sh [ref] [--list] [--force]` | Shallow-clones Proton's `WebClients` into `up/` at a tag, a commit or HEAD. `--list` shows available tags. | `scripts/setup.sh --list` |
| `install.sh` | Applies the registry patch, installs the dependencies of the checkout in `up/` with all required pnpm flags and restores `.npmrc`. Safe to repeat. | `scripts/install.sh` |
| `apply.sh [--check]` | Applies the numbered patches to `up/` with `git apply --3way`; the `00-*` patch is install-time only. `--check` tests without applying. | `scripts/apply.sh --check` |
| `revert.sh [--dry-run]` | Restores the tracked files in `up/` to the pinned upstream state without touching the patches. | `scripts/revert.sh --dry-run` |

## Watch upstream

| Script | What it does and when to run it | Example |
|--------|--------------------------------|---------|
| `upstream.sh [--newest]` | Lists Proton Pass tags (`proton-pass@`) newer than the pin in `config/fork.conf` (read-only). Prints nothing and exits 0 when you are up to date; exits 1 if the tag list cannot be fetched. `drift.sh` uses it. | `scripts/upstream.sh --newest` |
| `drift.sh` | Used by the `upstream-drift` workflow. It retries the tag lookup (10 s, 30 s, 60 s) and fails on error, keeps one GitHub issue per new Proton release, throttles reminders to every 84 hours, closes resolved or superseded issues and writes the run summary. You only run it by hand as a dry run (`DRY_RUN=1` writes nothing to GitHub), which needs `gh` and `jq`. Design: [`../maintainer/systems/ci.md`](../maintainer/systems/ci.md#upstream-drift-watcher). | `DRY_RUN=1 scripts/drift.sh` |
| `drifttest.sh` | Offline tests for `drift.sh` with a stub `gh` and a stub tag lister. Exits 0 when every check passes. Run it after changing `drift.sh`. | `scripts/drifttest.sh` |

How a new upstream version is handled end to end: [`../maintainer/systems/upstream.md`](../maintainer/systems/upstream.md).

## Check the status file

| Script | What it does and when to run it | Example |
|--------|--------------------------------|---------|
| `forkstatus.sh` | Checks `fork-status.json` against the status schema and compares it with the previous file. A change that newly hides the vault for the latest published fork release fails unless `fork-status.ack` in the same change names `blockAtOrBelow`, `severity`, and a reason. Clearing a flag, editing a message, and a flag that does not newly lock that release pass. The `fork-status` workflow runs this check. | `scripts/forkstatus.sh --base HEAD^` |
| `forkstatustest.sh` | Offline checks for `forkstatus.sh`. Exits 0 when every check passes. | `scripts/forkstatustest.sh` |

## Check a sign-out

`revocation.sh` tells you whether a saved token is still accepted by Proton after you signed an account out. It calls `GET /core/v4/users` with the access token: HTTP 200 means still valid, any other answer means revoked or expired. It never prints or saves tokens.

**Inputs**, highest priority first (a higher source wins field by field):

1. Flags: `--uid`, `--access-token`, optionally `--refresh-token` and `--user-id`. UID and access token are required when you use flags.
2. A file: `--file <path>`, a plain `<path>`, or `-` for stdin, with one `KEY=VALUE`, `KEY: VALUE` or `KEY VALUE` per line (the block from the Accounts "Copy token" button works).
3. Environment: `PP_UID`, `PP_ACCESS_TOKEN`, `PP_REFRESH_TOKEN`, `PP_USER_ID`.
4. Pasted text on stdin, ended with Ctrl-D.

A file or the environment keeps tokens out of your shell history and `ps`; flags do not. `--refresh` also tests the refresh token, which rotates it on success.

**Exit codes:** `0` still valid, `1` rejected (revoked or expired), `2` usage error, `3` network error.

Full flag list: `scripts/revocation.sh [--refresh] [--uid <UID> | --uid=<UID>] [--access-token <token>] [--refresh-token <token>] [--user-id <UserID>] [--file <path> | <path> | -]`. Key names in a file are case-insensitive and accept aliases. Examples:

```bash
scripts/revocation.sh --uid "$PP_UID" --access-token "$PP_ACCESS_TOKEN"   # flags
scripts/revocation.sh --file token.txt                                    # file (or: scripts/revocation.sh token.txt)
PP_UID=... PP_ACCESS_TOKEN=... scripts/revocation.sh                      # environment
scripts/revocation.sh                                                     # paste on stdin, then Ctrl-D
```

What the check proves in the revocation design: [`../maintainer/systems/revocationqueue.md`](../maintainer/systems/revocationqueue.md).

## Reference

### Patcher CLI

`scripts/patcher.sh <command> [arguments]` is the canonical entry point.

| Command | Purpose |
| --- | --- |
| `list` | List tags with a catalog entry. Tags without one are unsupported. |
| `view [tag]` | Print the note stored with that version's patches. No tag uses the pin in `config/fork.conf`. A short version such as `1.46.0` is accepted when that catalog entry exists. The command does not clone, install, test, or build. |
| `verify [tag]` | Verify catalog hashes and the pinned upstream commit (default: the current `up/` tag). |
| `run <tag> [--force] [-s] [-t target]` | Full pipeline, then a snapshot in `versions/<tag>/<target>/`. `-s` or `--silent` prints only stages, a summary and errors. `-t` or `--target` selects `chrome` (default), `firefox` or `safari`; the catalog lists which targets a tag supports. |

### Compatibility gate and catalog

`config/fork.conf` declares only `PROTON_MAX_REF`. A tag is patchable only if `patches/catalog/<tag>.json` exists. The catalog upstream SHA is enforced after the clone, and the patched source tree is hash-checked before the build. `run` refuses a tag newer than `PROTON_MAX_REF` unless `PROTON_ALLOW_UNTESTED=1`. Add a catalog entry only after `patcher.sh run <tag>` is green. `patcher.sh view <tag>` prints the note stored beside that tag's patches and does not build.

`patches/catalog/<tag>.json` is the source of truth for support:

```json
{
  "tag": "proton-pass@1.46.0",
  "upstreamSha": "f3dd084bcdceaae3e6d6101a2bd08d7e9168fdf5",
  "manifestVersion": "1.46.0",
  "verifiedAt": "2026-12-23",
  "patches": [
    { "file": "00-install-registry.patch", "sha256": "..." }
  ],
  "files": ["..."],
  "sourceHashes": { "<patched file>": "<sha256>" },
  "targets": ["..."]
}
```

The catalog pins the upstream commit, every patch hash, the list of patched files with the hash of each patched source file, and the supported targets. A patch edit without a catalog update is rejected. Full patched source files are deliberately **not** stored: the small diffs are reviewable and survive upstream refactors through `git apply --3way`.

### Release artifacts

Tag-triggered builds use `.github/workflows/release.yml`. Each zip includes [`../packaging/INSTALL.md`](../packaging/INSTALL.md). The release body is built by `scripts/releasenotes.sh` from the pin `NOTES.md`, the matching `CHANGELOG.md` section, a downloads table, and `INSTALL.md`. The workflow opens a **draft prerelease** for the tag that triggered it; it does not auto-mark Latest. Preview: `scripts/releasenotes.sh <fork-tag>`. Details: [`../maintainer/systems/releases.md`](../maintainer/systems/releases.md) and [`../maintainer/agents/releases.md`](../maintainer/agents/releases.md).

| Script | What it does | Example |
|--------|--------------|---------|
| `releasenotes.sh` | Prints the GitHub Release body for a fork tag. `--check` validates NOTES and the footer without printing. | `scripts/releasenotes.sh fork-1.46.0` |

### Output and logs

`versions/<tag>/<target>/` contains the built extension flat, with `checksums.sha256` (`manifest.json`, `background.js`, `popup.js`, `assets/` and so on) plus `build-info.json` with the tag, target, upstream SHA, applied patches and build time. There is no nested `dist/` directory.

Every `run` writes its complete output to `logs/run-<timestamp>.log`. Normal mode mirrors it live; `-s` or `--silent` shows six stage lines, a summary (test counts, build time, manifest) and, on failure, the relevant error lines. `LOG_DIR` and `LOG_FILE` override the destination.

The summary parser strips ANSI colour codes before reading vitest counts and **fails the run** if it finds zero test files or zero passing tests, so a green-looking run with unparsed results is never reported as success.

pnpm's upstream `preinstall` check is disabled with `--config.verify-deps-before-run=false`, so the known missing `utilities/` script no longer produces a false failure. `PNPM_CONFIG_ALLOW_UNUSED_PATCHES=true` is set internally for every pnpm call.

### Shared files and helpers

| File | What it is |
|------|-----------|
| `env.sh` | Shared settings and tool discovery. Other scripts source it; you never run it. |
| `lib/common.sh` | Shared output helpers: the `[patcher]` prefix, colours and the `log`, `step`, `ok`, `warn` and `fail` helpers. |
| `lib/logging.sh` | Per-run logging into `logs/` and the summary parser. |

Output uses the shared `[patcher]` prefix with colours when attached to a terminal. Set `FORK_DIM=1` to dim pnpm and webpack output, `FORK_PREFIX` to rename the prefix and `NO_COLOR=1` to turn colours off; log files stay plain text.

### Release identity

`config/release.conf` sets `FORK_RELEASE_TAG`, the tag baked into the build. It is read from the file only; a `FORK_RELEASE_TAG` in the environment is ignored. `fork-dev` marks a development build: the Releases tab says so, and update and security notices are off. Any other value must be `fork-<upstream version>` or `fork-<upstream version>-rN`, and `smoke.sh` checks that a release tag is present in the built bundles.

`smoke.sh` sets `SOURCE_DATE_EPOCH` to the upstream commit time, so the build date baked by `06-reproducible-build.patch` is the same on every machine. `versions/<tag>/<target>/build-info.json` records `forkTag`, `forkCommit` and `forkDirty`.

### Environment overrides

| Variable | Default |
| --- | --- |
| `UP_DIR` | `<root>/up` |
| `NODE_BIN`, `PNPM_BIN`, `GIT_BIN` | resolved from `PATH` or a version manager; Node 26.15.0 or later in the 26 line is required |
| `CLONE_URL` | `https://github.com/ProtonMail/WebClients.git` |
| `PROTON_REF`, `PROTON_FORCE` | newest catalog tag, `0` |
| `PROTON_ALLOW_UNTESTED` | `0` |
| `CATALOG_DIR`, `PATCH_DIR`, `VERSIONS_DIR` | under the repo root |
| `FORK_ROOT`, `FORK_CONF` | repo root, `config/fork.conf` |
| `SKIP_TESTS`, `SKIP_BUILD` | `0` |
| `FORK_DIM`, `FORK_PREFIX`, `NO_COLOR` | `0`, `patcher`, unset |
| `LOG_DIR`, `LOG_FILE` | `logs/`, `logs/run-<timestamp>.log` |

## Related

- [`tree.md`](./tree.md): where everything lives.
- [`setup.md`](./setup.md): requirements and the one-command build.
- [`../maintainer/systems/build.md`](../maintainer/systems/build.md): reproducible builds and `build-info.json`.
- [`../maintainer/systems/upstream.md`](../maintainer/systems/upstream.md): the version bump workflow.
