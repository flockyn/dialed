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
# rewrite_ <command> <rewritten command>, both already JSON-escaped: the guard swaps the grep for tail.
rewrite_() {
  local out
  out=$(echo "{\"session_id\":\"ci\",\"cwd\":\"/repo\",\"hook_event_name\":\"PreToolUse\",\"tool_name\":\"Bash\",\"tool_input\":{\"command\":\"$1\",\"description\":\"Run the tests\",\"timeout\":60000}}" \
    | bash "$root/hooks/test-guard.sh")
  printf '%s' "$out" | grep -qF "\"updatedInput\":{\"command\":\"$2\",\"description\":\"Run the tests\",\"timeout\":60000}" \
    || fail "not rewritten to: $2: $out"
  printf '%s' "$out" | grep -q permissionDecision && fail "the rewrite decides the permission: $out"
  echo "ok: rewrite $1"
}
echo "::group::test-guard"
rewrite_ 'make check 2>&1 | grep -E \"^# (pass|fail)\"' 'make check 2>&1 | tail -30 '
rewrite_ 'perl -pi -e s/a/b/ src/x.js && make check 2>&1 | tail -20 | grep fail' 'perl -pi -e s/a/b/ src/x.js && make check 2>&1 | tail -20 | tail -30 '
rewrite_ 'npm run test | grep -c ok' 'npm run test | tail -30 '
rewrite_ 'cd app; go test ./... |grep FAIL; echo done' 'cd app; go test ./... | tail -30 ; echo done'
rewrite_ 'cat >> test/x.test.js <<EOF\ntest()\nEOF\nmake check 2>&1 | grep -E \"^# fail\"\nperl -pi -e s/x/y/ a.js && make check 2>&1 | grep fail' 'cat >> test/x.test.js <<EOF\ntest()\nEOF\nmake check 2>&1 | tail -30 \nperl -pi -e s/x/y/ a.js && make check 2>&1 | tail -30 '
rewrite_ 'make check 2>&1 | grep fail && git commit -qm x' 'make check 2>&1 | tail -30 && git commit -qm x'
rewrite_ '(cd \"$trial\" && make check 2>&1 | grep -E \"^ℹ (pass|fail)\"); echo $?' '(cd \"$trial\" && make check 2>&1 | tail -30 ); echo $?'
rewrite_ 'make check | grep -E '"'"'fail|pass'"'"' | head -3' 'make check | tail -30 | head -3'
rewrite_ 'make check | grep a\\.b c' 'make check | tail -30 '
rewrite_ 'make check | grep a\\\\.b c; ls' 'make check | tail -30 ; ls'
case_ allow 'make check 2>&1 | tail -20'
case_ allow 'make check 2>&1 | tail -20\ncat src/x.js | grep total'
case_ allow 'make check 2>&1 | tail -20; grep -n total src/x.js'
case_ allow 'make check && git log | grep fix'
case_ allow 'grep -rn \"make check\" CONTRIBUTING.md'
echo "::endgroup::"

echo "merge guard checks passed"
