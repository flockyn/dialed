#!/usr/bin/env bash
# SessionStart: inside a dialed project, adds the using-dialed rules to Claude's context. Plain stdout from
# a SessionStart hook reaches the context; outside a dialed project it prints nothing.

input=$(cat)
dir=$(printf '%s' "$input" | grep -o '"cwd": *"[^"]*"' | head -1 | sed 's/.*: *"//; s/"$//; s/\\\\/\//g')

while [ ! -f "$dir/.claude/dialed.json" ]; do
  up=$(dirname "$dir")
  [ "$up" = "$dir" ] && exit 0
  dir=$up
done

# The skill body without its frontmatter or the blank lines after it; [[:space:]] also takes a CRLF's \r.
skill="$(dirname "$0")/../skills/using-dialed/SKILL.md"
sed '1,/^---[[:space:]]*$/d' "$skill" | sed '/[^[:space:]]/,$!d'
