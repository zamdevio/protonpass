#!/usr/bin/env bash
# Shared run logging. Sourced by env.sh after FORK_ROOT is resolved.

LOG_DIR="${LOG_DIR:-$FORK_ROOT/logs}"
RUN_ID="${RUN_ID:-$(date +%Y%m%d-%H%M%S)}"
LOG_FILE="${LOG_FILE:-$LOG_DIR/run-$RUN_ID.log}"
STAGE_FD="${STAGE_FD:-1}"

# Mirror every line of a run to a log file while still showing it live.
start_log() {
    mkdir -p "$(dirname "$LOG_FILE")"
    : > "$LOG_FILE"
    exec > >(tee -a "$LOG_FILE") 2>&1
}

stage() {
    step "$1" "$2" >&"$STAGE_FD"
}

# Compact end-of-run report parsed from the captured log.
summarize_log() {
    local summary rc=0
    summary="$(
        node_run - "$LOG_FILE" <<'NODE'
const fs = require('fs');
// vitest wraps counts in ANSI colour codes; strip them before parsing.
const raw = fs.readFileSync(process.argv[2], 'utf8');
const log = raw.replace(/\x1B\[[0-9;]*[A-Za-z]/g, '');
const tests = [...log.matchAll(/Tests\s+(?:(\d+) failed\s+\|\s+)?(\d+) passed/g)].reduce((n, m) => n + Number(m[2]), 0);
const files = [...log.matchAll(/Test Files\s+(?:(\d+) failed\s+\|\s+)?(\d+) passed/g)].reduce((n, m) => n + Number(m[2]), 0);
const failedFiles = [...log.matchAll(/Test Files\s+(\d+) failed/g)].reduce((n, m) => n + Number(m[1]), 0);
const failedTests = [...log.matchAll(/Tests\s+(\d+) failed/g)].reduce((n, m) => n + Number(m[1]), 0);
const failedSuites = [...log.matchAll(/Failed Suites\s+(\d+)/g)].reduce((n, m) => n + Number(m[1]), 0);
const build = [...log.matchAll(/compiled with \d+ warnings? in (\d+) ms/g)].pop();
const manifest = [...log.matchAll(/manifest OK: (.+)/g)].pop();
let line = `[patcher] summary: ${files} test files / ${tests} tests passed` +
    (build ? `, build ${(Number(build[1]) / 1000).toFixed(1)}s` : '') +
    (manifest ? `, ${manifest[1]}` : '');
if (failedFiles || failedTests || failedSuites) {
    line = `[patcher] ERROR: ${failedFiles} test files, ${failedTests} tests and ${failedSuites} suites failed — refusing to report success`;
    process.exitCode = 1;
} else if (files === 0 || tests === 0) {
    line = `[patcher] ERROR: no test results detected in ${process.argv[2]} — refusing to report success`;
    process.exitCode = 1;
}
console.log(line);
NODE
    )" || rc=$?
    printf '%s\n' "$summary" >&"$STAGE_FD"
    return "$rc"
}

# Print the useful part of a failed run without dumping the whole log.
report_errors() {
    local excerpt
    excerpt="$(
        node_run - "$LOG_FILE" <<'NODE'
const fs = require('fs');
const lines = fs.readFileSync(process.argv[2], 'utf8').replace(/\x1B\[[0-9;]*[A-Za-z]/g, '').split('\n');
const flagged = lines
    .map((line, i) => ({ line, i }))
    .filter(({ line }) => /(ERROR|Error:|ERR_PNPM|Failed|fatal:|✗|conflict|<<<<<<<|patch .* failed|Catalog verification|Source verification failed|^  - )/.test(line))
    .slice(-15);
const chosen = flagged.length ? flagged : lines.slice(-20).map((line, i) => ({ line, i: lines.length - 20 + i }));
console.log(chosen.map(({ line }) => line).join('\n'));
NODE
    )"
    printf '%s\n' "$excerpt" >&"$STAGE_FD"
}
