#!/usr/bin/env bash
# SessionStart: when a handoff note is waiting, points the new session to it.

input=$(cat)
dir=$(printf '%s' "$input" | grep -o '"cwd": *"[^"]*"' | head -1 | sed 's/.*: *"//; s/"$//; s/\\\\/\//g')

while [ ! -f "$dir/.claude/dialed.json" ]; do
  up=$(dirname "$dir")
  [ "$up" = "$dir" ] && exit 0
  dir=$up
done

note="$dir/.claude/dialed.handoff.md"
[ -f "$note" ] || exit 0
printf '{"hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":"%s"}}\n' \
  "dialed: a handoff note from an earlier session is waiting at $note. The handoff skill (/dialed:handoff) says how to pick it up."
