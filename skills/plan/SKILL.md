---
name: plan
description: Break a picked card into small steps, each with its files and the check that proves it.
---

# Plan

Steps in the conversation, never a committed file. Prefer a dedicated planning skill when installed.

1. **Read the card** ("Read a card", comments included; its id is in the branch name) and the code its
   points touch. No clear points: agree some with the user first. An open approach (module, data model,
   API shape): `design`.
2. **Size:** too big for one reviewable pull request, or parts that could merge alone: split with `shape`.
3. **Steps:** small, each leaving the code working, in build order, tests with the code they prove; each
   names its files and its check. Every point covered; a step no point needs is out of scope.
4. **Keep it:** agreed with the user, or stated and followed when they asked for the whole way. A card
   comment only when asked; a change while coding is said and updated.

Then `tdd`, one step at a time.
