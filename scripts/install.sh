#!/usr/bin/env bash
# Install dependencies for the pinned up/ checkout. Idempotent.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"

for arg in "$@"; do
    case "$arg" in
        -h|--help)
            cat <<'EOF'
Usage: scripts/install.sh

Install dependencies for the pinned up/ checkout. Idempotent.

What it does:
  1. Applies 00-install-registry.patch (@protontech -> public npm).
  2. Runs pnpm install with --frozen-lockfile --ignore-scripts --trust-lockfile
     and PNPM_CONFIG_ALLOW_UNUSED_PATCHES=true.
  3. Restores .npmrc so the working tree stays clean.

Options:
  -h, --help   Show this help.

Environment:
  UP_DIR, PATCH_DIR, PNPM_BIN, NODE_BIN, PROTON_REF, FORK_CONF
EOF
            exit 0
            ;;
        *) die "unknown argument: $arg (try --help)" ;;
    esac
done

[[ -d "$UP_DIR/.git" ]] || die "up/ is not a git checkout; run scripts/setup.sh first"
REF="$(head -1 "$UP_DIR/.fork-ref" 2>/dev/null || echo '')"
assert_supported_ref "$REF"

REGISTRY_PATCH="$PATCH_DIR/00-install-registry.patch"
[[ -f "$REGISTRY_PATCH" ]] || die "missing $REGISTRY_PATCH"

if git -C "$UP_DIR" apply --reverse --check "$REGISTRY_PATCH" >/dev/null 2>&1; then
    note "registry patch already applied"
else
    git -C "$UP_DIR" apply --3way "$REGISTRY_PATCH"
    note "applied registry patch (@protontech -> public npm)"
fi

note "installing with frozen lockfile (scripts skipped, lockfile policy skipped, unused patches allowed)"
pnpm_run i --frozen-lockfile --ignore-scripts --trust-lockfile

note "resolved integrity of rewritten @protontech packages"
node_run - "$UP_DIR/pnpm-lock.yaml" <<'NODE'
const fs = require('fs');
const file = process.argv[2];
const text = fs.readFileSync(file, 'utf8');
const lines = text.split('\n');
let current = '';
let count = 0;
for (const line of lines) {
    const pkg = line.match(/^\s{2}['"]?(@protontech\/[^:'"]+)/);
    if (pkg) current = pkg[1];
    const integrity = line.match(/integrity:\s*(\S+)/);
    if (current && integrity) {
        console.log(`[patcher] ${current} ${integrity[1]}`);
        count += 1;
        current = '';
    }
}
console.log(`[patcher] logged integrity for ${count} @protontech lockfile entries`);
NODE

git -C "$UP_DIR" checkout HEAD -- .npmrc
note "install complete; .npmrc restored to upstream"
