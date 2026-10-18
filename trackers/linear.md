# Tracker: Linear

**Experimental:** not yet tested against a real Linear account.

Cards are issues of one Linear team; the issue's workflow state holds the dialed state. Linear has no
official CLI, so calls go to its GraphQL API with `curl`, which macOS, Linux and Git Bash all ship.

## The key

A personal API key lives in `.claude/dialed.local.json` at the settings root, as `linearApiKey`. That file
is personal and gitignored; the key never goes in `.claude/dialed.json`.

- Never print the file or the key, and never ask the user to paste the key into the chat.
- Read it straight into the request, as below, so it stays out of the conversation.

Every call has this shape; the operations below give only the `--data` body. Replies are JSON with only the
fields asked for, so read them directly. A failed call still returns 200, with an `errors` array.

```sh
key=$(sed -n 's/.*"linearApiKey": *"\([^"]*\)".*/\1/p' .claude/dialed.local.json)
curl -s https://api.linear.app/graphql -H "Authorization: $key" -H "Content-Type: application/json" \
  --data '<body>'
```

## Setup

1. If `.claude/dialed.local.json` has no `linearApiKey`, add `"linearApiKey": "paste-your-key-here"` to it
   (creating the file if needed) and make sure it is in the `.gitignore`. Ask the user to create a key in
   Linear under Settings → Security & access, paste it into the file themselves, and say when done.
2. Check the key: `{"query":"{ viewer { name } }"}`. Stop until it returns a name.
3. List the teams: `{"query":"{ teams { nodes { id key name } } }"}`, and confirm the team with the user.
4. List its states and map them to the five dialed states with the user. States left unmapped stay out of
   the workflow.

```json
{"query":"query($id: String!) { team(id: $id) { states { nodes { id name type } } } }","variables":{"id":"<team id>"}}
```

Settings in `tracker`:

```json
{
  "type": "linear",
  "teamId": "6f1c2a4e-...",
  "teamKey": "ENG",
  "states": {
    "backlog": { "name": "Backlog", "id": "0b6e3d1a-..." },
    "ready": { "name": "Todo", "id": "4c9a7f20-..." },
    "doing": { "name": "In Progress", "id": "9d2e5b81-..." },
    "review": { "name": "In Review", "id": "e17f04c6-..." },
    "done": { "name": "Done", "id": "a5b83e9f-..." }
  }
}
```

## Operations

Cards are named by their identifier, such as `ENG-12`, which every `id` argument below accepts.

**List cards in a state.** Add `, labels: {some: {name: {eq: "<owner label>"}}}` to the filter when an
owner label is set. While `hasNextPage` is true, repeat with `after` set to `endCursor`:

```json
{"query":"query($state: ID!, $after: String) { issues(first: 100, after: $after, filter: {state: {id: {eq: $state}}}) { nodes { identifier title url createdAt } pageInfo { hasNextPage endCursor } } }","variables":{"state":"<state id>"}}
```

Oldest first by `createdAt`, unless the user says otherwise.

**Move a card.** Then confirm it by reading the card itself:
`{"query":"{ issue(id: \"ENG-12\") { state { name } } }"}`.

```json
{"query":"mutation($id: String!, $state: String!) { issueUpdate(id: $id, input: {stateId: $state}) { success } }","variables":{"id":"ENG-12","state":"<target state id>"}}
```

**Create a card.** Find the owner label's id first when one is set:
`{"query":"{ issueLabels(filter: {name: {eq: \"<owner label>\"}}) { nodes { id } } }"}`.

```json
{"query":"mutation($input: IssueCreateInput!) { issueCreate(input: $input) { issue { identifier url } } }","variables":{"input":{"teamId":"<teamId>","stateId":"<backlog state id>","title":"<title>","description":"<body>","labelIds":["<owner label id>"]}}}
```

**Read a card's blockers.** A blocker is an inverse relation of type `blocks`. A card is unblocked when
every blocker's state `type` is `completed` or `canceled`:

```json
{"query":"{ issue(id: \"ENG-12\") { inverseRelations { nodes { type issue { identifier state { type } } } } } }"}
```

**Mark a card as blocked by another.** The blocker is `issueId`; the relation takes ids, not identifiers,
so read each with `{ issue(id: "ENG-9") { id } }` first:

```json
{"query":"mutation($input: IssueRelationCreateInput!) { issueRelationCreate(input: $input) { success } }","variables":{"input":{"issueId":"<blocker id>","relatedIssueId":"<card id>","type":"blocks"}}}
```

**Comment on a card.** Like relations, this takes the card's id, not its identifier:

```json
{"query":"mutation($input: CommentCreateInput!) { commentCreate(input: $input) { success } }","variables":{"input":{"issueId":"<card id>","body":"<text>"}}}
```
