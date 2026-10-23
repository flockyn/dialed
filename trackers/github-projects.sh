#!/usr/bin/env bash
# The github-projects board in one short command each, with the ids read from .claude/dialed.json, so a
# step writes `github-projects.sh move <item> doing` instead of the edit and the query that confirms it.
#
#   github-projects.sh list                     the cards in doing and review, then the ready ones with open blockers
#   github-projects.sh move <item id> <state>   to backlog, ready, doing, review or done, confirmed by reading the item
#
# Lists follow the owner label in .claude/dialed.local.json, except review, which counts the whole team.
set -uo pipefail

stop() { echo "stop: $*" >&2; exit 1; }

dir=$PWD
while [ ! -f "$dir/.claude/dialed.json" ]; do
  up=${dir%/*}
  [ -n "$up" ] || up=/
  [ "$up" = "$dir" ] && stop "no .claude/dialed.json here or above: run /dialed:init"
  dir=$up
done
settings=$(tr -d '\r\n' < "$dir/.claude/dialed.json")
# str <key>: the first string value of that key; state <key>: one state's name, a tab, its option id.
str() { local re="\"$1\": *\"([^\"]*)\""; [[ $settings =~ $re ]] && printf '%s' "${BASH_REMATCH[1]}"; }
state() {
  local re="\"$1\": *\{([^}]*)\}" obj name opt
  [[ $settings =~ $re ]] || return 1
  obj=${BASH_REMATCH[1]}
  re='"name": *"([^"]*)"'; [[ $obj =~ $re ]] && name=${BASH_REMATCH[1]}
  re='"optionId": *"([^"]*)"'; [[ $obj =~ $re ]] && opt=${BASH_REMATCH[1]}
  [ -n "${name:-}" ] && [ -n "${opt:-}" ] && printf '%s\t%s' "$name" "$opt"
}

[ "$(str type)" = github-projects ] || stop "github-projects.sh is for the github-projects tracker; use the adapter's Operations"
owner=$(str owner)
re='"number": *([0-9]+)'; [[ $settings =~ $re ]] && number=${BASH_REMATCH[1]}
[ -n "$owner" ] && [ -n "${number:-}" ] || stop "tracker.owner or tracker.number is missing: run /dialed:init"
lower() { printf '%s' "$1" | tr '[:upper:]' '[:lower:]'; }

case ${1:-} in
  list)
    field=$(lower "$(str statusField)")
    prio=$(lower "$(str priorityField)")
    IFS=$'\t' read -r doing _ <<< "$(state doing)"
    IFS=$'\t' read -r review _ <<< "$(state review)"
    IFS=$'\t' read -r ready _ <<< "$(state ready)"
    [ -n "$field" ] && [ -n "${doing:-}" ] && [ -n "${review:-}" ] && [ -n "${ready:-}" ] \
      || stop "tracker.statusField or the doing, review and ready states are missing: run /dialed:init"
    label=""
    if [ -f "$dir/.claude/dialed.local.json" ]; then
      local_settings=$(tr -d '\r\n' < "$dir/.claude/dialed.local.json")
      re='"ownerLabel": *"([^"]*)"'; [[ $local_settings =~ $re ]] && label=${BASH_REMATCH[1]}
    fi
    # Empty fields become "-", since read joins the empty ones between tabs.
    pcol='"-"'
    [ -n "$prio" ] && pcol="(.[\"$prio\"] // \"-\")"
    items=$(gh project item-list "$number" --owner "$owner" --format json --limit 1000 --jq "
      .items[] | select(.[\"$field\"] == \"$doing\" or .[\"$field\"] == \"$review\" or .[\"$field\"] == \"$ready\")
      | [.[\"$field\"], .id, (.content.repository // \"-\"), (.content.number // 0 | tostring),
         ((.labels // []) | if length == 0 then \"-\" else join(\",\") end), $pcol, (.content.title // \"-\")] | join(\"\t\")") \
      || stop "cannot read board $number of $owner"
    for want in "$doing" "$review" "$ready"; do
      while IFS=$'\t' read -r stage id repo n labels p title; do
        [ "$stage" = "$want" ] || continue
        if [ -n "$label" ] && [ "$stage" != "$review" ] && [[ ",$labels," != *",$label,"* ]]; then continue; fi
        line="$stage: $repo#$n $title (item $id"
        [ "$p" = - ] || line+=", priority $p"
        line+=")"
        if [ "$stage" = "$ready" ] && [ "$n" != 0 ]; then
          line+=" blocked by: $(gh api "repos/$repo/issues/$n/dependencies/blocked_by" \
            --jq '[.[] | select(.state == "open") | "#\(.number)"] | join(" ")' 2>/dev/null || echo "?")"
        fi
        echo "$line"
      done <<< "$items"
    done
    ;;
  move)
    item=${2:-} key=${3:-}
    [ -n "$item" ] && [ -n "$key" ] || stop "usage: github-projects.sh move <item id> <backlog|ready|doing|review|done>"
    IFS=$'\t' read -r name opt <<< "$(state "$key")"
    [ -n "${opt:-}" ] || stop "no state $key in the settings"
    field=$(str statusField)
    gh project item-edit --id "$item" --project-id "$(str projectId)" --field-id "$(str statusFieldId)" \
      --single-select-option-id "$opt" > /dev/null || stop "cannot move $item"
    # The board list lags behind a move, so the item itself is read back.
    now=$(gh api graphql -f id="$item" -f field="$field" --jq '.data.node.fieldValueByName.name' -f query='
      query($id: ID!, $field: String!) { node(id: $id) { ... on ProjectV2Item {
        fieldValueByName(name: $field) { ... on ProjectV2ItemFieldSingleSelectValue { name } } } } }')
    [ "$now" = "$name" ] || stop "$item is in \"$now\", not \"$name\""
    echo "moved: $item is in $name"
    ;;
  *) echo "usage: github-projects.sh list | github-projects.sh move <item id> <backlog|ready|doing|review|done>"; exit 2 ;;
esac
