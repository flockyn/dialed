---
name: using-dialed
description: Delivers tracker cards with dialed's rules and step order. Use in a project with .claude/dialed.json, before any card work.
user-invocable: false
---

# Using dialed

Dialed takes a tracker card to a verified merge, one skill per step. `init` is the user's; suggest
`/dialed:init` when `.claude/dialed.json` is missing.

## Rules

- **Merge only when the user says so.** A finished review is not permission.
- **Only what the card needs**, the simplest way: no extras, abstractions or options.
- **Evidence before "done":** run the checks and report the real output, failures included.
- **Few turns:** read all a step needs in one command; chain each edit with its check. Edit with
  `perl -pi -e`, not `sed -i`, which differs on macOS.
- **Subagents only when asked.** Never name or copy from unrelated projects.
- **The project's conventions win;** say so when they differ from a skill.

## Flow

`pick` → `worktree` (with `worktrees` set) → `plan` → `tdd` → `verify` → `raise` → `merge`, also when
asked for the whole way, never skipped because the change looks small: a clear fix still loads `tdd`,
and its test fails before the fix is written. `design` when the approach is open, `debug` when
something fails, `review` when asked. The settings, setup notes and the tracker's Operations follow:
never read them again.

With `host: none`, see [reference/host-none.md](reference/host-none.md); with `workspace` set,
[reference/workspace.md](reference/workspace.md).
