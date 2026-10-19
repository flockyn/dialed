---
name: pick
description: Pick and start the next card: resume work in progress, respect the review cap, skip blocked cards. Use when the user wants to start work or asks what's next.
---

# Pick

1. **Settings:** use the ones the session start printed ("This project"). Only when missing, read both in
   one command: `cat .claude/dialed.json .claude/dialed.local.json 2>/dev/null; cat
   "${CLAUDE_PLUGIN_ROOT}/trackers/$(sed -n 's/.*"type": *"\([^"]*\)".*/\1/p' .claude/dialed.json | head -1).md"`.
   No `dialed.json`: suggest `/dialed:init` and stop. Use only the adapter's Operations. Lists follow the
   owner label (`ownerLabel` in `dialed.local.json`) when set, except the review cap's.
2. **Resume first:** a card already in `doing` is shown and offered before any new one.
3. **Review cap:** when `reviewCap` is set and the whole team's `review` cards reach it, stop, list them
   and suggest reviewing those first.
4. **Candidates:** the cards in `ready`, minus each whose blockers are not all done; say which were
   dropped and why. Use the adapter's "List the ready cards with their open blockers" when it has one,
   else "List cards in a state" and "Read a card's blockers".
5. **Order:** by `tracker.priorityField` when set (its option order; no value last), then oldest first.
   Show the top five, one line each: id, title, priority.
6. **Choose:** wait for the user; "the next one" is the top card. Never pick unasked.
7. **Start:** move it to `doing` with the adapter and confirm by reading the card, since lists lag; if
   it did not move, say so and stop. Then `worktree` makes its workspace. Without `worktrees` in the
   settings, skip that skill and branch in place: stop if `git status --porcelain` shows changes, else
   `git fetch origin <base>` and `git switch --no-track -c <type>/<card id>-<slug> origin/<base>` (with
   `host: none`, no fetch and the local `<base>`).
8. **Go on** when the user asked for more than starting it: load the skills of the later steps asked for
   (`plan`, `tdd`, `verify`, `raise`, `merge`; `worktree` is step 7's) together in one turn, then follow
   them in order.
