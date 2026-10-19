#!/usr/bin/env bash
# Runs the merge and test guards against made-up Bash commands; needs no account.
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)

fail() { echo "::error::$1"; exit 1; }

# Feeds command $2 (already JSON-escaped) to the guard and checks it is denied when $1 is "deny".
case_() {
  local out guard=${guard:-merge-guard}
  out=$(echo "{\"session_id\":\"ci\",\"cwd\":\"/repo\",\"hook_event_name\":\"PreToolUse\",\"tool_name\":\"Bash\",\"tool_input\":{\"command\":\"$2\",\"description\":\"${3:-Run a command}\"}}" \
    | bash "$root/hooks/$guard.sh")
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

guard=test-guard
echo "::group::test-guard"
case_ deny 'make check 2>&1 | grep -E \"^# (pass|fail)\"'
case_ deny 'perl -pi -e s/a/b/ src/x.js && make check 2>&1 | tail -20 | grep fail'
case_ deny 'npm run test | grep -c ok'
case_ deny 'cd app; go test ./... |grep FAIL'
case_ deny 'cat >> test/x.test.js <<EOF\ntest()\nEOF\nmake check 2>&1 | grep -E \"^# fail\"'
case_ allow 'make check 2>&1 | tail -20'
case_ allow 'make check 2>&1 | tail -20\ncat src/x.js | grep total'
case_ allow 'make check 2>&1 | tail -20; grep -n total src/x.js'
case_ allow 'make check && git log | grep fix'
case_ allow 'grep -rn \"make check\" CONTRIBUTING.md'
echo "::endgroup::"

echo "merge guard checks passed"
