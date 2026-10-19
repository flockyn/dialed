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

plugin=$(cd "$(dirname "$0")/.." && pwd)
# The skill body without its frontmatter or the blank lines after it; [[:space:]] also takes a CRLF's \r.
sed '1,/^---[[:space:]]*$/d' "$plugin/skills/using-dialed/SKILL.md" | sed '/[^[:space:]]/,$!d'

# The settings on one line: their indentation would cost more than the values.
oneline() { tr -d '\r' < "$1" | tr '\n' ' ' | tr -s ' '; printf '\n'; }
printf '\n## This project\n\nSettings root: `%s`. `.claude/dialed.json`:\n\n```json\n' "$dir"
oneline "$dir/.claude/dialed.json"
printf '```\n'
if [ -f "$dir/.claude/dialed.local.json" ]; then
  printf '\n`.claude/dialed.local.json`:\n\n```json\n'
  oneline "$dir/.claude/dialed.local.json"
  printf '```\n'
fi
# Notes only for the setups that need them, so a single repository on GitHub carries neither.
settings=$(cat "$dir/.claude/dialed.json")
[[ $settings =~ \"host\":\ *\"none\" ]] && { printf '\n'; cat "$plugin/skills/using-dialed/reference/host-none.md"; }
[[ $settings =~ \"workspace\": ]] && { printf '\n'; cat "$plugin/skills/using-dialed/reference/workspace.md"; }
type=$(sed -n 's/.*"type": *"\([a-z-]*\)".*/\1/p' "$dir/.claude/dialed.json" | head -1)
adapter="$plugin/trackers/$type.md"
if [ -n "$type" ] && [ -f "$adapter" ]; then
  printf '\nThe `%s` tracker adapter, already read: use these Operations. Its file holds Setup, and More\n' "$type"
  printf 'operations (create a card, mark one blocked, comment) for when a step needs them: `%s`.\n\n' "$adapter"
  # Hook output is not expanded as skill text is, so the plugin's path is written in.
  sed -n '/^## Operations/,$p' "$adapter" | sed '/^## More operations/,$d' | sed '1s/^## /### /' \
    | sed "s#\${CLAUDE_PLUGIN_ROOT}#$plugin#g"
fi
