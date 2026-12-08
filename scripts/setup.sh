#!/usr/bin/env bash
# Shallow-clone Proton WebClients into up/ at a release tag (or HEAD).
#   scripts/setup.sh --list              # list available proton-pass tags
#   scripts/setup.sh                     # auto-pick newest tag within supported range
#   scripts/setup.sh proton-pass@1.45.0  # explicit tag
#   PROTON_REF=HEAD scripts/setup.sh     # main HEAD (not recommended)
#   PROTON_FORCE=1 scripts/setup.sh ...  # replace an existing up/

set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"

LIST=0
FORCE="${PROTON_FORCE:-0}"
YES="${PROTON_YES:-0}"
REF="${PROTON_REF:-}"
EXPLICIT=0

while [[ $# -gt 0 ]]; do
    case "$1" in
        --list) LIST=1; shift ;;
        --force) FORCE=1; shift ;;
        -y|--yes) YES=1; shift ;;
        --ref) shift; REF="${1:-}"; EXPLICIT=1; shift ;;
        -h|--help)
            cat <<'EOF'
Usage: scripts/setup.sh [ref] [--list] [--force] [-y|--yes]

Shallow-clone Proton WebClients into up/ at a proton-pass release tag.

Arguments:
  ref          Tag (proton-pass@1.45.0), commit SHA, or HEAD. Default: newest
               supported tag with a catalog entry.

Options:
  --list       List remote release tags with supported / unsupported markers.
  --force      Replace an existing up/ checkout.
  -y, --yes    Answer yes to the stale-checkout prompt and replace up/.
  -h, --help   Show this help.

Environment:
  PROTON_REF, PROTON_FORCE, UP_DIR, CLONE_URL, GIT_BIN, NODE_BIN, PNPM_BIN

Examples:
  scripts/setup.sh --list
  scripts/setup.sh
  scripts/setup.sh proton-pass@1.45.0
  PROTON_FORCE=1 scripts/setup.sh HEAD
EOF
            exit 0
            ;;
        *)
            if [[ $EXPLICIT -eq 0 && -z "$REF" && "$1" != -* ]]; then
                REF="$1"; EXPLICIT=1; shift
            else
                die "unknown argument: $1"
            fi
            ;;
    esac
done

list_tags() {
    "$GIT_BIN" ls-remote --tags "$CLONE_URL" 'refs/tags/proton-pass@*' \
        | awk '{print $2}' \
        | sed 's#^refs/tags/##' \
        | grep -v '\^{}' \
        | sort -V -r
}

if [[ $LIST -eq 1 ]]; then
    while IFS= read -r tag; do
        [[ -n "$tag" ]] || continue
        if version_gt "$tag" "$PROTON_MAX_REF"; then
            printf '%s  [NEWER - unsupported]\n' "$tag"
        elif is_supported_ref "$tag"; then
            printf '%s  [supported]\n' "$tag"
        else
            printf '%s  [older - untested]\n' "$tag"
        fi
    done < <(list_tags)
    exit 0
fi

if [[ -z "$REF" ]]; then
    LATEST="$(list_tags | head -1)"
    [[ -n "$LATEST" ]] || die "could not list proton-pass tags from $CLONE_URL"
    if version_gt "$LATEST" "$PROTON_MAX_REF"; then
        die "newest tag $LATEST is newer than the validated $PROTON_MAX_REF; pin PROTON_REF explicitly or bump config/fork.conf"
    fi
    REF="$LATEST"
    note "auto-picked latest supported tag: $REF"
fi

assert_supported_ref "$REF"

if [[ -d "$UP_DIR/.git" && "$FORCE" != 1 ]]; then
    CURRENT="$(git -C "$UP_DIR" describe --tags --exact-match 2>/dev/null || git -C "$UP_DIR" rev-parse --short HEAD)"
    if [[ "$CURRENT" == "$REF" ]]; then
        note "up/ already at $REF (set PROTON_FORCE=1 to rebuild)"
        exit 0
    fi
    if [[ "$YES" == 1 ]]; then
        note "up/ is at $CURRENT, requested $REF; -y/--yes selected, replacing up/"
        FORCE=1
    elif [[ -t 0 ]]; then
        printf '%s[patcher]%s up/ is at %s, requested %s. Replace up/ with a fresh clone? [y/N] ' "$C_YELLOW" "$C_RESET" "$CURRENT" "$REF" >&2
        read -r answer
        case "$answer" in
            y|Y|yes|YES) FORCE=1 ;;
            *) die "up/ left untouched. Re-run with --force or -y/--yes, or move it aside." ;;
        esac
    else
        die "up/ is at $CURRENT, requested $REF. Re-run with --force or -y/--yes (non-interactive)."
    fi
fi

[[ "$FORCE" == 1 && -d "$UP_DIR" ]] && rm -rf "$UP_DIR"

note "cloning $REF into $UP_DIR (shallow, blobless)"
if [[ "$REF" == "HEAD" ]]; then
    "$GIT_BIN" clone --depth=1 --filter=blob:none --sparse "$CLONE_URL" "$UP_DIR"
elif [[ "$REF" == proton-pass@* ]]; then
    "$GIT_BIN" clone --depth=1 --filter=blob:none --sparse --branch "$REF" "$CLONE_URL" "$UP_DIR"
else
    "$GIT_BIN" clone --depth=1 --filter=blob:none --sparse "$CLONE_URL" "$UP_DIR"
    "$GIT_BIN" -C "$UP_DIR" fetch --depth=1 origin "$REF"
    "$GIT_BIN" -C "$UP_DIR" checkout --detach "$REF"
fi

"$GIT_BIN" -C "$UP_DIR" sparse-checkout set applications/pass-extension packages patches ci tests utilities
printf '%s\n' "$REF" > "$UP_DIR/.fork-ref"
printf '%s\n' "$("$GIT_BIN" -C "$UP_DIR" rev-parse HEAD)" >> "$UP_DIR/.fork-ref"

note "checked out $REF at $("$GIT_BIN" -C "$UP_DIR" rev-parse --short HEAD)"
