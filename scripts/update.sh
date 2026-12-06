#!/usr/bin/env bash
# Backward-compatible alias for `patcher.sh run`.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"

for arg in "$@"; do
    case "$arg" in
        -h|--help) exec "$FORK_ROOT/scripts/patcher.sh" help ;;
    esac
done

exec "$FORK_ROOT/scripts/patcher.sh" run "$@"
