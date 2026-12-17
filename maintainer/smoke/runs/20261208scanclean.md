# Scan results (2026-12-08)

> **Skim:** What the automated scan found clean on 2026-12-08.

**Source:** relocated verbatim from the former root `PLAN.md` ("Verified clean (scan 2026-12-08)") on 2026-12-08; nothing was reworded.

## Verified clean (scan 2026-12-08)

- gitleaks (47 commits) and trufflehog: no secrets. 24 gitleaks hits are sha256 values in
  the catalog JSON (false positives).
- shellcheck/`bash -n`: no defects beyond S-2.
- semgrep (javascript, typescript, secrets, github-actions, security-audit, react)
  on fork-touched files: no code findings.
- Built manifest (Chrome and Firefox) is identical to upstream: no permission, host,
  CSP or `externally_connectable` change.
- web-ext lint (Firefox): 0 errors; 51 warnings, all upstream vendor code.
- Dependencies: the fork adds none. 26 upstream packages carry advisories (S-4).

---

**Related:**
- [`../../shipped/issuemap.md`](../../shipped/issuemap.md)
- [`../README.md`](../README.md)
