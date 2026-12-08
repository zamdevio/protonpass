# Pending and planned

> **Skim:** Carried-over work items and the status of the four high-impact upgrades.

**Source:** relocated verbatim from the former root `PLAN.md` ("Pending / planned" and "Four high-impact upgrades") on 2026-12-08; nothing was reworded.

## Pending / planned (carried over, updated)

1. **Smoke tests (user).** Chrome two-account test: see the pending section. Firefox manual
   smoke test: `about:debugging#/runtime/this-firefox` -> "Load Temporary Add-on" ->
   `versions/proton-pass@1.45.0/firefox/manifest.json`.
2. **Release artifact (was P3).** Replaced by the Release process above; needs the green light.
3. **Release status file.** Built in r33; hardening is C-3, V-5, B-3.
4. **Upstream repo check.** Built in r33; collapses into the combined status request (B-3).
5. **Firefox signed .xpi + `updates.json`.** Needs Mozilla/AMO credentials; `update_url` goes in the
   packaging overlay. After Phase 4.
6. **Chrome CRX.** Skip: no auto-update outside the Web Store, and a pinned ID needs the private
   key matching Proton's `key`. A new key (D-1) makes a CRX possible later; still no auto-update.
7. **Token rotation verification.** Server behaviour; stays a documented residual risk. The
   unit test for a rotation during a switch is part of T-1.
8. **Session revocation verification.** The manual check used the Copy token button. After B-1 it
   uses a dev build. Do not mark verified until the user confirms.
   - Accounts tab has a "Copy token" button per account (copies `UID`, `UserID`,
     `AccessToken` / `RefreshToken` from the registry, or `ps` for the active one).
   - Helper script: `scripts/revocation.sh` - paste the block and it calls
     `GET /core/v4/users` with the access token, printing HTTP 200 (still valid) or 401
     (revoked). `--refresh` also tests the refresh token (rotates it on success).
   - User steps: copy the token, sign out that account (and "sign out all" for the other
     case), then try the token against the API. If it is rejected, the revocation area can be
     marked verified in `docs/threats.md`.
   - The workstream doc [`maintainer/phases/revocationstability.md`](./revocationstability.md)
     uses this script as the verification reference for pending-revocation accounts.
9. **Reproducible builds and attestations (A).** Covered by R-2, R-3, V-3.
10. **Audit guide (D) and drift bot (B).** Done.

## Four high-impact upgrades (from the review) - status

- **A. Reproducible CI builds and attestations:** planned (R-2, R-3, V-3).
- **B. Upstream drift bot:** done (`upstream.sh`, `upstream-drift.yml`).
- **C. Self-hosted signed updates:** Firefox after Phase 5; Chrome CRX skipped.
- **D. Five-minute audit guide:** done (`docs/auditguide.md`); update it when B-3 changes the egress statement.

---

**Related:**
- [`rollout.md`](./rollout.md)
- [`../systems/revocationqueue.md`](../systems/revocationqueue.md)
