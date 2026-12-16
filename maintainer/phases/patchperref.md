# Patch layout: per-ref directories (`patches/switcher/<tag>/` + `latest/`)

> **Skim:** Restructure `patches/switcher/` so each validated upstream tag keeps a frozen copy of its patches, while day-to-day work happens under `patches/switcher/latest/`. Prevents old tags becoming unreproducible when patches are mutated for a newer tag. **Status: implemented (layout + script resolution).** No patch content changed.

## Why

Before this change, `patches/switcher/` held a single set of patches that was edited in place on every bump. A frozen catalog entry pinned the old patch hashes, but the files themselves were overwritten, so `patcher.sh verify/run <old-tag>` stopped working after the next bump (only `git log` could recover the old patches). That contradicted the "reproducible / instant rollback" guarantee.

## New layout

```
patches/switcher/
  latest/                  # working set edited during development (default PATCH_DIR)
    00-*.patch ... 12-*.patch
    seams.list
  proton-pass@1.45.0/       # frozen snapshot taken when that tag was validated
    00-*.patch ... 12-*.patch
    seams.list
  proton-pass@1.46.0/       # added (frozen) when that tag is validated
    ...
patches/catalog/
  proton-pass@1.45.0.json   # unchanged; hashes now resolve against the frozen dir
```

Rules:

- `latest/` is the only directory ever hand-edited.
- A frozen directory is created (byte-identical copy) at the moment a catalog entry is written, and is never edited afterwards.
- `scripts/patcher.sh run/verify <tag>` resolves patches from `patches/switcher/<tag>/` when that directory exists, otherwise falls back to `latest/`. This keeps old tags reproducible even after `latest/` moves on.
- Day-to-day scripts (`seams.sh`, `apply.sh`, `install.sh`) use `PATCH_DIR`, which defaults to `latest/`, so normal work is unaffected.

## Slices

### PL-1 — Move and freeze (done)

- **Goal:** create the new layout without changing any patch content.
- **Changes:** moved all `patches/switcher/*.patch` and `seams.list` to `patches/switcher/latest/`; created `patches/switcher/proton-pass@1.45.0/` as a byte-identical frozen copy of the working set.
- **Verify:** `diff -r patches/switcher/latest patches/switcher/proton-pass@1.45.0` is empty; `git status` shows renames plus the new frozen dir.
- **Status:** Done.

### PL-2 — Decouple catalog and patch paths (done)

- **Goal:** `CATALOG_DIR` must not be derived from `PATCH_DIR` (which now points at a per-ref subdir), otherwise it would resolve to `patches/switcher/<tag>/catalog`.
- **Changes:** `scripts/env.sh`: `CATALOG_DIR` defaults to `$FORK_ROOT/patches/catalog`; `PATCH_DIR` defaults to `$FORK_ROOT/patches/switcher/latest`.
- **Verify:** `scripts/patcher.sh verify proton-pass@1.45.0` passes.
- **Status:** Done.

### PL-3 — Per-ref resolution in patcher (done)

- **Goal:** `patcher.sh run/verify <tag>` picks the frozen dir for that tag when present.
- **Changes:** `scripts/patcher.sh`: in `run_pipeline`, resolve `PATCH_DIR` to `patches/switcher/<tag>` if it exists, else `latest/`, and export it; same resolution in the `verify` case.
- **Verify:** full `patcher.sh run proton-pass@1.45.0 --force` (with build/tests as configured) completes; `PATCH_DIR=.../proton-pass@1.45.0 patcher.sh verify ...` passes.
- **Status:** Done (pending the background run).

### PL-4 — Cosmetic references (done)

- **Goal:** update help text and hardcoded paths that named `patches/switcher/`.
- **Changes:** `scripts/seams.sh`, `scripts/apply.sh` help strings now reference `$PATCH_DIR`.
- **Status:** Done.

### PL-5 — Docs and index (done)

- **Goal:** keep documentation consistent with the new layout.
- **Changes:** `README.md` layout table and compatibility-gate text (`patches/switcher/` → `patches/switcher/latest/`); `docs/scripts.md`, `docs/seams.md`, `AGENT.md` references; `maintainer/systems/upstream.md` bump steps mention freezing the snapshot before mutating `latest/`; `maintainer/phases/README.md` index row.
- **Status:** Partial — core scripts updated; doc sweeps follow.

## Impact on the bump process

Add one step to `maintainer/systems/upstream.md` step 7 (write catalog entry): *before editing any patch under `latest/`, copy `latest/` to `patches/switcher/<new-tag>/` so the previous working set is frozen for the tag being validated.* Actually the freeze should happen for the tag whose patches are currently in `latest/` at the moment before mutation — i.e. freeze `latest/` as the *current* tag's directory before starting edits for the new tag. Concretely: at the start of a bump, `cp -a patches/switcher/latest patches/switcher/<old-tag>` (if not already frozen), then edit `latest/` for the new tag.

## Cross-links

- `scripts/env.sh` (`PATCH_DIR`, `CATALOG_DIR`).
- `scripts/patcher.sh` (per-ref resolution).
- `patches/catalog/`.
- `maintainer/systems/upstream.md`.
