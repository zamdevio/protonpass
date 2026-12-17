# Security policy

This is an unofficial fork of Proton Pass. Report vulnerabilities in **this fork** here, not to Proton AG.

## Reporting

Open a private security advisory on this repository, or email `me@zamdev.io` with:

- affected tag or commit,
- a description of the issue and a concrete scenario,
- steps to reproduce if possible.

Please do not open a public issue for an unpatched vulnerability. You should receive an acknowledgement within seven days. A fix is published as `fork-<upstream>` or, while that upstream version is still in development, as `fork-<upstream>-rN`. The newest published release is the supported one.

## Scope

In scope:
- our patches in `patches/switcher/`,
- the scripts and CI workflow that build and verify a release,
- account storage, switching, sign-out and token refresh introduced by this fork.

Out of scope:
- upstream Proton Pass defects — report those to Proton,
- Proton web services and account infrastructure,
- issues that require full compromise of the browser profile or the extension's own context.

## Verification

Every release is built by `scripts/patcher.sh` from a pinned upstream commit. The catalog pins the upstream SHA and patch hashes; the patched source tree is hash-checked before the build. `build-info.json` records the measured commit and `checksums.sha256` lists every artifact. The CI workflow reproduces the build from a clean checkout.

The security guarantee and its limits are documented in [docs/security.md](./docs/security.md).
