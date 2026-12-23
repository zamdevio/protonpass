#!/usr/bin/env bash
# Canonical CLI: one supported tag in, one reproducible patched build out.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"

show_help() {
    cat <<'EOF'
Usage: scripts/patcher.sh <command> [arguments]

Commands:
  list                   List tags that have a catalog entry.
  view [tag]             Print the note stored with that version's patches.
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
  scripts/patcher.sh view
  scripts/patcher.sh view proton-pass@1.46.0
  scripts/patcher.sh verify proton-pass@1.46.0
  scripts/patcher.sh run proton-pass@1.46.0
  scripts/patcher.sh run proton-pass@1.46.0 --silent
  scripts/patcher.sh run proton-pass@1.46.0 -t firefox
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
        if [[ -n "$TAG" && -d "$FORK_ROOT/patches/switcher/$TAG" ]]; then
            export PATCH_DIR="$FORK_ROOT/patches/switcher/$TAG"
        fi
        verify_catalog "$TAG"
        ;;

    view)
        for arg in "$@"; do
            if [[ "$arg" == "-h" || "$arg" == "--help" ]]; then
                show_help
                exit 0
            fi
        done
        if (( $# > 1 )); then
            die "view takes at most one tag (try --help)"
        fi
        TAG="${1:-$PROTON_MAX_REF}"
        if [[ "$TAG" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
            TAG="proton-pass@$TAG"
        fi
        if [[ ! -f "$CATALOG_DIR/$TAG.json" ]]; then
            die "unsupported tag '$TAG' — see 'scripts/patcher.sh list'"
        fi
        NOTE=""
        if [[ -f "$FORK_ROOT/patches/switcher/$TAG/NOTES.md" ]]; then
            NOTE="$FORK_ROOT/patches/switcher/$TAG/NOTES.md"
        elif [[ "$TAG" == "$PROTON_MAX_REF" && -f "$FORK_ROOT/patches/switcher/latest/NOTES.md" ]]; then
            NOTE="$FORK_ROOT/patches/switcher/latest/NOTES.md"
        fi
        if [[ -z "$NOTE" ]]; then
            die "no note for $TAG"
        fi
        note_tag=""
        note_title=""
        in_header=0
        header_done=0
        line_no=0
        while IFS= read -r line || [[ -n "$line" ]]; do
            line_no=$((line_no + 1))
            if (( line_no == 1 )); then
                [[ "$line" == "---" ]] || die "note for $TAG is missing its header"
                in_header=1
                continue
            fi
            if (( in_header == 1 )); then
                if [[ "$line" == "---" ]]; then
                    in_header=0
                    header_done=1
                    continue
                fi
                case "$line" in
                    tag:*) note_tag="${line#tag:}" ;;
                    title:*) note_title="${line#title:}" ;;
                esac
                note_tag="${note_tag#"${note_tag%%[![:space:]]*}"}"
                note_title="${note_title#"${note_title%%[![:space:]]*}"}"
                continue
            fi
            break
        done < "$NOTE"
        (( header_done == 1 )) || die "note for $TAG is missing its header"
        [[ -n "$note_title" ]] || die "note for $TAG is missing a title"
        [[ "$note_tag" == "$TAG" ]] || die "note tag '$note_tag' does not match $TAG"
        printf '%s\n' "$note_title"
        printf 'tag: %s\n\n' "$TAG"
        awk 'BEGIN { header=0; started=0 }
            NR==1 && $0=="---" { header=1; next }
            header==1 && $0=="---" { header=0; started=1; next }
            started==1 { print }
        ' "$NOTE"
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
            # Resolve the per-ref patch directory: a frozen snapshot if one exists
            # for this tag, otherwise the working set under latest/.
            local patch_dir="$FORK_ROOT/patches/switcher/$tag"
            [[ -d "$patch_dir" ]] || patch_dir="$FORK_ROOT/patches/switcher/latest"
            export PATCH_DIR="$patch_dir"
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
            local node_version pnpm_version
            node_version="$("$NODE_BIN" -v)"
            pnpm_version="$("$PNPM_BIN" -v 2>/dev/null || true)"
            node_run - "$snapshot" "$catalog_file_path" "$UP_DIR/.fork-applied" "$UP_DIR/.fork-ref" "$BUILD_TARGET" \
                "$FORK_RELEASE_TAG" "$fork_commit" "$fork_dirty" "$node_version" "$pnpm_version" "$UP_DIR" <<'NODE'
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const [out, catalogFile, appliedFile, refFile, target, forkTag, forkCommit, forkDirty, nodeVersion, pnpmVersion, upDir] = process.argv.slice(2);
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
    patchHashes: catalog.patches,
    nodeVersion,
    pnpmVersion,
    sourceTreeHash: crypto
        .createHash('sha256')
        .update(
            Object.keys(catalog.sourceHashes || {})
                .sort()
                .map((name) => `${name}:${crypto.createHash('sha256').update(fs.readFileSync(path.join(upDir, name))).digest('hex')}`)
                .join('\n')
        )
        .digest('hex'),
    fullTreeHash: (() => {
        const skip = new Set(['node_modules', '.git', 'dist', 'coverage']);
        const files = [];
        const walkTree = (dir, rel) => {
            for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
                if (skip.has(entry.name)) continue;
                const nextRel = rel ? `${rel}/${entry.name}` : entry.name;
                const full = path.join(dir, entry.name);
                if (entry.isDirectory()) walkTree(full, nextRel);
                else if (entry.isFile()) files.push(nextRel);
            }
        };
        walkTree(upDir, '');
        files.sort();
        const hash = crypto.createHash('sha256');
        for (const name of files) {
            hash.update(name);
            hash.update('\0');
            hash.update(fs.readFileSync(path.join(upDir, name)));
            hash.update('\0');
        }
        return hash.digest('hex');
    })(),
    builtAt: new Date().toISOString(),
};
for (const key of ['forkTag', 'forkCommit', 'upstreamSha', 'patchHashes', 'nodeVersion', 'pnpmVersion', 'sourceTreeHash', 'fullTreeHash']) {
    if (info[key] === undefined || info[key] === '' || info[key] === null) {
        throw new Error(`build-info.json is missing ${key}`);
    }
}
if (!Array.isArray(info.patchHashes) || info.patchHashes.length === 0) {
    throw new Error('build-info.json patchHashes must list the applied patches');
}
fs.writeFileSync(path.join(out, 'build-info.json'), JSON.stringify(info, null, 2));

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
            ok "snapshot saved to $snapshot"
        }

        mkdir -p "$(dirname "$LOG_FILE")"
        : > "$LOG_FILE"
        # Keep the first failing stage as the run result. A pipeline used only
        # to capture output must not let a later successful step hide it.
        strip_log() { sed -E $'s/\x1B\\[[0-9;]*[A-Za-z]//g'; }
        if [[ $SILENT -eq 1 ]]; then
            exec 3>&1
            set +e
            ( set -e; STAGE_FD=3 run_pipeline "$TAG" ) 2>&1 | strip_log > "$LOG_FILE"
            rc=${PIPESTATUS[0]}
            set -e
            if (( rc != 0 )); then
                report "[patcher] run FAILED (exit $rc) — errors from $LOG_FILE:"
                report_errors
                exit "$rc"
            fi
        else
            set +e
            raw_log="$(mktemp)"
            ( set -e; run_pipeline "$TAG" ) 2>&1 | tee "$raw_log"
            rc=${PIPESTATUS[0]}
            strip_log < "$raw_log" > "$LOG_FILE"
            rm -f "$raw_log"
            set -e
        fi

        if (( rc != 0 )); then
            report "[patcher] run FAILED (exit $rc) — errors from $LOG_FILE:"
            report_errors
            exit "$rc"
        fi
        summarize_log || exit $?
        ok "full run log: $LOG_FILE"
        ;;

    *)
        die "unknown command '$CMD' — try 'scripts/patcher.sh help'"
        ;;
esac
