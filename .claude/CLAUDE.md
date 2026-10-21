# Dialed

A Claude Code plugin that takes work from a tracker card to a verified merge. These are the decisions made
so far; follow them, and record new ones here when they are made.

## Scope and position

- Dialed is the delivery layer: tracker, worktrees, review, safe merge, session handoff. It also carries
  short planning, design, TDD and debugging skills so it works on its own.
- It is self-contained. When a dedicated skill such as `tdd` or `code-review` is installed, a dialed skill
  may say to prefer it, but never depends on it.
- Claude Code's own `code-review` and `simplify` are used when present: `review` runs `code-review` for its
  findings and posts them itself, and `tdd` runs `simplify` on the diff before its final checks.
- Stack expertise lives in crafted (`flockyn/crafted`), a separate marketplace with one plugin per stack,
  never in dialed: bundled, every dialed user would pay for every stack's descriptions in every session.
  When installed, `design` uses `architecture:design`, `tdd` and `debug` load `<stack>:expert`, and
  `review` starts `<stack>:reviewer` (and `security:auditor` for auth, payments or secrets) next to its
  own pass. Dialed works the same without them.
- Build only what a real project needs now: no abstractions, options or layers ahead of a real need.

## Naming

- Skills double as slash commands (`/dialed:<name>`), so there is no `commands/` directory.
- Skill names are short verbs: `using-dialed`, `init`, `shape`, `plan`, `design`, `pick`, `worktree`,
  `tdd`, `debug`, `verify`, `raise`, `review`, `sync`, `merge`, `delegate`, `handoff`.
- `raise` opens the pull or merge request. Not `pr` (GitHub-only) and not `propose` (in OpenSpec that is
  a spec written before any code).

## Who can trigger a skill

- `using-dialed` is Claude-only (`user-invocable: false`, a static field: off the `/` menu, still loadable).
- `init` is user-only (`disable-model-invocation: true`).
- A card of three points or fewer in one module gets its steps as one line from `pick` instead of loading
  `plan`, whose text costs more than such a plan.
- `using-dialed` lists the flow, `pick` → `worktree` → `plan` → `tdd` → `verify` → `raise` → `merge`, and
  each skill names the next: asked to take a card to merged, a session otherwise loaded only `pick` and
  `merge` and skipped the tests-first, verify and raise steps.
- With `host: none` and the merge allowed up front, the flow skips `raise` and `merge` and squashes straight
  onto a base that has not moved, moving a `local` card to done in that commit; a moved base needs `merge`.
- The `SessionStart` hook prints the settings and the tracker's Operations after `using-dialed`, which no
  longer lists the skills (their descriptions do), so the first step spends no turn reading them.
- Text only some setups need stays out of the skills: the `SessionStart` hook prints
  `using-dialed/reference/host-none.md` with `host: none` and `using-dialed/reference/workspace.md` with
  `workspace`, and an adapter's More operations (create, mark blocked, comment) are read from its file
  when a step needs them.
- Checks are not rerun on a tree they already passed on: `verify` reuses a green run with nothing changed
  since, and `merge` skips its trial when the base has not moved past the checked head.
- `using-dialed` is loaded by a `SessionStart` hook that prints its body inside a dialed project, on
  `startup`, `clear` and `compact`; a resumed session still holds it.
- A `PreToolUse` hook swaps the grep after a test run for `tail -30`: the model filters for a format the
  runner no longer prints, which hid the red run in most benchmark runs, and blocking it cost a turn per
  run. It returns `updatedInput` without a permission decision, so Claude Code still asks as usual; a
  rewrite it cannot make cleanly, or that would not parse, is blocked instead. Sessions skipped `tdd` for a clear fix, so `pick`, asked
  for more than starting, loads the remaining steps' skills together in one turn instead of one per turn.
- `merge` stays loadable by Claude: if it were user-only, a merge asked for in plain words would skip its
  checklist. The guard is a hook that blocks `gh pr merge` without `--match-head-commit <sha>`.
- On GitHub, `merge` runs its `scripts/merge.sh`, which does the whole checklist in one command and pins the merge
  itself; `scripts/ci-merge.sh` tests it with a fake `gh`. The skill was the longest text and the most turns.
- With `github-projects`, `trackers/github-projects.sh` lists the board and moves a card with the ids from the settings
  and confirms it, so a move is one short command; Claude's own commands are output, the dearest tokens.
  The raw commands stay under the adapter's More operations. `scripts/ci-board.sh` tests it.
- A section only some runs need goes in the skill's `reference/`, linked one level deep from its
  `SKILL.md` (worktree ports, sync's board update), so it costs nothing until read. Text every run needs
  stays in the body: moving it would cost a read each time.
- A script used by one skill lives in that skill's `scripts/` (`${CLAUDE_SKILL_DIR}`), and an adapter's
  next to it in `trackers/`. Never a plugin `bin/`: its files go on every user's `PATH`, and claude.ai
  and Cowork do not install a plugin that has one.
- Whether `merge` deletes the branch is `deleteBranch` in the settings, asked by `init` or once by `merge`
  and saved, never at every merge: a question there stalls a merge already allowed, and a headless run.
  Skipped when GitHub deletes head branches itself. The script deletes only a branch at the merged head.
- `merge` first squashes the pull request onto the latest base in a throwaway worktree and runs the full
  checks there, so what lands is what was tested, then merges pinned to the head sha that passed.

## Settings

- Project settings live in `.claude/dialed.json`, written by `init`, shared with the team.
- Tracker adapters live in `trackers/` and are read only when needed. Supported and tested against a
  sandbox: `github-projects`, `github-issues`, `local`. Code host: GitHub, or `none` without a remote.
- GitLab, Linear and Jira come as **experimental** adapters in their own PR, marked so in `init`, until
  someone tests them against a real account. Bitbucket waits until a project needs it.
- Test adapters against the private `flockyn/dialed-sandbox` repo and its board #1, never a real project.
  The sandbox belongs to an organization because fine-grained tokens cannot reach user-owned boards.
- GitHub goes through `gh`, not the GitHub MCP server: no always-on cost, `--jq` returns only the fields
  needed, it covers boards and dependencies, and the commands can be tested by hand.
- `gh` is checked only when a GitHub tracker is chosen. When it is missing or logged out, show the command
  for the user's OS and wait; never install software or log in for them. Commands must work on macOS,
  Linux and Windows (Claude Code runs Bash through Git Bash there).
- `verify` runs the `checks` for real, holds the diff against the card's points, and checks the tree for
  leftovers; only all three clean lets `raise` or "done" go on. Adapters gained "Read a card" for it.
- `review` reports extremely concisely, each finding with its Cause and Solution, and checks the diff's
  callers and consumers past the card: an unmentioned breaking change is blocking, as is a failing or
  pending check. On GitHub it posts on the pull request: request changes when a finding blocks, a comment
  for suggestions only, approve with `LGTM` when clean, and only ever a comment on the user's own. With
  `host: none` the report stays in the conversation.
- `shape` shows the cards and creates them only after the user confirms, in `backlog` or `ready` as they
  say. Each card is one pull request with checkable points; out of scope is noted, never carded unasked.
- `design` runs only for a real choice, with two or three options at most, and records the decision where
  the project keeps decisions or as a card comment, never in a new docs location.
- `plan` keeps its steps in the conversation, or a card comment when asked, and never commits a plan file;
  a card too big for one pull request goes back to `shape`. "Read a card" returns its comments for this.
- `pick` resumes a card already in `doing` before offering new ones, skips blocked cards and says so,
  and never picks unasked. Its lists follow the owner label, except the review cap, which counts the
  whole team's `review` column.
- `worktree` names branches `<type>/<card id>-<slug>` and puts worktrees at `<dir>/<card id>-<slug>`
  (`/<repo>` under it in a workspace). Branches are made with `--no-track`, so `raise` pushes with `-u`.
- A worktree's port slot is git config `branch.<branch>.dialedslot`, shared by every worktree of the
  repository and dropped with the branch: no state file. Slots start at 0, the lowest free one is taken.
- `delegate` runs only when the user asks, for cards with no blocker or file between them. Subagents
  work in worktrees made by `worktree` and only commit; the lead moves cards, reads each diff, runs
  `verify` and `raise`.
- `tdd` uses the project's own test framework and never adds one unasked; config, docs and generated
  code skip test-first and are proved another way. It ends with the full `checks`, then `verify`.
- `debug` reproduces before editing, tests one hypothesis at a time, adds the regression test through
  `tdd`, and stops to report after two failed fixes. Neither skill weakens or skips a test.
- `raise` runs `verify` first, pushes with `-u`, reuses an open pull request for the branch, and links
  the card with a closing keyword on GitHub trackers. With the `local` tracker the move to `review` is
  committed on the card's branch, so the board changes with the work.
- `sync` rebases only when the branch holds just the user's commits, and otherwise merges the base in.
  After a rebase it pushes with `--force-with-lease=<branch>:<sha read at fetch>`, never a bare lease,
  which a later fetch would satisfy. Tracker moves it finds are listed and wait for the user's OK.
- `handoff` is `auto`, a token count, or `off`. A `PostToolUse` hook reads the real usage from the
  transcript, since Claude cannot measure its own context, and says once per session when it passes.
- A subagent is held to the same point by its own transcript (`<session>/subagents/agent-<id>.jsonl`) and,
  past it, is told to commit and report to the lead what is left, not to write a note. `delegate` starts
  a fresh agent on the same worktree with that report, at most twice per card, then asks the user.
- `auto` is 85% of the model's window, not a `PreCompact` hook: a local session compacts only after the
  API rejects a request, too late to hand off, and hooks are not told the window. The script maps Claude 5
  and `[1m]` models to 1M and older ones to 200K, honouring `CLAUDE_CODE_AUTO_COMPACT_WINDOW`; add a line
  when a model family changes that.
- The handoff note is `.claude/dialed.handoff.md`, personal and gitignored; a `SessionStart` hook points
  the next session to it, and the session that picks it up deletes it.

## Writing skills and examples

- One line per rule, mostly checklist; keep the always-on cost small (`claude plugin details`).
- Examples use made-up data. Never copy names, ids or content from another project.

## Working on this repo

- Branch from `main`, open a PR, and run `claude plugin validate .` before pushing.
- Merge only when the user says so: squash, pinned with `--match-head-commit`.
- A release bumps `version` in `plugin.json` and `marketplace.json` together: `plugin update` compares
  the version, so new commits under an unchanged one reach no existing install.
- Owned by the Flockyn organization (`flockyn/dialed`), MIT, copyright Flockyn. The repo stays private
  until the core skills are ready.

## Benchmark

- `evals/delivery/run.sh` delivers one card on the sandbox board per arm (`<name>=<plugin dir|none>`),
  in the `blocked` and `moved-base` cases, and grades each run from the sandbox and the transcript.
  `evals/delivery-local/run.sh` does the same on a Markdown board with no remote and no GitHub calls.
- Run the dialed arm, both cases, three runs each, before pushing a change to skills, hooks, adapters or
  scripts: it must keep full marks, and its cost is reported with the pull request. About $1 a time.
- It runs by hand only, never in CI, since it costs API credit. Results stay local (`evals/*/results/`).
- It shares the hourly GitHub quota with CI: leave a few minutes between a run and labelling a pull
  request `e2e` or `smoke`, or GitHub's burst limit fails those jobs.
- Each arm loads only its own plugin (`--setting-sources project`), in a clone outside this repository,
  so no arm reads dialed's instructions.

## CI

- One workflow; jobs that do not apply are skipped with `if:`, never held by a workflow `paths:` filter
  or an approval, so the PR still goes green.
- `validate` on every PR. `smoke` on Ubuntu when a PR touches `trackers/`, `tools/`, `skills/init/`,
  `hooks/`, `scripts/` or `.github/`, and on Ubuntu, Windows and macOS by hand or on a PR labelled
  `smoke`. `e2e` only by hand or on a PR labelled `e2e`, since it costs API credit. Remove a label once
  its run passes. Both run their checks from `scripts/`.
- `e2e` runs the Claude Code CLI directly and authenticates by workload identity federation: the job
  writes GitHub's identity token to `ANTHROPIC_IDENTITY_TOKEN_FILE`, refreshes it every 4 minutes, and the
  CLI exchanges it. Not `anthropics/claude-code-action`: promotional credit does not cover the action.
  GitHub's OIDC subject includes ids: `repo:flockyn@147940323/dialed@1423793316:environment:e2e`.
- `SANDBOX_TOKEN` is a fine-grained token with Issues and organization Projects access to the sandbox only.
- GitHub lists lag behind edits; scripts confirm a change by reading the single issue or board item.
- The CI token and local `gh` share one hourly API quota: watch runs with slow REST polling, not
  `gh pr checks --watch`.
