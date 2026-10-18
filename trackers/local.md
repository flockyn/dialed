# Tracker: local board

Cards live in one Markdown file in the repository, for projects without an issue tracker. Changes to it
are committed like any other file, so the board's history is the git history.

## Setup

Ask where the board lives (default `docs/board.md`). If the file does not exist, create it:

```markdown
# Board

## Backlog

## Ready

## Doing

## Review

## Done
```

Settings in `tracker`:

```json
{ "type": "local", "path": "docs/board.md" }
```

The five section headings are the five dialed states, so no mapping is needed.

## Card format

One list item per card, with optional details indented below it:

```markdown
- **#4** Export invoices as CSV · depends: #2, #3 · owner: laptop
  Customers ask for a file they can open in a spreadsheet.
```

- `#<n>` is the card id: the highest id in the file plus one.
- `depends:` and `owner:` are optional.

## Operations

- **List cards in a state:** read the items under that state's heading, keeping those whose `owner`
  matches the owner label when one is set.
- **Move a card:** cut the item, with its indented details, from one section and paste it at the end of
  the target section. A move needs no commit of its own: it goes in with the card's next commit.
- **Create a card:** add it at the end of `## Backlog` with the next id.
- **Read a card:** its list item and the details indented below it.
- **Read a card's blockers:** a card is unblocked when every id in its `depends:` is under `## Done`.
- **Mark a card as blocked by another:** add the id to its `depends:`.
- **Comment on a card:** add an indented line under it, starting with the date.
