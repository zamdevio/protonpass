#!/usr/bin/env bash
# Build the GitHub Release body for a fork-* tag.
# Sources, in order:
#   1. CHANGELOG.md section for that fork tag (per-release delta)
#   2. patches/switcher/<pin>/NOTES.md (what the patch set is)
#   3. Generated downloads table + packaging/INSTALL.md (single packaging doc)
#
# Preview locally with the same command the release workflow uses.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"

show_help() {
    cat <<'EOF'
Usage: scripts/releasenotes.sh <fork-tag> [--check]

Print the GitHub Release body for a fork tag to stdout.

  --check   Fail if NOTES.md or packaging/INSTALL.md is missing.
            Always fails when the fork tag cannot map to a pin.

The upstream pin is derived from the fork tag:
  fork-1.46.0      -> proton-pass@1.46.0
  fork-1.46.0-r1   -> proton-pass@1.46.0

NOTES.md is read from patches/switcher/<pin>/NOTES.md when that frozen
note exists, otherwise from patches/switcher/latest/NOTES.md when the
pin is the current PROTON_MAX_REF.

packaging/INSTALL.md is the only packaging doc. It ships inside each
release zip and is also included in the release body under Install.
EOF
}

CHECK=0
TAG=""
for arg in "$@"; do
    case "$arg" in
        -h|--help) show_help; exit 0 ;;
        --check) CHECK=1 ;;
        fork-*) TAG="$arg" ;;
        *) die "unknown argument: $arg (try --help)" ;;
    esac
done

[[ -n "$TAG" ]] || die "releasenotes.sh needs a fork tag — see --help"
[[ "$TAG" != "fork-dev" ]] || die "fork-dev is not a releasable tag"

if [[ ! "$TAG" =~ ^fork-([0-9]+\.[0-9]+\.[0-9]+)(-r[0-9]+)?$ ]]; then
    die "tag '$TAG' is not fork-<upstream> or fork-<upstream>-rN"
fi
PIN="proton-pass@${BASH_REMATCH[1]}"

NOTE=""
if [[ -f "$FORK_ROOT/patches/switcher/$PIN/NOTES.md" ]]; then
    NOTE="$FORK_ROOT/patches/switcher/$PIN/NOTES.md"
elif [[ "$PIN" == "$PROTON_MAX_REF" && -f "$FORK_ROOT/patches/switcher/latest/NOTES.md" ]]; then
    NOTE="$FORK_ROOT/patches/switcher/latest/NOTES.md"
fi

INSTALL="$FORK_ROOT/packaging/INSTALL.md"
CHANGELOG="$FORK_ROOT/CHANGELOG.md"

if [[ -z "$NOTE" ]]; then
    die "no NOTES.md for pin $PIN (expected patches/switcher/$PIN/NOTES.md)"
fi
[[ -f "$INSTALL" ]] || die "missing packaging/INSTALL.md"

# Validate the note header the same way patcher view does.
note_tag=""
note_title=""
in_header=0
header_done=0
line_no=0
while IFS= read -r line || [[ -n "$line" ]]; do
    line_no=$((line_no + 1))
    if (( line_no == 1 )); then
        [[ "$line" == "---" ]] || die "note for $PIN is missing its header"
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
(( header_done == 1 )) || die "note for $PIN is missing its header"
[[ -n "$note_title" ]] || die "note for $PIN is missing a title"
[[ "$note_tag" == "$PIN" ]] || die "note tag '$note_tag' does not match $PIN"

if (( CHECK == 1 )); then
    ok "release notes sources ok for $TAG (pin $PIN)"
    exit 0
fi

printf '# %s\n\n' "$TAG"
printf 'Unofficial Proton Pass multi-account fork. Not affiliated with Proton AG.\n\n'
printf 'Upstream pin: `%s`. Baked release tag: `%s`.\n\n' "$PIN" "$TAG"

if [[ -f "$CHANGELOG" ]]; then
    # Accept "## <tag>" or "## <tag> - <date>".
    section="$(awk -v tag="$TAG" '
        $0 == "## " tag || index($0, "## " tag " -") == 1 {grab=1; print; next}
        grab && /^## / {exit}
        grab {print}
    ' "$CHANGELOG" || true)"
    if [[ -n "${section:-}" ]]; then
        printf '%s\n\n' "$section"
    fi
fi

printf '## What this build includes\n\n'
printf '%s\n\n' "$note_title"
awk 'BEGIN { header=0; started=0 }
    NR==1 && $0=="---" { header=1; next }
    header==1 && $0=="---" { header=0; started=1; next }
    started==1 { print }
' "$NOTE"
printf '\n'

printf '## Downloads\n\n'
printf '| Asset | Use |\n'
printf '| --- | --- |\n'
printf '| `protonpass-%s-chrome.zip` | Chrome, Chromium, Edge, or Brave. Unzip and **Load unpacked**. |\n' "$TAG"
printf '| `protonpass-%s-firefox.zip` | Firefox. Unzip and load `manifest.json` as a **temporary add-on**. |\n' "$TAG"
printf '| `chrome-checksums.sha256` / `firefox-checksums.sha256` | Verify the unpacked files before loading. |\n'
printf '| `chrome-build-info.json` / `firefox-build-info.json` | Baked tag, upstream SHA, patch hashes, tool versions. |\n'
printf '\n'
printf 'Each zip includes `INSTALL.md`. `scripts/patcher.sh run` remains the trusted rebuild path.\n\n'

printf '## Install\n\n'
# Skip the H1 from INSTALL.md so the release body keeps one top title.
awk 'NR==1 && /^# / {next} {print}' "$INSTALL"
printf '\n'
