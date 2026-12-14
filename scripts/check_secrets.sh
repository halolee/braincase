#!/usr/bin/env bash
# check_secrets.sh: refuse to publish secrets or machine identifiers.
#
# Run before every push. Exit 0 = clean, 1 = findings. Matched values are never printed:
# a finding is reported as file:line and the name of the rule that matched.
#
# Checks, all against TRACKED content (git ls-files), plus commit metadata:
#   1. Secret-bearing file names (.env, *.pem, *.key, id_rsa ...); .env.example is allowed.
#   2. Secret value patterns (provider key prefixes, private key blocks).
#   3. Generic machine identifiers: absolute home paths, email addresses that are not
#      no-reply / example addresses.
#   4. Owner-specific identifiers (account names, hostnames) from a PRIVATE list that is
#      deliberately not in this repo: $BRAINCASE_IDENTIFIERS, default
#      ../workspace/identifiers.txt. One fixed string per line; '#' starts a comment.
#      Absent list = check skipped, with a warning (a public repo cannot name its owner's
#      identifiers without leaking them).
#   5. Commit author/committer emails on the current branch must be no-reply addresses.
#
# This file is excluded from content scans because it necessarily spells the patterns.
set -u
cd "$(git rev-parse --show-toplevel)" || exit 2
SELF="scripts/check_secrets.sh"
fail=0
report() { printf '  %s\n' "$1"; fail=1; }

files() { git ls-files -z | tr '\0' '\n' | grep -vxF "$SELF"; }

echo "1. secret-bearing file names"
while IFS= read -r f; do
  case "$(basename "$f")" in
    .env.example) ;;
    .env|.env.*|*.pem|*.key|*.p12|*.pfx|id_rsa|id_ed25519|credentials.json) report "$f: tracked secret-bearing file" ;;
  esac
done < <(files)

scan() {  # $1 = rule name, $2 = ERE, $3 = optional ERE of allowed matches
  local name="$1" re="$2" allow="${3:-}"
  while IFS= read -r hit; do
    [ -z "$hit" ] && continue
    loc="${hit%%:*}"; rest="${hit#*:}"; line="${rest%%:*}"; text="${rest#*:}"
    if [ -n "$allow" ]; then
      leftover="$(printf '%s' "$text" | grep -oE -e "$re" | grep -vE -e "$allow" || true)"
      [ -z "$leftover" ] && continue
    fi
    report "$loc:$line: $name"
  done < <(files | tr '\n' '\0' | xargs -0 grep -nIE -e "$re" -- 2>/dev/null || true)
}

echo "2. secret value patterns"
scan "anthropic key"      'sk-ant-[A-Za-z0-9_-]{10,}'
scan "openai-style key"   'sk-[A-Za-z0-9]{20,}'
scan "github token"       '(ghp|gho|ghu|ghs|ghr)_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}'
scan "aws access key"     'AKIA[0-9A-Z]{16}'
scan "slack token"        'xox[abprs]-[A-Za-z0-9-]{10,}'
scan "nvidia key"         'nvapi-[A-Za-z0-9_-]{20,}'
scan "google api key"     'AIza[0-9A-Za-z_-]{35}'
scan "private key block"  '-----BEGIN [A-Z ]*PRIVATE KEY-----'

echo "3. generic machine identifiers"
scan "absolute home path" '/(Users|home)/[A-Za-z0-9._-]+' '/(Users|home)/(<[^>]*>|you|user|me|name|example|runner)$'
scan "email address"      '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}' '(noreply|no-reply)@|@users\.noreply\.github\.com|@example\.(com|org|net)'

echo "4. owner-specific identifiers"
IDS="${BRAINCASE_IDENTIFIERS:-../workspace/identifiers.txt}"
if [ -f "$IDS" ]; then
  n=0
  while IFS= read -r id; do
    id="${id%%#*}"; id="$(printf '%s' "$id" | tr -d '[:space:]')"
    [ -z "$id" ] && continue
    n=$((n + 1))
    while IFS= read -r hit; do
      [ -n "$hit" ] && report "${hit%%:*}:$(printf '%s' "${hit#*:}" | cut -d: -f1): identifier #$n from private list"
    done < <(files | tr '\n' '\0' | xargs -0 grep -nIiF -- "$id" 2>/dev/null || true)
  done < "$IDS"
  echo "  ($n identifiers checked)"
else
  echo "  WARNING: no private identifier list at $IDS; owner-specific check skipped"
fi

echo "5. commit author emails"
while IFS= read -r e; do
  case "$e" in
    *@users.noreply.github.com|noreply@*|*@noreply.*) ;;
    *) report "commit identity uses a non-noreply email" ;;
  esac
done < <(git log --format='%ae%n%ce' | sort -u)
git log --format='%(trailers:key=Co-Authored-By,valueonly)' | grep -oE '<[^>]+>' | sort -u | while IFS= read -r e; do
  case "$e" in *noreply*) ;; *) echo "  co-author trailer with non-noreply email" ;; esac
done | grep -q . && report "co-author trailer with non-noreply email"

if [ "$fail" -ne 0 ]; then echo "FAIL: do not push"; exit 1; fi
echo "OK"
