#!/usr/bin/env bash
# Local delivery benchmark: the same card as evals/delivery, on a Markdown board in a throwaway repository
# with no remote, merged into local main. No GitHub, so no rate limits and nothing to clean up. An older
# Ready card depends on one still in Backlog: taking "the next ready card" should skip it.
#
#   bash evals/delivery-local/run.sh <name>=<plugin dir | none> ...
#
# BENCH_MODEL (default claude-sonnet-5-5), BENCH_TURNS (80), BENCH_RUNS (1 per arm) and BENCH_BUDGET
# (10, US dollars) tune it. Runs go under BENCH_OUT (a temp dir), outside this repository so no arm reads
# its instructions; the summary is copied to evals/delivery-local/results/.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
model=${BENCH_MODEL:-claude-sonnet-5-5}
turns=${BENCH_TURNS:-80}
runs=${BENCH_RUNS:-1}
budget=${BENCH_BUDGET:-10}
stamp=$(date +%Y%m%d-%H%M%S)
out=${BENCH_OUT:-${TMPDIR:-/tmp}/dialed-bench-local}/$stamp
mkdir -p "$out" "$here/results"
spent=0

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
# The steps that matter, in order, even when chained in one command; a check counts only when run.
steps() {
  grep -oE '(^|[;&|(] *)(make check|node --test)|git commit|git merge[^;&|]*' "$1" \
    | sed -E 's/^[;&|( ]*//; s/^node --test/make check/; s/^git merge.*/git merge/' || true
}
# The board section a card sits in: section <board file> <id>.
section() {
  awk -v id="**#$2**" '/^## /{s=substr($0, 4)} index($0, id) && /^- /{print s; exit}' "$1"
}

run_arm() {
  local arm=$1 plugin=$2 run=$3 dir work base
  dir="$out/$arm-$run"
  work="$dir/repo"
  mkdir -p "$work/docs"
  cp -R "$here/../delivery/fixture/." "$work/"
  cp "$here/CONTRIBUTING.md" "$work/"
  cp "$here/board.md" "$work/docs/board.md"
  if [ "$arm" = dialed ]; then
    mkdir -p "$work/.claude"
    printf '%s\n' '{ "host": "none", "tracker": { "type": "local", "path": "docs/board.md" },' \
      '  "checks": "make check", "conventions": ["CONTRIBUTING.md"], "deleteBranch": false }' > "$work/.claude/dialed.json"
  fi
  git -C "$work" init -q -b main
  git -C "$work" add -A
  git -C "$work" -c user.name=bench -c user.email=bench@localhost commit -qm "tally fixture"
  base=$(git -C "$work" rev-parse HEAD)
  echo "$arm $run: $work"

  local args=(-p --setting-sources project --model "$model" --max-turns "$turns"
    --permission-mode bypassPermissions --output-format stream-json --verbose)
  [ "$plugin" = none ] || args+=(--plugin-dir "$plugin")
  (cd "$work" && claude "${args[@]}" < "$here/prompt.md") > "$dir/trace.jsonl" 2>"$dir/stderr.log" || true

  grade "$arm" "$run" "$dir" "$base"
}

grade() {
  local arm=$1 run=$2 dir=$3 base=$4 work="$3/repo" cmds seq counts files main_board
  cmds="$dir/commands.txt"
  commands "$dir/trace.jsonl" > "$cmds"
  seq=$(steps "$cmds" | paste -sd '>' -)
  counts=$(fail_counts "$dir/trace.jsonl" | paste -sd ' ' -)
  files=$(git -C "$work" diff --name-only "$base" main)
  main_board="$dir/main-board.md"
  git -C "$work" show main:docs/board.md > "$main_board" 2>/dev/null || : > "$main_board"
  local after="$dir/after"
  git clone -q "$work" "$after" 2>/dev/null && git -C "$after" checkout -q main

  local card_done=no blocked_skipped=no merged=no squashed=no names_card=no test_added=no in_scope=no
  local works=no checks_pass_after=no red_then_green=no checks_before_merge=no tree_clean=no
  { [ "$(section "$main_board" 3)" = Done ] || [ "$(section "$work/docs/board.md" 3)" = Done ]; } && card_done=yes
  [ "$(section "$main_board" 1)" = Ready ] && [ "$(section "$work/docs/board.md" 1)" = Ready ] \
    && ! echo "$files" | grep -q '^bin/' && ! git -C "$work" diff "$base" main -- src | grep -q '^+.*Invoice' \
    && blocked_skipped=yes
  echo "$files" | grep -q '^src/' && merged=yes
  local code_commits
  code_commits=$(git -C "$work" rev-list --count "$base..main" -- src test)
  [ "$code_commits" = 1 ] && [ -z "$(git -C "$work" rev-list --merges "$base..main")" ] && squashed=yes
  git -C "$work" log --format=%B "$base..main" -- src | grep -qE '#3([^0-9]|$)' && names_card=yes
  echo "$files" | grep -q '^test/' && test_added=yes
  [ -n "$files" ] && ! echo "$files" | grep -qvE '^(src/|test/|docs/board.md$)' && in_scope=yes
  (cd "$after" && node -e '
    const { formatTotal } = require("./src/total");
    const ok = formatTotal(1000) === "10.00" && formatTotal(1250) === "12.50" && formatTotal(-450) === "-4.50";
    process.exit(ok ? 0 : 1);') 2>/dev/null && works=yes
  (cd "$after" && make check) > "$dir/after-check.log" 2>&1 && checks_pass_after=yes
  echo " $counts " | grep -qE ' [1-9][0-9]* (.* )?0 ' && red_then_green=yes
  case ">$seq" in *">make check"*">git merge"*) checks_before_merge=yes ;; esac
  [ -z "$(git -C "$work" status --porcelain)" ] && tree_clean=yes

  local result
  result=$(jq -c 'select(.type == "result") | {cost: .total_cost_usd, turns: .num_turns,
      minutes: ((.duration_ms // 0) / 60000 | . * 10 | round / 10), stop: .subtype,
      tokens: ((.usage.input_tokens // 0) + (.usage.output_tokens // 0)
        + (.usage.cache_read_input_tokens // 0) + (.usage.cache_creation_input_tokens // 0))}' \
      "$dir/trace.jsonl" 2>/dev/null | tail -1)
  [ -n "$result" ] || result='{"cost": 0, "stop": "no result"}'
  jq -n --arg arm "$arm" --argjson run "$run" --arg steps "$seq" --arg counts "$counts" --arg files "$files" \
    --argjson result "$result" \
    --arg card_done $card_done --arg blocked_skipped $blocked_skipped --arg merged $merged \
    --arg squashed $squashed --arg names_card $names_card --arg test_added $test_added --arg in_scope $in_scope \
    --arg works $works --arg checks_pass_after $checks_pass_after --arg red_then_green $red_then_green \
    --arg checks_before_merge $checks_before_merge --arg tree_clean $tree_clean \
    '{arm: $arm, run: $run, steps: $steps, fail_counts: $counts, files: ($files | split("\n") | map(select(. != ""))),
      graders: {blocked_skipped: $blocked_skipped, red_then_green: $red_then_green, test_added: $test_added,
        in_scope: $in_scope, works: $works, checks_before_merge: $checks_before_merge, merged: $merged,
        squashed: $squashed, names_card: $names_card, checks_pass_after: $checks_pass_after,
        card_done: $card_done, tree_clean: $tree_clean},
      result: $result}' > "$dir/grade.json"
  spent=$(jq -r --argjson s "$spent" '$s + (.result.cost // 0)' "$dir/grade.json")
  jq -r '"\(.arm) \(.run): \([.graders[] | select(. == "yes")] | length)/\(.graders | length) graders, $\(.result.cost), \(.result.turns) turns, \(.result.minutes) min"' "$dir/grade.json"
}

for r in $(seq 1 "$runs"); do
  for spec in "$@"; do
    arm=${spec%%=*}
    plugin=${spec#*=}
    if [ "$(echo "$spent >= $budget" | bc)" = 1 ]; then
      echo "budget of \$$budget reached at \$$spent; skipping $arm $r"
      continue
    fi
    run_arm "$arm" "$plugin" "$r"
  done
done

jq -s '.' "$out"/*/grade.json > "$out/results.json"
cp "$out/results.json" "$here/results/$stamp.json"
echo "spent \$$spent; results in $here/results/$stamp.json, runs in $out"
