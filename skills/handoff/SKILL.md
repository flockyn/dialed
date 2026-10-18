---
name: handoff
description: Hand a long session over to a fresh one at a clean point, through a note the next session picks up. Use when dialed says the context passed the handoff point, when the user asks to hand off, or when a new session finds a handoff note.
---

# Handoff

A hook reads the real context usage from the transcript and says when it passes the handoff point set in
`.claude/dialed.json`: `auto` (85% of the model's window, before Claude Code would compact), a token
count, or `off`. The user can also ask for a handoff at any time.

## Hand off

Never stop mid-step: finish the step in hand, then hand off instead of starting the next one.

1. Reach a clean point: no half-made edit, and the checks run with their real result known.
2. Commit the work on its branch. If it cannot be committed yet, say why in the note; never stash it.
3. Leave the card in the state it is really in.
4. Write `.claude/dialed.handoff.md` at the settings root, and add it to the `.gitignore` when the root is
   a repository:

```markdown
# Handoff · 2026-03-14 16:20

- **Card:** #42 Export invoices as CSV (doing)
- **Where:** branch `feat/invoice-csv` at `a1b2c3d`, worktree `worktrees/42-invoice-csv`
- **Done:** the CSV writer and its tests
- **Checks:** `make check` passed at `a1b2c3d`
- **Next:** add the download button to the invoices page
- **Open:** whether totals include tax (asked, no answer yet)
- **Verify:** `git -C worktrees/42-invoice-csv log -1 --oneline`
```

5. Tell the user the note is written and to run `/clear`; the next session finds it. Stop there.

## Pick up

1. Read the note and run its **Verify** commands. Say what no longer matches: branch, commit, card state.
2. Show the user the card, the next step and the open questions, and continue once they agree.
3. Delete the note, so no later session picks it up again.
