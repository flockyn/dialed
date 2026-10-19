# Tracker: GitHub Projects

Cards are issues on a GitHub Project (v2) board; the board's single-select status field holds the state.

## Setup

1. Check `gh`, including the `project` scope, as `${CLAUDE_PLUGIN_ROOT}/tools/gh.md` says. Stop until it passes.
2. Find the board: `gh project list --owner <owner> --format json`, and confirm the number with the user.
3. Get its id: `gh project view <number> --owner <owner> --format json --jq .id`.
4. List its fields: `gh project field-list <number> --owner <owner> --format json`. Take the status field
   (usually `Status`) and map its options to the five dialed states with the user. Options left unmapped
   stay out of the workflow.
5. Ask whether a single-select field orders the work (such as `Priority`); its option order is the ranking.

Settings in `tracker`:

```json
{
  "type": "github-projects",
  "owner": "octo",
  "number": 3,
  "projectId": "PVT_...",
  "statusField": "Status",
  "statusFieldId": "PVTSSF_...",
  "states": {
    "backlog": { "name": "Backlog", "optionId": "f75ad846" },
    "ready": { "name": "Ready", "optionId": "61e4505c" },
    "doing": { "name": "In progress", "optionId": "47fc9ee4" },
    "review": { "name": "In review", "optionId": "98236657" },
    "done": { "name": "Done", "optionId": "df73e18b" }
  },
  "priorityField": "Priority"
}
```

## Operations

**List the ready cards with their open blockers,** after the cards in `doing` and `review`, and **move a
card**, each in one command that reads the ids from the settings and confirms the move:

```sh
bash "${CLAUDE_PLUGIN_ROOT}/trackers/github-projects.sh" list
bash "${CLAUDE_PLUGIN_ROOT}/trackers/github-projects.sh" move <item id> <backlog|ready|doing|review|done>
```

**Read a card.** With its comments, where a design decision may be:

```sh
gh issue view <n> -R <owner/repo> --json number,title,body,labels,state,comments \
  --jq '{number, title, body, labels: [.labels[].name], state, comments: [.comments[].body]}'
```

**Read a card's blockers.** A card is unblocked when every blocker is closed:

```sh
gh api repos/<owner/repo>/issues/<n>/dependencies/blocked_by --jq '.[] | {number, state, html_url}'
```

## More operations

For `shape`, `design` and comments; the session start prints only the Operations above.

**List cards in a state,** for more than the script lists. `item-list` returns only 30 items unless
told otherwise:

```sh
gh project item-list <number> --owner <owner> --format json --limit 1000
```

Fields appear lowercased (a status field `Stage` is read as `stage`). Keep items whose status equals the
state's `name`, and whose `labels` hold the owner label when one is set. Each item has `id` (the item
id), `content.number`, `content.repository`, `content.url`, `labels` and `linked pull requests`.

**List the ready cards with their open blockers by hand** (`<field>` lowercased, as above):

```sh
gh project item-list <number> --owner <owner> --format json --limit 1000 \
  --jq '.items[] | select(.<field> == "<ready name>") | "\(.id) \(.content.repository) \(.content.number) \(.content.title)"' |
while read -r id repo n title; do
  echo "$repo#$n $title (item $id) blocked by: $(gh api "repos/$repo/issues/$n/dependencies/blocked_by" \
    --jq '[.[] | select(.state == "open") | "#\(.number)"] | join(" ")')"
done
```

**Move a card by hand,** then confirm by reading the item itself, since the board list lags:

```sh
gh project item-edit --id <item id> --project-id <projectId> \
  --field-id <statusFieldId> --single-select-option-id <optionId of the target state> >/dev/null
gh api graphql -f id=<item id> -f field=<statusField> --jq '.data.node.fieldValueByName.name' -f query='
  query($id: ID!, $field: String!) { node(id: $id) { ... on ProjectV2Item {
    fieldValueByName(name: $field) { ... on ProjectV2ItemFieldSingleSelectValue { name } } } } }'
```

**Create a card.** Create the issue, add it to the board, then move it to `backlog`:

```sh
gh issue create -R <owner/repo> --title "<title>" --body "<body>" --label "<owner label>"
gh project item-add <number> --owner <owner> --url <issue url> --format json --jq .id
```

**Mark a card as blocked by another.** The API takes the blocker's numeric issue id, not its number:

```sh
id=$(gh api repos/<owner/repo>/issues/<blocker n> --jq .id)
gh api -X POST repos/<owner/repo>/issues/<n>/dependencies/blocked_by -F issue_id=$id
```

**Comment on a card.** `gh issue comment <n> -R <owner/repo> --body "<text>"`
