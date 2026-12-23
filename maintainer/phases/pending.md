# Pending and planned

> **Skim:** Carried-over work that is still open after the product pass.

## Open items

1. **Release artifacts.** Tag-triggered Chrome and Firefox zips with `INSTALL.md`, checksums, build info, and provenance on a draft release. See [`buildrelease.md`](./buildrelease.md) BP-5 and [`../systems/releases.md`](../systems/releases.md).
2. **Firefox signed `.xpi` + `updates.json`.** Needs Mozilla/AMO credentials and a packaging overlay. See [`firefox.md`](./firefox.md) FF-3 and FF-4.
3. **Chrome CRX.** Skipped: no useful auto-update outside the Web Store while keeping Proton's extension id.
4. **Offline status signing.** Sign `fork-status.json` before high or critical flags are authoritative. See [`status.md`](./status.md).
5. **Repository protection.** Protect `main` and `fork-*` tags, require signed commits, enable Dependabot security updates. User-side step (Q11).
6. **Upstream bump.** The 1.46.0 pin bump is ready. Owner confirmed Firefox and multi-account use. See [`1.46.0.md`](./1.46.0.md).

## Four high-impact upgrades

- **A. Reproducible CI builds and attestations:** local repro exists; release attestation lands with BP-5.
- **B. Upstream drift bot:** done.
- **C. Self-hosted signed updates:** Firefox after FF-3/FF-4; Chrome CRX skipped.
- **D. Five-minute audit guide:** done (`docs/auditguide.md`).
