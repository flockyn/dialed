#!/usr/bin/env bash
# Runs the gh check and every GitHub adapter command against the sandbox, as the adapters write them.
set -euo pipefail

R=flockyn/dialed-sandbox
O=flockyn
N=1
tag="${RUNNER_OS:-local}-${GITHUB_RUN_ID:-0}-${GITHUB_RUN_ATTEMPT:-0}"
cards=()
item=""

fail() { echo "::error::$1"; exit 1; }

# Retries a gh call twice, since GitHub's API sometimes fails a request for no reason of ours.
gh() { command gh "$@" && return; sleep 5; command gh "$@" && return; sleep 10; command gh "$@"; }
group() { echo "::group::$1"; }

# Closes this run's cards and removes its board item, even after a failure.
cleanup() {
  [ -n "$item" ] && gh project item-delete $N --owner $O --id "$item" >/dev/null || true
  for n in ${cards[@]+"${cards[@]}"}; do gh issue close "$n" -R $R --comment "smoke cleanup" >/dev/null 2>&1 || true; done
}
trap cleanup EXIT

group "tools/gh.md checks"
gh --version
gh auth status
if (unset GH_TOKEN GITHUB_TOKEN; GH_CONFIG_DIR="$(mktemp -d)" gh auth status >/dev/null 2>&1); then
  fail "gh auth status passed without a login"
fi
echo "gh auth status fails without a login"
echo "::endgroup::"

group "github-issues"
for l in "status: backlog" "status: ready" "status: doing" "status: review"; do
  gh label create "$l" -R $R --color 0E8A16 --force >/dev/null
done
a=$(gh issue create -R $R --title "smoke $tag blocker" --body "Smoke test card" --label "status: backlog")
a=${a##*/}; cards+=("$a")
b=$(gh issue create -R $R --title "smoke $tag blocked" --body "Smoke test card" --label "status: backlog")
b=${b##*/}; cards+=("$b")
echo "created #$a and #$b"

id=$(gh api repos/$R/issues/$a --jq .id)
gh api -X POST repos/$R/issues/$b/dependencies/blocked_by -F issue_id="$id" >/dev/null
[ "$(gh api repos/$R/issues/$b/dependencies/blocked_by --jq '.[0].state')" = open ] || fail "blocker not recorded"
echo "#$b is blocked by #$a"

gh issue edit "$b" -R $R --remove-label "status: backlog" --add-label "status: ready" >/dev/null
gh issue view "$b" -R $R --json labels --jq '[.labels[].name]' | grep -q '"status: ready"' || fail "move to ready not applied"
echo "#$b moved to ready"

[ "$(gh issue view "$b" -R $R --json number,title,body,labels,state,comments --jq .body)" = "Smoke test card" ] \
  || fail "reading #$b did not return its body"
echo "#$b read with its body"

# Lists lag behind edits, so poll the list command until it shows the card.
for _ in $(seq 1 10); do
  gh issue list -R $R --state open --label "status: ready" --limit 1000 --json number --jq '.[].number' | grep -qx "$b" && break
  sleep 3
done
gh issue list -R $R --state open --label "status: ready" --limit 1000 --json number --jq '.[].number' | grep -qx "$b" \
  || fail "#$b never appeared in the ready list"
echo "ready list shows #$b"

gh issue comment "$b" -R $R --body "smoke comment" >/dev/null
gh issue edit "$a" -R $R --remove-label "status: backlog" >/dev/null
gh issue close "$a" -R $R --comment "smoke done" >/dev/null
[ "$(gh issue view "$a" -R $R --json state,labels --jq '"\(.state) \(.labels | length)"')" = "CLOSED 0" ] \
  || fail "done did not close #$a and drop its label"
[ "$(gh api repos/$R/issues/$b/dependencies/blocked_by --jq '.[0].state')" = closed ] || fail "blocker still open"
echo "#$a done, #$b unblocked"
echo "::endgroup::"

group "github-projects"
pid=$(gh project view $N --owner $O --format json --jq .id)
fid=$(gh project field-list $N --owner $O --format json --jq '.fields[] | select(.name == "Stage") | .id')
ready=$(gh project field-list $N --owner $O --format json --jq '.fields[] | select(.name == "Stage") | .options[] | select(.name == "Ready") | .id')
[ -n "$pid" ] && [ -n "$fid" ] && [ -n "$ready" ] || fail "board, Stage field or Ready option not found"

item=$(gh project item-add $N --owner $O --url "https://github.com/$R/issues/$b" --format json --jq .id)
gh project item-edit --id "$item" --project-id "$pid" --field-id "$fid" --single-select-option-id "$ready" >/dev/null
stage=$(gh api graphql -f id="$item" -f field=Stage --jq '.data.node.fieldValueByName.name' -f query='
  query($id: ID!, $field: String!) { node(id: $id) { ... on ProjectV2Item {
    fieldValueByName(name: $field) { ... on ProjectV2ItemFieldSingleSelectValue { name } } } } }')
[ "$stage" = Ready ] || fail "board card is in '$stage', not Ready"
echo "#$b is in Ready on board $N"

# The board list lags behind moves, so poll it until it shows the card.
for _ in $(seq 1 10); do
  stage=$(gh project item-list $N --owner $O --format json --limit 1000 --jq ".items[] | select(.id == \"$item\") | .stage")
  [ "$stage" = Ready ] && break
  sleep 3
done
[ "$stage" = Ready ] || fail "the board list never showed #$b in Ready"
echo "board list shows #$b in Ready"
echo "::endgroup::"

echo "smoke passed on $tag"
