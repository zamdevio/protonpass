#!/usr/bin/env bash
# Shared environment for every script. Source this file, don't execute it.
# Tool paths are auto-discovered; override any of them with env vars, e.g.
#   NODE_BIN=/path/to/node26 PNPM_BIN=/path/to/pnpm scripts/setup.sh

set -euo pipefail

FORK_ROOT="${FORK_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
# shellcheck disable=SC1091
source "$FORK_ROOT/scripts/lib/common.sh"
# shellcheck disable=SC1091
source "$FORK_ROOT/scripts/lib/logging.sh"

UP_DIR="${UP_DIR:-$FORK_ROOT/up}"
# Patches live per ref: patches/switcher/<tag>/ for frozen, validated tags and
# patches/switcher/latest/ for the working set. PATCH_DIR defaults to latest so
# day-to-day work (seams, apply, install) keeps editing the working set.
PATCH_DIR="${PATCH_DIR:-$FORK_ROOT/patches/switcher/latest}"
# Catalog is a sibling of switcher/, not of the per-ref patch dir (which would
# put it under switcher/<tag>/catalog).
CATALOG_DIR="${CATALOG_DIR:-$FORK_ROOT/patches/catalog}"
VERSIONS_DIR="${VERSIONS_DIR:-$FORK_ROOT/versions}"
CLONE_URL="${CLONE_URL:-https://github.com/ProtonMail/WebClients.git}"
CONF_FILE="${FORK_CONF:-$FORK_ROOT/config/fork.conf}"

if [[ -f "$CONF_FILE" ]]; then
    # shellcheck disable=SC1090
    source "$CONF_FILE"
fi
PROTON_MAX_REF="${PROTON_MAX_REF:-proton-pass@1.46.0}"

# Release identity (config/release.conf). Read from the file only: an inherited
# FORK_RELEASE_TAG in the environment is ignored so a build cannot claim a tag
# the repository does not record.
RELEASE_CONF="${FORK_ROOT}/config/release.conf"
unset FORK_RELEASE_TAG
if [[ -f "$RELEASE_CONF" ]]; then
    FORK_RELEASE_TAG="$(sed -n 's/^FORK_RELEASE_TAG=\([^[:space:]#]*\).*/\1/p' "$RELEASE_CONF" | tail -1)"
fi
FORK_RELEASE_TAG="${FORK_RELEASE_TAG:-fork-dev}"
FORK_TAG_PATTERN='^fork-([0-9]+\.[0-9]+\.[0-9]+)(-r[0-9]+)?$'

# Fails unless the release tag is fork-dev or a fork tag for this upstream version.
assert_release_tag() {
    local upstream_version="$1"
    [[ "$FORK_RELEASE_TAG" == fork-dev ]] && return 0
    [[ "$FORK_RELEASE_TAG" =~ $FORK_TAG_PATTERN ]] || \
        die "config/release.conf: FORK_RELEASE_TAG='$FORK_RELEASE_TAG' is neither fork-dev, fork-X.Y.Z, nor fork-X.Y.Z-rN"
    [[ "${BASH_REMATCH[1]}" == "$upstream_version" ]] || \
        die "config/release.conf: FORK_RELEASE_TAG='$FORK_RELEASE_TAG' does not match upstream $upstream_version"
}
BUILD_TARGET="${BUILD_TARGET:-chrome}"
case "$BUILD_TARGET" in
    chrome|firefox|safari) ;;
    *) die "unsupported BUILD_TARGET '$BUILD_TARGET' (chrome, firefox or safari)" ;;
esac
export BUILD_TARGET

# --- Tool discovery -------------------------------------------------------

GIT_BIN="${GIT_BIN:-$(command -v git || true)}"
[[ -n "$GIT_BIN" && -x "$GIT_BIN" ]] || die \
    "git not found. Install git or set GIT_BIN=/path/to/git"

node_version_of() { "$1" -v 2>/dev/null || true; }
# Upstream 1.46.0 engines.node is ^26.15.0.
is_supported_node() {
    local ver major minor patch
    ver="$(node_version_of "$1")"
    [[ "$ver" =~ ^v([0-9]+)\.([0-9]+)\.([0-9]+) ]] || return 1
    major="${BASH_REMATCH[1]}"
    minor="${BASH_REMATCH[2]}"
    patch="${BASH_REMATCH[3]}"
    (( major == 26 )) || return 1
    (( minor > 15 || (minor == 15 && patch >= 0) )) || return 1
}

# 1. explicit override, 2. anything on PATH, 3. common version managers.
NODE_BIN="${NODE_BIN:-}"
if [[ -z "$NODE_BIN" ]]; then
    while IFS= read -r candidate; do
        [[ -n "$candidate" && -x "$candidate" ]] || continue
        if is_supported_node "$candidate"; then NODE_BIN="$candidate"; break; fi
    done < <(command -v node 2>/dev/null || true)
fi
if [[ -z "$NODE_BIN" ]]; then
    MISE_DATA_DIR="${MISE_DATA_DIR:-$HOME/.local/share/mise}"
    NVM_DIR="${NVM_DIR:-$HOME/.nvm}"
    FNM_DIR="${FNM_DIR:-$HOME/.fnm}"
    VOLTA_HOME="${VOLTA_HOME:-$HOME/.volta}"
    ASDF_DATA_DIR="${ASDF_DATA_DIR:-$HOME/.asdf}"
    shopt -s nullglob
    for candidate in \
        "$MISE_DATA_DIR"/installs/node/26*/bin/node \
        "$NVM_DIR"/versions/node/v26*/bin/node \
        "$FNM_DIR"/node_versions/v26*/bin/node \
        "$VOLTA_HOME"/tools/node/26*/bin/node \
        "$ASDF_DATA_DIR"/installs/nodejs/26*/bin/node \
        /usr/local/node26/bin/node \
        /usr/local/bin/node /usr/bin/node; do
        [[ -x "$candidate" ]] || continue
        if is_supported_node "$candidate"; then NODE_BIN="$candidate"; break; fi
    done
    shopt -u nullglob
fi
if [[ -z "$NODE_BIN" ]]; then
    die "node 26.15.0 or later in the 26 line not found. Install Node.js 26.15.0, or set NODE_BIN=/path/to/node26"
fi
[[ -x "$NODE_BIN" ]] || die "NODE_BIN is not executable: $NODE_BIN"
is_supported_node "$NODE_BIN" || die \
    "node 26.15.0 or later in the 26 line required, got '$(node_version_of "$NODE_BIN")' at $NODE_BIN"

# pnpm: PATH first, then corepack (bundled with node 26).
PNPM_BIN="${PNPM_BIN:-$(command -v pnpm || true)}"
PNPM_PREFIX=''
if [[ -z "$PNPM_BIN" ]]; then
    COREPACK="$(command -v corepack || true)"
    [[ -n "$COREPACK" ]] || die "pnpm not found. Install pnpm 12, or set PNPM_BIN=/path/to/pnpm"
    PNPM_BIN="$COREPACK"
    PNPM_PREFIX='pnpm'
fi

NODE_BIN_DIR="$(dirname "$NODE_BIN")"
node_run() { "$NODE_BIN" "$@"; }

# The sparse checkout leaves 8 upstream patches unused (pnpm 12 treats that as
# a hard error). NODE_BIN_DIR is prepended so pnpm's shebang also uses node 26.
pnpm_run() {
    ( cd "$UP_DIR" && PATH="$NODE_BIN_DIR:$PATH" \
        PNPM_CONFIG_ALLOW_UNUSED_PATCHES=true \
        "$PNPM_BIN" --config.verify-deps-before-run=false $PNPM_PREFIX "$@" 2>&1 | dim_pipe )
}

# --- Refs and catalog -----------------------------------------------------

version_of() { printf '%s' "${1#proton-pass@}"; }

version_gt() {
    local a b first
    a="$(version_of "$1")"
    b="$(version_of "$2")"
    first="$(printf '%s\n%s\n' "$a" "$b" | sort -V | head -1)"
    [[ "$first" != "$a" ]]
}

catalog_file() { printf '%s/%s.json' "$CATALOG_DIR" "$1"; }

is_supported_ref() {
    local ref="${1:-}"
    [[ "$ref" == proton-pass@* ]] && [[ -f "$(catalog_file "$ref")" ]]
}

list_catalog_tags() {
    shopt -s nullglob
    local files=("$CATALOG_DIR"/*.json)
    for file in "${files[@]}"; do basename "$file" .json; done | sort -V -r
    shopt -u nullglob
}

# Verify the catalog exists, every patch hash matches, and up/ is at the pinned commit.
verify_catalog() {
    local tag="${1:-}"
    [[ -n "$tag" ]] || die "no catalog tag given"
    local file
    file="$(catalog_file "$tag")"
    [[ -f "$file" ]] || die "no catalog entry for '$tag' at $file — unsupported tag"

    node_run - "$file" "$PATCH_DIR" <<'NODE'
const fs = require('fs');
const crypto = require('crypto');
const path = require('path');
const [file, patchDir] = process.argv.slice(2);
const catalog = JSON.parse(fs.readFileSync(file, 'utf8'));
const bad = [];
if (catalog.tag !== path.basename(file, '.json')) bad.push(`tag mismatch: ${catalog.tag}`);
for (const entry of catalog.patches || []) {
    const target = path.join(patchDir, entry.file);
    if (!fs.existsSync(target)) { bad.push(`missing patch: ${entry.file}`); continue; }
    const hash = crypto.createHash('sha256').update(fs.readFileSync(target)).digest('hex');
    if (hash !== entry.sha256) bad.push(`hash drift: ${entry.file}`);
}
if (bad.length) { console.error('Catalog verification failed:', bad.join('; ')); process.exitCode = 1; }
NODE

    if [[ -d "$UP_DIR/.git" ]]; then
        local current_sha pinned_sha
        current_sha="$("$GIT_BIN" -C "$UP_DIR" rev-parse HEAD)"
        pinned_sha="$(node_run - "$file" <<'NODE'
const fs = require('fs');
console.log(JSON.parse(fs.readFileSync(process.argv[2], 'utf8')).upstreamSha);
NODE
)"
        [[ "$current_sha" == "$pinned_sha" ]] || die \
            "up/ is at $current_sha but catalog pins $pinned_sha — re-run setup for $tag"
    fi
    local patch_count
    patch_count="$(node_run - "$file" <<'NODE'
const fs = require('fs');
console.log(JSON.parse(fs.readFileSync(process.argv[2], 'utf8')).patches.length);
NODE
)"
    log "catalog verified for $tag ($patch_count patches)"
}

# After patching: prove the working tree contains exactly the reviewed files at
# the reviewed hashes, not merely patches that happened to apply.
verify_source() {
    local tag="${1:-}"
    local target="${2:-$BUILD_TARGET}"
    local file
    file="$(catalog_file "$tag")"
    [[ -f "$file" ]] || die "no catalog entry for '$tag'"
    node_run - "$file" "$UP_DIR" "$target" <<'NODE'
const fs = require('fs');
const path = require('path');
const cp = require('child_process');
const [file, upDir, target] = process.argv.slice(2);
const catalog = JSON.parse(fs.readFileSync(file, 'utf8'));
const expected = Object.keys(catalog.sourceHashes || {}).sort();
const tracked = cp
    .execFileSync('git', ['-C', upDir, 'diff', 'HEAD', '--name-only'], { encoding: 'utf8' })
    .trim().split('\n').filter(Boolean);
const bad = [];
if (!(catalog.targets || ['chrome']).includes(target)) bad.push(`target not in catalog: ${target}`);
const untracked = cp
    .execFileSync('git', ['-C', upDir, 'ls-files', '--others', '--exclude-standard'], { encoding: 'utf8' })
    .trim().split('\n').filter(Boolean)
    .filter((name) => name !== '.fork-ref' && name !== '.fork-applied');
const flagged = cp
    .execFileSync('git', ['-C', upDir, 'ls-files', '-v'], { encoding: 'utf8', maxBuffer: 1 << 28 })
    .split('\n').filter((line) => /^[a-z] /.test(line) || (line.startsWith('S ') && fs.existsSync(path.join(upDir, line.slice(2)))));
if (flagged.length) bad.push('assume-unchanged/skip-worktree files: ' + flagged.slice(0, 5).join(', '));
const ignoredSource = cp
    .execFileSync('git', ['-C', upDir, 'ls-files', '--others', '-i', '--exclude-standard'], { encoding: 'utf8', maxBuffer: 1 << 28 })
    .trim().split('\n').filter(Boolean)
    .filter((name) => /^(applications|packages)\/[^/]+\/(src|lib)\//.test(name) && !name.includes('node_modules'));
if (ignoredSource.length) bad.push('ignored source files: ' + ignoredSource.slice(0, 5).join(', '));
const suspiciousUntracked = untracked.filter((name) => /^(applications|packages|patches|src|lib)\//.test(name));
if (suspiciousUntracked.length) bad.push('untracked source files: ' + suspiciousUntracked.join(','));
const actual = [...new Set([...tracked, ...untracked])].sort();
if (JSON.stringify(actual) !== JSON.stringify(expected)) {
    bad.push(`changed files: expected ${expected.join(',')} got ${actual.join(',')}`);
}
for (const name of expected) {
    const target = path.join(upDir, name);
    if (!fs.existsSync(target)) { bad.push(`missing: ${name}`); continue; }
    const hash = require('crypto').createHash('sha256').update(fs.readFileSync(target)).digest('hex');
    if (hash !== catalog.sourceHashes[name]) bad.push(`source drift: ${name}`);
}
if (bad.length) { console.error('Source verification failed:', bad.join('; ')); process.exitCode = 1; }
NODE
    log "source verified for $tag ($target)"
}

assert_supported_ref() {
    local ref="${1:-}"
    [[ -n "$ref" ]] || die "no ref given"
    if [[ "$ref" == "HEAD" ]]; then
        warn "HEAD is unpinned; patches are validated against $PROTON_MAX_REF"
        return 0
    fi
    is_supported_ref "$ref" || die \
        "no catalog for '$ref' — only tags with patches/catalog/<tag>.json are supported (see 'scripts/patcher.sh list')"
    if version_gt "$ref" "$PROTON_MAX_REF" && [[ "${PROTON_ALLOW_UNTESTED:-0}" != 1 ]]; then
        die "ref $ref is newer than the validated $PROTON_MAX_REF. Verify patches first (or set PROTON_ALLOW_UNTESTED=1)."
    fi
}
