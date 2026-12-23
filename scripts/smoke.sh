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
assert the dist manifest (name, version, key, background service worker) and
the release tag baked from config/release.conf.

Options:
  --skip-tests   Skip both vitest subsets.
  --skip-build   Skip webpack build and manifest assertions.
  -h, --help     Show this help.

Environment:
  SKIP_TESTS, SKIP_BUILD, UP_DIR, PATCH_DIR, PROTON_REF, PNPM_BIN, NODE_BIN,
  BUILD_TARGET (chrome, firefox or safari; default chrome)

The baked FORK_RELEASE_TAG comes from config/release.conf only.
SOURCE_DATE_EPOCH is the upstream commit time, so the baked build date
(DATE_VERSION) is the same on every build of the same commit.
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
[[ "$REF" == HEAD || "$EXPECTED_VERSION" =~ ^[0-9] ]] || EXPECTED_VERSION=1.46.0
assert_release_tag "$EXPECTED_VERSION"

"$FORK_ROOT/scripts/seams.sh"

if [[ "${SKIP_TESTS:-0}" != 1 ]]; then
    note "vitest: @proton/pass auth subset"
    pnpm_run --filter @proton/pass exec vitest run lib/auth/fork lib/auth/service lib/auth/session lib/auth/multiSessions \
        lib/auth/accountLabel
    note "vitest: extension worker auth, broker and fork UI subset"
    pnpm_run --filter proton-pass-extension exec vitest run src/app/worker/services/auth src/app/worker/channel.fork.spec.ts \
        src/lib/forkReleases.spec.ts src/lib/forkReleases.coverage.spec.ts src/lib/releaseStatus.spec.ts src/tests/fork-accounts.spec.tsx \
        src/lib/utils/popup.spec.ts
fi

if [[ "${SKIP_BUILD:-0}" != 1 ]]; then
    SOURCE_DATE_EPOCH="$("$GIT_BIN" -C "$UP_DIR" log -1 --format=%ct HEAD)"
    [[ "$SOURCE_DATE_EPOCH" =~ ^[0-9]+$ ]] || die "could not read the upstream commit time for SOURCE_DATE_EPOCH"
    note "building production extension for $BUILD_TARGET (release tag $FORK_RELEASE_TAG)"
    BUILD_TARGET="$BUILD_TARGET" FORK_RELEASE_TAG="$FORK_RELEASE_TAG" SOURCE_DATE_EPOCH="$SOURCE_DATE_EPOCH" \
        pnpm_run --filter proton-pass-extension run build:extension
    DIST="$UP_DIR/applications/pass-extension/dist"
    MANIFEST="$DIST/manifest.json"
    [[ -f "$MANIFEST" ]] || die "build produced no dist manifest"

    # A release tag must be baked into the bundles that run the release check.
    # (fork-dev also exists as a literal in the parser, so grep cannot prove it.)
    if [[ "$FORK_RELEASE_TAG" != fork-dev ]]; then
        grep -rqF --include='*.js' "$FORK_RELEASE_TAG" "$DIST" || \
            die "release tag $FORK_RELEASE_TAG is not baked into the dist bundles"
        # Locale catalogs and the upstream access-token dialog also contain
        # "Copy token". The account action is the Copied/Copy token pair.
        if grep -REq --include='*.js' --exclude-dir=chunk.locales \
            '\.t`Copied`:\(0,[A-Za-z0-9_$]+\.c\)\("Action"\)\.t`Copy token`' "$DIST"; then
            die "release build still contains the Copy token action"
        fi
    fi
    note "release tag baked: $FORK_RELEASE_TAG"

    if [[ "${FORK_DOUBLE_BUILD:-0}" == 1 ]]; then
        first_sums="$(mktemp)"
        # Hash the dist the same way the snapshot does, without build-info.
        ( cd "$DIST" && find . -type f ! -name build-info.json ! -name checksums.sha256 -print0 | sort -z | xargs -0 sha256sum ) > "$first_sums"
        note "building a second time to compare checksums"
        BUILD_TARGET="$BUILD_TARGET" FORK_RELEASE_TAG="$FORK_RELEASE_TAG" SOURCE_DATE_EPOCH="$SOURCE_DATE_EPOCH" \
            pnpm_run --filter proton-pass-extension run build:extension
        second_sums="$(mktemp)"
        ( cd "$DIST" && find . -type f ! -name build-info.json ! -name checksums.sha256 -print0 | sort -z | xargs -0 sha256sum ) > "$second_sums"
        if ! cmp -s "$first_sums" "$second_sums"; then
            rm -f "$first_sums" "$second_sums"
            die "double build checksums differ"
        fi
        rm -f "$first_sums" "$second_sums"
        note "double build checksums match"
    fi

    node_run - "$MANIFEST" "$EXPECTED_VERSION" "$BUILD_TARGET" <<'NODE'
const fs = require('fs');
const [file, expectedVersion, target] = process.argv.slice(2);
const m = JSON.parse(fs.readFileSync(file, 'utf8'));
const background =
  target === 'firefox' ? m.background?.scripts?.includes('background.js') : m.background?.service_worker === 'background.js';
const checks = [
  [m.name === 'Proton Pass: Free Password Manager', `name=${m.name}`],
  [m.version === expectedVersion, `version=${m.version} expected=${expectedVersion}`],
  [m.manifest_version === 3, `manifest_version=${m.manifest_version}`],
  [target !== 'chrome' || (typeof m.key === 'string' && m.key.length > 0), 'missing extension key'],
  [background, `background entry for ${target}`],
];
const bad = checks.filter(([ok]) => !ok).map(([, msg]) => msg);
if (bad.length) { console.error('Manifest assertion failed:', bad.join(', ')); process.exit(1); }
console.log(`[patcher] manifest OK: ${m.name} v${m.version} (${target})`);
NODE
fi

note "smoke passed for $REF ($BUILD_TARGET)"
