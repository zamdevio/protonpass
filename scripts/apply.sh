#!/usr/bin/env bash
# Apply our numbered patches to up/ with git apply --3way. Any failure aborts.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"

CHECK=0
for arg in "$@"; do
    case "$arg" in
        -h|--help)
            cat <<'EOF'
Usage: scripts/apply.sh [--check]

Apply numbered patches from $PATCH_DIR (per-ref dir or latest/) to up/ with git apply --3way, in catalog order.
Patches named 00-* are install-time only and are skipped.

The checkout must be the catalog's pinned tag and commit. A patch that is
already applied is left unchanged and logged as already applied. A tree that
does not match the pinned upstream files or a clean prefix of the patch set
is refused as not safe to apply.

Options:
  --check      Only verify that every patch applies; don't modify files.
  -h, --help   Show this help.

Environment:
  UP_DIR, PATCH_DIR, PROTON_REF, FORK_CONF
EOF
            exit 0
            ;;
        --check) CHECK=1 ;;
        *) die "unknown argument: $arg (try --help)" ;;
    esac
done

[[ -d "$UP_DIR/.git" ]] || die "up/ is not a git checkout; run scripts/setup.sh first"
REF="$(head -1 "$UP_DIR/.fork-ref" 2>/dev/null || echo '')"
assert_supported_ref "$REF"

CATALOG="$(catalog_file "$REF")"
[[ -f "$CATALOG" ]] || die "no catalog entry for '$REF' — not safe to apply"

PINNED_SHA="$(node_run - "$CATALOG" <<'NODE'
const fs = require('fs');
console.log(JSON.parse(fs.readFileSync(process.argv[2], 'utf8')).upstreamSha);
NODE
)"
CURRENT_SHA="$("$GIT_BIN" -C "$UP_DIR" rev-parse HEAD)"
if [[ "$CURRENT_SHA" != "$PINNED_SHA" ]]; then
    die "up/ is at $CURRENT_SHA, but $REF pins $PINNED_SHA — not safe to apply"
fi
note "pinned $REF at $PINNED_SHA"

if [[ -n "$("$GIT_BIN" -C "$UP_DIR" ls-files -u)" ]]; then
    die "up/ has unresolved merge conflicts — not safe to apply"
fi
if "$GIT_BIN" -C "$UP_DIR" grep -n -E '^(<<<<<<< |>>>>>>> |=======$)' -- '*.ts' '*.tsx' '*.js' '*.jsx' >/dev/null 2>&1; then
    die "up/ contains conflict markers — not safe to apply"
fi

node_run - "$CATALOG" "$PATCH_DIR" <<'NODE'
const fs = require('fs');
const crypto = require('crypto');
const path = require('path');
const [catalogFile, patchDir] = process.argv.slice(2);
const catalog = JSON.parse(fs.readFileSync(catalogFile, 'utf8'));
const bad = [];
for (const entry of catalog.patches || []) {
    const target = path.join(patchDir, entry.file);
    if (!fs.existsSync(target)) { bad.push(`missing patch: ${entry.file}`); continue; }
    const hash = crypto.createHash('sha256').update(fs.readFileSync(target)).digest('hex');
    if (hash !== entry.sha256) bad.push(`hash drift: ${entry.file}`);
}
if (bad.length) {
    console.error(`patch files do not match the catalog (${bad.join('; ')}) — not safe to apply`);
    process.exit(1);
}
NODE

shopt -s nullglob
patches=("$PATCH_DIR"/[0-9][0-9]-*.patch)
(( ${#patches[@]} )) || die "no numbered patches found in $PATCH_DIR"

numbered=()
while IFS= read -r name; do
    [[ -n "$name" && "$name" != 00-* ]] || continue
    numbered+=("$PATCH_DIR/$name")
done < <(node_run - "$CATALOG" <<'NODE'
const fs = require('fs');
const catalog = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
for (const entry of catalog.patches || []) console.log(entry.file);
NODE
)
(( ${#numbered[@]} )) || die "no numbered patches found in $PATCH_DIR"

assert_clean_apply() {
    local name="$1"
    if [[ -n "$("$GIT_BIN" -C "$UP_DIR" ls-files -u)" ]]; then
        die "patch $name left merge conflicts in $REF — refusing to continue"
    fi
    if "$GIT_BIN" -C "$UP_DIR" grep -n -E '^(<<<<<<< |>>>>>>> |=======$)' -- '*.ts' '*.tsx' '*.js' '*.jsx' >/dev/null 2>&1; then
        die "patch $name left conflict markers in $REF — refusing to continue"
    fi
}

apply_one() {
    local patch="$1"
    local name
    name="$(basename "$patch")"
    if ! "$GIT_BIN" -C "$UP_DIR" apply --3way --check "$patch" >/dev/null 2>&1; then
        die "patch $name failed to apply cleanly to $REF - anchors drifted, inspect before continuing"
    fi
    if ! "$GIT_BIN" -C "$UP_DIR" apply --3way "$patch"; then
        die "patch $name failed to apply cleanly to $REF - anchors drifted, inspect before continuing"
    fi
    assert_clean_apply "$name"
    ok "applied $name"
}

hashes_match_catalog() {
    node_run - "$CATALOG" "$UP_DIR" <<'NODE'
const fs = require('fs');
const crypto = require('crypto');
const path = require('path');
const [catalogFile, upDir] = process.argv.slice(2);
const catalog = JSON.parse(fs.readFileSync(catalogFile, 'utf8'));
const hashes = catalog.sourceHashes || {};
for (const name of Object.keys(hashes)) {
    const target = path.join(upDir, name);
    if (!fs.existsSync(target)) process.exit(1);
    const hash = crypto.createHash('sha256').update(fs.readFileSync(target)).digest('hex');
    if (hash !== hashes[name]) process.exit(1);
}
NODE
}

record_applied() {
    : > "$UP_DIR/.fork-applied"
    local patch
    for patch in "${numbered[@]}"; do
        basename "$patch" >> "$UP_DIR/.fork-applied"
    done
}

PATHS_FILE="$(mktemp "${TMPDIR:-/tmp}/fork-apply-paths.XXXXXX")"
node_run - "$PATHS_FILE" "${numbered[@]}" <<'NODE'
const fs = require('fs');
const [out, ...patches] = process.argv.slice(2);
const paths = new Set();
for (const patch of patches) {
    for (const line of fs.readFileSync(patch, 'utf8').split('\n')) {
        if (line.startsWith('+++ b/') || line.startsWith('--- a/')) {
            const name = line.slice(6).trim();
            if (name && name !== '/dev/null') paths.add(name);
        }
    }
}
fs.writeFileSync(out, [...paths].sort().join('\n') + '\n');
NODE

# A reset leaves files that patches created as untracked leftovers. When the
# tracked tree is still the pinned upstream state, those leftovers are not a
# partial apply, so remove them before deciding what is already applied.
if [[ -z "$("$GIT_BIN" -C "$UP_DIR" diff HEAD --name-only)" && -z "$("$GIT_BIN" -C "$UP_DIR" diff --cached --name-only)" ]]; then
    while IFS= read -r rel; do
        [[ -n "$rel" ]] || continue
        if ! "$GIT_BIN" -C "$UP_DIR" ls-files --error-unmatch "$rel" >/dev/null 2>&1; then
            rm -f "$UP_DIR/$rel"
        fi
    done < "$PATHS_FILE"
fi

if hashes_match_catalog; then
    for patch in "${numbered[@]}"; do
        note "already applied $(basename "$patch")"
    done
    if [[ $CHECK -eq 0 ]]; then
        node_run - "$CATALOG" "$UP_DIR" <<'NODE'
const fs = require('fs');
const path = require('path');
const { execFileSync } = require('child_process');
const [catalogFile, upDir] = process.argv.slice(2);
const catalog = JSON.parse(fs.readFileSync(catalogFile, 'utf8'));
for (const name of catalog.files || []) {
    if (fs.existsSync(path.join(upDir, name))) {
        execFileSync('git', ['-C', upDir, 'add', '--', name]);
    }
}
NODE
        record_applied
    fi
    rm -f "$PATHS_FILE"
    ok "all patches already applied to $REF"
    exit 0
fi

SNAP="$(mktemp -d "${TMPDIR:-/tmp}/fork-apply.XXXXXX")"
SCANNING=1
cleanup_scan() {
    if [[ "${SCANNING:-0}" == 1 && -d "${SNAP:-}" ]]; then
        restore_snapshot || true
    fi
    rm -rf "${SNAP:-}"
}
trap cleanup_scan EXIT

cp "$PATHS_FILE" "$SNAP/paths"
rm -f "$PATHS_FILE"

snapshot_tree() {
    local dest="$1"
    rm -rf "$dest/files"
    mkdir -p "$dest/files"
    : > "$dest/missing"
    local rel
    while IFS= read -r rel; do
        [[ -n "$rel" ]] || continue
        if [[ -f "$UP_DIR/$rel" ]]; then
            mkdir -p "$dest/files/$(dirname "$rel")"
            cp -a "$UP_DIR/$rel" "$dest/files/$rel"
        else
            printf '%s\n' "$rel" >> "$dest/missing"
        fi
    done < "$SNAP/paths"
}

restore_snapshot() {
    "$GIT_BIN" -C "$UP_DIR" reset --hard HEAD >/dev/null
    local rel
    while IFS= read -r rel; do
        [[ -n "$rel" ]] || continue
        if grep -Fxq "$rel" "$SNAP/missing"; then
            rm -f "$UP_DIR/$rel"
        elif [[ -f "$SNAP/files/$rel" ]]; then
            mkdir -p "$UP_DIR/$(dirname "$rel")"
            cp -a "$SNAP/files/$rel" "$UP_DIR/$rel"
            # --3way compares the working tree with the index. Stage the restored
            # file so a later patch sees the same content the snapshot had.
            "$GIT_BIN" -C "$UP_DIR" add -- "$rel"
        fi
    done < "$SNAP/paths"
}

fingerprint_tree() {
    node_run - "$UP_DIR" "$SNAP/paths" <<'NODE'
const fs = require('fs');
const crypto = require('crypto');
const path = require('path');
const [upDir, listFile] = process.argv.slice(2);
const paths = fs.readFileSync(listFile, 'utf8').split('\n').filter(Boolean);
for (const name of paths) {
    const target = path.join(upDir, name);
    if (!fs.existsSync(target)) {
        console.log(`${name}:missing`);
        continue;
    }
    const hash = crypto.createHash('sha256').update(fs.readFileSync(target)).digest('hex');
    console.log(`${name}:${hash}`);
}
NODE
}

snapshot_tree "$SNAP"
fingerprint_tree > "$SNAP/current"

"$GIT_BIN" -C "$UP_DIR" reset --hard HEAD >/dev/null
fingerprint_tree > "$SNAP/state-0"
matched=-1
if cmp -s "$SNAP/current" "$SNAP/state-0"; then
    matched=0
fi

index=0
for patch in "${numbered[@]}"; do
    index=$((index + 1))
    name="$(basename "$patch")"
    if ! "$GIT_BIN" -C "$UP_DIR" apply --3way "$patch" >/dev/null 2>&1; then
        restore_snapshot
        SCANNING=0
        die "patch $name failed while checking the pinned tree — not safe to apply"
    fi
    fingerprint_tree > "$SNAP/state-$index"
    if cmp -s "$SNAP/current" "$SNAP/state-$index"; then
        matched=$index
    fi
done

restore_snapshot
SCANNING=0

if [[ $matched -lt 0 ]]; then
    die "up/ does not match $REF or a clean patch sequence — not safe to apply"
fi

index=0
for patch in "${numbered[@]}"; do
    index=$((index + 1))
    name="$(basename "$patch")"
    if (( index <= matched )); then
        note "already applied $name"
        continue
    fi
    if [[ $CHECK -eq 1 ]]; then
        if ! "$GIT_BIN" -C "$UP_DIR" apply --3way --check "$patch" >/dev/null 2>&1; then
            die "patch $name failed to apply cleanly to $REF - anchors drifted, inspect before continuing"
        fi
        note "ok $name (check only)"
        # Advance the check tree so the next patch sees this one's result.
        "$GIT_BIN" -C "$UP_DIR" apply --3way "$patch" >/dev/null
        continue
    fi
    apply_one "$patch"
done

if [[ $CHECK -eq 1 ]]; then
    restore_snapshot
    ok "patch check finished for $REF"
    exit 0
fi

if ! hashes_match_catalog; then
    die "patched files do not match the catalog hashes for $REF — not safe to apply"
fi
# New files created by a patch stay untracked until staged. Source verification
# treats those as unexpected leftovers, so stage the catalogued source files.
node_run - "$CATALOG" "$UP_DIR" <<'NODE'
const fs = require('fs');
const path = require('path');
const { execFileSync } = require('child_process');
const [catalogFile, upDir] = process.argv.slice(2);
const catalog = JSON.parse(fs.readFileSync(catalogFile, 'utf8'));
for (const name of catalog.files || []) {
    if (fs.existsSync(path.join(upDir, name))) {
        execFileSync('git', ['-C', upDir, 'add', '--', name]);
    }
}
NODE
record_applied
ok "patches ready for $REF"
