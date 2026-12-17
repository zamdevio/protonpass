#!/usr/bin/env bash
# Offline checks for scripts/forkstatus.sh. No GitHub lookup is made.
set -uo pipefail

for arg in "$@"; do
    case "$arg" in
        -h|--help)
            cat <<'EOF'
Usage: scripts/forkstatustest.sh

Run the offline fork-status checks. Exit 0 when every check passes.

Options:
  -h, --help   Show this help.
EOF
            exit 0
            ;;
        *) printf 'forkstatustest: unknown argument: %s (try --help)\n' "$arg" >&2; exit 1 ;;
    esac
done

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
PASS=0
FAIL=0

check() {
    local name="$1" expect="$2"
    shift 2
    local output status
    set +e
    output="$("$@" 2>&1)"
    status=$?
    set -e
    if [[ "$expect" == pass && $status -eq 0 ]] || [[ "$expect" == fail && $status -ne 0 ]]; then
        PASS=$((PASS + 1))
        printf 'ok  %s\n' "$name"
    else
        FAIL=$((FAIL + 1))
        printf 'not ok  %s (exit %s)\n%s\n' "$name" "$status" "$output"
    fi
}

run() {
    bash "$ROOT/scripts/forkstatus.sh" \
        --status "$WORK/status.json" \
        --previous "$WORK/previous.json" \
        --ack "$WORK/ack" \
        --previous-ack "$WORK/previous.ack" \
        --latest "$1"
}

printf '%s\n' '{"version":1}' > "$WORK/previous.json"
printf '%s\n' '{"version":1}' > "$WORK/status.json"
: > "$WORK/previous.ack"
rm -f "$WORK/ack"
check 'unchanged file' pass run 'fork-1.45.0'

printf '%s\n' '{"version":2}' > "$WORK/status.json"
check 'invalid schema' fail run 'fork-1.45.0'

printf '%s\n' '{"version":1,"security":{"blockAtOrBelow":"fork-1.45.0","severity":"high","action":"require-update","message":"Install the fixed release."}}' > "$WORK/previous.json"
printf '%s\n' '{"version":1,"security":{"blockAtOrBelow":"fork-1.45.0","severity":"high","action":"require-update","message":"Install the fixed release now."}}' > "$WORK/status.json"
check 'message-only edit of an existing lock' pass run 'fork-1.45.0'

printf '%s\n' '{"version":1}' > "$WORK/status.json"
check 'clearing a flag' pass run 'fork-1.45.0'

printf '%s\n' '{"version":1}' > "$WORK/previous.json"
printf '%s\n' '{"version":1,"security":{"blockAtOrBelow":"fork-1.44.0","severity":"high","action":"require-update","message":"Older builds only."}}' > "$WORK/status.json"
check 'high flag below the latest release' pass run 'fork-1.45.0'

printf '%s\n' '{"version":1,"security":{"blockAtOrBelow":"fork-1.45.0","severity":"medium","action":"banner","message":"Update when you can."}}' > "$WORK/status.json"
check 'medium flag does not hide the vault' pass run 'fork-1.45.0'

printf '%s\n' '{"version":1,"security":{"blockAtOrBelow":"fork-1.45.0","severity":"high","action":"require-update","message":"Install the fixed release."}}' > "$WORK/status.json"
rm -f "$WORK/ack"
check 'new lockout without acknowledgement' fail run 'fork-1.45.0'

cat > "$WORK/ack" <<'EOF'
blockAtOrBelow=fork-1.45.0
severity=high
reason=Published builds through fork-1.45.0 need the fixed release.
EOF
check 'new lockout with matching acknowledgement' pass run 'fork-1.45.0'

cp "$WORK/ack" "$WORK/previous.ack"
check 'reused acknowledgement' fail run 'fork-1.45.0'

printf 'blockAtOrBelow=fork-1.45.0\nseverity=critical\nreason=Wrong severity.\n' > "$WORK/ack"
: > "$WORK/previous.ack"
check 'acknowledgement with the wrong severity' fail run 'fork-1.45.0'

printf '%s\n' 'not json' > "$WORK/previous.json"
printf '%s\n' '{"version":1}' > "$WORK/status.json"
rm -f "$WORK/ack"
check 'repair of an invalid previous file' pass run 'fork-1.45.0'

printf 'forkstatustest: %s passed, %s failed\n' "$PASS" "$FAIL"
[[ "$FAIL" -eq 0 ]]
