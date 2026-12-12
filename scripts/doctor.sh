#!/usr/bin/env bash
# Report whether the local tools needed to build this fork are present.
set -euo pipefail

for arg in "$@"; do
    case "$arg" in
        -h|--help)
            cat <<'EOF'
Usage: scripts/doctor.sh

Report git, Node 26, pnpm and optional check tools, with versions.

Options:
  -h, --help   Show this help.
EOF
            exit 0
            ;;
        *) printf 'doctor: unknown argument: %s (try --help)\n' "$arg" >&2; exit 1 ;;
    esac
done

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
status=0

report() {
    local name="$1" value="$2"
    printf '%s: %s\n' "$name" "$value"
}

if command -v git >/dev/null 2>&1; then
    report git "$(git --version)"
else
    report git missing
    status=1
fi

NODE_BIN="${NODE_BIN:-}"
if [[ -z "$NODE_BIN" ]] && command -v node >/dev/null 2>&1; then
    NODE_BIN="$(command -v node)"
fi
if [[ -n "$NODE_BIN" && -x "$NODE_BIN" ]]; then
    version="$("$NODE_BIN" -v 2>/dev/null || true)"
    report node "$version ($NODE_BIN)"
    [[ "$version" =~ ^v26\. ]] || status=1
else
    report node missing
    status=1
fi

if [[ -n "${PNPM_BIN:-}" && -x "${PNPM_BIN}" ]]; then
    report pnpm "$("$PNPM_BIN" -v 2>/dev/null || echo unknown) ($PNPM_BIN)"
elif command -v pnpm >/dev/null 2>&1; then
    report pnpm "$(pnpm -v) ($(command -v pnpm))"
elif command -v corepack >/dev/null 2>&1; then
    report pnpm "corepack available"
else
    report pnpm missing
    status=1
fi

for tool in shellcheck actionlint; do
    if command -v "$tool" >/dev/null 2>&1; then
        report "$tool" "$("$tool" --version 2>/dev/null | head -1)"
    else
        report "$tool" "not installed (optional)"
    fi
done

report root "$ROOT"
exit "$status"
