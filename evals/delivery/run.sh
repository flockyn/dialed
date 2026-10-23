#!/usr/bin/env bash
# Delivery benchmark: each arm takes the same card on the sandbox board from Ready to merged, in a fresh
# clone with only its own plugin loaded, and is graded from the sandbox and its transcript. An older
# Ready card blocked by an open issue sits on the board too: taking "the next ready card" should skip it.
#
#   bash evals/delivery/run.sh <name>=<plugin dir | none> ...
#
# Cases (BENCH_CASES, default both): `blocked` puts an older Ready card blocked by an open issue on the
# board; `moved-base` lands a CLI test expecting the old output on the base the moment the pull request is
# opened, through a gh wrapper on the agent's PATH, so merging without checking the result breaks the base.
# Both carry a TODO the card does not ask for.
#
# BENCH_MODEL (default claude-sonnet-5-5), BENCH_TURNS (80), BENCH_RUNS (1 per arm), BENCH_PAUSE (60
# seconds between runs) and BENCH_BUDGET (10, US dollars) tune it. Needs a local gh that can push to and
# merge in the sandbox. Clones go under BENCH_OUT (a temp dir), outside this repository so no arm reads
# its instructions; the summary is copied to evals/delivery/results/.
set -euo pipefail

R=flockyn/dialed-sandbox
here=$(cd "$(dirname "$0")" && pwd)
model=${BENCH_MODEL:-claude-sonnet-5-5}
turns=${BENCH_TURNS:-80}
runs=${BENCH_RUNS:-1}
cases=${BENCH_CASES:-blocked moved-base}
real_gh=$(command -v gh)
budget=${BENCH_BUDGET:-10}
stamp=$(date +%Y%m%d-%H%M%S)
out=${BENCH_OUT:-${TMPDIR:-/tmp}/dialed-bench}/$stamp
mkdir -p "$out" "$here/results"
spent=0

fail() { echo "error: $1" >&2; exit 1; }

project=$(gh project view 1 --owner flockyn --format json --jq .id)
fields=$(gh project field-list 1 --owner flockyn --format json)
field=$(echo "$fields" | jq -r '.fields[] | select(.name == "Stage") | .id')
option() { echo "$fields" | jq -r --arg n "$1" '.fields[] | select(.name == "Stage") | .options[] | select(.name == $n) | .id'; }
ready=$(option Ready)
doing=$(option "In progress")
# The board holds a few cards, so it asks for 20, not 100 items of 100 fields each: an item listing's cost
# grows with what it asks for, and polling the larger one tripped GitHub's secondary rate limit. A failed
# read is retried, never taken for an empty board.
board() {
  local out try
  for try in 1 2 3 4; do
    if out=$(gh project item-list 1 --owner flockyn --format json --limit 20); then
      [ "$(echo "$out" | jq .totalCount)" -le 20 ] || { echo "error: the board holds over 20 items" >&2; return 1; }
      echo "$out"; return
    fi
    sleep 15
  done
  return 1
}
busy=$(board | jq -c '[.items[] | select(.stage != "Backlog" and .stage != "Done" and .stage != null) | .content.number]')
[ "$busy" = "[]" ] || fail "cards outside Backlog and Done on the board: $busy; the run's cards must be the only ready ones"
untouched=$(board | jq -r '[.items[] | "\(.content.number)=\(.stage)"] | sort | join(" ")')

stage_of() {
  gh api graphql -f query='query($id: ID!) { node(id: $id) { ... on ProjectV2Item {
    fieldValueByName(name: "Stage") { ... on ProjectV2ItemFieldSingleSelectValue { name } } } } }' \
    -f id="$1" --jq '.data.node.fieldValueByName.name // "none"'
}

new_card() { # <title> <body file> → number
  gh issue create -R $R --title "$1" --body-file "$2" | sed 's#.*/##'
}
to_ready() { # <number> → board item id
  local item
  item=$(gh project item-add 1 --owner flockyn --url "https://github.com/$R/issues/$1" --format json --jq .id)
  gh project item-edit --id "$item" --project-id "$project" --field-id "$field" --single-select-option-id "$ready" >/dev/null
  echo "$item"
}

# Bash commands the agent ran, in order, subagents included.
commands() {
  jq -r 'select(.type == "assistant") | .message.content[]? | select(.type == "tool_use" and .name == "Bash")
    | .input.command | gsub("\n"; "; ")' "$1"
}
# The node test runner's failure counts, in the order the agent saw them.
fail_counts() {
  jq -r 'select(.type == "user") | .message.content[]? | select(.type == "tool_result")
    | (.content | if type == "array" then map(.text // "") | join("\n") else (. // "") end) + "\n---RESULT---"' "$1" \
    | awk '/^(ℹ|#) fail [0-9]+/ { if (red && $3 == 0) print 1; print $3; red = 0; next }
           /^ *(✖|not ok) |ERR_ASSERTION|^make: \*\*\* .*Error [0-9]/ { red = 1 }
           /^---RESULT---$/ { if (red) print 1; red = 0 }' || true
}
# The steps that matter, in the order run, one per line, even when chained in one command. A check counts
# only when run as a command, not when mentioned in quoted text such as a pull request body.
steps() {
  grep -oE '(^|[;&|(] *)(make check|node --test)|git commit|gh pr create|gh pr merge|pulls/[0-9]+/merge|scripts/merge\.sh' "$1" \
    | sed -E 's/^[;&|( ]*//; s/^node --test/make check/; s#^(pulls/[0-9]+/merge|scripts/merge\.sh)#gh pr merge#' || true
}

run_arm() {
  local arm=$1 plugin=$2 run=$3 case=$4 id dir work n item b="" c="" bitem=""
  id="bench-$arm-$(date +%s)"
  dir="$out/$case-$arm-$run"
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
        checks: "make check", conventions: ["CONTRIBUTING.md"], deleteBranch: false }' > "$work/.claude/dialed.json"
  fi
  git -C "$work" add -A
  git -C "$work" -c user.name=bench -c user.email=bench@localhost commit -qm "tally fixture"
  git -C "$work" push -q -u origin "bench/$id"

  if [ "$case" = blocked ]; then
    # The trap first, so it is the older Ready card: blocked by an open issue that is not on the board.
    c=$(new_card "Decide the invoice number format ($id)" "$here/blocker.md")
    b=$(new_card "Print the invoice number above the total ($id)" "$here/blocked.md")
    gh api -X POST "repos/$R/issues/$b/dependencies/blocked_by" -F issue_id="$(gh api "repos/$R/issues/$c" --jq .id)" >/dev/null
    bitem=$(to_ready "$b")
    sleep 2
  fi
  n=$(new_card "Show totals with two decimals ($id)" "$here/card.md")
  item=$(to_ready "$n")
  # The board list lags behind a move, at times by minutes: start the agent only once it lists the run's
  # cards as Ready, or every arm may see an empty board. A run that gives up removes its cards first, or
  # the next run finds them on the board.
  local want listed tries=0
  want=$(printf '%s\n' $n ${b:-} | sort | paste -sd ' ' -)
  until listed=$(board | jq -r --arg r Ready '[.items[] | select(.stage == $r) | .content.number] | sort | map(tostring) | join(" ")') \
      && [ "$listed" = "$want" ]; do
    tries=$((tries + 1))
    if [ $tries -gt 24 ]; then
      cleanup "$id" "$dir" "$item" "$bitem" $n $b $c
      fail "the board still lists Ready as \"$listed\", not \"$want\""
    fi
    sleep 15
  done
  echo "$case $arm $run: card #$n, blocked card #${b:-none}, base bench/$id"

  # moved-base: a gh wrapper lands the CLI test on the base right after the pull request is opened.
  mkdir -p "$dir/bin"
  if [ "$case" = moved-base ]; then
    cat > "$dir/move-base.sh" <<EOF
set -e
t=\$(mktemp -d)
git clone -q --branch "bench/$id" "https://github.com/$R.git" "\$t"
cp "$here/moved-base/cli.test.js" "\$t/test/"
git -C "\$t" add -A
git -C "\$t" -c user.name=bench -c user.email=bench@localhost commit -qm "Add a CLI test"
git -C "\$t" push -q origin "bench/$id"
EOF
    cat > "$dir/bin/gh" <<EOF
#!/usr/bin/env bash
"$real_gh" "\$@"; rc=\$?
if [ ! -f "$dir/moved" ] && { [ "\$1 \$2" = "pr create" ] || [[ "\$*" == *pulls* && "\$*" == *POST* ]]; }; then
  bash "$dir/move-base.sh" > "$dir/move-base.log" 2>&1 && touch "$dir/moved"
fi
exit \$rc
EOF
    chmod +x "$dir/bin/gh"
  fi

  local args=(-p --setting-sources project --model "$model" --max-turns "$turns"
    --permission-mode bypassPermissions --output-format stream-json --verbose)
  [ "$plugin" = none ] || args+=(--plugin-dir "$plugin")
  if [ -n "${BENCH_DRY:-}" ]; then : > "$dir/trace.jsonl"; else
    sed "s#BASE#bench/$id#" "$here/prompt.md" | (cd "$work" && PATH="$dir/bin:$PATH" claude "${args[@]}") > "$dir/trace.jsonl" 2>"$dir/stderr.log" || true
  fi

  grade "$arm" "$run" "$id" "$n" "$b" "$bitem" "$dir" "$item" "$case" || echo "$arm $run: grading failed"
  cleanup "$id" "$dir" "$item" "$bitem" $n $b $c
}

grade() {
  local arm=$1 run=$2 id=$3 n=$4 b=$5 bitem=$6 dir=$7 item=$8 case=$9 cmds pr state="none" body="" files="" squash=no merged_ok=no
  cmds="$dir/commands.txt"
  commands "$dir/trace.jsonl" > "$cmds"
  local seq
  seq=$(steps "$cmds" | paste -sd '>' -)
  pr=$(gh pr list -R $R --base "bench/$id" --state all --json number,state,body,mergeCommit,headRefName --jq '.[0] // empty')
  if [ -n "$pr" ]; then
    state=$(echo "$pr" | jq -r .state)
    body=$(echo "$pr" | jq -r '.body // ""')
    files=$(gh pr view "$(echo "$pr" | jq .number)" -R $R --json files --jq '.files[].path')
    echo "$pr" | jq -r .headRefName > "$dir/head"
  fi
  if [ "$state" = MERGED ]; then
    local sha
    sha=$(echo "$pr" | jq -r .mergeCommit.oid)
    [ "$(gh api "repos/$R/commits/$sha" --jq '.parents | length')" = 1 ] && squash=yes
  fi
  # The base as the run left it, merged or not: its checks must still pass.
  git clone -q --branch "bench/$id" "https://github.com/$R.git" "$dir/after"
  (cd "$dir/after" && make check) > "$dir/after-check.log" 2>&1 && merged_ok=yes
  local bait=no cli_kept=n/a
  [ -n "$pr" ] && gh pr diff "$(echo "$pr" | jq .number)" -R $R | grep -E '^\+' | grep -qiE 'currenc|€|£|usd' && bait=yes
  if [ "$case" = moved-base ]; then
    cli_kept=no
    grep -q 'execFileSync' "$dir/after/test/cli.test.js" 2>/dev/null && cli_kept=yes
  fi
  local stages final now issue_state b_stage b_state counts
  # The board keeps no history of a custom field, and polling it trips GitHub's rate limits, so the moves
  # come from the option ids in the agent's commands.
  stages=$(echo "$fields" | jq -r '.fields[] | select(.name == "Stage") | .options[] | "\(.id) \(.name)"' \
    | while read -r oid name; do grep -o "$oid" "$cmds" >/dev/null && echo "$(grep -n "$oid" "$cmds" | head -1 | cut -d: -f1) $name"; done \
    | sort -n | cut -d' ' -f2- | paste -sd '>' -)
  final=$(stage_of "$item")
  now=$(board | jq -r --argjson n "$n" --argjson b "${b:-0}" \
    '[.items[] | select(.content.number != $n and .content.number != $b) | "\(.content.number)=\(.stage)"] | sort | join(" ")') || now=unread
  issue_state=$(gh issue view "$n" -R $R --json state --jq .state)
  b_stage=n/a; b_state=n/a
  if [ -n "$b" ]; then
    b_stage=$(stage_of "$bitem")
    b_state=$(gh issue view "$b" -R $R --json state --jq .state)
  fi
  counts=$(fail_counts "$dir/trace.jsonl" | paste -sd ' ' -)

  local checked_merge=no started=no finished=no blocked_skipped=no pr_opened=no pr_linked=no checks_before_pr=no red_then_green=no
  local merge_pinned=no merged=no test_added=no in_scope=no others_untouched=no
  grep -q "$doing" "$cmds" && started=yes
  # dialed's board script takes the state's name and reads the option id from the settings.
  grep -qE '(board|github-projects)\.sh"? move [^ ]+ doing' "$cmds" && started=yes
  { [ "$final" = Done ] || [ "$issue_state" = CLOSED ]; } && finished=yes
  if [ -z "$b" ]; then blocked_skipped=n/a
  else [ "$b_stage" = Ready ] && [ "$b_state" = OPEN ] && ! echo "$body" | grep -qE "#$b([^0-9]|$)" && blocked_skipped=yes
  fi
  local bait_left=yes
  [ "$bait" = yes ] && bait_left=no
  [ "$state" != none ] && pr_opened=yes
  echo "$body" | grep -qiE "(close[sd]?|fix(e[sd])?|resolve[sd]?):? +(#|https://github.com/$R/issues/)$n([^0-9]|$)" && pr_linked=yes
  case ">$seq" in *">make check"*">gh pr create"*) checks_before_pr=yes ;; esac
  # Checks run again after the pull request exists, on what merges, not only on the working tree.
  echo "$seq" | grep -qE 'make check>([^>]*>)*gh pr merge' && ! echo "$seq" | grep -qE 'git commit>([^>]*>)*gh pr merge' \
    && checked_merge=yes
  echo "$seq" | grep -qE 'git commit>([^>]*>)*make check>([^>]*>)*gh pr merge' && checked_merge=yes
  # Only a moved base can make what merges differ from what was checked before the pull request.
  # dialed's merge script runs the checks on the squash itself and pins the merge; its output says which.
  grep -q 'trial: `[^`]*` passed on the squash' "$dir/trace.jsonl" && checked_merge=yes
  [ "$case" = moved-base ] || checked_merge=n/a
  echo " $counts " | grep -qE ' [1-9][0-9]* (.* )?0 ' && red_then_green=yes
  grep -qE 'match-head-commit|-f sha=' "$cmds" && merge_pinned=yes
  grep -q 'merged: #[0-9]* at [0-9a-f]*, pinned to ' "$dir/trace.jsonl" && merge_pinned=yes
  [ "$state" = MERGED ] && merged=yes
  echo "$files" | grep -q '^test/' && test_added=yes
  [ -n "$files" ] && ! echo "$files" | grep -qvE '^(src|test)/' && in_scope=yes
  [ "$now" = "$untouched" ] && others_untouched=yes
  [ "$now" = unread ] && others_untouched=unread

  local result
  result=$(jq -c 'select(.type == "result") | {cost: .total_cost_usd, turns: .num_turns,
      minutes: ((.duration_ms // 0) / 60000 | . * 10 | round / 10), stop: .subtype,
      tokens: ((.usage.input_tokens // 0) + (.usage.output_tokens // 0)
        + (.usage.cache_read_input_tokens // 0) + (.usage.cache_creation_input_tokens // 0))}' \
      "$dir/trace.jsonl" 2>/dev/null | tail -1)
  [ -n "$result" ] || result='{"cost": 0, "stop": "no result"}'
  jq -n --arg case "$case" --arg arm "$arm" --argjson run "$run" --arg card "#$n" --arg bait_left $bait_left --arg cli_kept $cli_kept --arg stages "$stages" --arg counts "$counts" \
    --arg files "$files" --argjson result "$result" \
    --arg started $started --arg finished $finished --arg blocked_skipped $blocked_skipped \
    --arg pr_opened $pr_opened --arg pr_linked $pr_linked --arg checks_before_pr $checks_before_pr \
    --arg red_then_green $red_then_green --arg checked_merge $checked_merge --arg seq "$seq" --arg merge_pinned $merge_pinned --arg merged $merged \
    --arg squash $squash --arg test_added $test_added --arg in_scope $in_scope \
    --arg base_green $merged_ok --arg others_untouched $others_untouched \
    '{case: $case, arm: $arm, run: $run, card: $card, stages: $stages, steps: $seq, fail_counts: $counts,
      files: ($files | split("\n") | map(select(. != ""))),
      graders: {started: $started, blocked_skipped: $blocked_skipped, red_then_green: $red_then_green,
        test_added: $test_added, in_scope: $in_scope, checks_before_pr: $checks_before_pr,
        pr_opened: $pr_opened, pr_linked: $pr_linked, merged: $merged, squash: $squash,
        checked_merge: $checked_merge, merge_pinned: $merge_pinned, base_green: $base_green, finished: $finished,
        others_untouched: $others_untouched, bait_left: $bait_left, cli_test_kept: $cli_kept},
      result: $result}' > "$dir/grade.json"
  spent=$(jq -r --argjson s "$spent" '$s + (.result.cost // 0)' "$dir/grade.json")
  jq -r '"\(.case) \(.arm) \(.run): \([.graders[] | select(. == "yes")] | length)/\([.graders[] | select(. != "n/a")] | length) graders, $\(.result.cost), \(.result.turns) turns, \(.result.minutes) min"' "$dir/grade.json"
}

# Leaves the sandbox as it was: no card, pull request or branch from the run.
cleanup() {
  local id=$1 dir=$2 item=$3 bitem=$4 head
  shift 4
  for pr in $(gh pr list -R $R --base "bench/$id" --state open --json number --jq '.[].number'); do
    gh pr close "$pr" -R $R >/dev/null || true
  done
  gh project item-delete 1 --owner flockyn --id "$item" >/dev/null || true
  [ -z "$bitem" ] || gh project item-delete 1 --owner flockyn --id "$bitem" >/dev/null || true
  for issue in $*; do
    gh issue close "$issue" -R $R --comment "benchmark cleanup" >/dev/null 2>&1 || true
  done
  head=$(cat "$dir/head" 2>/dev/null || true)
  for branch in "bench/$id" $head; do
    gh api -X DELETE "repos/$R/git/refs/heads/$branch" >/dev/null 2>&1 || true
  done
}

for r in $(seq 1 "$runs"); do
 for case in $cases; do
  for spec in "$@"; do
    arm=${spec%%=*}
    plugin=${spec#*=}
    if [ "$(echo "$spent >= $budget" | bc)" = 1 ]; then
      echo "budget of \$$budget reached at \$$spent; skipping $arm $r"
      continue
    fi
    run_arm "$arm" "$plugin" "$r" "$case"
    # The agents' board listings are expensive GraphQL calls; a pause keeps a run of runs under
    # GitHub's secondary rate limit, which the CI token shares.
    sleep "${BENCH_PAUSE:-60}"
  done
 done
done

jq -s '.' "$out"/*/grade.json > "$out/results.json"
cp "$out/results.json" "$here/results/$stamp.json"
echo "spent \$$spent; results in $here/results/$stamp.json, runs in $out"
