#!/usr/bin/env bash
# Checks whether a token set is still valid after signing out.
#
# Input, in order of precedence (a higher source overrides a lower one field by field):
#   1. Flags:        --uid, --access-token, --refresh-token, --user-id  (--flag value or --flag=value)
#   2. A file:       --file <path>, a positional <path>, or "-" for stdin
#   3. Environment:  PP_UID, PP_ACCESS_TOKEN, PP_REFRESH_TOKEN, PP_USER_ID
#   4. Pasted stdin: when no flags, no file and no environment values are given
#
# A file (or pasted block) is plain text with one field per line, written as
#   KEY=VALUE, KEY: VALUE or KEY VALUE
# Keys are case-insensitive:
#   UID
#   UserID | user_id | userid
#   AccessToken | access_token | access | token
#   RefreshToken | refresh_token | refresh
# Blank lines and lines starting with "#" are ignored. CRLF line endings and
# surrounding quotes and whitespace are stripped. The block from
# Accounts -> "Copy token" is one accepted format.
#
# The access-token check is read-only. Response bodies are never written to
# disk and token values are never echoed.
set -euo pipefail

usage() {
    cat <<'HELP'
Usage:
  revocation.sh [--refresh] [--uid <UID>] [--access-token <token>] [--refresh-token <token>] [--user-id <UserID>]
  revocation.sh [--refresh] [--file <path> | <path> | -]
  revocation.sh [--refresh]                      # paste the "Copy token" block, then Ctrl-D

Checks whether a token set is still valid. Calls GET $API/core/v4/users with the
access token: HTTP 200 means still valid, any other HTTP code means revoked or expired.
--refresh also tests POST $API/auth/refresh, which ROTATES the refresh token on success.

Input sources, in order of precedence (a higher source wins field by field):
  1. Flags         --uid <UID>            --uid=<UID>
                   --access-token <token> --access-token=<token>
                   --refresh-token <t>    --refresh-token=<t>
                   --user-id <UserID>     --user-id=<UserID>
                   UID and access token are required when flags are used.
  2. File          --file <path>, a positional <path>, or "-" for stdin.
                   Plain text, one field per line: KEY=VALUE, KEY: VALUE or KEY VALUE.
                   Keys are case-insensitive:
                     UID
                     UserID | user_id | userid
                     AccessToken | access_token | access | token
                     RefreshToken | refresh_token | refresh
                   Blank lines and lines starting with "#" are ignored; CRLF and
                   surrounding quotes and whitespace are stripped.
  3. Environment   PP_UID, PP_ACCESS_TOKEN, PP_REFRESH_TOKEN, PP_USER_ID
  4. Pasted stdin  used when none of the sources above gives a value.

  Environment variables or a file keep tokens out of shell history and out of
  the process list (`ps`). Flags typed on the command line do not.

Other variables:
  API          API base URL (default https://pass-api.proton.me)
  APPVERSION   x-pm-appversion header (default web-pass@1.45.0)

Exit codes:
  0  the token is still valid (HTTP 200)
  1  the token was rejected (revoked or expired)
  2  usage error (for example a missing UID or access token)
  3  network error (no HTTP response)

Examples:
  # Flags (or --flag=value)
  revocation.sh --uid "$PP_UID" --access-token "$PP_ACCESS_TOKEN"
  revocation.sh --uid=abc123 --access-token=... --refresh --refresh-token=...

  # Environment variables (not stored in shell history when exported beforehand)
  PP_UID=abc123 PP_ACCESS_TOKEN=... revocation.sh

  # A file, or "-" for stdin
  revocation.sh --file token.txt
  revocation.sh token.txt
  pbpaste | revocation.sh -

  # Paste the "Copy token" block, then Ctrl-D
  revocation.sh
HELP
}

API="${API:-https://pass-api.proton.me}"
APPVERSION="${APPVERSION:-web-pass@1.45.0}"
REFRESH_CHECK=0

usage_error() {
    echo "$1" >&2
    echo "Run 'revocation.sh --help' for usage." >&2
    exit 2
}

# Per-field values by source: flags (f), file (i), environment (e).
declare -A F=() I=() E=()
FILE=""
FILE_SET=0
FLAG_SET=0

need_value() { # option value-present
    [[ "$2" == 1 ]] || usage_error "Option $1 needs a value."
}

while [[ $# -gt 0 ]]; do
    arg="$1"
    case "$arg" in
        --refresh) REFRESH_CHECK=1; shift ;;
        -h|--help) usage; exit 0 ;;
        --uid|--access-token|--refresh-token|--user-id|--file)
            need_value "$arg" "$(( $# >= 2 ? 1 : 0 ))"
            value="$2"; shift 2
            case "$arg" in
                --uid) F[uid]="$value"; FLAG_SET=1 ;;
                --access-token) F[access]="$value"; FLAG_SET=1 ;;
                --refresh-token) F[refresh]="$value"; FLAG_SET=1 ;;
                --user-id) F[userid]="$value"; FLAG_SET=1 ;;
                --file) [[ $FILE_SET == 0 ]] || usage_error "Only one input file is allowed."; FILE="$value"; FILE_SET=1 ;;
            esac
            ;;
        --uid=*|--access-token=*|--refresh-token=*|--user-id=*|--file=*)
            value="${arg#*=}"; opt="${arg%%=*}"
            shift
            case "$opt" in
                --uid) F[uid]="$value"; FLAG_SET=1 ;;
                --access-token) F[access]="$value"; FLAG_SET=1 ;;
                --refresh-token) F[refresh]="$value"; FLAG_SET=1 ;;
                --user-id) F[userid]="$value"; FLAG_SET=1 ;;
                --file) [[ $FILE_SET == 0 ]] || usage_error "Only one input file is allowed."; FILE="$value"; FILE_SET=1 ;;
            esac
            ;;
        --) shift; break ;;
        -)  [[ $FILE_SET == 0 ]] || usage_error "Only one input file is allowed."
            FILE="-"; FILE_SET=1; shift ;;
        -*) usage_error "Unknown option: $arg" ;;
        *)  [[ $FILE_SET == 0 ]] || usage_error "Only one input file is allowed."
            FILE="$arg"; FILE_SET=1; shift ;;
    esac
done
if [[ $# -gt 0 ]]; then
    [[ $FILE_SET == 0 && $# == 1 ]] || usage_error "Only one input file is allowed."
    FILE="$1"; FILE_SET=1
fi

trim() { # strip surrounding whitespace
    local s="$1"
    s="${s#"${s%%[![:space:]]*}"}"
    s="${s%"${s##*[![:space:]]}"}"
    printf '%s' "$s"
}

unquote() { # strip one pair of matching surrounding quotes
    local s="$1"
    if [[ ${#s} -ge 2 && ( ( "${s:0:1}" == '"' && "${s: -1}" == '"' ) || ( "${s:0:1}" == "'" && "${s: -1}" == "'" ) ) ]]; then
        s="${s:1:${#s}-2}"
    fi
    printf '%s' "$s"
}

field_for_key() { # normalized key -> field name (empty if unknown)
    local k="${1,,}"
    k="${k//[[:space:]_-]/}"
    case "$k" in
        uid) echo uid ;;
        userid) echo userid ;;
        accesstoken|access|token) echo access ;;
        refreshtoken|refresh) echo refresh ;;
        *) echo "" ;;
    esac
}

parse_lines() { # reads lines on stdin, fills I[]
    local line key value field
    while IFS= read -r line || [[ -n "$line" ]]; do
        line="${line%$'\r'}"
        line="$(trim "$line")"
        [[ -z "$line" || "${line:0:1}" == "#" ]] && continue
        if [[ "$line" =~ ^([^:=]+?)[[:space:]]*[:=][[:space:]]*(.*)$ ]]; then
            key="${BASH_REMATCH[1]}"; value="${BASH_REMATCH[2]}"
        elif [[ "$line" =~ ^([^[:space:]]+)[[:space:]]+(.*)$ ]]; then
            key="${BASH_REMATCH[1]}"; value="${BASH_REMATCH[2]}"
        else
            continue
        fi
        field="$(field_for_key "$key")"
        [[ -n "$field" ]] || continue
        value="$(unquote "$(trim "$value")")"
        I[$field]="$value"
    done
}

# Environment source.
[[ -n "${PP_UID:-}" ]] && E[uid]="$PP_UID"
[[ -n "${PP_ACCESS_TOKEN:-}" ]] && E[access]="$PP_ACCESS_TOKEN"
[[ -n "${PP_REFRESH_TOKEN:-}" ]] && E[refresh]="$PP_REFRESH_TOKEN"
[[ -n "${PP_USER_ID:-}" ]] && E[userid]="$PP_USER_ID"

if [[ $FILE_SET == 1 ]]; then
    if [[ "$FILE" == "-" ]]; then
        parse_lines
    else
        [[ -f "$FILE" && -r "$FILE" ]] || usage_error "Cannot read file: $FILE"
        parse_lines < "$FILE"
    fi
elif [[ $FLAG_SET == 0 && ${#E[@]} -eq 0 ]]; then
    # No flags, no file, no environment values: paste the block on stdin.
    if [[ -t 0 ]]; then
        echo "Paste the block from Accounts -> \"Copy token\", then press Ctrl-D:" >&2
    fi
    parse_lines
fi

resolve() { # field -> value by precedence flags > file > environment
    local f="$1"
    if [[ -n "${F[$f]:-}" ]]; then printf '%s' "${F[$f]}"
    elif [[ -n "${I[$f]:-}" ]]; then printf '%s' "${I[$f]}"
    elif [[ -n "${E[$f]:-}" ]]; then printf '%s' "${E[$f]}"
    fi
}

UID_VALUE="$(resolve uid)"
# Parsed so the field is accepted and overridable; the API calls do not need it.
# shellcheck disable=SC2034
USERID="$(resolve userid)"
ACCESS="$(resolve access)"
REFRESH="$(resolve refresh)"

missing=()
[[ -n "$UID_VALUE" ]] || missing+=("UID")
[[ -n "$ACCESS" ]] || missing+=("access token")
if [[ ${#missing[@]} -gt 0 ]]; then
    joined="${missing[0]}"
    [[ ${#missing[@]} -gt 1 ]] && joined="${missing[0]} and ${missing[1]}"
    usage_error "Missing ${joined}. Provide it with a flag (--uid, --access-token), a file, an environment variable (PP_UID, PP_ACCESS_TOKEN), or the pasted \"Copy token\" block."
fi
if [[ $REFRESH_CHECK -eq 1 && -z "$REFRESH" ]]; then
    usage_error "No refresh token for --refresh. Provide it with --refresh-token, a file, or PP_REFRESH_TOKEN."
fi

# Runs curl and splits off the HTTP status. The body stays in memory only.
HTTP_CODE=""
BODY=""
request() {
    local response rc=0
    response=$(curl -sS -w '\n%{http_code}' "$@" 2>/dev/null) || rc=$?
    HTTP_CODE="${response##*$'\n'}"
    BODY="${response%$'\n'*}"
    if [[ $rc -ne 0 || -z "$HTTP_CODE" || "$HTTP_CODE" == "000" ]]; then
        HTTP_CODE=""
    fi
}

# Prints Code/Error or the user from a JSON body. Never prints tokens.
describe_body() {
    BODY_JSON="$1" python3 - <<'PY'
import json, os
try:
    data = json.loads(os.environ.get("BODY_JSON", ""))
except Exception:
    print("(non-JSON response)"); raise SystemExit
if not isinstance(data, dict):
    print("(unexpected response)"); raise SystemExit
if "Code" in data:
    print(f"Code={data.get('Code')} Error={data.get('Error')}")
elif "AccessToken" in data:
    print("A new token pair was issued (values not printed).")
else:
    user = data.get("User") or {}
    print(f"User={user.get('Name')} ID={user.get('ID')}")
PY
}

EXIT=0
raise_exit() { # keep the most severe: 3 > 1 > 0
    if [[ "$1" -gt "$EXIT" ]]; then EXIT="$1"; fi
}

AUTH_HEADERS=(-H "Authorization: Bearer $ACCESS" -H "x-pm-uid: $UID_VALUE" -H "x-pm-appversion: $APPVERSION")

echo "== access token: GET $API/core/v4/users =="
request "${AUTH_HEADERS[@]}" "$API/core/v4/users"
if [[ -z "$HTTP_CODE" ]]; then
    echo "RESULT: network error, no HTTP response from the API."
    raise_exit 3
else
    echo "HTTP $HTTP_CODE"
    describe_body "$BODY"
    if [[ "$HTTP_CODE" == "200" ]]; then
        echo "RESULT: the access token is STILL VALID (sign-out did not revoke it)."
    else
        echo "RESULT: the access token was rejected (revoked or expired)."
        raise_exit 1
    fi
fi

if [[ $REFRESH_CHECK -eq 1 ]]; then
    echo
    echo "== refresh token: POST $API/auth/refresh (rotates on success) =="
    payload=$(RT="$REFRESH" python3 -c 'import json, os; print(json.dumps({"ResponseType": "token", "GrantType": "refresh_token", "RefreshToken": os.environ["RT"]}))')
    request -X POST "$API/auth/refresh" \
        -H 'Content-Type: application/json' -H "x-pm-uid: $UID_VALUE" -H "x-pm-appversion: $APPVERSION" \
        --data "$payload"
    unset payload
    if [[ -z "$HTTP_CODE" ]]; then
        echo "RESULT: network error, no HTTP response from the API."
        raise_exit 3
    else
        echo "HTTP $HTTP_CODE"
        describe_body "$BODY"
        if [[ "$HTTP_CODE" == "200" ]]; then
            echo "RESULT: the refresh token is STILL VALID (sign-out did not revoke it)."
        else
            echo "RESULT: the refresh token was rejected (revoked or expired)."
            raise_exit 1
        fi
    fi
fi

exit "$EXIT"
