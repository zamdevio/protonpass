#!/usr/bin/env bash
# shellcheck disable=SC2016,SC2034  # check() takes single-quoted code on purpose; RC is read by it
# Offline tests for scripts/drift.sh. A stub `gh` records every call and a stub
# upstream lister returns canned tags, so nothing touches the network or GitHub.
# Usage: scripts/drifttest.sh        (exit 0 when every check passes)
set -uo pipefail

for arg in "$@"; do
    case "$arg" in
        -h|--help)
            cat <<'EOF'
Usage: scripts/drifttest.sh

Run the offline drift watcher checks. Exit 0 when every check passes.

Options:
  -h, --help   Show this help.
EOF
            exit 0
            ;;
        *) printf 'drifttest: unknown argument: %s (try --help)\n' "$arg" >&2; exit 1 ;;
    esac
done

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
PASS=0 FAIL=0

NOW_ISO='2026-12-08T06:17:00Z'
NOW="$(date -u -d "$NOW_ISO" +%s)"
hours_ago() { date -u -d "@$((NOW - $1 * 3600))" '+%Y-%m-%dT%H:%M:%SZ'; }

cat > "$WORK/gh" <<'STUB'
#!/usr/bin/env bash
# Stub gh: log the call, answer reads from $MOCK files, accept writes.
args=("$@")
printf '%s\n' "${args[*]}" | tr '\n' ' ' >> "$MOCK/calls"; printf '\n' >> "$MOCK/calls"
jqexpr=''; bodyfile=''; prev=''
for a in "${args[@]}"; do
    [[ "$prev" == --jq ]] && jqexpr="$a"
    [[ "$prev" == --body-file ]] && bodyfile="$a"
    [[ "$prev" == --body ]] && printf '%s\n----\n' "$a" >> "$MOCK/comment_bodies"
    prev="$a"
done
case "${args[0]} ${args[1]:-}" in
    "issue list") cat "$MOCK/issues.json" ;;
    "issue view") f="$MOCK/comments_${args[2]}.json"; [[ -f "$f" ]] || f="$MOCK/nocomments.json"
                  jq -r "$jqexpr" "$f" ;;
    "issue create") cp "$bodyfile" "$MOCK/created_body"; echo "https://github.com/zamdevio/protonpass/issues/99" ;;
    "issue edit") cp "$bodyfile" "$MOCK/edited_body" ;;
    "api "*) echo 2026-12-01 ;;
esac
exit 0
STUB
cat > "$WORK/upstream" <<'STUB'
#!/usr/bin/env bash
echo x >> "$MOCK/upstream_calls"
n=$(wc -l < "$MOCK/upstream_calls")
if [[ -f "$MOCK/upstream_fail_until" ]] && (( n <= $(cat "$MOCK/upstream_fail_until") )); then exit 1; fi
cat "$MOCK/upstream.out"
STUB
cat > "$WORK/sleep" <<'STUB'
#!/usr/bin/env bash
echo "$1" >> "$MOCK/sleeps"
STUB
chmod +x "$WORK/gh" "$WORK/upstream" "$WORK/sleep"

# issue <number> <OPEN|CLOSED> <version> <createdAt>
issue_json() {
    jq -n --argjson n "$1" --arg s "$2" --arg v "$3" --arg c "$4" '{number:$n,state:$s,createdAt:$c,
        body:("<!-- upstream-drift:proton-pass@" + $v + " -->\n@zamdevio body\n\nLast checked: 2026-12-07 06:17 UTC\n\nfooter")}'
}

# scenario <name> <pin> <upstream output, \n separated> [issue json ...]
setup() {
    export MOCK="$WORK/m"; rm -rf "$MOCK"; mkdir -p "$MOCK"
    : > "$MOCK/calls"
    printf '%b' "$3" > "$MOCK/upstream.out"
    echo '{"comments":[]}' > "$MOCK/nocomments.json"
    shift 3
    if (( $# )); then printf '%s\n' "$@" | jq -s . > "$MOCK/issues.json"; else echo '[]' > "$MOCK/issues.json"; fi
    : > "$MOCK/summary"
}
CUR_PIN=proton-pass@1.46.0
run() {
    PROTON_MAX_REF="$CUR_PIN" GH_BIN="$WORK/gh" UPSTREAM_BIN="$WORK/upstream" DRIFT_SLEEP_BIN="$WORK/sleep" \
    DRIFT_NOW="$NOW" GITHUB_STEP_SUMMARY="$MOCK/summary" GITHUB_SHA=abcdef1234567 GITHUB_REPOSITORY=zamdevio/protonpass \
    DRIFT_BACKOFFS="${DRIFT_BACKOFFS:-10 30 60}" DRY_RUN="${DRY_RUN:-0}" \
    bash "$ROOT/scripts/drift.sh" > "$MOCK/out" 2>&1
    RC=$?
}

ok()   { PASS=$((PASS + 1)); printf '  ok   %s\n' "$1"; }
bad()  { FAIL=$((FAIL + 1)); printf '  FAIL %s\n' "$1"; }
check() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }
calls_have()  { grep -Eq -- "$1" "$MOCK/calls"; }
writes()      { grep -Ec '^(issue (create|edit|comment|close)|label )' "$MOCK/calls"; }
section() { printf '\n%s\n' "$1"; }

section "1. up to date, nothing open"
setup t 1.46.0 ''
run
check "exit 0" '[[ $RC -eq 0 ]]'
check "no writes" '[[ $(writes) -eq 0 ]]'
check "summary says nothing newer" 'grep -q "none newer than the pin" "$MOCK/summary"'

section "2. new version, no issue yet"
setup t 1.46.0 'proton-pass@1.47.0\nproton-pass@1.47.1\n'
run
check "exit 0" '[[ $RC -eq 0 ]]'
check "label created idempotently (--force)" 'calls_have "^label create upstream-drift .*--force"'
check "issue created for newest, assigned to zamdevio" 'calls_have "^issue create .*--title Upstream proton-pass@1.47.1 is available .*--assignee zamdevio"'
check "issue carries the upstream-drift label" 'calls_have "^issue create .*--label upstream-drift"'
check "body mentions @zamdevio" 'grep -q "^@zamdevio " "$MOCK/created_body"'
check "body has hidden marker" 'grep -qF "<!-- upstream-drift:proton-pass@1.47.1 -->" "$MOCK/created_body"'
check "body lists all newer versions" 'grep -q "proton-pass@1.47.0" "$MOCK/created_body" && grep -q "proton-pass@1.47.1" "$MOCK/created_body"'
check "body links the upstream tag" 'grep -q "github.com/ProtonMail/WebClients/tree/proton-pass@1.47.1" "$MOCK/created_body"'
check "body says 2 versions behind" 'grep -q "Behind the pin: 2" "$MOCK/created_body"'
check "body has tag date" 'grep -q "Tag date: 2026-12-01" "$MOCK/created_body"'
check "body has the three steps and Last checked" 'grep -q "^3. " "$MOCK/created_body" && grep -q "^Last checked: 2026-12-08 06:17 UTC" "$MOCK/created_body"'
check "body says informational" 'grep -q "informational; nothing was downloaded or merged" "$MOCK/created_body"'
check "no close/comment" '! calls_have "^issue (close|comment)"'

section "3. same version, issue open for 10h: silent edit only"
setup t 1.46.0 'proton-pass@1.47.0\n' "$(issue_json 7 OPEN 1.47.0 "$(hours_ago 10)")"
run
check "exit 0" '[[ $RC -eq 0 ]]'
check "body edited" 'calls_have "^issue edit 7 .*--body-file"'
check "only Last checked changed" '[[ "$(grep "^Last checked" "$MOCK/edited_body")" == "Last checked: 2026-12-08 06:17 UTC" ]] && grep -q "^footer" "$MOCK/edited_body"'
check "no comment, no create" '! calls_have "^issue (comment|create|close)"'

section "4. same version, open 90h, never reminded: reminder"
setup t 1.46.0 'proton-pass@1.47.0\n' "$(issue_json 7 OPEN 1.47.0 "$(hours_ago 90)")"
run
check "reminder comment posted" 'calls_have "^issue comment 7 "'
check "reminder carries marker" 'grep -qF "<!-- upstream-drift:reminder -->" "$MOCK/comment_bodies"'
check "reminder mentions @zamdevio" 'grep -q "^@zamdevio Reminder" "$MOCK/comment_bodies"'
check "reminder says days open" 'grep -q "3 day(s)" "$MOCK/comment_bodies"'

section "5. reminded 20h ago: throttled; reminded 90h ago: reminder"
setup t 1.46.0 'proton-pass@1.47.0\n' "$(issue_json 7 OPEN 1.47.0 "$(hours_ago 200)")"
jq -n --arg c "$(hours_ago 20)" '{comments:[{createdAt:"2026-12-01T00:00:00Z",body:"hi"},{createdAt:$c,body:"<!-- upstream-drift:reminder -->\nold"}]}' > "$MOCK/comments_7.json"
run
check "no reminder inside 84h" '! calls_have "^issue comment"'
check "daily edit still happens" 'calls_have "^issue edit 7 "'
setup t 1.46.0 'proton-pass@1.47.0\n' "$(issue_json 7 OPEN 1.47.0 "$(hours_ago 200)")"
jq -n --arg c "$(hours_ago 90)" '{comments:[{createdAt:$c,body:"<!-- upstream-drift:reminder -->\nold"}]}' > "$MOCK/comments_7.json"
run
check "reminder after 84h" 'calls_have "^issue comment 7 "'
check "mention on reminder" 'grep -q "^@zamdevio Reminder" "$MOCK/comment_bodies"'

section "6. newer version supersedes the open issue"
setup t 1.46.0 'proton-pass@1.47.0\nproton-pass@1.48.0\n' "$(issue_json 7 OPEN 1.47.0 "$(hours_ago 30)")"
run
check "new issue opened for 1.48.0 and assigned" 'calls_have "^issue create .*proton-pass@1.48.0 is available .*--assignee zamdevio"'
check "old issue commented Superseded" 'calls_have "^issue comment 7 .*Superseded by"'
check "old issue closed" 'calls_have "^issue close 7 "'
check "superseded comment links new issue" 'grep -q "Superseded by .proton-pass@1.48.0. (#99)" "$MOCK/comment_bodies"'
check "new issue is created before the old one is closed" '[[ $(grep -n "^issue create" "$MOCK/calls" | cut -d: -f1) -lt $(grep -n "^issue close 7" "$MOCK/calls" | cut -d: -f1) ]]'

section "7. pin bumped: issue resolved and closed"
CUR_PIN=proton-pass@1.47.0
setup t 1.47.0 '' "$(issue_json 7 OPEN 1.47.0 "$(hours_ago 30)")"
run
check "resolved comment names pin and short sha" 'grep -q "Resolved: pin bumped to proton-pass@1.47.0 in abcdef1" "$MOCK/comment_bodies"'
check "issue closed" 'calls_have "^issue close 7 "'
check "nothing else written" '[[ $(writes) -eq 2 ]]'
CUR_PIN=proton-pass@1.46.0

section "8. hand-closed issue for the same version: leave it"
setup t 1.46.0 'proton-pass@1.47.0\n' "$(issue_json 7 CLOSED 1.47.0 "$(hours_ago 300)")"
run
check "exit 0" '[[ $RC -eq 0 ]]'
check "no writes (not reopened, no new issue)" '[[ $(writes) -eq 0 ]]'
check "summary notes it" 'grep -q "closed by hand" "$MOCK/summary"'

section "9. hand-closed older version, newer one appears: new issue"
setup t 1.46.0 'proton-pass@1.47.0\nproton-pass@1.48.0\n' "$(issue_json 7 CLOSED 1.47.0 "$(hours_ago 300)")"
run
check "issue opened for 1.48.0" 'calls_have "^issue create .*proton-pass@1.48.0 is available"'
check "closed one untouched" '! calls_have "^issue (reopen|close|comment) 7"'

section "10. lookup fails every time: retries 10/30/60 then fails red"
setup t 1.46.0 ''
echo 99 > "$MOCK/upstream_fail_until"
run
check "exit non-zero" '[[ $RC -ne 0 ]]'
check "4 attempts (1 + 3 retries)" '[[ $(wc -l < "$MOCK/upstream_calls") -eq 4 ]]'
check "backoff 10 30 60" '[[ "$(tr "\n" " " < "$MOCK/sleeps")" == "10 30 60 " ]]'
check "no GitHub call at all" '[[ ! -s "$MOCK/calls" ]]'
check "summary records the failure" 'grep -q "FAILED" "$MOCK/summary"'

section "11. lookup fails once, then recovers"
setup t 1.46.0 ''
echo 1 > "$MOCK/upstream_fail_until"
run
check "exit 0" '[[ $RC -eq 0 ]]'
check "2 attempts, one 10s sleep" '[[ $(wc -l < "$MOCK/upstream_calls") -eq 2 && "$(cat "$MOCK/sleeps")" == 10 ]]'

section "12. unexpected tag from the lookup is rejected"
setup t 1.46.0 'proton-pass@1.47.0; rm -rf\n'
run
check "exit non-zero" '[[ $RC -ne 0 ]]'
check "no writes" '[[ $(writes) -eq 0 ]]'

section "13. dry run: new version, writes nothing"
setup t 1.46.0 'proton-pass@1.47.0\n'
DRY_RUN=1 run
check "exit 0" '[[ $RC -eq 0 ]]'
check "no write calls reached gh" '[[ $(writes) -eq 0 ]]'
check "output says what it would do" 'grep -q "\[dry run\] would run: gh issue create" "$MOCK/out"'
check "summary marked dry run" 'grep -q "dry run, nothing written" "$MOCK/summary"'
setup t 1.46.0 'proton-pass@1.47.0\n' "$(issue_json 7 OPEN 1.47.0 "$(hours_ago 90)")"
DRY_RUN=1 run
check "dry run on open issue: still no writes" '[[ $(writes) -eq 0 ]]'

printf '\n%d passed, %d failed\n' "$PASS" "$FAIL"
(( FAIL == 0 ))
