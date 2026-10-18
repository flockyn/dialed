---
name: plan
description: Turn a picked card into small ordered steps before coding - each naming the files to touch and the check that proves it. Use after a card is picked and its worktree is ready, before writing code for it.
---

# Plan

A plan is a list of steps in the conversation, not a file. When a dedicated planning skill is installed,
prefer it, but keep the plan out of the repository as below.

## 1. Read the card

- Its id is in the branch name (`feat/42-invoice-csv` is card 42). Read it with the adapter for
  `tracker.type` at `${CLAUDE_PLUGIN_ROOT}/trackers/<type>.md` ("Read a card").
- Read its comments for a design decision, and the code its points touch.
- A card without clear points: propose some and agree them with the user before planning.
- An approach still open (new module, data model, API shape): use `design` first.

## 2. Check the size

Stop and use `shape` to split the card when:

- its points do not fit one reviewable pull request, or
- it touches parts that could merge on their own.

## 3. Write the steps

- Each step is small and leaves the code working.
- Order them so each builds on the last, tests before or with the code they prove.
- Each step names the files to touch and the check that proves it: a test, a command, a page to open.
- Every point of the card is covered by a step; a step no point needs is out of scope, so drop it.

```markdown
**Plan · #42 Export invoices as CSV**
1. CSV writer with one row per invoice: `invoices/csv.go`, `invoices/csv_test.go`;
   proved by `TestOneRowPerInvoice`
2. Totals with two decimals: `invoices/csv.go`; proved by `TestTotalsTwoDecimals`
3. Export button on the invoice list: `web/invoices/list.tsx`; proved by `pnpm test list`
```

## 4. Keep it

- In the conversation, agreed with the user before coding.
- As a card comment with the adapter only when the user asks.
- Never commit a plan file.
- When the plan changes while coding, say so and update it.

Then build it one step at a time with `tdd`.
