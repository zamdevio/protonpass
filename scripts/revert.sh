#!/usr/bin/env bash
# Restore tracked files in up/ to the pinned upstream state.
# Our patches live in patches/switcher/latest/ (working set) and frozen
# per-ref dirs under patches/switcher/<tag>/; they are never touched here.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"

DRY=0
for arg in "$@"; do
    case "$arg" in
        -h|--help)
            cat <<'EOF'
Usage: scripts/revert.sh [--dry-run]

Restore tracked files in up/ to the pinned upstream state. Patches in
patches/switcher/<tag>/ and patches/switcher/latest/, plus untracked state (.fork-ref, node_modules) are untouched.

Options:
  --dry-run    Show what would be restored without changing anything.
  -h, --help   Show this help.

Environment:
  UP_DIR, FORK_CONF
EOF
            exit 0
            ;;
        --dry-run) DRY=1 ;;
        *) die "unknown argument: $arg (try --help)" ;;
    esac
done

[[ -d "$UP_DIR/.git" ]] || die "up/ is not a git checkout"

if [[ $DRY -eq 1 ]]; then
    git -C "$UP_DIR" status --short | head -20 || true
    note "dry run: no files changed"
    exit 0
fi

git -C "$UP_DIR" reset --hard HEAD >/dev/null
# Patch-created files can remain untracked after a reset. Remove those leftovers
# so the next apply starts from the pinned upstream tree.
"$GIT_BIN" -C "$UP_DIR" clean -fd -- applications packages >/dev/null
rm -f "$UP_DIR/.fork-applied"
note "tracked files restored; patches in $PATCH_DIR untouched"
git -C "$UP_DIR" status --short | head -20 || true
