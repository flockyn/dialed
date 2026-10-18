---
name: pick
description: Pick and start the next card: resume work in progress, respect the review cap, skip blocked cards. Use when the user wants to start work or asks what's next.
---

# Pick

## 1. Read the settings

- The session start printed the settings and the adapter's Operations ("This project"): use them, and
  read nothing again. Only when they are missing, read both in one command from the settings root:

```sh
cat .claude/dialed.json .claude/dialed.local.json 2>/dev/null
cat "${CLAUDE_PLUGIN_ROOT}/trackers/$(sed -n 's/.*"type": *"\([^"]*\)".*/\1/p' .claude/dialed.json | head -1).md"
```

- If `dialed.json` is missing, suggest `/dialed:init` and stop. `ownerLabel` comes from
  `dialed.local.json`. Use only the adapter's Operations. Every list below except the review cap's is
  filtered by the owner label when one is set.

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
3. Use the `worktree` skill to make the card's workspace. Without `worktrees` in the settings, skip the
   skill and branch in place: stop if `git status --porcelain` shows changes, else `git fetch origin
   <base>` and `git switch --no-track -c <type>/<card id>-<slug> origin/<base>` (with `host: none`, no
   fetch and the local `<base>`), named as `worktree` names branches.
4. When the user asked for more than starting it, go on with `plan`, then build with `tdd`.
