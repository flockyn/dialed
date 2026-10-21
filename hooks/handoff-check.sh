#!/usr/bin/env bash
# PostToolUse: once the context passes the project's handoff point, tells Claude to hand off at the next
# clean point. Reads the real usage from the transcript, since Claude cannot measure its own context.
# Plain bash, sed and grep, so it runs on macOS, Linux and Git Bash without jq.

input=$(cat)

# First occurrence of a string field; the common fields come before the tool's own input and output.
# Bash's own regex, not a grep pipeline: this runs after every tool call, so forks add up.
field() {
  local re="\"$1\": *\"([^\"]*)\""
  [[ $input =~ $re ]] || return 0
  local v=${BASH_REMATCH[1]}
  printf '%s' "${v//\\\\//}"
}

transcript=$(field transcript_path)
session=$(field session_id)
dir=$(field cwd)
# A subagent's context is its own, in <session>/subagents/agent-<id>.jsonl next to the main transcript,
# and it cannot hand off through a note, so it is told to stop and report back to the lead instead.
agent=$(field agent_id)
[ -n "$agent" ] && transcript="${transcript%.jsonl}/subagents/agent-$agent.jsonl"
[ -f "$transcript" ] || exit 0
marker="${TMPDIR:-/tmp}/dialed-handoff-$session${agent:+-$agent}"
[ -f "$marker" ] && exit 0

# The settings root is the nearest directory at or above cwd holding .claude/dialed.json.
while [ ! -f "$dir/.claude/dialed.json" ]; do
  up=${dir%/*}
  [ -n "$up" ] || up=/
  [ "$up" = "$dir" ] && exit 0
  dir=$up
done

handoff=$(sed -n 's/.*"handoff": *"\{0,1\}\([a-z0-9]*\)"\{0,1\}.*/\1/p' "$dir/.claude/dialed.json" | head -1)
[ "$handoff" = off ] && exit 0

# The context is everything the last main-chain request sent: fresh input plus cache reads and writes.
# In a subagent's own transcript every line is a sidechain.
sidechain='"isSidechain": *true'
[ -n "$agent" ] && sidechain='^$'
last=$(tail -n 400 "$transcript" | grep '"type": *"assistant"' | grep '"usage"' | grep -v "$sidechain" | tail -1)
[ -n "$last" ] || exit 0
num() { local re="\"$1\": *([0-9]+)"; if [[ $last =~ $re ]]; then echo "${BASH_REMATCH[1]}"; else echo 0; fi; }
used=$(( $(num input_tokens) + $(num cache_read_input_tokens) + $(num cache_creation_input_tokens) ))

if [ -n "$handoff" ] && [ "$handoff" != auto ]; then
  point=$handoff
else
  # Claude Code compacts once the context reaches the model's window, so auto hands off at 85% of it.
  # Claude 5 models and [1m] variants have a 1M window, older ones 200K; add a line when that changes.
  model=$(printf '%s' "$last" | grep -o '"model": *"[^"]*"' | head -1 | sed 's/.*: *"//; s/"$//')
  window=200000
  if [[ "$model" == *"[1m]"* ]] || { [[ "$model" =~ ^claude-[a-z]+-([0-9]+) ]] && [ "${BASH_REMATCH[1]}" -ge 5 ]; }; then
    window=1000000
  fi
  [ -n "$CLAUDE_CODE_AUTO_COMPACT_WINDOW" ] && [ "$CLAUDE_CODE_AUTO_COMPACT_WINDOW" -lt "$window" ] \
    && window=$CLAUDE_CODE_AUTO_COMPACT_WINDOW
  [ -n "$CLAUDE_AUTOCOMPACT_PCT_OVERRIDE" ] && [ "$CLAUDE_AUTOCOMPACT_PCT_OVERRIDE" -lt 100 ] \
    && window=$(( window * CLAUDE_AUTOCOMPACT_PCT_OVERRIDE / 100 ))
  point=$(( window * 85 / 100 ))
fi

[ "$used" -ge "$point" ] || exit 0
touch "$marker"
next="The handoff skill (/dialed:handoff) applies at the next clean point: finish the current step, then hand off instead of starting a new one."
[ -n "$agent" ] && next="Finish the current step, commit it, and stop: report to the lead what is done, the commit sha and what is left, so a fresh subagent can take the rest. Do not write a handoff note."
printf '{"hookSpecificOutput":{"hookEventName":"PostToolUse","additionalContext":"%s"}}\n' \
  "dialed: the context holds $used tokens, past this project's handoff point of $point. $next"
