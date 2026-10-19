#!/usr/bin/env bash
# PreToolUse on Bash: a test run piped into grep has its grep swapped for `tail -30` before it runs. A
# pattern that misses the runner's format prints nothing, which hides the failure that proves a test was
# red and the counts that prove it is green; blocking it instead cost a whole turn to run it again. The
# rewrite leaves the permission decision to Claude Code, and when it cannot be made the run is blocked.

input=$(cat)

# The command field, with its JSON escapes still in place.
field=$(printf '%s' "$input" | grep -oE '"command": *"([^"\\]|\\.)*"' | head -1)
# Each escaped newline ends a command like `;`, and redirections such as 2>&1 are dropped, so the check
# below stays within one command of a chain.
flat=$(printf '%s' "$field" | sed -E 's/\\n/; /g; s/[0-9]*>&[0-9]*//g')

runner='(make +(check|test)|node +--test|(npm|pnpm|yarn|bun)( +run)? +test|pytest|go +test|cargo +test|phpunit|rspec|mix +test)'
printf '%s' "$flat" | grep -qE "(^|[^[:alnum:]_-])$runner[^;&]*\| *(e?grep|rg)( |$)" || exit 0

deny() {
  printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"%s"}}\n' \
    "dialed: run the tests without grep, e.g. 2>&1 | tail -30. A pattern that misses the runner's format hides the failure and the counts that are the evidence."
  exit 0
}

# The same runners in Perl. The grep runs to the end of its command: an escaped newline, `;`, `&`, `|` or a
# `)` closing a subshell, skipping over quoted patterns such as "(pass|fail)" and escapes such as \.
command=${field#*\"command\"}
command=${command#*\"}
command=${command%\"}
new=$(printf '%s' "$command" | perl -pe '
  s{((?:make +(?:check|test)|node +--test|(?:npm|pnpm|yarn|bun)(?: +run)? +test|pytest|go +test|cargo +test|phpunit|rspec|mix +test)(?:[0-9]*>&[0-9]+|(?!\\n)[^;&|])*(?:\|(?! *(?:e?grep|rg)\b)(?:[0-9]*>&[0-9]+|(?!\\n)[^;&|])*)*)\| *(?:e?grep|rg)\b(?:\\"(?:[^\\]|\\[^"])*?\\"|'"'"'[^'"'"']*'"'"'|\\\\|(?!\\n)[^;&|)\\'"'"'])*}{$1| tail -30 }g' 2>/dev/null) || deny
[ -n "$new" ] && [ "$new" != "$command" ] || deny
# A rewrite that would not parse is not run: the JSON escapes undone, bash checks the syntax only.
printf '%s' "$new" | perl -pe 's/\\n/\n/g; s/\\t/\t/g; s/\\(["\\\/])/$1/g' | bash -n 2>/dev/null || deny

# updatedInput replaces the whole input, so the other Bash fields go back as they came.
fields="\"command\":\"$new\""
re='"description": *"(([^"\\]|\\.)*)"'
[[ $input =~ $re ]] && fields+=",\"description\":\"${BASH_REMATCH[1]}\""
re='"timeout": *([0-9]+)'
[[ $input =~ $re ]] && fields+=",\"timeout\":${BASH_REMATCH[1]}"
re='"run_in_background": *(true|false)'
[[ $input =~ $re ]] && fields+=",\"run_in_background\":${BASH_REMATCH[1]}"
re='"dangerouslyDisableSandbox": *(true|false)'
[[ $input =~ $re ]] && fields+=",\"dangerouslyDisableSandbox\":${BASH_REMATCH[1]}"

printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","updatedInput":{%s},"additionalContext":"%s"}}\n' "$fields" \
  "dialed: the grep after the test run was replaced by tail -30, so its failures and counts show. Run tests unfiltered."
