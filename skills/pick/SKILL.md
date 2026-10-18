---
name: pick
description: Choose the next tracker card and start it - resume work already in progress, respect the review cap, skip blocked cards, then move the chosen one to doing. Use when the user wants to start work or asks what's next.
---

# Pick

## 1. Read the settings

- Read `.claude/dialed.json` at the settings root, and `ownerLabel` from `.claude/dialed.local.json` when
  it exists. If `dialed.json` is missing, suggest `/dialed:init` and stop.
- Read the adapter for `tracker.type` at `${CLAUDE_PLUGIN_ROOT}/trackers/<type>.md` and use only its
  Operations. Every list below except the review cap's is filtered by the owner label when one is set.

## 2. Resume first

If a card is already in `doing`, show it and offer to continue it before picking a new one.

## 3. Respect the review cap

When `reviewCap` is set and the whole team's cards in `review` are at or above it, stop: list them and
suggest reviewing those first.

## 4. Find the candidates

- List the cards in `ready`.
- Drop each card whose blockers are not all done (the adapter's "Read a card's blockers"), and say which
  were dropped and why.

## 5. Order them

- By `tracker.priorityField` when it is set: its option order is the ranking, and cards without a value
  come last.
- Then oldest first.
- Show the top five, one line each: id, title, priority when there is one.

## 6. Let the user choose

Wait for the user's choice; "the next one" means the top card. Never pick for them unasked.

## 7. Start it

1. Move the card to `doing` with the adapter.
2. Confirm by reading the card itself, since lists lag behind a move. If it did not move, say so and stop.
3. Use the `worktree` skill to make the card's workspace.
4. When the user asked for more than starting it, go on with `plan`, then build with `tdd`.
