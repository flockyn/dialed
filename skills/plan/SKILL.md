---
name: plan
description: Break a picked card into small steps, each naming its files and the check that proves it. Use after pick, before writing the card's code.
---

# Plan

The plan is steps in the conversation, never a committed file. Prefer a dedicated planning skill when one
is installed, still keeping the plan out of the repository.

1. **Read the card** with the adapter's "Read a card", comments included (its id is in the branch name:
   `feat/42-invoice-csv` is card 42), and the code its points touch. No clear points: propose some and
   agree them with the user first. An approach still open (new module, data model, API shape): `design`.
2. **Size:** points that do not fit one reviewable pull request, or parts that could merge on their own:
   stop and split it with `shape`.
3. **Steps:** each small and leaving the code working, in build order, tests before or with the code they
   prove. Each names its files and the check that proves it (a test, a command, a page to open). Every
   point is covered; a step no point needs is out of scope, so drop it.
   `2. Totals with two decimals: invoices/csv.go; proved by TestTotalsTwoDecimals`
4. **Keep it:** agreed with the user before coding, or stated and followed when they asked for the whole
   way at once. A card comment only when asked. When it changes while coding, say so and update it.

Then build it one step at a time with `tdd`.
