---
name: verify
description: Prove a card is done: checks, diff against its points, leftovers. Use before done, a PR or a merge.
---

# Verify

Evidence, not a summary. Prefer a dedicated verification skill when installed, reporting as in 4.

1. **What:** the card (id in the branch name, "Read a card") in its worktree or checkout, against its
   base. `checks` from the settings; missing: say so and suggest `/dialed:init`, never guess one.
2. **Checks:** run each for real; report the command, pass or fail, and on failure only the failing part.
   Stopped early, timed out or cut short is not a pass. A full green run this session with nothing changed
   since counts: say so. Never skip, weaken or edit a test to pass; a fix is a new step, then verify again.
3. **Diff and tree,** one command: `git diff --stat origin/<base>...HEAD; git diff origin/<base>...HEAD;
   git status --porcelain`. Each point met (file or test) or not; no clear points: check the title and
   body. Name each change the card did not ask for. Each leftover explained; no debug output, commented-
   out code or stray `TODO` added.
4. **Report** in four lines: **Checks**, **Card** (each point met or not), **Leftovers**, **Result**. Only
   checks passed, all points met and no unexplained leftovers lets `raise` or "done" go on; otherwise say
   what is missing and stop.
