#!/usr/bin/env bash
# Runs the handoff hooks against made-up transcripts and settings; needs no account.
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"; rm -f "${TMPDIR:-/tmp}"/dialed-handoff-ci-*' EXIT

fail() { echo "::error::$1"; exit 1; }

# Writes transcript $1, whose last main-chain request sent $3 tokens with model $2, behind a subagent
# line and a smaller earlier request, with a decoy count in the message text.
transcript() {
  local t="$work/$1.jsonl" half=$(( $3 / 2 ))
  {
    echo '{"type":"user","message":{"role":"user","content":"hello"}}'
    echo '{"type":"assistant","message":{"model":"'"$2"'","usage":{"input_tokens":5,"cache_read_input_tokens":10,"cache_creation_input_tokens":0}}}'
    echo '{"type":"assistant","message":{"model":"'"$2"'","content":[{"type":"text","text":"\"input_tokens\":999999"}],"usage":{"input_tokens":4,"cache_read_input_tokens":'"$half"',"cache_creation_input_tokens":'"$(( $3 - half - 4 ))"',"iterations":[{"input_tokens":1}]}}}'
    echo '{"type":"assistant","isSidechain":true,"message":{"model":"'"$2"'","usage":{"input_tokens":1,"cache_read_input_tokens":1,"cache_creation_input_tokens":1}}}'
  } > "$t"
  echo "$t"
}

# Runs the check as session $1, with settings $2 (none when empty), model $3 and $4 tokens, plus extra
# input fields $5; prints the hook's output.
check() {
  local project="$work/$1" t
  mkdir -p "$project/.claude" "$project/sub"
  [ -n "$2" ] && echo "$2" > "$project/.claude/dialed.json"
  t=$(transcript "$1" "$3" "$4")
  echo "{\"session_id\":\"ci-$1\",\"transcript_path\":\"$t\",\"cwd\":\"$project/sub\",\"hook_event_name\":\"PostToolUse\",\"tool_name\":\"Bash\",\"tool_input\":{\"command\":\"echo \\\"cwd\\\": \\\"/elsewhere\\\"\"}${5:-}}" \
    | bash "$root/hooks/handoff-check.sh"
}

# Checks output $2 of case $1 contains $3, or is empty when $3 is.
expect() {
  if [ -z "$3" ]; then [ -z "$2" ] || fail "$1: expected no output, got $2"
  else printf '%s' "$2" | grep -qF "$3" || fail "$1: expected '$3', got '$2'"; fi
  echo "ok: $1"
}

echo "::group::handoff-check"
expect "token count, under" "$(check a '{"handoff": 500000}' claude-opus-5-5 499999)" ""
expect "token count, over" "$(check b '{"handoff": 500000}' claude-opus-5-5 500000)" \
  "holds 500000 tokens, past this project's handoff point of 500000"
expect "auto, Claude 5, under" "$(check c '{"host": "none"}' claude-opus-5-5 849999)" ""
expect "auto, Claude 5, over" "$(check d '{"host": "none"}' claude-opus-5-5 850000)" "handoff point of 850000"
expect "auto, older model" "$(check e '{"handoff": "auto"}' claude-sonnet-4-5 170000)" "handoff point of 170000"
expect "auto, [1m] variant" "$(check f '{"handoff": "auto"}' 'claude-sonnet-4-5[1m]' 849999)" ""
expect "auto, window override" "$(CLAUDE_CODE_AUTO_COMPACT_WINDOW=400000 check g '{}' claude-opus-5-5 340000)" \
  "handoff point of 340000"
expect "off" "$(check h '{"handoff": "off"}' claude-opus-5-5 990000)" ""
expect "no settings" "$(check i '' claude-opus-5-5 990000)" ""

# Subagent a1 of session $1 sent $2 tokens on its last request; the main session sent 500.
subagent() {
  local t="$work/$1/subagents/agent-a1.jsonl"
  mkdir -p "${t%/*}"
  echo '{"type":"assistant","isSidechain":true,"agentId":"a1","message":{"model":"claude-opus-5-5","usage":{"input_tokens":'"$2"',"cache_read_input_tokens":0,"cache_creation_input_tokens":0}}}' > "$t"
  check "$1" '{"handoff": 1000}' claude-opus-5-5 500 ',"agent_id":"a1","agent_type":"general-purpose"'
}
expect "subagent, under" "$(subagent j 999)" ""
expect "subagent, over" "$(subagent l 5000)" "holds 5000 tokens"
expect "subagent reports to the lead" "$(subagent m 5000)" "report to the lead"
expect "subagent, no transcript" "$(check n '{"handoff": 1000}' claude-opus-5-5 5000 ',"agent_id":"a1"')" ""
expect "subagent leaves the session's notice" "$(check m '{"handoff": 1000}' claude-opus-5-5 5000)" "/dialed:handoff"

out=$(check k '{"handoff": 1000}' claude-opus-5-5 5000)
expect "first notice" "$out" "additionalContext"
printf '%s' "$out" | { python3 -I -c 'import json,sys; json.load(sys.stdin)' 2>/dev/null \
  || python -I -c 'import json,sys; json.load(sys.stdin)'; } || fail "the notice is not valid JSON"
echo "ok: the notice is valid JSON"
expect "once per session" "$(check k '{"handoff": 1000}' claude-opus-5-5 6000)" ""
echo "::endgroup::"

echo "::group::handoff-resume"
mkdir -p "$work/r/.claude" "$work/r/deep/er"
echo '{}' > "$work/r/.claude/dialed.json"
expect "no note" "$(echo "{\"cwd\":\"$work/r/deep/er\"}" | bash "$root/hooks/handoff-resume.sh")" ""
echo "# Handoff" > "$work/r/.claude/dialed.handoff.md"
expect "note waiting" "$(echo "{\"cwd\":\"$work/r/deep/er\"}" | bash "$root/hooks/handoff-resume.sh")" \
  "dialed.handoff.md"
echo "::endgroup::"

echo "::group::using-dialed"
mkdir -p "$work/u/.claude" "$work/u/deep/er" "$work/outside"
echo '{}' > "$work/u/.claude/dialed.json"
rules="Merge only when the user says so."
expect "inside a project" "$(echo "{\"cwd\":\"$work/u\"}" | bash "$root/hooks/using-dialed.sh")" "$rules"
out=$(echo "{\"cwd\":\"$work/u/deep/er\"}" | bash "$root/hooks/using-dialed.sh")
expect "from a subdirectory" "$out" "$rules"
[ "$(printf '%s\n' "$out" | head -1)" = "# Using dialed" ] || fail "the output does not start at the skill's heading"
printf '%s' "$out" | grep -qE '^(---|name:|description:|user-invocable:)' && fail "the output holds frontmatter"
echo "ok: no frontmatter"
expect "outside a project" "$(echo "{\"cwd\":\"$work/outside\"}" | bash "$root/hooks/using-dialed.sh")" ""
printf '%s' "$out" | grep -q '^## This project' || fail "the output does not show the project's settings"
echo "ok: settings shown"
mkdir -p "$work/l/.claude"
echo '{ "host": "none", "tracker": { "type": "local", "path": "docs/board.md" } }' > "$work/l/.claude/dialed.json"
out=$(echo "{\"cwd\":\"$work/l\"}" | bash "$root/hooks/using-dialed.sh")
expect "with a local tracker" "$out" "Read a card's blockers"
printf '%s' "$out" | grep -q '^## Setup' && fail "the output holds the adapter's Setup"
echo "ok: no Setup"
expect "host none notes" "$out" "## No code host"
printf '%s' "$out" | grep -q '^## Workspace' && fail "a single repository gets the workspace notes"
echo "ok: no workspace notes"
mkdir -p "$work/g/.claude"
echo '{ "host": "github", "workspace": { "repos": ["api", "web"] }, "tracker": { "type": "github-projects", "owner": "acme", "number": 3 } }' \
  > "$work/g/.claude/dialed.json"
out=$(echo "{\"cwd\":\"$work/g\"}" | bash "$root/hooks/using-dialed.sh")
expect "workspace notes" "$out" "## Workspace"
expect "core operations" "$out" "List the ready cards with their open blockers"
printf '%s' "$out" | grep -q 'No code host' && fail "a GitHub project gets the host none notes"
printf '%s' "$out" | grep -qE '^(## More operations|\*\*Create a card)' && fail "the output holds More operations"
echo "ok: no host none notes or More operations"
# Hook output past 10,000 characters reaches Claude only as a file path and a 2,000-character preview.
mkdir -p "$work/big/.claude"
echo '{ "host": "none", "workspace": { "repos": ["api", "web"] }, "tracker": { "type": "github-projects", "owner": "acme", "number": 3 } }' \
  > "$work/big/.claude/dialed.json"
size=$(echo "{\"cwd\":\"$work/big\"}" | bash "$root/hooks/using-dialed.sh" | wc -c | tr -d ' ')
[ "$size" -lt 9000 ] || fail "the session start prints $size characters, near the 10,000 cap"
echo "ok: session start prints $size characters, with every note"
echo "::endgroup::"

echo "hook checks passed"
