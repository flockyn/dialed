# Tracker: GitLab issues

**Experimental:** not yet tested against a real GitLab account.

Cards are GitLab issues. A label holds each open state, as on a GitLab issue board, and a closed issue is
`done`.

## Setup

1. Check `glab` as `${CLAUDE_PLUGIN_ROOT}/tools/glab.md` says. Stop until it passes.
2. List the projects whose issues are cards (`group/project`): the origin project, or each project in a
   workspace.
3. Agree a label for each of `backlog`, `ready`, `doing` and `review` with the user (default
   `status::backlog`, `status::ready`, `status::doing`, `status::review`; on GitLab Premium the `::` makes
   them exclusive).
4. List each project's labels with `glab label list -R <group/project>` and create the missing ones:

```sh
glab label create -R <group/project> --name "status::ready" --color "#0E8A16"
```

Settings in `tracker`:

```json
{
  "type": "gitlab",
  "projects": ["octo/api", "octo/web"],
  "states": {
    "backlog": "status::backlog",
    "ready": "status::ready",
    "doing": "status::doing",
    "review": "status::review"
  }
}
```

## Operations

**List cards in a state.** Repeat for each project; add the owner label to `--label` when one is set:

```sh
glab issue list -R <group/project> --label "<state label>" --per-page 100 --output json \
  --jq '.[] | {iid, title, labels, web_url}'
```

Raise `--page` while a page comes back full. For `done`, list `--closed` without a state label. Oldest
first, unless the user says otherwise. Lists can lag behind an edit, so confirm a move by reading the card
itself: `glab issue view <n> -R <group/project> --output json --jq '{state, labels}'`.

**Move a card.** Swap the state label:

```sh
glab issue update <n> -R <group/project> --unlabel "<current state label>" --label "<target state label>"
```

Moving to `done` drops the state label and closes the issue:

```sh
glab issue update <n> -R <group/project> --unlabel "<current state label>"
glab issue close <n> -R <group/project>
```

A merge that closes the issue leaves its label behind; remove it the same way.

**Create a card.**

```sh
glab issue create -R <group/project> --title "<title>" --description "<body>" \
  --label "<backlog label>" --label "<owner label>" --yes
```

**Read a card's blockers.** Blockers are kept on one line of the description, on every GitLab tier:
`Blocked by #12, #15`. Read the description with
`glab issue view <n> -R <group/project> --output json --jq .description`, then each listed issue's
`state`. A card is unblocked when every blocker is `closed`.

**Mark a card as blocked by another.** Add the blocker's number to the `Blocked by` line, or add the line
at the end of the description, and write it back with `--description-file`:

```sh
glab issue update <n> -R <group/project> --description-file <file with the new description>
```

**Comment on a card.** `glab issue note <n> -R <group/project> --message "<text>"`
