#!/usr/bin/env bash
# Check fork-status.json before it can lock users out of a published release.
# A change that newly hides the vault for the latest published fork release
# fails unless fork-status.ack in the same change names that threshold,
# severity, and a reason. Message edits, clearing a flag, and flags that do
# not newly lock the latest published release pass.
set -euo pipefail

ROOT="${FORK_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
STATUS="$ROOT/fork-status.json"
ACK="$ROOT/fork-status.ack"
PREVIOUS=""
PREVIOUS_ACK=""
BASE=""
LATEST="${FORK_STATUS_LATEST:-}"
LATEST_SET=0
[[ -n "${FORK_STATUS_LATEST+x}" ]] && LATEST_SET=1

usage() {
    cat <<'EOF'
Usage: scripts/forkstatus.sh [--base <sha>] [--status <file>] [--previous <file>]
                             [--ack <file>] [--previous-ack <file>] [--latest <tag>]

Validate fork-status.json and reject an accidental lockout of the latest
published fork release. Exit 0 when the change is safe.

Options:
  --base <sha>          Compare with fork-status.json at this commit.
  --status <file>       Status file to check. Default: fork-status.json.
  --previous <file>     Previous status file. Overrides --base.
  --ack <file>          Acknowledgement file. Default: fork-status.ack.
  --previous-ack <file> Previous acknowledgement. Overrides --base.
  --latest <tag>        Latest published fork tag. Skips the GitHub lookup.
                        An empty tag means no published release.
  -h, --help            Show this help.

Environment:
  FORK_STATUS_LATEST    Same as --latest. Set and empty means no release.
  GITHUB_TOKEN          Optional token for the GitHub release lookup.
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        -h|--help) usage; exit 0 ;;
        --base) BASE="${2:-}"; shift 2 ;;
        --status) STATUS="${2:-}"; shift 2 ;;
        --previous) PREVIOUS="${2:-}"; shift 2 ;;
        --ack) ACK="${2:-}"; shift 2 ;;
        --previous-ack) PREVIOUS_ACK="${2:-}"; shift 2 ;;
        --latest) LATEST="${2:-}"; LATEST_SET=1; shift 2 ;;
        *) printf 'forkstatus: unknown argument: %s (try --help)\n' "$1" >&2; exit 1 ;;
    esac
done

if [[ -z "$PREVIOUS" && -n "$BASE" ]]; then
    PREVIOUS="$(mktemp)"
    PREVIOUS_ACK="${PREVIOUS_ACK:-$(mktemp)}"
    trap 'rm -f "$PREVIOUS" "$PREVIOUS_ACK"' EXIT
    if git -C "$ROOT" cat-file -e "$BASE:fork-status.json" 2>/dev/null; then
        git -C "$ROOT" show "$BASE:fork-status.json" > "$PREVIOUS"
    else
        printf '%s\n' '{"version":1}' > "$PREVIOUS"
    fi
    if git -C "$ROOT" cat-file -e "$BASE:fork-status.ack" 2>/dev/null; then
        git -C "$ROOT" show "$BASE:fork-status.ack" > "$PREVIOUS_ACK"
    else
        : > "$PREVIOUS_ACK"
    fi
fi

if [[ -z "$PREVIOUS" ]]; then
    printf 'forkstatus: pass a previous status file or --base\n' >&2
    exit 1
fi

export FORK_STATUS_ROOT="$ROOT"
export FORK_STATUS_FILE="$STATUS"
export FORK_STATUS_PREVIOUS="$PREVIOUS"
export FORK_STATUS_ACK="$ACK"
export FORK_STATUS_PREVIOUS_ACK="${PREVIOUS_ACK:-}"
export FORK_STATUS_LATEST="$LATEST"
export FORK_STATUS_LATEST_SET="$LATEST_SET"

python3 - <<'PY'
import json, os, re, subprocess, sys, urllib.error, urllib.request
from urllib.parse import urlparse

ROOT = os.environ["FORK_STATUS_ROOT"]
STATUS = os.environ["FORK_STATUS_FILE"]
PREVIOUS = os.environ["FORK_STATUS_PREVIOUS"]
ACK = os.environ["FORK_STATUS_ACK"]
PREVIOUS_ACK = os.environ.get("FORK_STATUS_PREVIOUS_ACK", "")
LATEST_SET = os.environ.get("FORK_STATUS_LATEST_SET") == "1"
LATEST = os.environ.get("FORK_STATUS_LATEST", "")

TAG = re.compile(r"^fork-(\d+)\.(\d+)\.(\d+)(?:-r(\d+))?$")
CONTROL = re.compile(r"[\u0000-\u0008\u000b-\u001f\u007f]")
SEVERITIES = ("low", "medium", "high", "critical")
ACTIONS = ("notice", "banner", "require-update")
FORK = "https://github.com/zamdevio/protonpass/"
UPSTREAM = "https://github.com/ProtonMail/WebClients/"
TEXT_MAX = 500

def fail(message):
    print(f"forkstatus: {message}", file=sys.stderr)
    sys.exit(1)

def parse_tag(tag):
    if not isinstance(tag, str):
        return None
    match = TAG.fullmatch(tag.strip())
    if not match:
        return None
    major, minor, patch, build = match.groups()
    return (int(major), int(minor), int(patch), build is None, 0 if build is None else int(build))

def compare(left, right):
    for a, b in zip(left[:3], right[:3]):
        if a != b:
            return a - b
    if left[3] != right[3]:
        return int(left[3]) - int(right[3])
    return left[4] - right[4]

def text_ok(value):
    return isinstance(value, str) and len(value) <= TEXT_MAX and not CONTROL.search(value)

def url_ok(value, prefixes):
    if not text_ok(value):
        return False
    try:
        parsed = urlparse(value)
    except Exception:
        return False
    if parsed.scheme != "https" or parsed.username or parsed.password:
        return False
    normalized = parsed.geturl()
    if parsed.path in ("", "/"):
        normalized = f"{parsed.scheme}://{parsed.netloc}/"
    return any(normalized.startswith(prefix) for prefix in prefixes)

def only_keys(value, allowed):
    return isinstance(value, dict) and all(key in allowed for key in value)

def action_for(severity):
    if severity == "low":
        return "notice"
    if severity == "medium":
        return "banner"
    if severity in ("high", "critical"):
        return "require-update"
    fail(f"unknown severity {severity}")

def parse_status(raw, label):
    try:
        data = json.loads(raw)
    except json.JSONDecodeError:
        fail(f"{label} is not valid JSON")
    if not only_keys(data, ("version", "security", "sunset", "releaseTag", "signature")) or data.get("version") != 1:
        fail(f"{label} does not match the status schema")
    status = {"version": 1}
    if "releaseTag" in data:
        tag = data["releaseTag"]
        if not text_ok(tag) or not tag or (tag != "fork-dev" and parse_tag(tag) is None):
            fail(f"{label} has an invalid releaseTag")
        status["releaseTag"] = tag
    if "signature" in data:
        signature = data["signature"]
        if not only_keys(signature, ("algorithm", "keyId")):
            fail(f"{label} has an invalid signature block")
        for key in ("algorithm", "keyId"):
            if key in signature and not text_ok(signature[key]):
                fail(f"{label} has an invalid signature block")
        status["signature"] = signature
    if "security" in data:
        security = data["security"]
        if not only_keys(security, ("blockAtOrBelow", "message", "url", "severity", "action")):
            fail(f"{label} has an invalid security block")
        parsed = {}
        threshold = security.get("blockAtOrBelow")
        if "blockAtOrBelow" in security:
            if not text_ok(threshold) or parse_tag(threshold) is None:
                fail(f"{label} has an invalid blockAtOrBelow")
            parsed["blockAtOrBelow"] = threshold
        if "message" in security:
            if not text_ok(security["message"]):
                fail(f"{label} has an invalid security message")
            parsed["message"] = security["message"]
        if "url" in security:
            if not url_ok(security["url"], (FORK,)):
                fail(f"{label} has an invalid security url")
            parsed["url"] = security["url"]
        severity = None
        if "severity" in security:
            if security["severity"] not in SEVERITIES:
                fail(f"{label} has an invalid severity")
            severity = security["severity"]
        elif "blockAtOrBelow" in security:
            severity = "medium"
        action = None
        if "action" in security:
            if security["action"] not in ACTIONS:
                fail(f"{label} has an invalid action")
            action = security["action"]
        elif severity:
            action = action_for(severity)
        if severity and action and action != action_for(severity):
            fail(f"{label} action does not match severity")
        if severity:
            parsed["severity"] = severity
        if action:
            parsed["action"] = action
        status["security"] = parsed
    if "sunset" in data:
        sunset = data["sunset"]
        if not only_keys(sunset, ("message", "upstreamUrl")):
            fail(f"{label} has an invalid sunset block")
        parsed = {}
        if "message" in sunset:
            if not text_ok(sunset["message"]):
                fail(f"{label} has an invalid sunset message")
            parsed["message"] = sunset["message"]
        if "upstreamUrl" in sunset:
            if not url_ok(sunset["upstreamUrl"], (UPSTREAM, FORK)):
                fail(f"{label} has an invalid sunset url")
            parsed["upstreamUrl"] = sunset["upstreamUrl"]
        status["sunset"] = parsed
    return status

def read_file(path, label, missing_ok=False):
    if not path or not os.path.exists(path):
        if missing_ok:
            return None
        fail(f"{label} is missing")
    with open(path, encoding="utf-8") as handle:
        return handle.read()

def locks(status, tag):
    if not tag or not status:
        return False
    security = status.get("security") or {}
    threshold = security.get("blockAtOrBelow")
    if not threshold:
        return False
    severity = security.get("severity") or "medium"
    if severity not in ("high", "critical"):
        return False
    current = parse_tag(tag)
    limit = parse_tag(threshold)
    if current is None or limit is None:
        return False
    return compare(current, limit) <= 0

def newest_fork_tag():
    try:
        output = subprocess.check_output(
            ["git", "-C", ROOT, "tag", "-l", "fork-*"],
            text=True,
            stderr=subprocess.DEVNULL,
        )
    except (subprocess.CalledProcessError, FileNotFoundError):
        return ""
    tags = [line.strip() for line in output.splitlines() if parse_tag(line.strip())]
    if not tags:
        return ""
    tags.sort(key=lambda tag: parse_tag(tag))
    return tags[-1]

def lookup_latest():
    if LATEST_SET:
        if LATEST and parse_tag(LATEST) is None:
            fail(f"latest tag {LATEST} is not a fork release tag")
        return LATEST
    request = urllib.request.Request(
        "https://api.github.com/repos/zamdevio/protonpass/releases/latest",
        headers={"Accept": "application/vnd.github+json", "User-Agent": "protonpass-fork-status"},
    )
    token = os.environ.get("GITHUB_TOKEN") or os.environ.get("GH_TOKEN")
    if token:
        request.add_header("Authorization", f"Bearer {token}")
    try:
        with urllib.request.urlopen(request, timeout=20) as response:
            body = json.loads(response.read().decode())
    except urllib.error.HTTPError as error:
        if error.code == 404:
            return newest_fork_tag()
        fail(f"latest release lookup failed with HTTP {error.code}")
    except Exception as error:
        fail(f"latest release lookup failed: {error}")
    tag = body.get("tag_name")
    if not isinstance(tag, str) or parse_tag(tag) is None:
        fail("latest published release is not a fork tag")
    return tag

def parse_ack(raw):
    fields = {}
    for line in raw.splitlines():
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        if "=" not in line:
            fail("fork-status.ack must use key=value lines")
        key, value = line.split("=", 1)
        key = key.strip()
        if key not in ("blockAtOrBelow", "severity", "reason") or key in fields:
            fail("fork-status.ack accepts blockAtOrBelow, severity, and reason once each")
        fields[key] = value.strip()
    if set(fields) != {"blockAtOrBelow", "severity", "reason"}:
        fail("fork-status.ack must name blockAtOrBelow, severity, and reason")
    if not fields["reason"]:
        fail("fork-status.ack reason is empty")
    if parse_tag(fields["blockAtOrBelow"]) is None or fields["severity"] not in ("high", "critical"):
        fail("fork-status.ack threshold or severity is invalid")
    return fields

current_raw = read_file(STATUS, "fork-status.json")
previous_raw = read_file(PREVIOUS, "previous fork-status.json")
current = parse_status(current_raw, "fork-status.json")

if current_raw == previous_raw:
    print("forkstatus: status file unchanged")
    sys.exit(0)

try:
    previous = parse_status(previous_raw, "previous fork-status.json")
except SystemExit:
    previous = {"version": 1}
    print("forkstatus: previous status file was invalid; treating it as unflagged")

security = current.get("security") or {}
severity = security.get("severity")
threshold = security.get("blockAtOrBelow")
could_lock = severity in ("high", "critical") and bool(threshold)
if not could_lock:
    print("forkstatus: change does not require an update")
    sys.exit(0)

latest = lookup_latest()
if latest:
    newly_locked = locks(current, latest) and not locks(previous, latest)
    target = latest
else:
    newly_locked = not locks(previous, threshold) and locks(current, threshold)
    target = threshold

if not newly_locked:
    print(f"forkstatus: latest release {target or 'none'} is not newly locked")
    sys.exit(0)

ack_raw = read_file(ACK, "fork-status.ack", missing_ok=True)
if ack_raw is None:
    fail(
        f"this change newly requires an update for {target}. "
        "Add fork-status.ack in the same change with blockAtOrBelow, severity, and reason"
    )
previous_ack = read_file(PREVIOUS_ACK, "previous fork-status.ack", missing_ok=True) if PREVIOUS_ACK else ""
if previous_ack is not None and ack_raw == previous_ack:
    fail("fork-status.ack must be added or changed in the same change as the lockout")
ack = parse_ack(ack_raw)
if ack["blockAtOrBelow"] != threshold or ack["severity"] != severity:
    fail("fork-status.ack does not match the new blockAtOrBelow and severity")
print(f"forkstatus: acknowledged lockout of {target}")
PY
