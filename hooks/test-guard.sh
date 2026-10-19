#!/usr/bin/env bash
# PreToolUse on Bash: blocks a test run piped into grep. A pattern that misses the runner's format prints
# nothing, which hides the failure that proves a test was red and the counts that prove it is green.

input=$(cat)

# The command field, with its JSON escapes still in place: each escaped newline ends a command like `;`,
# and redirections such as 2>&1 are dropped so the pipeline below stays within one command of a chain.
command=$(printf '%s' "$input" | grep -oE '"command": *"([^"\\]|\\.)*"' | head -1 \
  | sed -E 's/\\n/; /g; s/[0-9]*>&[0-9]*//g')

runner='(make +(check|test)|node +--test|(npm|pnpm|yarn|bun)( +run)? +test|pytest|go +test|cargo +test|phpunit|rspec|mix +test)'
printf '%s' "$command" | grep -qE "(^|[^[:alnum:]_-])$runner[^;&]*\| *(e?grep|rg)( |$)" || exit 0

printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"%s"}}\n' \
  "dialed: run the tests without grep, e.g. 2>&1 | tail -30. A pattern that misses the runner's format hides the failure and the counts that are the evidence."
