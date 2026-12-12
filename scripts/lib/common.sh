#!/usr/bin/env bash
# Shared presentation helpers. Sourced by env.sh before anything else.

FORK_PREFIX="${FORK_PREFIX:-patcher}"

# Decide colour from the original terminal. The patcher later pipes stdout
# through tee, so a colour check at print time would always see a pipe.
if [[ -z "${NO_COLOR:-}" && ( -t 1 || -t 2 || "${FORK_COLOR:-}" == 1 ) ]]; then
    C_RESET=$'\033[0m'
    C_DIM=$'\033[2m'
    C_BOLD=$'\033[1m'
    C_BLUE=$'\033[34m'
    C_CYAN=$'\033[36m'
    C_GREEN=$'\033[32m'
    C_YELLOW=$'\033[33m'
    C_RED=$'\033[31m'
else
    C_RESET='' C_DIM='' C_BOLD='' C_BLUE='' C_CYAN='' C_GREEN='' C_YELLOW='' C_RED=''
fi

stamp() { date +%H:%M:%S; }

# Prefix every line of a multi-line message.
prefix_lines() {
    local prefix="$1"
    shift
    printf '%s\n' "$*" | while IFS= read -r line; do printf '%s%s\n' "$prefix" "$line"; done
}

log() {
    printf '%s%s%s %s[%s]%s %s\n' "$C_DIM" "$(stamp)" "$C_RESET" "$C_CYAN" "$FORK_PREFIX" "$C_RESET" "$*"
}

step() {
    printf '\n%s%s%s %s[%s %s]%s %s%s%s\n' "$C_DIM" "$(stamp)" "$C_RESET" "$C_BOLD$C_BLUE" "$FORK_PREFIX" "$1" "$C_RESET" "$C_BOLD" "$2" "$C_RESET"
}

ok() {
    printf '%s%s%s %s[%s ✓]%s %s\n' "$C_DIM" "$(stamp)" "$C_RESET" "$C_GREEN" "$FORK_PREFIX" "$C_RESET" "$*"
}

warn() {
    printf '%s%s%s %s[%s !]%s %s\n' "$C_DIM" "$(stamp)" "$C_RESET" "$C_YELLOW" "$FORK_PREFIX" "$C_RESET" "$*" >&2
}

fail() {
    printf '%s%s%s %s[%s ✗]%s %s\n' "$C_DIM" "$(stamp)" "$C_RESET" "$C_RED" "$FORK_PREFIX" "$C_RESET" "$*" >&2
}

die() {
    fail "$*"
    exit 1
}

note() { log "$@"; }

# Optional dimming for output produced by tools we don't control.
# Enable with FORK_DIM=1; automatically disabled when output isn't a terminal
# or when NO_COLOR is set, so log files stay plain text.
dim_pipe() {
    if [[ "${FORK_DIM:-0}" == 1 && -n "$C_DIM" ]]; then
        sed -E "s/^/${C_DIM}/" | sed -E "s/$/${C_RESET}/"
    else
        cat
    fi
}
