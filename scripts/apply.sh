#!/usr/bin/env bash
# Apply our numbered patches to up/ with git apply --3way. Any failure aborts.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"

CHECK=0
for arg in "$@"; do
    case "$arg" in
        -h|--help)
            cat <<'EOF'
Usage: scripts/apply.sh [--check]

Apply numbered patches from patches/switcher/ to up/ with git apply --3way.
Patches named 00-* are install-time only and are skipped.

Options:
  --check      Only verify that every patch applies; don't modify files.
  -h, --help   Show this help.

Environment:
  UP_DIR, PATCH_DIR, PROTON_REF, FORK_CONF
EOF
            exit 0
            ;;
        --check) CHECK=1 ;;
        *) die "unknown argument: $arg (try --help)" ;;
    esac
done

[[ -d "$UP_DIR/.git" ]] || die "up/ is not a git checkout; run scripts/setup.sh first"
REF="$(head -1 "$UP_DIR/.fork-ref" 2>/dev/null || echo '')"
assert_supported_ref "$REF"

shopt -s nullglob
patches=("$PATCH_DIR"/[0-9][0-9]-*.patch)
(( ${#patches[@]} )) || die "no numbered patches found in $PATCH_DIR"

for patch in "${patches[@]}"; do
    name="$(basename "$patch")"
    # 00-* patches are install-time only (e.g. registry override), applied by install.sh
    [[ "$name" == 00-* ]] && continue
    if git -C "$UP_DIR" apply --reverse --check "$patch" >/dev/null 2>&1; then
        note "skip $name (already applied)"
        continue
    fi
    if ! git -C "$UP_DIR" apply --3way --check "$patch" >/dev/null 2>&1; then
        die "patch $name failed to apply cleanly to $REF - anchors drifted, inspect before continuing"
    fi
    if [[ $CHECK -eq 1 ]]; then
        note "ok $name (check only)"
        continue
    fi
    git -C "$UP_DIR" apply --3way "$patch"
    printf '%s\n' "$name" >> "$UP_DIR/.fork-applied"
    note "applied $name"
done
