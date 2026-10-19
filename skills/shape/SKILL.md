---
name: shape
description: Turn an idea into tracker cards, one pull request each, with checkable points and blockers. Use for new work not on the tracker, or a card too big.
---

# Shape

Cards are what `pick`, `plan` and `verify` work from, so their points must be checkable. When a dedicated
brainstorming or spec skill is installed, prefer it for the questions, then write the cards as below.

## 1. Read the settings

- Read `.claude/dialed.json`; if it is missing, suggest `/dialed:init` and stop.
- Read the adapter for `tracker.type` at `${CLAUDE_PLUGIN_ROOT}/trackers/<type>.md` and use only its
  Operations and More operations.
- List the open cards, so a slice already on the board is linked, not carded twice.

## 2. Understand the idea

- Read the code and docs the idea touches before asking anything.
- Ask only what is still unclear, one question at a time, and wait for each answer.
- Stop asking once each slice has a clear goal and points.

## 3. Slice it

- **One card, one pull request:** each slice can be merged and works on its own.
- **Goal:** one or two sentences on what changes for the user and why.
- **Points:** short, checkable statements `verify` can hold the diff against, not tasks.
- **Blockers:** a card that needs another merged first names it.
- **Out of scope:** what the user left out stays out. Note it under the cards; never card it unasked.
- A slice that needs an approach chosen first (new module, data model, API shape, several repos) is
  marked for `design`.

## 4. Show, then create

Show the cards and wait for the user to confirm or change them:

```markdown
**1 · Export invoices as CSV** (blocked by: none)
Customers want a file they can open in a spreadsheet.
- one row per invoice, with number, date, customer and total
- totals use two decimals
- the export button shows on the invoice list

**2 · Email the CSV export** (blocked by: 1)
...

**Out of scope:** PDF export, scheduled exports.
```

Once confirmed:

1. Ask whether the cards go to `backlog` or `ready`, unless the user said so.
2. Create each card with the adapter, adding the owner label when one is set. Its body is the goal and
   the points as a checklist.
3. Move cards meant for `ready` with the adapter.
4. Mark each blocker with the adapter, after both cards exist.
5. Report each card's id, title and state.
