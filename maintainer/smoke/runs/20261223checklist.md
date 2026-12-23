# Checklist run, 2026-12-23

Automated checklist pass against `proton-pass@1.46.0` at `f3dd084bcdceaae3e6d6101a2bd08d7e9168fdf5`. The working tree is dirty. The baked tag stayed `fork-dev`. Nothing was committed, tagged, or released.

## Commands

- `scripts/patcher.sh list` printed `proton-pass@1.46.0 [supported]` and `proton-pass@1.45.0 [supported]`.
- `scripts/patcher.sh view proton-pass@1.46.0` printed the stored note and did not build.
- `scripts/patcher.sh verify proton-pass@1.46.0` verified 14 patches.
- `verify_source proton-pass@1.46.0` matched the catalog source hashes.
- `scripts/setup.sh --list` marked `1.46.0` and `1.45.0` supported, and older tags untested.
- `scripts/upstream.sh --newest` printed nothing and exited 0.
- `scripts/drifttest.sh` passed 55 checks.
- `bash -n` passed for `scripts/*.sh` and `scripts/lib/*.sh`. `shellcheck` is not installed here.
- `scripts/seams.sh` verified 107 anchors.
- `diff -rq patches/switcher/latest patches/switcher/proton-pass@1.46.0` was empty.
- `diff -rq patches/switcher/proton-pass@1.45.0 patches/switcher/latest` showed the 1.46.0 drift fixes in patches `01`, `02`, `03`, `04`, `07`, and `NOTES.md`.

## Builds

- `scripts/patcher.sh run proton-pass@1.46.0 --force --silent -t chrome`: 17 test files, 347 tests passed. Log `logs/run-20261223-143316.log`. Node `v26.15.0`, fork tag `fork-dev`, `forkDirty` true.
- `scripts/patcher.sh run proton-pass@1.46.0 --silent -t firefox`: 17 test files, 347 tests passed. Log `logs/run-20261223-143600.log`.
- Two later Chrome `patcher.sh run` calls wrote the same `versions/proton-pass@1.46.0/chrome/checksums.sha256`. SHA-256 of that file: `1c3ec810d3a1e180ec20bc7001d7573ab1b7625141ecc7a4a780d6da3a42f8a0`. Logs `logs/run-20261223-144041.log` and `logs/run-20261223-144221.log`.
- The final Chrome snapshot is `versions/proton-pass@1.46.0/chrome/`. The Firefox snapshot is `versions/proton-pass@1.46.0/firefox/`. Firefox `checksums.sha256` SHA-256: `95d0536fe732e47ef7fe7c533b53d73c61c0b5d1a94de9a5dd4ca1e7ddc2a419`.

## Manifests

The built Chrome and Firefox manifests are MV3, version 1.46.0. Chrome permissions are `activeTab`, `alarms`, `offscreen`, `scripting`, `storage`, `unlimitedStorage`, `webNavigation`, and `webRequest`. Firefox adds `webRequestBlocking` and has no `externally_connectable`. Host permissions are `https://*/*` and `http://*/*`. CSP is `script-src 'self' 'wasm-unsafe-eval'; object-src 'self'`.

Chrome vs the 1.45.0 snapshot: version `1.45.0` → `1.46.0`, and `options_ui.open_in_tab` is now `true`. Firefox vs 1.45.0: version only. Settings opening as a tab matches patch 13's larger-window layout. No patch path is a manifest file.

## Whole-set evidence

- Encryption helpers are unused by any patch. `sessionBlobCryptoHelper` and `digestSession` stay in upstream `session.ts`. Registry writes still copy the persisted session object. `wasmReported` is a new `SessionStoreData` field and is not edited by a patch.
- Lock adapters are imported as types only. Resume still passes `forceLock` true. The leftover-alarm guard in patch 08 still requires a defined last-extend and a TTL that has not elapsed; `authStore.isLockExpired()` was left unused on purpose.
- Fork messages stay in `FORK_SWITCHER_MESSAGES` and in `strictOriginCheck`. `channel.fork.spec.ts` still rejects content-script and web-page origins. `AUTH_LITE_FORK` remains registered and origin-checked.
- Add account still calls `requestFork` with the extension SSO options. Pass Lite stays on upstream's `AUTH_LITE_FORK` / `getLiteForkSelector` path and is not wired into the switcher.
- `AUTH_LITE_FORK` survived the 07 registration block. `createRustWorkerProxy`, `captureTotpFromPage`, and `nativeAutofill` survived the 04 context.
- Install used Node 26.15.0 and pnpm 12.25.1. The catalog pins upstream SHA `f3dd084bcdceaae3e6d6101a2bd08d7e9168fdf5`.

## Still open

Later rebuilds with `FORK_RELEASE_TAG=fork-1.46.0` and Node 26.15.0: Chrome log `logs/run-20261223-155216.log`, Firefox log `logs/run-20261223-155353.log`. Both snapshots bake `fork-1.46.0`. The owner loaded the Chrome/Edge and Firefox builds. Multi-account switching works, including resume of an already signed-in account. Issue #1 closes after this pin bump is on `main`.
