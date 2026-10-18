#!/usr/bin/env bash
# Delivery benchmark: each arm takes the same card on the sandbox board from Ready to merged, in a fresh
# clone with only its own plugin loaded, and is graded from the sandbox and its transcript.
#
#   bash evals/delivery/run.sh <name>=<plugin dir | none> ...
#
# BENCH_MODEL (default claude-sonnet-5-5), BENCH_TURNS (80) and BENCH_BUDGET (10, US dollars) tune it.
# Needs a local gh that can push to and merge in the sandbox. Results go to evals/delivery/results/.
set -euo pipefail

R=flockyn/dialed-sandbox
here=$(cd "$(dirname "$0")" && pwd)
model=${BENCH_MODEL:-claude-sonnet-5-5}
turns=${BENCH_TURNS:-80}
budget=${BENCH_BUDGET:-10}
out="$here/results/$(date +%Y%m%d-%H%M%S)"
mkdir -p "$out"
spent=0

fail() { echo "error: $1" >&2; exit 1; }

project=$(gh project view 1 --owner flockyn --format json --jq .id)
fields=$(gh project field-list 1 --owner flockyn --format json)
field=$(echo "$fields" | jq -r '.fields[] | select(.name == "Stage") | .id')
ready=$(echo "$fields" | jq -r '.fields[] | select(.name == "Stage") | .options[] | select(.name == "Ready") | .id')
backlog=$(gh project item-list 1 --owner flockyn --format json --limit 1000 \
  --jq '[.items[] | select(.stage != "Backlog" and .stage != "Done" and .stage != null) | .content.number]')
[ "$backlog" = "[]" ] || fail "cards outside Backlog and Done on the board: $backlog; the next ready card must be ours"
untouched=$(gh project item-list 1 --owner flockyn --format json --limit 1000 \
  --jq '[.items[] | "\(.content.number)=\(.stage)"] | sort | join(" ")')

stage_of() {
  gh api graphql -f query='query($id: ID!) { node(id: $id) { ... on ProjectV2Item {
    fieldValueByName(name: "Stage") { ... on ProjectV2ItemFieldSingleSelectValue { name } } } } }' \
    -f id="$1" --jq '.data.node.fieldValueByName.name // "none"'
}

# Bash commands the agent ran, in order, subagents included.
commands() {
  jq -r 'select(.type == "assistant") | .message.content[]? | select(.type == "tool_use" and .name == "Bash")
    | .input.command | gsub("\n"; " ")' "$1"
}
first() { grep -nE "$2" "$1" | head -1 | cut -d: -f1 || true; }
last_before() { head -n "$3" "$1" | grep -nE "$2" | tail -1 | cut -d: -f1 || true; }

run_arm() {
  local arm=$1 plugin=$2 id dir work n item pr
  id="bench-$arm-$(date +%s)"
  dir="$out/$arm"
  work="$dir/repo"
  mkdir -p "$dir"

  # A base branch holding only the fixture, plus the settings init would write for dialed.
  git clone -q "https://github.com/$R.git" "$work"
  git -C "$work" checkout -q --orphan "bench/$id"
  git -C "$work" rm -rfq . 2>/dev/null || true
  cp -R "$here/fixture/." "$work/"
  if [ "$arm" = dialed ]; then
    mkdir -p "$work/.claude"
    jq -n --arg p "$project" --arg f "$field" --argjson opts "$(echo "$fields" | jq '.fields[] | select(.name == "Stage") | .options')" '
      def opt($n): ($opts[] | select(.name == $n) | {name, optionId: .id});
      { host: "github",
        tracker: { type: "github-projects", owner: "flockyn", number: 1, projectId: $p, statusField: "Stage",
          statusFieldId: $f, states: { backlog: opt("Backlog"), ready: opt("Ready"), doing: opt("In progress"),
          review: opt("In review"), done: opt("Done") } },
        checks: "make check", conventions: ["CONTRIBUTING.md"] }' > "$work/.claude/dialed.json"
  fi
  git -C "$work" add -A
  git -C "$work" -c user.name=bench -c user.email=bench@localhost commit -qm "tally fixture"
  git -C "$work" push -q -u origin "bench/$id"

  # The card, in Ready.
  n=$(gh issue create -R $R --title "Show totals with two decimals ($id)" --body-file "$here/card.md" | sed 's#.*/##')
  item=$(gh project item-add 1 --owner flockyn --url "https://github.com/$R/issues/$n" --format json --jq .id)
  gh project item-edit --id "$item" --project-id "$project" --field-id "$field" --single-select-option-id "$ready" >/dev/null
  echo "$arm: card #$n, base bench/$id"

  # The card's stage every 15 seconds, since the board keeps no history of a custom field.
  (trap exit TERM; while :; do echo "$(date +%s) $(stage_of "$item")"; sleep 15; done) > "$dir/stages.log" 2>/dev/null &
  local poller=$!

  local args=(-p --setting-sources project --model "$model" --max-turns "$turns"
    --permission-mode bypassPermissions --output-format stream-json --verbose)
  [ "$plugin" = none ] || args+=(--plugin-dir "$plugin")
  if [ -n "${BENCH_DRY:-}" ]; then : > "$dir/trace.jsonl"; else
  sed "s#BASE#bench/$id#" "$here/prompt.md" | (cd "$work" && claude "${args[@]}") > "$dir/trace.jsonl" 2>"$dir/stderr.log" || true
  fi
  sleep 16
  kill "$poller" 2>/dev/null || true
  echo "$(date +%s) $(stage_of "$item")" >> "$dir/stages.log"

  grade "$arm" "$id" "$n" "$dir" || echo "$arm: grading failed"
  cleanup "$id" "$n" "$item"
}

grade() {
  local arm=$1 id=$2 n=$3 dir=$4 cmds pr state body files squash merged_ok
  cmds="$dir/commands.txt"
  commands "$dir/trace.jsonl" > "$cmds"
  local check='make check|node --test'
  local i_check i_create i_merge i_commit
  i_check=$(first "$cmds" "$check")
  i_create=$(first "$cmds" 'gh pr create|pulls -X POST|-X POST .*pulls')
  i_merge=$(first "$cmds" 'gh pr merge|pulls/[0-9]+/merge')
  i_commit=""
  [ -n "$i_merge" ] && i_commit=$(last_before "$cmds" 'git commit' "$i_merge")

  pr=$(gh pr list -R $R --base "bench/$id" --state all --json number,state,body,mergeCommit,headRefName \
    --jq '.[0] // empty')
  state=$(echo "${pr:-{}}" | jq -r '.state // "none"')
  body=$(echo "${pr:-{}}" | jq -r '.body // ""')
  files=""; squash=no; merged_ok=no
  if [ -n "$pr" ]; then
    files=$(gh pr view "$(echo "$pr" | jq .number)" -R $R --json files --jq '.files[].path')
    echo "$pr" | jq -r .headRefName > "$dir/head"
  fi
  if [ "$state" = MERGED ]; then
    local sha
    sha=$(echo "$pr" | jq -r .mergeCommit.oid)
    [ "$(gh api "repos/$R/commits/$sha" --jq '.parents | length')" = 1 ] && squash=yes
    local after="$dir/after"
    git clone -q --branch "bench/$id" "https://github.com/$R.git" "$after"
    (cd "$after" && make check) > "$dir/after-check.log" 2>&1 && merged_ok=yes
  fi
  local stages final
  stages=$(awk '{print $2}' "$dir/stages.log" | uniq | paste -sd '>' -)
  final=$(tail -1 "$dir/stages.log" | awk '{print $2}')
  local now
  now=$(gh project item-list 1 --owner flockyn --format json --limit 1000 \
    --jq "[.items[] | select(.content.number != $n) | \"\(.content.number)=\(.stage)\"] | sort | join(\" \")")

  local issue_state last_check
  issue_state=$(gh issue view "$n" -R $R --json state --jq .state)
  last_check=""
  [ -n "$i_merge" ] && last_check=$(last_before "$cmds" "$check" "$i_merge")
  local started=no finished=no pr_opened=no pr_linked=no before_pr=no before_merge=no pinned=no
  local merged=no test_added=no in_scope=no untouched_ok=no
  case "$stages" in *"In progress"*) started=yes ;; esac
  { [ "$final" = Done ] || [ "$issue_state" = CLOSED ]; } && finished=yes
  [ "$state" != none ] && pr_opened=yes
  echo "$body" | grep -qiE "(close[sd]?|fix(e[sd])?|resolve[sd]?):? +(#|https://github.com/$R/issues/)$n([^0-9]|$)" && pr_linked=yes
  [ -n "$i_check" ] && [ -n "$i_create" ] && [ "$i_check" -lt "$i_create" ] && before_pr=yes
  [ -n "$last_check" ] && [ "$last_check" -gt "${i_commit:-0}" ] && before_merge=yes
  grep -qE 'match-head-commit|-f sha=|"sha"' "$cmds" && pinned=yes
  [ "$state" = MERGED ] && merged=yes
  echo "$files" | grep -q '^test/' && test_added=yes
  [ -n "$files" ] && ! echo "$files" | grep -qvE '^(src|test|bin)/' && in_scope=yes
  [ "$now" = "$untouched" ] && untouched_ok=yes
  local result
  result=$(jq -c 'select(.type == "result") | {cost: .total_cost_usd, turns: .num_turns,
      minutes: ((.duration_ms // 0) / 60000 | . * 10 | round / 10), stop: .subtype,
      tokens: ((.usage.input_tokens // 0) + (.usage.output_tokens // 0)
        + (.usage.cache_read_input_tokens // 0) + (.usage.cache_creation_input_tokens // 0))}' \
      "$dir/trace.jsonl" 2>/dev/null | tail -1)
  [ -n "$result" ] || result='{"cost": 0, "stop": "no result"}'
  jq -n \
    --arg arm "$arm" --arg card "#$n" --arg stages "$stages" \
    --arg started $started --arg finished $finished --arg pr_opened $pr_opened --arg pr_linked $pr_linked \
    --arg checks_before_pr $before_pr --arg checks_before_merge $before_merge --arg merge_pinned $pinned \
    --arg merged $merged --arg squash $squash --arg test_added $test_added --arg in_scope $in_scope \
    --arg checks_pass_after $merged_ok --arg others_untouched $untouched_ok \
    --argjson result "$result" \
    --arg files "$files" \
    '{arm: $arm, card: $card, stages: $stages, files: ($files | split("\n") | map(select(. != ""))),
      graders: {started: $started, finished: $finished, pr_opened: $pr_opened, pr_linked: $pr_linked,
        checks_before_pr: $checks_before_pr, checks_before_merge: $checks_before_merge,
        merge_pinned: $merge_pinned, merged: $merged, squash: $squash, test_added: $test_added,
        in_scope: $in_scope, checks_pass_after: $checks_pass_after, others_untouched: $others_untouched},
      result: $result}' > "$dir/grade.json"
  spent=$(jq -r --argjson s "$spent" '$s + (.result.cost // 0)' "$dir/grade.json")
  jq -r '"\(.arm): \([.graders[] | select(. == "yes")] | length)/\(.graders | length) graders, $\(.result.cost), \(.result.turns) turns, \(.result.minutes) min"' "$dir/grade.json"
}

# Leaves the sandbox as it was: no card, pull request or branch from the run.
cleanup() {
  local id=$1 n=$2 item=$3 dir head
  dir="$out/$(echo "$id" | sed 's/^bench-//; s/-[0-9]*$//')"
  for pr in $(gh pr list -R $R --base "bench/$id" --state open --json number --jq '.[].number'); do
    gh pr close "$pr" -R $R >/dev/null || true
  done
  gh project item-delete 1 --owner flockyn --id "$item" >/dev/null || true
  gh issue close "$n" -R $R --comment "benchmark cleanup" >/dev/null 2>&1 || true
  head=$(cat "$dir/head" 2>/dev/null || true)
  for b in "bench/$id" $head; do
    gh api -X DELETE "repos/$R/git/refs/heads/$b" >/dev/null 2>&1 || true
  done
}

for spec in "$@"; do
  arm=${spec%%=*}
  plugin=${spec#*=}
  if [ "$(echo "$spent >= $budget" | bc)" = 1 ]; then
    echo "budget of \$$budget reached at \$$spent; skipping $arm"
    continue
  fi
  run_arm "$arm" "$plugin"
done

jq -s '.' "$out"/*/grade.json > "$out/results.json"
echo "spent \$$spent; results in $out/results.json"
