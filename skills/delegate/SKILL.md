---
name: delegate
description: Hand independent cards to subagents in worktrees, then review their work. Only when the user asks.
---

# Delegate

Subagents only when the user asks. The lead session keeps the tracker, the pushes and the pull requests;
subagents only write code and commit. When a dedicated parallel-agents skill is installed, prefer it for
the dispatch, and still keep the rules in step 4.

## 1. Choose the cards

- The cards the user named, or the top ones `pick` would offer. Never more agents than the user allows;
  when they gave no number, ask.
- Each card must stand alone: no blocker between the chosen cards, and no file both would change (read
  their points and the code, or their plans). Cards that overlap go one after the other; say which.
- Show the cards and the split, and wait for the user's OK.

## 2. Prepare each card

1. Move it to `doing` with the adapter and confirm by reading it.
2. Make its worktree with `worktree`, so the branch, path and port block follow the project.
3. Agree its steps with `plan` when the card needs more than its points.

## 3. Dispatch

Start the agents together, one per card, each told:

- The worktree's absolute path and branch, and to work only there.
- The card's id, title, goal and points, and the plan when there is one.
- The `checks` to run and the project's conventions docs to read first.
- To build test-first (`tdd`), run the full checks, and commit on the branch with the project's message
  style.
- Not to push, open a pull request, move or comment on the card, or edit files outside the card.
- To report: the commit sha, files changed, the real check output, and anything left unsure.

## 4. Take each result

- An agent stopped at the handoff point is unfinished: read its diff so far, then start a fresh agent in
  the same worktree with the step 3 brief plus its report (done, sha, left). After two such restarts on a
  card, stop and tell the user: the card likely belongs back in `shape`.
- Read the agent's diff yourself (`git -C <path> diff origin/<base>...HEAD`); its report is not evidence.
- Run `verify` in its worktree. Anything missing or failing: fix it, or send it back to the same agent.
- Then `raise` it, one pull request per card. Merging still waits for the user's word.
- An agent that stopped short or went outside its card: say so, and never hide it in the summary.

## 5. Report

One line per card: id, branch, pull request or what blocks it, and the check result.
