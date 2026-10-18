---
name: using-dialed
description: The dialed rules and flow; a hook loads it at session start in a dialed project.
user-invocable: false
---

# Using dialed

Dialed takes a tracker card to a verified merge, one skill per step: use the one for the moment. `init`
is the user's; suggest `/dialed:init` when `.claude/dialed.json` is missing.

## Rules

- **Merge only when the user says so.** A finished review is not permission.
- **Only what the card needs**, the simplest way: no extras, abstractions or options it does not need.
- **Evidence before "done":** run the checks and report the real output, failures included.
- **Few turns:** read all a step needs in one command; chain each edit with its check (`... && make check`).
  Load the next step's skill in the same turn as the current step's last command.
  Test-first fits one command when the fix is clear, in this order, the fix only after the red run:
  `<add test>; <checks> 2>&1 | tail -20; <apply fix> && <checks> 2>&1 | tail -20`. Never grep a run's
  output; edit in place with `perl -pi -e`, not `sed -i`, which differs on macOS.
- **Subagents only when asked.** Never name or copy from unrelated projects.
- **The project's conventions win;** say so when they differ from a skill.

## Flow

`pick` → `worktree` → `plan` → `tdd` → `verify` → `raise` → `merge`, also when asked for the whole way
at once, and never skipped because the change looks small. A step that does not apply is skipped by its
own skill. `design` before `plan` when the approach is open, `debug` when something fails, `review` when
asked, `merge` only once the user said so.

- **No code host, merge allowed:** skip `raise` and `merge`. Once `verify` passes on a base that has not
  moved (`git merge-base --is-ancestor <base> <branch>`): `git switch <base> && git merge --squash
  <branch>`, card to done, one commit naming the card. A moved base needs `merge`.
- The settings and the tracker's Operations follow: never read them again.
