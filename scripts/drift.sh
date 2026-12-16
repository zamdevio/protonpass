#!/usr/bin/env bash
# Upstream drift watcher: keeps exactly one GitHub issue per unhandled Proton Pass
# release and tells the owner through GitHub's own notifications. Run by
# .github/workflows/upstream-drift.yml; safe to run by hand with DRY_RUN=1.
#
# Reads PROTON_MAX_REF from config/fork.conf and the newer upstream tags from
# scripts/upstream.sh. Never downloads, merges or edits repository files.
set -euo pipefail

for arg in "$@"; do
    case "$arg" in
        -h|--help)
            cat <<'EOF'
Usage: scripts/drift.sh

Check for Proton Pass releases newer than PROTON_MAX_REF and update the
upstream-drift issue. Set DRY_RUN=1 to report without writing.

Options:
  -h, --help   Show this help.
EOF
            exit 0
            ;;
        *) printf 'drift: unknown argument: %s (try --help)\n' "$arg" >&2; exit 1 ;;
    esac
done

ROOT="${FORK_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"

GH_BIN="${GH_BIN:-gh}"
UPSTREAM_BIN="${UPSTREAM_BIN:-$ROOT/scripts/upstream.sh}"
REPO="${GITHUB_REPOSITORY:-zamdevio/protonpass}"
OWNER="${DRIFT_OWNER:-zamdevio}"
LABEL=upstream-drift
DRY_RUN="${DRY_RUN:-0}"
REMIND_SECS="${DRIFT_REMIND_SECS:-302400}"      # 84 hours
BACKOFFS="${DRIFT_BACKOFFS:-10 30 60}"          # seconds slept before each retry
SLEEP_BIN="${DRIFT_SLEEP_BIN:-sleep}"
CLONE_URL="${CLONE_URL:-https://github.com/ProtonMail/WebClients.git}"
SUMMARY_FILE="${GITHUB_STEP_SUMMARY:-}"
TAG_RE='^proton-pass@[0-9]+\.[0-9]+\.[0-9]+$'
REMINDER_MARKER='<!-- upstream-drift:reminder -->'

die() { printf 'drift: %s\n' "$*" >&2; exit 1; }
say() { printf 'drift: %s\n' "$*" >&2; }

now_epoch() { if [[ -n "${DRIFT_NOW:-}" ]]; then printf '%s' "$DRIFT_NOW"; else date -u +%s; fi; }
stamp() { date -u -d "@$(now_epoch)" '+%Y-%m-%d %H:%M UTC'; }
ver_of() { printf '%s' "${1#proton-pass@}"; }
# True when version $1 is strictly newer than version $2 (bare X.Y.Z).
ver_gt() { [[ "$1" != "$2" && "$(printf '%s\n%s\n' "$1" "$2" | sort -V | tail -1)" == "$1" ]]; }

PIN="${PROTON_MAX_REF:-}"
if [[ -z "$PIN" ]]; then
    PIN="$(sed -n 's/^PROTON_MAX_REF=\([^[:space:]#]*\).*/\1/p' "$ROOT/config/fork.conf" | tail -1)"
fi
[[ "$PIN" =~ $TAG_RE ]] || die "PROTON_MAX_REF is missing or malformed: '${PIN}'"
PIN_VER="$(ver_of "$PIN")"

REPO_URL="${CLONE_URL%.git}"
SHORT_SHA="$(printf '%s' "${GITHUB_SHA:-$(git -C "$ROOT" rev-parse HEAD 2>/dev/null || echo unknown)}" | cut -c1-7)"

ACTIONS=()
record() { ACTIONS+=("$1"); say "$1"; }
# Every GitHub write goes through here, so DRY_RUN can never write.
gh_write() {
    if [[ "$DRY_RUN" == 1 ]]; then say "[dry run] would run: gh $*"; return 0; fi
    "$GH_BIN" "$@"
}

NEWEST='' BEHIND=0 CHECKED="$(stamp)"
join_actions() {
    local out='' item
    for item in "${ACTIONS[@]}"; do out+="${out:+; }$item"; done
    printf '%s' "${out:-none}"
}
# shellcheck disable=SC2016  # backticks are literal markdown
write_summary() {
    local mode='' newest_cell='none newer than the pin'
    [[ "$DRY_RUN" == 1 ]] && mode=' (dry run, nothing written)'
    [[ -n "$NEWEST" ]] && newest_cell="\`$NEWEST\`"
    summary() {
        printf '### upstream-drift%s\n\n' "$mode"
        printf '| | |\n|---|---|\n'
        printf '| Pinned baseline | `%s` |\n' "$PIN"
        printf '| Newest upstream | %s |\n' "$newest_cell"
        printf '| Versions behind | %s |\n' "$BEHIND"
        printf '| Checked at | %s |\n' "$CHECKED"
        printf '| Action | %s |\n' "$(join_actions)"
    }
    if [[ -n "$SUMMARY_FILE" ]]; then
        summary >> "$SUMMARY_FILE"
    else
        summary
    fi
}

# --- 1. Look up newer tags; retry, then fail red ---------------------------------
lookup() {
    local attempt=0 out delay
    local -a delays
    read -r -a delays <<< "$BACKOFFS"
    while true; do
        if out="$("$UPSTREAM_BIN")"; then
            printf '%s' "$out"
            return 0
        fi
        if (( attempt >= ${#delays[@]} )); then return 1; fi
        delay="${delays[$attempt]}"
        attempt=$((attempt + 1))
        say "tag lookup failed; retry $attempt of ${#delays[@]} in ${delay}s"
        "$SLEEP_BIN" "$delay"
    done
}

if ! raw="$(lookup)"; then
    ACTIONS=("FAILED: could not list upstream tags from $CLONE_URL after retries")
    write_summary
    die "could not list upstream tags from $CLONE_URL after retries"
fi

mapfile -t newer < <(printf '%s' "$raw" | sed '/^[[:space:]]*$/d' | sort -u -V)
for tag in "${newer[@]}"; do
    [[ "$tag" =~ $TAG_RE ]] || { ACTIONS=("FAILED: unexpected tag from lookup")
        write_summary; die "unexpected tag from lookup: '${tag}'"; }
done
BEHIND=${#newer[@]}
if (( BEHIND > 0 )); then NEWEST="${newer[-1]}"; fi
NEWEST_VER=''; [[ -n "$NEWEST" ]] && NEWEST_VER="$(ver_of "$NEWEST")"

# --- 2. Existing drift issues ------------------------------------------------------
# Lines: number <TAB> state <TAB> version <TAB> createdAt. Identified by label plus
# the hidden marker in the body, never by title.
issues="$("$GH_BIN" issue list -R "$REPO" --label "$LABEL" --state all --limit 100 \
    --json number,state,body,createdAt)"
table="$(printf '%s' "$issues" | jq -r '.[] |
    (.body | capture("<!-- upstream-drift:proton-pass@(?<v>[0-9]+\\.[0-9]+\\.[0-9]+) -->") // empty) as $m |
    [.number, .state, $m.v, .createdAt] | @tsv')"

issue_field() { # <version> <column 1-4>; first match, empty when none
    printf '%s\n' "$table" | awk -F'\t' -v v="$1" -v c="$2" '$3 == v { print $c; exit }'
}
issue_body() { printf '%s' "$issues" | jq -r --argjson n "$1" '.[] | select(.number == $n) | .body'; }

# shellcheck disable=SC2016
newer_list_md() { local t; for t in "${newer[@]}"; do printf -- '- [`%s`](%s/tree/%s)\n' "$t" "$REPO_URL" "$t"; done; }

tag_date() { # best effort, GitHub-hosted upstream only; empty on any problem
    [[ "$REPO_URL" == https://github.com/* ]] || return 0
    "$GH_BIN" api "repos/${REPO_URL#https://github.com/}/commits/${1/@/%40}" \
        --jq '.commit.committer.date[:10]' 2>/dev/null || true
}

new_body() { # <newest tag>
    local tag="$1" date_line=''
    local date; date="$(tag_date "$tag")"
    [[ -n "$date" ]] && date_line="- Tag date: ${date}"$'\n'
    cat <<BODY
<!-- upstream-drift:${tag} -->
@${OWNER} Proton published \`${tag}\`, newer than this fork's validated baseline \`${PIN}\`.

- Newest upstream: [\`${tag}\`](${REPO_URL}/tree/${tag})
- Behind the pin: ${BEHIND} version(s)
${date_line}
Every version newer than the pin:

$(newer_list_md)

Next steps (manual - the fork patches are anchored to the pinned upstream):
1. \`scripts/patcher.sh run ${tag} --force\` and see which patches or seams drift.
2. Update \`patches/switcher/latest/\` (and freeze it as \`patches/switcher/<new-tag>/\`) and \`patches/catalog/${tag}.json\`.
3. Bump \`PROTON_MAX_REF\` in \`config/fork.conf\` only once the pipeline is green.

Last checked: ${CHECKED}

This issue is informational; nothing was downloaded or merged. It closes itself once the pin reaches this version.
BODY
}

close_with() { # <number> <comment>
    gh_write issue comment "$1" -R "$REPO" --body "$2"
    gh_write issue close "$1" -R "$REPO"
}

# --- 3. Open or find the issue for the newest version ----------------------------
NEWEST_NUMBER=''
if [[ -n "$NEWEST" ]]; then
    state="$(issue_field "$NEWEST_VER" 2)"
    number="$(issue_field "$NEWEST_VER" 1)"
    if [[ -z "$number" ]]; then
        gh_write label create "$LABEL" -R "$REPO" --force \
            --description "A newer Proton Pass release is waiting to be validated" --color d93f0b
        body_file="$(mktemp)"; new_body "$NEWEST" > "$body_file"
        out="$(gh_write issue create -R "$REPO" --title "Upstream ${NEWEST} is available" \
            --label "$LABEL" --assignee "$OWNER" --body-file "$body_file")"
        rm -f "$body_file"
        NEWEST_NUMBER="$(printf '%s' "$out" | sed -n 's#.*/issues/\([0-9][0-9]*\).*#\1#p' | tail -1)"
        record "opened issue ${NEWEST_NUMBER:+#$NEWEST_NUMBER }for $NEWEST (assigned to @$OWNER, mentioned)"
    elif [[ "$state" == OPEN ]]; then
        NEWEST_NUMBER="$number"
        # Silent daily touch: edit the Last-checked line only. Edits do not notify.
        body_file="$(mktemp)"
        issue_body "$number" | sed "s/^Last checked: .*/Last checked: ${CHECKED}/" > "$body_file"
        gh_write issue edit "$number" -R "$REPO" --body-file "$body_file"
        rm -f "$body_file"
        record "updated Last checked on #$number (silent)"
        # Reminder at most every 84h, from creation or the last bot reminder.
        last="$(issue_field "$NEWEST_VER" 4)"
        reminded="$("$GH_BIN" issue view "$number" -R "$REPO" --json comments --jq \
            "[.comments[] | select(.body | contains(\"$REMINDER_MARKER\")) | .createdAt] | max // empty")"
        [[ -n "$reminded" ]] && last="$reminded"
        age=$(( $(now_epoch) - $(date -u -d "$last" +%s) ))
        if (( age >= REMIND_SECS )); then
            days=$(( ( $(now_epoch) - $(date -u -d "$(issue_field "$NEWEST_VER" 4)" +%s) ) / 86400 ))
            gh_write issue comment "$number" -R "$REPO" --body "$(cat <<REMIND
${REMINDER_MARKER}
@${OWNER} Reminder: \`${NEWEST}\` is still unhandled after ${days} day(s). The pin is \`${PIN}\`, ${BEHIND} version(s) behind. Last checked: ${CHECKED}.
REMIND
)"
            record "posted a reminder on #$number (mentions @$OWNER)"
        fi
    else
        record "#$number for $NEWEST was closed by hand; leaving it closed"
    fi
fi

# --- 4. Close what is resolved or superseded --------------------------------------
# Every other open drift issue is closed: resolved when the pin reached its version,
# superseded when a newer version has its own issue. At most one stays open.
while IFS=$'\t' read -r number state version _; do
    [[ "$state" == OPEN && -n "$version" ]] || continue
    [[ "$version" != "$NEWEST_VER" ]] || continue
    if ! ver_gt "$version" "$PIN_VER"; then
        close_with "$number" "Resolved: pin bumped to ${PIN} in ${SHORT_SHA}."
        record "closed #$number (resolved, pin is $PIN)"
    elif [[ -n "$NEWEST" ]]; then
        close_with "$number" "Superseded by \`${NEWEST}\`${NEWEST_NUMBER:+ (#$NEWEST_NUMBER)}."
        record "closed #$number (superseded by $NEWEST)"
    fi
done <<< "$table"

if (( ${#ACTIONS[@]} == 0 )); then
    if [[ -z "$NEWEST" ]]; then record "up to date, nothing to do"; else record "no action needed"; fi
fi
write_summary
