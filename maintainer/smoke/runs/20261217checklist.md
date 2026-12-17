# Checklist run, 2026-12-17

Automated checklist pass against `proton-pass@1.45.0` at `dff435a6bfd387b7b70b5303427751a4dc291b74`. The working tree is dirty. The baked tag stayed `fork-1.45.0-r37`. Nothing was committed, tagged, or released. The README construction banner stayed.

## Commands

- `scripts/patcher.sh list` printed only `proton-pass@1.45.0 [supported]`.
- `scripts/patcher.sh view proton-pass@1.45.0` printed the stored note and did not build.
- `scripts/patcher.sh verify proton-pass@1.45.0` verified 14 patches.
- Every script `--help` exited 0. `scripts/patcher.sh` with no command printed the same help and exited 0.
- `scripts/revocation.sh --bogus` exited 2.
- `scripts/setup.sh --list` marked `1.45.0` supported, `1.46.0` newer and unsupported, and older tags untested.
- `scripts/upstream.sh --newest` printed `proton-pass@1.46.0` and exited 0.
- `scripts/drifttest.sh` passed 55 checks.
- `bash -n` passed for `scripts/*.sh` and `scripts/lib/*.sh`. `shellcheck` is not installed here.
- `scripts/setup.sh proton-pass@1.45.0 --force -y` recloned the pin. `git -C up rev-parse HEAD` equalled the catalog SHA.
- `scripts/apply.sh --check` on that fresh tree applied every patch with no conflict. Several hunks fell back to direct application because the shallow clone has no blob for a 3-way merge.
- `scripts/seams.sh` verified 107 anchors.
- `scripts/revert.sh --dry-run` changed no files.
- After `install.sh`, `git -C up diff -- .npmrc` was empty.

## Builds

- `scripts/patcher.sh run proton-pass@1.45.0 --force --silent -t chrome`: 16 test files, 341 tests passed. Log `logs/run-20261217-231932.log`. `build-info.json` builtAt `2026-12-17T15:34:17.852Z`, fork tag `fork-1.45.0-r37`, `forkDirty` true.
- `scripts/patcher.sh run proton-pass@1.45.0 --silent -t firefox`: 16 test files, 341 tests passed. Log `logs/run-20261217-233437.log`.
- `scripts/smoke.sh` on its own, Chrome, with `FORK_DOUBLE_BUILD=1`: smoke passed and the two builds wrote the same dist checksums.
- A second Chrome `patcher.sh run` wrote the same `versions/proton-pass@1.45.0/chrome/checksums.sha256` as the first Chrome run. SHA-256 of that file: `17d2ecbdb63bed9f433a67dccd9674fdeb075e2fa6e915163101768a1ecd53e5`.
- The final Chrome snapshot is `versions/proton-pass@1.45.0/chrome/`. Log `logs/run-20261217-234337.log`.

## Manifests

The built Chrome and Firefox manifests are MV3, version 1.45.0. Chrome permissions are `activeTab`, `alarms`, `offscreen`, `scripting`, `storage`, `unlimitedStorage`, `webNavigation`, and `webRequest`. Firefox adds `webRequestBlocking` and has no `externally_connectable`. Host permissions are `https://*/*` and `http://*/*`. CSP is `script-src 'self' 'wasm-unsafe-eval'; object-src 'self'`.

Webpack rewrites Chrome `externally_connectable` and Firefox content-script matches to the production Proton hosts. The patched built manifests match the unpatched upstream production builds for permissions, host permissions, CSP, `externally_connectable`, content scripts, web accessible resources, and the background entry. Firefox manifests matched in full.

No patch path is a manifest file. Lock-adapter mentions are package export lines and type imports. No patch edits `sessionBlobCryptoHelper`, `digestSession`, or a lock adapter file.

## Docs and names

Stale claims were corrected for the update-check default, the stable tag gate, Sign out all, the 7-day failed row, lock ownership, checksum reproducibility, and the patch tables. The markdown link check covered 70 files and 657 relative links, with 0 broken. No other password-manager product name appeared. `docs/fork-status.md` keeps its hyphen because it documents `fork-status.json`. `maintainer/temp/release-r35/` keeps hyphens because those files are local release artifacts.

## Still open

The loaded Chrome two-account walkthrough, the Firefox temporary add-on, and the offline sign-out check stay with the user. The banner stays until the release commit.
