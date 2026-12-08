#!/usr/bin/env bash
# Checks whether a copied token set is still valid after signing out.
# Reads the block produced by Accounts -> "Copy token":
#   UID=...
#   UserID=...
#   AccessToken=...
#   RefreshToken=...
#
# Usage:
#   ./check-token.sh            # paste the block, then Ctrl-D
#   ./check-token.sh token.txt  # read the block from a file
#   ./check-token.sh --refresh  # also test the refresh token (rotates it)
#
# The access-token check is read-only. Response bodies are never written to
# disk and token values are never echoed.
set -euo pipefail

API="${API:-https://pass-api.proton.me}"
APPVERSION="${APPVERSION:-web-pass@1.45.0}"
REFRESH_CHECK=0
INPUT=""

for arg in "$@"; do
    case "$arg" in
        --refresh) REFRESH_CHECK=1 ;;
        -h|--help) sed -n '2,15p' "$0"; exit 0 ;;
        *) INPUT="$arg" ;;
    esac
done

UID_VALUE="" USERID="" ACCESS="" REFRESH=""
while IFS='=' read -r key value; do
    case "$key" in
        UID) UID_VALUE="$value" ;;
        UserID) USERID="$value" ;;
        AccessToken) ACCESS="$value" ;;
        RefreshToken) REFRESH="$value" ;;
    esac
done < <(if [[ -n "$INPUT" ]]; then cat "$INPUT"; else cat; fi)

[[ -n "$UID_VALUE" && -n "$ACCESS" ]] || {
    echo "Missing UID or AccessToken. Paste the full block from 'Copy token'." >&2
    exit 2
}

AUTH_HEADERS=(-H "Authorization: Bearer $ACCESS" -H "x-pm-uid: $UID_VALUE" -H "x-pm-appversion: $APPVERSION")

echo "== access token: GET $API/core/v4/users =="
response=$(curl -sS -w '\n%{http_code}' "${AUTH_HEADERS[@]}" "$API/core/v4/users" || true)
code="${response##*$'\n'}"
body="${response%$'\n'*}"
echo "HTTP $code"
python3 - "$body" <<'PY'
import json, sys
try:
    data = json.loads(sys.argv[1])
except Exception:
    print("(non-JSON response)"); raise SystemExit
if "Code" in data:
    print(f"Code={data.get('Code')} Error={data.get('Error')}")
else:
    user = data.get("User") or {}
    print(f"User={user.get('Name')} ID={user.get('ID')}")
PY

if [[ "$code" == "200" ]]; then
    echo "RESULT: the access token is STILL VALID (sign-out did not revoke it)."
else
    echo "RESULT: the access token was rejected (revoked or expired)."
fi

if [[ $REFRESH_CHECK -eq 1 ]]; then
    [[ -n "$REFRESH" ]] || { echo "No RefreshToken in the block." >&2; exit 2; }
    echo
    echo "== refresh token: POST $API/auth/refresh (rotates on success) =="
    response=$(curl -sS -w '\n%{http_code}' -X POST "$API/auth/refresh" \
        -H 'Content-Type: application/json' -H "x-pm-uid: $UID_VALUE" -H "x-pm-appversion: $APPVERSION" \
        --data "{\"ResponseType\":\"token\",\"GrantType\":\"refresh_token\",\"RefreshToken\":\"$REFRESH\"}" || true)
    code="${response##*$'\n'}"
    body="${response%$'\n'*}"
    echo "HTTP $code"
    python3 - "$body" <<'PY'
import json, sys
try:
    data = json.loads(sys.argv[1])
except Exception:
    print("(non-JSON response)"); raise SystemExit
if "Code" in data:
    print(f"Code={data.get('Code')} Error={data.get('Error')}")
elif "AccessToken" in data:
    print("A new token pair was issued (values not printed).")
PY
    if [[ "$code" == "200" ]]; then
        echo "RESULT: the refresh token is STILL VALID (sign-out did not revoke it)."
    else
        echo "RESULT: the refresh token was rejected (revoked or expired)."
    fi
fi
