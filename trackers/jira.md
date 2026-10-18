# Tracker: Jira

**Experimental:** not yet tested against a real Jira account.

Cards are the work items of one Jira Cloud project; the work item's status holds the dialed state. Calls
go through Atlassian's `acli`, which works with Jira Cloud only, not Data Center.

## Setup

1. Check `acli` as `${CLAUDE_PLUGIN_ROOT}/tools/acli.md` says. Stop until it passes.
2. Ask for the site (such as `octo.atlassian.net`) and check `acli jira auth status` is logged in to it.
3. Ask for the project key, and confirm the project with
   `acli jira workitem search --jql "project = <key>" --limit 5 --json`.
4. Ask which statuses the board uses and map them to the five dialed states with the user. Check each name
   with `acli jira workitem search --jql "project = <key> AND status = \"<name>\"" --count`; a name that
   does not exist fails. Statuses left unmapped stay out of the workflow.
5. Ask which work item type new cards get (default `Task`).

Settings in `tracker`:

```json
{
  "type": "jira",
  "site": "octo.atlassian.net",
  "project": "ENG",
  "issueType": "Task",
  "states": {
    "backlog": "Backlog",
    "ready": "Selected for Development",
    "doing": "In Progress",
    "review": "In Review",
    "done": "Done"
  }
}
```

## Operations

**List cards in a state.** Add `AND labels = "<owner label>"` to the JQL when an owner label is set:

```sh
acli jira workitem search --jql "project = <project> AND status = \"<state name>\" ORDER BY created ASC" \
  --fields key,summary,status,labels --json --paginate
```

Oldest first, unless the user says otherwise. Search can lag behind an edit, so confirm a move by reading
the card itself: `acli jira workitem view <KEY> --fields status --json`.

**Move a card.** Jira moves a work item along its workflow's transitions:

```sh
acli jira workitem transition --key <KEY> --status "<target state name>" --yes
```

When the workflow has no transition from the current status to the target, stop and tell the user rather
than stepping through other statuses.

**Create a card.** Then move it to `backlog` if the project starts new work items elsewhere:

```sh
acli jira workitem create --project <project> --type <issueType> --summary "<title>" \
  --description "<body>" --label "<owner label>"
```

**Read a card's blockers.** A blocker is an `issuelinks` entry of type `Blocks` that has an `inwardIssue`
(the card "is blocked by" it). A card is unblocked when every blocker's `status.statusCategory.key` is
`done`:

```sh
acli jira workitem view <KEY> --fields issuelinks --json
```

**Mark a card as blocked by another.** The outward work item blocks the inward one:

```sh
acli jira workitem link create --out <blocker KEY> --in <KEY> --type Blocks --yes
```

**Comment on a card.** `acli jira workitem comment create --key <KEY> --body "<text>"`
