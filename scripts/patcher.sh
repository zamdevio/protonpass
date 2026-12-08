#!/usr/bin/env bash
# Canonical CLI: one supported tag in, one reproducible patched build out.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"

show_help() {
    cat <<'EOF'
Usage: scripts/patcher.sh <command> [arguments]

Commands:
  list                   List tags that have a catalog entry.
  verify [tag]           Verify catalog hashes (default: current up/ tag).
  run <tag> [-t target]  Clone, install, patch, smoke-test and snapshot.
  help                   Show this help.

Options for run:
  --force                Replace an existing up/ checkout.
  -y, --yes              Answer yes to the stale-checkout prompt and replace up/.
  -s, --silent           Print only stage lines, a summary and errors; keep
                         full output in the run log. (--quiet is an alias.)
  -t, --target <target>  Build target: chrome (default), firefox or safari.

Every run is logged to logs/run-<timestamp>.log. A tag is supported only
when patches/catalog/<tag>.json exists; the catalog pins the upstream commit
and the sha256 of every patch. Any drift aborts before a build.

Environment:
  PROTON_FORCE, PROTON_ALLOW_UNTESTED, UP_DIR, PATCH_DIR, CATALOG_DIR,
  VERSIONS_DIR, LOG_DIR, LOG_FILE, RUN_ID, CLONE_URL, GIT_BIN, NODE_BIN, PNPM_BIN

Examples:
  scripts/patcher.sh list
  scripts/patcher.sh verify proton-pass@1.45.0
  scripts/patcher.sh run proton-pass@1.45.0
  scripts/patcher.sh run proton-pass@1.45.0 --silent
  scripts/patcher.sh run proton-pass@1.45.0 -t firefox
EOF
}

report() { printf '%s\n' "$*" >&"$STAGE_FD"; }

CMD="${1:-help}"
case "$CMD" in
    -h|--help|help) show_help; exit 0 ;;
esac
shift

case "$CMD" in
    list)
        for arg in "$@"; do
            [[ "$arg" == "-h" || "$arg" == "--help" ]] && { show_help; exit 0; }
            die "list takes no arguments (try --help)"
        done
        note "catalog entries in $CATALOG_DIR"
        while IFS= read -r tag; do
            [[ -n "$tag" ]] || continue
            if version_gt "$tag" "$PROTON_MAX_REF"; then
                printf '%s  [catalog - above validated max]\n' "$tag"
            else
                printf '%s  [supported]\n' "$tag"
            fi
        done < <(list_catalog_tags)
        note "tags without a catalog entry are unsupported"
        ;;

    verify)
        TAG="${1:-}"
        [[ -z "$TAG" && -f "$UP_DIR/.fork-ref" ]] && TAG="$(head -1 "$UP_DIR/.fork-ref")"
        shift || true
        for arg in "$@"; do
            [[ "$arg" == "-h" || "$arg" == "--help" ]] && { show_help; exit 0; }
            die "verify takes at most one tag (try --help)"
        done
        verify_catalog "$TAG"
        ;;

    run)
        TAG="${1:-}"
        shift || true
        PROTON_FORCE="${PROTON_FORCE:-0}"
        PROTON_YES="${PROTON_YES:-0}"
        SILENT=0
        for arg in "$@"; do
            case "$arg" in
                --force) PROTON_FORCE=1 ;;
                -y|--yes) PROTON_YES=1 ;;
                -s|--silent|--quiet) SILENT=1 ;;
                -t|--target) BUILD_TARGET_NEXT=1 ;;
                chrome|firefox|safari)
                    if [[ "${BUILD_TARGET_NEXT:-0}" == 1 ]]; then BUILD_TARGET="$arg"; BUILD_TARGET_NEXT=0
                    else die "unknown argument: $arg (try --help)"; fi ;;
                -h|--help) show_help; exit 0 ;;
                *) if [[ "${BUILD_TARGET_NEXT:-0}" == 1 ]]; then die "unsupported target: $arg"; fi
                   die "unknown argument: $arg (try --help)" ;;
            esac
        done
        [[ -n "$TAG" ]] || die "run needs a tag — see 'scripts/patcher.sh list'"

        run_pipeline() {
            local tag="$1"
            assert_supported_ref "$tag"
            stage "1/6" "catalog verification: $tag"
            verify_catalog "$tag"
            stage "2/6" "clone into $UP_DIR"
            PROTON_REF="$tag" PROTON_FORCE="$PROTON_FORCE" PROTON_YES="$PROTON_YES" "$FORK_ROOT/scripts/setup.sh"
            # Enforce the catalog's upstream commit now that up/.fork-ref exists.
            verify_catalog "$tag"
            stage "3/6" "install dependencies"
            PROTON_REF="$tag" "$FORK_ROOT/scripts/install.sh"
            stage "4/6" "apply patches"
            PROTON_REF="$tag" "$FORK_ROOT/scripts/apply.sh"
            # Prove the resulting tree is exactly the reviewed source tree.
            verify_source "$tag"
            stage "5/6" "verify seams, tests and production build ($BUILD_TARGET)"
            PROTON_REF="$tag" BUILD_TARGET="$BUILD_TARGET" "$FORK_ROOT/scripts/smoke.sh"
            stage "6/6" "snapshot"

            local snapshot="$VERSIONS_DIR/$tag/$BUILD_TARGET"
            rm -rf "$snapshot"
            mkdir -p "$snapshot"
            cp -a "$UP_DIR/applications/pass-extension/dist/." "$snapshot/"

            local catalog_file_path
            catalog_file_path="$(catalog_file "$tag")"
            local fork_commit fork_dirty
            fork_commit="$("$GIT_BIN" -C "$FORK_ROOT" rev-parse HEAD 2>/dev/null || echo unknown)"
            fork_dirty=false
            [[ -n "$("$GIT_BIN" -C "$FORK_ROOT" status --porcelain 2>/dev/null)" ]] && fork_dirty=true
            node_run - "$snapshot" "$catalog_file_path" "$UP_DIR/.fork-applied" "$UP_DIR/.fork-ref" "$BUILD_TARGET" \
                "$FORK_RELEASE_TAG" "$fork_commit" "$fork_dirty" <<'NODE'
const fs = require('fs');
const path = require('path');
const [out, catalogFile, appliedFile, refFile, target, forkTag, forkCommit, forkDirty] = process.argv.slice(2);
const catalog = JSON.parse(fs.readFileSync(catalogFile, 'utf8'));
const manifest = JSON.parse(fs.readFileSync(path.join(out, 'manifest.json'), 'utf8'));
const measuredSha = fs.readFileSync(refFile, 'utf8').trim().split('\n')[1];
const applied = fs.existsSync(appliedFile)
    ? fs.readFileSync(appliedFile, 'utf8').trim().split('\n').filter(Boolean)
    : [];
const info = {
    tag: catalog.tag,
    target,
    build: target,
    upstreamSha: measuredSha,
    manifestName: manifest.name,
    manifestVersion: manifest.version,
    patches: applied,
    /** Release identity from config/release.conf and the fork commit built. */
    forkTag,
    forkCommit,
    forkDirty: forkDirty === 'true',
    builtAt: new Date().toISOString(),
};
fs.writeFileSync(path.join(out, 'build-info.json'), JSON.stringify(info, null, 2));

const crypto = require('crypto');
const walk = (dir) => fs.readdirSync(dir, { withFileTypes: true }).flatMap((e) => {
    const full = path.join(dir, e.name);
    return e.isDirectory() ? walk(full) : [full];
});
const skip = new Set(['build-info.json', 'checksums.sha256']);
const lines = walk(out)
    .map((file) => path.relative(out, file).split(path.sep).join('/'))
    .filter((name) => !skip.has(name))
    .sort()
    .map((name) => `${crypto.createHash('sha256').update(fs.readFileSync(path.join(out, name))).digest('hex')}  ${name}`);
fs.writeFileSync(path.join(out, 'checksums.sha256'), lines.join('\n') + '\n');
NODE
            note "snapshot saved to $snapshot"
        }

        mkdir -p "$(dirname "$LOG_FILE")"
        : > "$LOG_FILE"
        if [[ $SILENT -eq 1 ]]; then
            exec 3>&1
            set +e
            ( set -e; STAGE_FD=3 run_pipeline "$TAG" ) > "$LOG_FILE" 2>&1
            rc=$?
            set -e
        else
            set +e
            run_pipeline "$TAG" 2>&1 | tee "$LOG_FILE"
            rc=${PIPESTATUS[0]}
            set -e
        fi

        if (( rc != 0 )); then
            report "[patcher] run FAILED (exit $rc) — errors from $LOG_FILE:"
            report_errors
            exit "$rc"
        fi
        summarize_log || exit $?
        report "full run log: $LOG_FILE"
        ;;

    *)
        die "unknown command '$CMD' — try 'scripts/patcher.sh help'"
        ;;
esac
