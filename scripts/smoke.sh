#!/usr/bin/env bash
# verify seams -> unit tests -> production build -> dist manifest assertions
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"

for arg in "$@"; do
    case "$arg" in
        -h|--help)
            cat <<'EOF'
Usage: scripts/smoke.sh [--skip-tests] [--skip-build]

Verify seams, run the vitest subsets, build the production extension, and
assert the dist manifest (name, version, key, background service worker).

Options:
  --skip-tests   Skip both vitest subsets.
  --skip-build   Skip webpack build and manifest assertions.
  -h, --help     Show this help.

Environment:
  SKIP_TESTS, SKIP_BUILD, UP_DIR, PATCH_DIR, PROTON_REF, PNPM_BIN, NODE_BIN
EOF
            exit 0
            ;;
        --skip-tests) SKIP_TESTS=1 ;;
        --skip-build) SKIP_BUILD=1 ;;
        *) die "unknown argument: $arg (try --help)" ;;
    esac
done

[[ -d "$UP_DIR/.git" ]] || die "up/ is not a git checkout; run scripts/setup.sh first"
REF="$(head -1 "$UP_DIR/.fork-ref" 2>/dev/null || echo '')"
EXPECTED_VERSION="${REF#proton-pass@}"
[[ "$REF" == HEAD || "$EXPECTED_VERSION" =~ ^[0-9] ]] || EXPECTED_VERSION=1.45.0

"$FORK_ROOT/scripts/verify-seams.sh"

if [[ "${SKIP_TESTS:-0}" != 1 ]]; then
    note "vitest: @proton/pass auth subset"
    pnpm_run --filter @proton/pass exec vitest run lib/auth/fork lib/auth/service lib/auth/session lib/auth/multiSessions
    note "vitest: extension worker auth subset"
    pnpm_run --filter proton-pass-extension exec vitest run src/app/worker/services/auth
fi

if [[ "${SKIP_BUILD:-0}" != 1 ]]; then
    note "building production extension"
    pnpm_run --filter proton-pass-extension run build:extension
    MANIFEST="$UP_DIR/applications/pass-extension/dist/manifest.json"
    [[ -f "$MANIFEST" ]] || die "build produced no dist manifest"

    node_run - "$MANIFEST" "$EXPECTED_VERSION" <<'NODE'
const fs = require('fs');
const [file, expectedVersion] = process.argv.slice(2);
const m = JSON.parse(fs.readFileSync(file, 'utf8'));
const checks = [
  [m.name === 'Proton Pass: Free Password Manager', `name=${m.name}`],
  [m.version === expectedVersion, `version=${m.version} expected=${expectedVersion}`],
  [m.manifest_version === 3, `manifest_version=${m.manifest_version}`],
  [typeof m.key === 'string' && m.key.length > 0, 'missing extension key'],
  [m.background?.service_worker === 'background.js', 'background service worker'],
];
const bad = checks.filter(([ok]) => !ok).map(([, msg]) => msg);
if (bad.length) { console.error('Manifest assertion failed:', bad.join(', ')); process.exit(1); }
console.log(`[patcher] manifest OK: ${m.name} v${m.version}`);
NODE
fi

note "smoke passed for $REF"
