#!/usr/bin/env bash
# Fail loudly before any build if a patch anchor has drifted upstream.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"

for arg in "$@"; do
    case "$arg" in
        -h|--help)
            cat <<'EOF'
Usage: scripts/seams.sh

Check every semantic anchor in patches/switcher/seams.list against up/.
Anchors are grep -E patterns plus a relative file path; line numbers are
never used as truth. Any missing file or anchor fails the script.

Options:
  -h, --help   Show this help.

Environment:
  UP_DIR, PATCH_DIR, FORK_CONF
EOF
            exit 0
            ;;
        *) die "unknown argument: $arg (try --help)" ;;
    esac
done

LIST="$PATCH_DIR/seams.list"
[[ -f "$LIST" ]] || die "missing $LIST"

failures=()
count=0
while IFS=$'\t' read -r path pattern; do
    [[ -z "$path" || "$path" == \#* ]] && continue
    [[ -n "$pattern" ]] || { failures+=("malformed entry: $path"); continue; }
    count=$((count + 1))
    target="$UP_DIR/$path"
    if [[ ! -f "$target" ]]; then
        failures+=("missing file: $path")
    elif ! grep -Eq "$pattern" "$target"; then
        failures+=("missing anchor in $path: $pattern")
    fi
done < "$LIST"

if (( ${#failures[@]} )); then
    printf 'ERROR: seam verification failed for %s:\n' "$(head -1 "$UP_DIR/.fork-ref" 2>/dev/null || echo 'up/')" >&2
    for f in "${failures[@]}"; do printf '  - %s\n' "$f" >&2; done
    printf 'Next: fix the anchor in patches/switcher/, then run scripts/seams.sh\n' >&2
    printf 'Or rebuild with scripts/patcher.sh run proton-pass@1.45.0 --force\n' >&2
    exit 1
fi

note "seams verified ($count anchors)"
