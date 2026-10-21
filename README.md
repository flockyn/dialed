# Dialed

A Claude Code plugin for shipping work from card to merged, fast and clean.
It takes a card from the tracker through shaping, planning, an isolated worktree, tests, review and a
verified merge, and hands a long session over to a fresh one at a clean point.

## Why

Coding agents write code quickly. What goes wrong is everything around it:

- **The work drifts from the card.** Extras creep in, points get missed, and nobody checks the diff
  against what was asked.
- **"Done" without proof.** The agent says the tests pass without running them.
- **The merge is not what was tested.** A branch passes on an old base, or gets a new commit after review.
- **Long sessions lose the thread.** The context fills up, gets compacted, and decisions vanish with it.

Dialed keeps the agent on the card, makes it show real check output, merges only the commit that passed
on the latest base, and hands off before the context runs out.

## How it works

1. **Shape.** You bring an idea, and `shape` asks what is unclear and turns it into cards: one pull
   request each, with points a reviewer can check and blockers between them.
2. **Pick.** You ask what's next, and `pick` resumes work in progress or offers the next unblocked card,
   then moves it to doing. `worktree` gives it its own branch, directory and ports.
3. **Build.** `design` settles the approach when there is a real choice, `plan` breaks the card into
   small steps, and `tdd` builds each point test-first. `debug` takes over when something fails.
4. **Prove.** `verify` runs the project's checks for real, holds the diff against the card's points and
   looks for leftovers. Only a clean result goes on.
5. **Raise and review.** `raise` pushes and opens the pull request linked to the card, and `review`
   checks it against the card and the project's conventions.
6. **Merge, when you say so.** `merge` squashes onto the latest base in a throwaway worktree, runs the
   checks there, and merges pinned to the commit that passed. `sync` brings a branch or the board back in
   step when the base moves.

Along the way, `handoff` writes a note at a clean point when the context gets long, and the next session
picks it up. Ask for parallel work and `delegate` hands independent cards to subagents, each in its own
worktree, then reviews and verifies what they did.

## Install

In Claude Code:

```
/plugin marketplace add flockyn/dialed
/plugin install dialed@dialed
```

Or from a terminal: `claude plugin install dialed --marketplace flockyn/dialed`.

Then, in each project, run `/dialed:init` once. It detects the code host, tracker, checks and conventions,
asks only what it could not settle, and writes `.claude/dialed.json` for the team to commit.

To check it works, start a fresh session in the project and ask "what's next?": `pick` should list the
cards that are ready.

To update: `/plugin marketplace update dialed`, then `/plugin update dialed` and `/reload-plugins`.

## Requirements

- Git, and Bash (Git Bash on Windows). Hooks use only bash, sed, grep and perl, which all three ship.
- [`gh`](https://cli.github.com), logged in, when the tracker or code host is GitHub. Dialed never
  installs or logs in for you; it shows the command and waits.

## Trackers

GitHub Projects, GitHub Issues, or a local board kept as a Markdown file in the repository. The code host
is GitHub, or none for a repository without a remote.

## Skills

You run `init`. Claude reaches for the rest on its own when the moment fits, and each is also a slash
command, `/dialed:<name>`, if you want one directly.

| Skill | When it runs | What it does |
|---|---|---|
| [`init`](skills/init/SKILL.md) | You run it once per project | Detects and writes the project settings |
| [`shape`](skills/shape/SKILL.md) | New work is not on the tracker yet | Turns an idea into cards with checkable points and blockers |
| [`pick`](skills/pick/SKILL.md) | You want to start work or ask what's next | Resumes work in progress, or offers the next unblocked card |
| [`delegate`](skills/delegate/SKILL.md) | You ask for subagents or parallel work | Hands independent cards to subagents in their own worktrees |
| [`worktree`](skills/worktree/SKILL.md) | A card was just picked, or merged | Makes or removes a card's worktree, branch and port block |
| [`design`](skills/design/SKILL.md) | A card's approach is a real choice | Gives two or three options, recommends one, records the decision |
| [`plan`](skills/plan/SKILL.md) | Before writing a card's code | Breaks it into small steps, each with the check that proves it |
| [`tdd`](skills/tdd/SKILL.md) | Writing code with behaviour to test | Builds each point test-first with the project's own framework, then runs Claude Code's `/simplify` on the diff |
| [`debug`](skills/debug/SKILL.md) | A test, check or command fails | Reproduces, tests one hypothesis at a time, fixes the root cause |
| [`verify`](skills/verify/SKILL.md) | Before calling a card done | Runs the checks, holds the diff against the card, checks for leftovers |
| [`raise`](skills/raise/SKILL.md) | The card is verified | Pushes and opens the pull request, linked to the card |
| [`review`](skills/review/SKILL.md) | You ask for a review | Reviews against the card, conventions and what else the change touches, using Claude Code's `/code-review` when present; posts findings with cause and solution on the pull request, or approves with LGTM |
| [`sync`](skills/sync/SKILL.md) | The base moved, or the board is out of step | Updates the branch, and lists board moves for your OK |
| [`merge`](skills/merge/SKILL.md) | You say to merge | Trials the squash on the latest base, merges pinned to that commit, deletes the branch if set to |
| [`handoff`](skills/handoff/SKILL.md) | The context passes the handoff point | Writes a note at a clean point so a fresh session carries on |

## Hooks

- **Session start:** loads the dialed rules with the project's settings and tracker operations, so the
  first step reads none of them, and points to a waiting handoff note.
- **After each tool call:** reads the real context usage and says once when the handoff point is passed
  (`auto` is 85% of the model's window). A subagent past it commits and reports back, and `delegate`
  starts a fresh one to carry on.
- **Before a shell command:** blocks `gh pr merge` unless it is pinned with `--match-head-commit <sha>`,
  and swaps a `grep` after a test run for `tail -30`, so a failing run stays visible. The swap leaves
  the permission prompt to Claude Code as usual.

## Rules it keeps

- Merges only when you say so.
- Builds only what the card needs.
- Never calls work done without real check output.
- Uses subagents only when you ask.
- Follows the project's own conventions when they differ.

## Files

| File | Shared | Holds |
|---|---|---|
| `.claude/dialed.json` | Yes | Tracker, code host, checks, conventions, worktrees, review cap, branch deletion, handoff point |
| `.claude/dialed.local.json` | No | Personal values, such as the owner label |
| `.claude/dialed.handoff.md` | No | The handoff note, deleted once picked up |

## License

MIT, copyright Flockyn.
