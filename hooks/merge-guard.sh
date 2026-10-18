#!/usr/bin/env bash
# PreToolUse on Bash: blocks `gh pr merge` unless it is pinned with --match-head-commit, so a merge never
# lands commits that were pushed after the checks ran.

input=$(cat)

# The command field, with its JSON escapes still in place.
command=$(printf '%s' "$input" | grep -oE '"command": *"([^"\\]|\\.)*"' | head -1)

printf '%s' "$command" | grep -qE '(^|[^[:alnum:]_-])gh +pr +merge([^[:alnum:]_-]|$)' || exit 0
printf '%s' "$command" | grep -qE -- '--match-head-commit(=| +)[0-9a-fA-F]{7,40}' && exit 0

printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"%s"}}\n' \
  "dialed: gh pr merge needs --match-head-commit <sha of the head that passed the checks>. The merge skill (/dialed:merge) lists the steps."
