# Install this build

Unofficial Proton Pass multi-account fork. Not affiliated with Proton AG. Review the patches and [NOTICE](https://github.com/zamdevio/protonpass/blob/main/NOTICE.md) before using accounts that matter.

This zip is a convenience build. The trusted path is still `scripts/patcher.sh run` from the repository.

## Before you start

- Uninstall or disable the official Proton Pass extension from the Chrome Web Store / Firefox Add-ons. This build uses the same extension id as Proton's extension, so both cannot run together. That id is required for Proton's account-page "add account" / fork handoff to work.
- Prefer checking `checksums.sha256` next to this zip against the files you unpack.

## Chrome (or Chromium, Edge, Brave)

1. Unzip this archive to a folder you will keep.
2. Open `chrome://extensions` (or the equivalent page in your Chromium browser).
3. Turn on **Developer mode**.
4. Click **Load unpacked** and select the unzipped folder (the folder that contains `manifest.json`).
5. Pin the extension if you want quick access to the popup.

## Firefox

1. Unzip this archive to a folder you will keep.
2. Open `about:debugging#/runtime/this-firefox`.
3. Click **Load Temporary Add-on…**.
4. Select `manifest.json` inside the unzipped folder.

Firefox temporary add-ons are removed when the browser restarts. A lasting signed Firefox package is not part of this zip yet.

## After install

- Open Settings → Releases to see the baked release tag and to check for update or security notices.
- Ordinary update notices only point at a newer GitHub release. They never download or install anything for you.
- Development builds (`fork-dev`) do not apply update or security notices.

## Problems

- Extension id conflict with the store copy: remove the store extension and reload this one.
- Need to rebuild from source: see the repository [README](https://github.com/zamdevio/protonpass/blob/main/README.md) and [docs/setup.md](https://github.com/zamdevio/protonpass/blob/main/docs/setup.md).
