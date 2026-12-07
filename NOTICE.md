# Notice

**Proton Pass · multi-account fork** is an independent, unofficial modification of the
Proton Pass browser extension source published by Proton AG in
[`ProtonMail/WebClients`](https://github.com/ProtonMail/WebClients).

- **Not affiliated with, endorsed by, or supported by Proton AG.** "Proton" and "Proton Pass"
  are trademarks of Proton AG and are used here only to describe what this code modifies.
- **License.** The upstream source is licensed under the GNU General Public License v3.0
  (see [`LICENSE`](./LICENSE)). This fork is distributed under the same license. Every change
  is published as a patch under `patches/switcher/`, and the license text is included unchanged.
- **No upstream source is redistributed here.** `up/` and `versions/` are generated locally from
  the pinned upstream tag and are excluded by `.gitignore`. Anyone who runs the scripts fetches
  the source from upstream and applies our patches to it.
- **Personal use.** Build artifacts are for your own browser. Publishing a packaged build to a
  store needs your own signing keys and a name that doesn't imply it is Proton's product.
- **Logo.** `assets/` contains the Proton Pass logo from upstream, used only in documentation to
  identify the software this fork modifies.
- **Security.** This fork changes how account sessions are stored and switched. Review the patches
  before relying on them with accounts that matter. Report problems with this fork here, not to Proton.

Full background on why the repository exists: [`docs/dual-instance.md`](./docs/dual-instance.md).

The security guarantee, evidence and residual risks are in [`docs/security.md`](./docs/security.md). Vulnerabilities can be reported as described in [`SECURITY.md`](./SECURITY.md).
