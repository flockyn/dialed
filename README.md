<h1 align="center">Dialed</h1>

<p align="center">
  <strong>A Claude Code plugin that takes work from a tracker card to a merged pull request, with real proof at every step.</strong>
</p>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue.svg" alt="License: MIT"></a>
  <a href="https://code.claude.com"><img src="https://img.shields.io/badge/Claude%20Code-plugin-D97757.svg" alt="Claude Code plugin"></a>
  <a href=".claude-plugin/plugin.json"><img src="https://img.shields.io/badge/version-0.5.1-555.svg" alt="Version 0.5.1"></a>
  <a href="#trackers"><img src="https://img.shields.io/badge/trackers-GitHub%20Projects%20%7C%20Issues%20%7C%20Markdown-24292F.svg" alt="Trackers: GitHub Projects, GitHub Issues, Markdown"></a>
</p>

<p align="center">
  <a href="#about-dialed">About</a> ·
  <a href="#how-it-works">How it works</a> ·
  <a href="#installation">Installation</a> ·
  <a href="#quick-start">Quick start</a> ·
  <a href="#skills">Skills</a> ·
  <a href="#development">Development</a> ·
  <a href="#contributing">Contributing</a>
</p>

## About Dialed

Coding agents write code quickly. What goes wrong is everything around it: the work drifts from the card, "done"
comes without proof, the merged commit is not the one that was tested, and long sessions lose decisions when the
context is compacted.

Dialed keeps the agent on the card from start to finish. It shapes an idea into cards, gives each card its own
worktree, builds it test-first, proves it with the project's real checks, and merges only the commit that passed on
the latest base, when you say so.

- **Stays on the card**: every diff is held against the card's points, so extras and missed points show up before review.
- **Proof, not promises**: a card is done only with real check output, never on the agent's word.
- **Merges what was tested**: the squash is trialled on the latest base and merged pinned to the commit that passed.
- **Survives long sessions**: a handoff note is written at a clean point before the context runs out.
- **Your tracker, your conventions**: GitHub Projects, GitHub Issues or a Markdown board, and the project's own
  rules win where they differ.
- **Parallel when you ask**: independent cards go to subagents in their own worktrees, then get reviewed and verified.

## How it works

```mermaid
flowchart LR
    I["Idea"] -->|shape| C["Cards with<br/>checkable points"]
    C -->|pick + worktree| B["Build<br/>design, plan, tdd"]
    B -->|verify| V["Real checks,<br/>diff vs card"]
    V -->|raise + review| P["Pull request"]
    P -->|merge, when you say| M["Merged, pinned to<br/>the tested commit"]
```

1. **Shape.** You bring an idea, and `shape` asks what is unclear and turns it into cards: one pull request each,
   with points a reviewer can check and blockers between them.
2. **Pick.** You ask what's next, and `pick` resumes work in progress or offers the next unblocked card, then moves
   it to doing. `worktree` gives it its own branch, directory and ports.
3. **Build.** `design` settles the approach when there is a real choice, `plan` breaks the card into small steps,
   and `tdd` builds each point test-first. `debug` takes over when something fails.
4. **Prove.** `verify` runs the project's checks for real, holds the diff against the card's points and looks for
   leftovers. Only a clean result goes on.
5. **Raise and review.** `raise` pushes and opens the pull request linked to the card, and `review` checks it
   against the card and the project's conventions.
6. **Merge, when you say so.** `merge` squashes onto the latest base in a throwaway worktree, runs the checks there,
   and merges pinned to the commit that passed. `sync` brings a branch or the board back in step when the base moves.

Along the way, `handoff` writes a note at a clean point when the context gets long, and the next session picks it up.

## Requirements

- [Claude Code](https://code.claude.com).
- Git, and Bash (Git Bash on Windows). Hooks use only bash, sed, grep and perl, which all three platforms ship.
- [`gh`](https://cli.github.com), logged in, when the tracker or code host is GitHub. Dialed never installs or logs
  in for you; it shows the command and waits.

## Installation

In Claude Code:

```
/plugin marketplace add flockyn/dialed
/plugin install dialed@dialed
```

Or from a terminal:

```bash
claude plugin install dialed --marketplace flockyn/dialed
```

To update: `/plugin marketplace update dialed`, then `/plugin update dialed` and `/reload-plugins`.

## Quick start

In each project, run this once:

```
/dialed:init
```

It detects the code host, tracker, checks and conventions, asks only what it could not settle, and writes
`.claude/dialed.json` for the team to commit.

Then start a fresh session in the project and work as usual:

```
what's next?                  # pick lists the cards that are ready
add CSV export to reports     # shape turns an idea into cards
review #42                    # review a pull request against its card
merge it                      # merge, pinned to the commit that passed
```

## Trackers

GitHub Projects, GitHub Issues, or a local board kept as a Markdown file in the repository. The code host is GitHub,
or none for a repository without a remote.

## Skills

You run `init`. Claude reaches for the rest on its own when the moment fits, and each is also a slash command,
`/dialed:<name>`, if you want one directly.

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

### Hooks

- **Session start:** loads the dialed rules with the project's settings and tracker operations, so the first step
  reads none of them, and points to a waiting handoff note.
- **After each tool call:** reads the real context usage and says once when the handoff point is passed (`auto` is
  85% of the model's window). A subagent past it commits and reports back, and `delegate` starts a fresh one to
  carry on.
- **Before a shell command:** blocks `gh pr merge` unless it is pinned with `--match-head-commit <sha>`, and swaps a
  `grep` after a test run for `tail -30`, so a failing run stays visible. The swap leaves the permission prompt to
  Claude Code as usual.

### Rules it keeps

- Merges only when you say so.
- Builds only what the card needs.
- Never calls work done without real check output.
- Uses subagents only when you ask.
- Follows the project's own conventions when they differ.

## Configuration

| File | Shared | Holds |
|---|---|---|
| `.claude/dialed.json` | Yes | Tracker, code host, checks, conventions, worktrees, review cap, branch deletion, handoff point |
| `.claude/dialed.local.json` | No | Personal values, such as the owner label |
| `.claude/dialed.handoff.md` | No | The handoff note, deleted once picked up |

## Development

Validate the plugin before each push:

```bash
claude plugin validate .
```

The checks CI runs are plain scripts in [`scripts/`](scripts), so they run the same way locally:

```bash
bash scripts/ci-hooks.sh          # the hooks against made-up transcripts
bash scripts/ci-merge-guard.sh    # the merge guard against made-up commands
bash scripts/ci-merge.sh          # the merge script against a throwaway origin
bash scripts/ci-board.sh          # the board script against made-up settings
```

CI validates the plugin on every pull request. The `smoke` job runs the scripts and the tracker commands against a
sandbox board when a pull request touches hooks, trackers, tools, scripts or `init`; the `e2e` job runs
`/dialed:init` and card operations with the Claude Code CLI, by hand or on a pull request labelled `e2e`.

[`evals/`](evals) holds a benchmark that delivers one card end to end, on a GitHub board (`evals/delivery`) or a
Markdown board (`evals/delivery-local`), and grades each run. It costs API credit, so it runs by hand only.

## Contributing

Bug reports and pull requests are welcome on the [issue tracker](https://github.com/flockyn/dialed/issues).
Branch from `main`, run `claude plugin validate .`, and use a conventional title such as `fix: ...` or `feat: ...`.
A release bumps `version` in both `.claude-plugin/plugin.json` and `.claude-plugin/marketplace.json`, since
`/plugin update` compares the version.

## License

Dialed is open-source software licensed under the [MIT license](LICENSE).
