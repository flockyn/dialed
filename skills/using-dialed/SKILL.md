---
name: using-dialed
description: The dialed rules and flow; a hook loads it at session start in a dialed project.
user-invocable: false
---

# Using dialed

Dialed takes work from a tracker card to a verified merge. Each step has its own skill; use the one that
matches the moment instead of improvising.

## Rules that hold in every step

- **Merge only when the user says so.** Finishing review is not permission to merge.
- **Build only what the card needs.** No refactors or extras outside its scope.
- **Don't over-engineer.** The simplest change that works: no abstractions, options or layers for needs
  the card doesn't have. A second real use is the trigger to generalize, not the first.
- **Never claim done without evidence.** Run the project's checks and report the real output, failures included.
- **Few turns.** Read everything a step needs in one command, and chain each edit with the check that
  proves it (`... && make check`): every turn re-reads the whole context.
- **Subagents only when the user asks for them.**
- **Keep each project self-contained.** Never name or copy from unrelated projects in code, commits or PRs.
- **The project's own conventions win.** When its docs and a dialed skill disagree, follow the project and say so.

## The flow

A card goes through these steps in order, each with its skill loaded, also when the user asks for the
whole way at once ("take the next card to merged"):

`pick` → `worktree` → `plan` → `tdd` → `verify` → `raise` → `merge`

- `design` comes before `plan` when the approach is open; `debug` takes over when something fails.
- `merge` only when the user said so, now or up front. `review` when asked.
- With `host: none` and the merge already allowed, skip `raise` and `merge`: once `verify` passes and the
  base has not moved (`git merge-base --is-ancestor <base> <branch>`), `git switch <base>`, `git merge
  --squash <branch>`, move the card to done, and commit once with the card id. A moved base needs `merge`.
- The project's settings and its tracker's Operations are below: never read them again.
- Never skip a step because the change looks small. A step that does not apply (no worktrees set up,
  no code host) is skipped by its own skill, which says so.

## Skills

Each step has its own skill, and its description says when it applies: use the one that matches the
moment instead of improvising. `init` is the user's; when `.claude/dialed.json` is missing, suggest
`/dialed:init`.
