---
name: verify
description: Prove a card is done: run the checks, hold the diff against its points, check for leftovers. Use before calling it done, opening a PR or merging.
---

# Verify

Evidence, not a summary. Prefer a dedicated verification skill when one is installed, then report as in 4.

1. **Where and what:** the card's worktree, or the current checkout (every repository the card touched in
   a workspace). The card by the id in the branch name ("Read a card"). The base as `worktree` finds it.
   `checks` from the settings: a string, or keyed by repository path in a workspace (`{ "api": "make
   check" }` runs in `api`). Missing, or no entry for a repository: say so, suggest `/dialed:init`, never
   guess a command.
2. **Checks:** run each for real and note its exit code. Report the command, pass or fail, and on failure
   only the failing part (the test and its message, the first errors). A run stopped early, timed out or
   cut short is not a pass; never report a run not done. A full green run earlier in this session with
   nothing changed since (same commit, no edits) counts: report it and say so. Never skip, weaken or edit
   a test to pass; a fix is a new step, then verify again.
3. **Diff and tree,** in one command: `git diff --stat origin/<base>...HEAD; git diff origin/<base>...HEAD;
   git status --porcelain` (the local `<base>` with `host: none`).
   - Each point of the card met, with where (file or test), or not met. No clear points: say so and check
     the title and body. Name each change the card did not ask for: it is out of scope.
   - The tree is clean or each leftover is explained; uncommitted work is not verified. No debug output
     (`console.log`, `print`, `dbg!`, `var_dump`), commented-out code or stray `TODO` added.
4. **Report:**

```markdown
**Verify · #42 Export invoices as CSV** at `a1b2c3d`
- **Checks:** `make check` failed: `totals: want 12.50, got 12.5`
- **Card:** one row per invoice: met (`TestOneRowPerInvoice`) · totals use two decimals: not met
- **Leftovers:** clean, but a `fmt.Println` in `invoices/csv.go:31`
- **Result:** not ready: fix the totals, remove the print, then verify again
```

Only all checks passed, all points met and no unexplained leftovers lets `raise` or "done" go on;
otherwise say what is missing and stop.
