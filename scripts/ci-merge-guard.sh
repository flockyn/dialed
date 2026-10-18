#!/usr/bin/env bash
# Runs the merge guard against made-up Bash commands; needs no account.
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)

fail() { echo "::error::$1"; exit 1; }

# Feeds command $2 (already JSON-escaped) to the guard and checks it is denied when $1 is "deny".
case_() {
  local out
  out=$(echo "{\"session_id\":\"ci\",\"cwd\":\"/repo\",\"hook_event_name\":\"PreToolUse\",\"tool_name\":\"Bash\",\"tool_input\":{\"command\":\"$2\",\"description\":\"${3:-Run a command}\"}}" \
    | bash "$root/hooks/merge-guard.sh")
  if [ "$1" = deny ]; then
    printf '%s' "$out" | grep -q '"permissionDecision":"deny"' || fail "not denied: $2"
  else
    [ -z "$out" ] || fail "denied: $2"
  fi
  echo "ok: $1 $2"
}

echo "::group::merge-guard"
case_ deny 'gh pr merge 12 --squash'
case_ deny 'gh pr merge --squash --delete-branch'
case_ deny 'cd repo && gh  pr  merge 12 --squash'
case_ deny 'gh pr merge 12 --squash --match-head-commit'
case_ deny 'gh pr merge 12 --squash --match-head-commit \"$sha\"'
case_ deny 'gh pr merge 12 --squash --subject \"see --match-head-commit later\"'
case_ allow 'gh pr merge 12 --squash --match-head-commit 3f2a9c1'
case_ allow 'gh pr merge 12 --squash --match-head-commit=3f2a9c1d8e7b6a5f4e3d2c1b0a9f8e7d6c5b4a39'
case_ allow 'gh pr view 12 --json state'
case_ allow 'echo gh-pr-merge-notes'
case_ allow 'gh pr list' 'Check before gh pr merge'
echo "::endgroup::"

echo "merge guard checks passed"
