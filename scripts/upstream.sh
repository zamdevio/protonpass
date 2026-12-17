#!/usr/bin/env bash
# Prints upstream `proton-pass@` tags newer than PROTON_MAX_REF, oldest first.
# Reads tags from the configured clone URL; no checkout is modified.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"

usage() {
    cat <<'EOF'
Usage: scripts/upstream.sh [--newest]

Lists upstream `proton-pass@<version>` tags newer than PROTON_MAX_REF.
An empty list means the fork is up to date. A failed tag lookup exits non-zero.

Options:
  --newest     Print only the newest tag.
  -h, --help   Show this help.

Environment:
  CLONE_URL, PROTON_MAX_REF, GIT_BIN
EOF
}

NEWEST=0
for arg in "$@"; do
    case "$arg" in
        --newest) NEWEST=1 ;;
        -h|--help) usage; exit 0 ;;
        *) die "unknown argument: $arg (try --help)" ;;
    esac
done

if ! refs="$("$GIT_BIN" ls-remote --tags --refs "$CLONE_URL" 'refs/tags/proton-pass@*')"; then
    die "could not list tags from $CLONE_URL"
fi
mapfile -t versions < <(
    printf '%s\n' "$refs" |
        sed 's#.*refs/tags/proton-pass@##' |
        grep -E '^[0-9]+\.[0-9]+\.[0-9]+$' |
        sort -u -V
)

newer=()
for version in "${versions[@]}"; do
    ref="proton-pass@$version"
    if version_gt "$ref" "$PROTON_MAX_REF"; then newer+=("$ref"); fi
done

if (( ${#newer[@]} == 0 )); then exit 0; fi
if [[ $NEWEST -eq 1 ]]; then
    printf '%s\n' "${newer[-1]}"
else
    printf '%s\n' "${newer[@]}"
fi
