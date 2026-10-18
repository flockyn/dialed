# Dialed

A Claude Code plugin for shipping work from card to merged, fast and clean.
It takes a card from the tracker through shaping, planning, an isolated worktree, tests, review and a
verified merge, and hands a long session over to a fresh one at a clean point.

## Install

In Claude Code:

```
/plugin marketplace add flockyn/dialed
/plugin install dialed@dialed
```

Or from a terminal: `claude plugin install dialed --marketplace flockyn/dialed`.

Then, in each project, run `/dialed:init` once. It detects the code host, tracker, checks and conventions,
asks only what it could not settle, and writes `.claude/dialed.json` for the team to commit.

## Requirements

- Git, and Bash (Git Bash on Windows). Hooks use only bash, sed and grep.
- [`gh`](https://cli.github.com), logged in, when the tracker or code host is GitHub. Dialed never
  installs or logs in for you; it shows the command and waits.

## Trackers

| Tracker | Status |
|---|---|
| GitHub Projects | Supported |
| GitHub Issues | Supported |
| Local board (a markdown file in the repo) | Supported |
| GitLab, Linear, Jira | Experimental, not yet tested against a real account |

The code host is GitHub, or none for a repository without a remote.

## Skills

Each skill is also a slash command, `/dialed:<name>`. Claude picks the right one as the work moves on.

| Skill | What it does |
|---|---|
| `init` | Sets dialed up for a project (you run it) |
| `shape` | Turns an idea into cards, one pull request each, with checkable points and blockers |
| `pick` | Resumes work in progress, or offers the next unblocked card and moves it to doing |
| `delegate` | Hands independent cards to subagents in their own worktrees, when you ask |
| `worktree` | Makes, lists and removes a card's worktree, branch and port block |
| `design` | Settles the approach when a card has a real choice, and records it |
| `plan` | Breaks a card into small steps, each with the check that proves it |
| `tdd` | Builds each point test-first with the project's own test framework |
| `debug` | Reproduces a failure, tests one hypothesis at a time, fixes the root cause |
| `verify` | Runs the checks for real, holds the diff against the card, checks for leftovers |
| `review` | Reviews a pull request against its card and conventions, findings by severity |
| `raise` | Verifies, pushes and opens the pull request, linked to the card |
| `sync` | Brings a branch up to date with its base, and the board in step with the PRs |
| `merge` | Squashes onto the latest base, runs the checks there, merges pinned to that commit |
| `handoff` | Writes a note at a clean point so a fresh session carries on |

## Hooks

- **Session start:** loads the dialed rules, and points to a waiting handoff note.
- **After each tool call:** reads the real context usage and says once when the handoff point is passed
  (`auto` is 85% of the model's window).
- **Before a shell command:** blocks `gh pr merge` unless it is pinned with `--match-head-commit <sha>`.

## Rules it keeps

- Merges only when you say so.
- Builds only what the card needs.
- Never calls work done without real check output.
- Uses subagents only when you ask.
- Follows the project's own conventions when they differ.

## Files

| File | Shared | Holds |
|---|---|---|
| `.claude/dialed.json` | Yes | Tracker, code host, checks, conventions, worktrees, review cap, handoff point |
| `.claude/dialed.local.json` | No | Personal values, such as the owner label |
| `.claude/dialed.handoff.md` | No | The handoff note, deleted once picked up |

## License

MIT, copyright Flockyn.
