# Work queue

> **Skim:** Current order after the product pass and the finished manual checks.

**Status:** product work for the current pin is in the tree. Manual browser checks are done. Docs fold, draft `release.yml`, and packaging are in. Next: explicit release request (set `release.conf`, CHANGELOG, tag, promote draft).
**Related:** [`../focus.md`](../focus.md) · [`checklist.md`](./checklist.md) · [`../shipped/productpass.md`](../shipped/productpass.md)

## Order

1. Fold finished phase docs into [`../shipped/`](../shipped/README.md) and trim the open ones so priority docs stay fresh. **Done for this pass.**
2. Add the tag-triggered release workflow: Chrome and Firefox zips with `INSTALL.md`, checksums, build info, and provenance on a draft release that needs approval. **Done for this pass** (`.github/workflows/release.yml`, `packaging/INSTALL.md`).
3. Commit the local work when asked. Push only when asked.
4. Release commit when asked: set `FORK_RELEASE_TAG` in `config/release.conf`, refresh `CHANGELOG.md`, finish the one-time checklist ([`checklist.md`](./checklist.md)).
5. Cut the release tag only after the checklist and an explicit release request. Stable tags are `fork-<upstream>`; development tags are `fork-<upstream>-rN`.
6. Owner promotes the draft release after checking the artifacts.

## Still later

- Distribution decisions ([`distribution.md`](./distribution.md)): zip releases keep Proton’s id; signed Firefox / stores wait on that constraint.
- Signed Firefox distribution and update channel ([`firefox.md`](./firefox.md)).
- Offline signing key for `fork-status.json`. Until that key exists, an unsigned file does not raise high or critical severity.
- Protecting `main` and `fork-*` tags, and enabling Dependabot security updates, stays a user-side repository step.
- Upstream bump to 1.46.0 is ready ([`1.46.0.md`](./1.46.0.md)). Owner confirmed Firefox and multi-account use. The release pipeline is in progress.
