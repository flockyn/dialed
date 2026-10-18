#!/usr/bin/env bash
# SessionStart: inside a dialed project, adds the using-dialed rules to Claude's context, with the
# project's settings and its tracker's operations, so the first step need not spend a turn reading them.
# Plain stdout from a SessionStart hook reaches the context; outside a dialed project it prints nothing.

input=$(cat)
re='"cwd": *"([^"]*)"'
[[ $input =~ $re ]] || exit 0
dir=${BASH_REMATCH[1]//\\\\//}

while [ ! -f "$dir/.claude/dialed.json" ]; do
  up=${dir%/*}
  [ -n "$up" ] || up=/
  [ "$up" = "$dir" ] && exit 0
  dir=$up
done

plugin="$(dirname "$0")/.."
# The skill body without its frontmatter or the blank lines after it; [[:space:]] also takes a CRLF's \r.
sed '1,/^---[[:space:]]*$/d' "$plugin/skills/using-dialed/SKILL.md" | sed '/[^[:space:]]/,$!d'

printf '\n## This project\n\nSettings root: `%s`. `.claude/dialed.json`:\n\n```json\n' "$dir"
cat "$dir/.claude/dialed.json"
printf '```\n'
if [ -f "$dir/.claude/dialed.local.json" ]; then
  printf '\n`.claude/dialed.local.json`:\n\n```json\n'
  cat "$dir/.claude/dialed.local.json"
  printf '```\n'
fi
type=$(sed -n 's/.*"type": *"\([a-z-]*\)".*/\1/p' "$dir/.claude/dialed.json" | head -1)
adapter="$plugin/trackers/$type.md"
if [ -n "$type" ] && [ -f "$adapter" ]; then
  printf '\nThe `%s` tracker adapter, already read: use these Operations, and its file only for Setup.\n\n' "$type"
  sed -n '/^## Operations/,$p' "$adapter" | sed '1s/^## /### /'
fi
