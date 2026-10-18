---
name: using-dialed
description: Use at the start of any session in a project that uses dialed, before picking up work, writing code, opening a PR or merging. Lists the dialed skills and the rules that hold in every step.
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
- **Subagents only when the user asks for them.**
- **Keep each project self-contained.** Never name or copy from unrelated projects in code, commits or PRs.
- **The project's own conventions win.** When its docs and a dialed skill disagree, follow the project and say so.

## The flow

A card goes through these steps in order, each with its skill loaded, also when the user asks for the
whole way at once ("take the next card to merged"):

`pick` → `worktree` → `plan` → `tdd` → `verify` → `raise` → `merge`

- `design` comes before `plan` when the approach is open; `debug` takes over when something fails.
- `merge` only when the user said so, now or up front. `review` when asked.
- With `host: none` and the merge already allowed, skip `raise`: there is no pull request to open, and
  `merge` moves the card to done.
- Never skip a step because the change looks small. A step that does not apply (no worktrees set up,
  no code host) is skipped by its own skill, which says so.

## Skills

| Skill | Use when |
|---|---|
| `using-dialed` | Starting a session (this skill) |
| `init` | Setting dialed up for a project; the user runs it. If `.claude/dialed.json` is missing, suggest `/dialed:init` |
| `shape` | The user brings new work that is not on the tracker yet, or a card is too big for one pull request |
| `pick` | The user wants to start work or asks what's next |
| `delegate` | The user asks for subagents or for several cards to be worked in parallel |
| `worktree` | A card was just picked, the user wants an isolated workspace, or a merged card's worktree should go |
| `design` | A card's approach is not obvious (new module, data model, API shape, several repos); skip for small cards |
| `plan` | A card was picked and its worktree is ready, before writing its code |
| `tdd` | Writing or changing code with behaviour to test, or adding a bug's regression test |
| `debug` | A test, check, build or command fails, or the code behaves differently than expected |
| `verify` | Before calling a card done or opening a pull request, or when the user asks if the work is finished |
| `review` | The user asks for a review, or `pick` stopped at the review cap |
| `handoff` | The context passed the handoff point, the user asks to hand off, or a handoff note is waiting |
| `raise` | The card's work is done and verified, or the user asks to open a pull request |
| `merge` | The user says to merge a pull request, in any words |
| `sync` | The base moved or a merge stopped on a conflict, or the board looks out of step with the PRs |
