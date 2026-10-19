# Tracker: GitHub Issues

Cards are plain GitHub issues, for projects without a Projects board. A label holds each open state and a
closed issue is `done`.

## Setup

1. Check `gh` as `${CLAUDE_PLUGIN_ROOT}/tools/gh.md` says. Stop until it passes.
2. List the repositories whose issues are cards: the origin repository, or each repository in a workspace.
3. Agree a label for each of `backlog`, `ready`, `doing` and `review` with the user (default
   `status: backlog`, `status: ready`, `status: doing`, `status: review`).
4. Create the labels that are missing, in every repository:

```sh
gh label create "status: ready" -R <owner/repo> --color 0E8A16 --force
```

Settings in `tracker`:

```json
{
  "type": "github-issues",
  "repos": ["octo/api", "octo/web"],
  "states": {
    "backlog": "status: backlog",
    "ready": "status: ready",
    "doing": "status: doing",
    "review": "status: review"
  }
}
```

## Operations

**List cards in a state.** Repeat for each repository; add `--label "<owner label>"` when one is set:

```sh
gh issue list -R <owner/repo> --state open --label "<state label>" --limit 1000 \
  --json number,title,labels,url
```

For `done`, list `--state closed` without a state label. Oldest first, unless the user says otherwise.
Lists lag a few seconds behind an edit, so confirm a move by reading the card itself:
`gh issue view <n> -R <owner/repo> --json labels,state`.

**List the ready cards with their open blockers,** in one command per repository:

```sh
gh issue list -R <owner/repo> --state open --label "<ready label>" --limit 1000 --json number,title \
  --jq '.[] | "\(.number) \(.title)"' |
while read -r n title; do
  echo "#$n $title blocked by: $(gh api "repos/<owner/repo>/issues/$n/dependencies/blocked_by" \
    --jq '[.[] | select(.state == "open") | "#\(.number)"] | join(" ")')"
done
```

**Move a card.** Swap the state label:

```sh
gh issue edit <n> -R <owner/repo> --remove-label "<current state label>" --add-label "<target state label>"
```

Moving to `done` drops the state label and closes the issue:

```sh
gh issue edit <n> -R <owner/repo> --remove-label "<current state label>"
gh issue close <n> -R <owner/repo> --comment "<why, when not closed by a merge>"
```

A merge that closes the issue leaves its label behind; remove it the same way.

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

**Create a card.**

```sh
gh issue create -R <owner/repo> --title "<title>" --body "<body>" \
  --label "<backlog label>" --label "<owner label>"
```

**Mark a card as blocked by another.** The API takes the blocker's numeric issue id, not its number:

```sh
id=$(gh api repos/<owner/repo>/issues/<blocker n> --jq .id)
gh api -X POST repos/<owner/repo>/issues/<n>/dependencies/blocked_by -F issue_id=$id
```

**Comment on a card.** `gh issue comment <n> -R <owner/repo> --body "<text>"`
