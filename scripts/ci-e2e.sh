#!/usr/bin/env bash
# Checks what a headless /dialed:init and its card operations left in the sandbox, then cleans up.
set -euo pipefail

R=flockyn/dialed-sandbox
title="e2e $GITHUB_RUN_ID"

fail() { echo "::error::$1"; exit 1; }

# Removes the run's card from the board and closes its issue, even after a failure.
cleanup() {
  for id in $(gh project item-list 1 --owner flockyn --format json --limit 1000 --jq ".items[] | select(.content.title == \"$title\") | .id"); do
    gh project item-delete 1 --owner flockyn --id "$id" >/dev/null || true
  done
  for n in $(gh issue list -R $R --state open --limit 1000 --json number,title --jq ".[] | select(.title == \"$title\") | .number"); do
    gh issue close "$n" -R $R --comment "e2e cleanup" >/dev/null || true
  done
}
trap cleanup EXIT

[ -f .claude/dialed.json ] || fail "init did not write .claude/dialed.json"
cat .claude/dialed.json
check() { [ "$(jq -r "$1" .claude/dialed.json)" = "$2" ] || fail "$1 is not $2"; }
check .host github
check .tracker.type github-projects
check .tracker.owner flockyn
check .tracker.number 1
check .tracker.statusField Stage
check '.tracker.states.ready.name' Ready
check '.tracker.states | has("On Hold")' false
check .deleteBranch true
echo "settings are right"

n=$(gh issue list -R $R --state open --limit 1000 --json number,title --jq ".[] | select(.title == \"$title\") | .number")
[ -n "$n" ] || fail "no open card titled '$title'"
# The board list lags behind moves, so poll it until it shows the card.
for _ in $(seq 1 10); do
  stage=$(gh project item-list 1 --owner flockyn --format json --limit 1000 --jq ".items[] | select(.content.number == $n) | .stage")
  [ "$stage" = Ready ] && break
  sleep 3
done
[ "$stage" = Ready ] || fail "card #$n is in '$stage', not Ready"
echo "card #$n is in Ready"
