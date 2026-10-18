---
name: verify
description: Prove a card's work is finished - run the project's checks for real, hold the change against the card, and check the working tree is clean. Use before saying a card is done, before opening a pull request, and when the user asks whether the work is finished.
---

# Verify

Evidence, not a summary. When a dedicated verification skill is installed, prefer it, then report the
same block as step 5.

## 1. Find where and what

- **Where:** the card's worktree (from `worktree`), or the current checkout when there is none. In a
  workspace, every repository the card touched.
- **The card:** its id is in the branch name (`feat/42-invoice-csv` is card 42). Read it with the adapter
  for `tracker.type` at `${CLAUDE_PLUGIN_ROOT}/trackers/<type>.md` ("Read a card").
- **The checks:** `checks` in `.claude/dialed.json`: a string for a single repo, or an object keyed by
  repository path in a workspace (`{ "api": "make check" }` runs `make check` in `api`'s worktree).
- When `checks` is missing, or has no entry for a repository, say so and suggest `/dialed:init`. Never
  guess a command.
- **The base:** found as `worktree` finds it.

## 2. Run the checks

- Run each command for real in its repository, and note its exit code.
- Report the command, pass or fail, and on failure only the failing part of the output (the failing test
  and its message, the first errors), not the whole log.
- A run that stopped early, timed out or was cut short is not a pass. Never report a run you did not do.
- A full green run earlier in this session counts when nothing changed since: same commit, no edits.
  Report that run and say so, instead of running it again.
- Never skip a failing check, weaken it, or edit a test to make it pass. Fixing the code is a new step;
  verify again after it.

## 3. Hold the change against the card

```sh
git diff --stat origin/<base>...HEAD
git diff origin/<base>...HEAD
```

Use the local `<base>` with `host: none`.

- Each acceptance point in the card: met, with where (file or test), or not met.
- A card without clear points: say so, and check against its title and body instead.
- Changes the card did not ask for are out of scope: name each one.

## 4. Check the working tree

- `git status --porcelain` is empty, or each leftover is explained (a build output the `.gitignore`
  misses, for example). Uncommitted work is not in the diff above, so it is not verified yet.
- The diff holds no debug output (`console.log`, `print`, `dbg!`, `var_dump`), no commented-out code and
  no stray `TODO` added by this work.

## 5. Report

```markdown
**Verify · #42 Export invoices as CSV** at `a1b2c3d`
- **Checks:** `make check` failed: `invoice_csv_test: totals: want 12.50, got 12.5`
- **Card:** one row per invoice: met (`invoices/csv.go`, `TestOneRowPerInvoice`) ·
  totals use two decimals: not met
- **Leftovers:** `git status` clean; a `fmt.Println` in `invoices/csv.go:31`
- **Result:** not ready: fix the totals format and remove the print, then verify again
```

Only all checks passed, all points met and no unexplained leftovers lets the caller go on (`raise`, or
calling the card done). Otherwise say what is missing and stop.
