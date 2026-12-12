#!/usr/bin/env bash
# Assemble the status files that belong with a tagged release artifact.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"

DRY=0
TARGET="${BUILD_TARGET:-chrome}"
for arg in "$@"; do
    case "$arg" in
        -h|--help)
            cat <<'EOF'
Usage: scripts/releaseartifacts.sh [--dry-run] [-t target]

Copy the built extension snapshot together with fork-status.json.
When fork-status.json.sig exists, include that signature too.

Options:
  --dry-run    Write the artifact set under a temporary directory and list it.
  -t, --target Build target whose snapshot is packaged (default chrome).
  -h, --help   Show this help.
EOF
            exit 0
            ;;
        --dry-run) DRY=1 ;;
        -t|--target) TARGET_NEXT=1 ;;
        chrome|firefox)
            if [[ "${TARGET_NEXT:-0}" == 1 ]]; then TARGET="$arg"; TARGET_NEXT=0
            else die "unknown argument: $arg (try --help)"; fi ;;
        *) die "unknown argument: $arg (try --help)" ;;
    esac
done

SNAPSHOT="$VERSIONS_DIR/proton-pass@1.45.0/$TARGET"
[[ -d "$SNAPSHOT" ]] || die "no snapshot at $SNAPSHOT; run scripts/patcher.sh first"

if [[ $DRY -eq 1 ]]; then
    OUT="$(mktemp -d "${TMPDIR:-/tmp}/fork-release-artifacts.XXXXXX")"
else
    OUT="$VERSIONS_DIR/proton-pass@1.45.0/${TARGET}-release"
    rm -rf "$OUT"
    mkdir -p "$OUT"
fi

cp -a "$SNAPSHOT/." "$OUT/"
node_run - "$FORK_ROOT/fork-status.json" "$OUT/fork-status.json" "$FORK_RELEASE_TAG" <<'NODE'
const fs = require('fs');
const [source, dest, releaseTag] = process.argv.slice(2);
const status = JSON.parse(fs.readFileSync(source, 'utf8'));
status.releaseTag = releaseTag;
fs.writeFileSync(dest, JSON.stringify(status, null, 2) + '\n');
NODE

if [[ -f "$FORK_ROOT/fork-status.json.sig" ]]; then
    cp "$FORK_ROOT/fork-status.json.sig" "$OUT/fork-status.json.sig"
fi

[[ -f "$OUT/fork-status.json" ]] || die "artifact set is missing fork-status.json"
note "release artifacts written to $OUT"
if [[ $DRY -eq 1 ]]; then
    find "$OUT" -maxdepth 1 -type f -printf '%f\n' | sort
fi
