---
name: merge
description: Merge a pull request once the user says so: trial on the latest base, merge pinned. Any merge, any words.
---

# Merge

Only when the user says so, for the pull request they name; a finished review is not permission. A hook
blocks `gh pr merge` without `--match-head-commit`; never work around it with the API or a push.

1. **Merge with the script,** from the repository, chaining the card's move to `done` when the adapter
   needs one:

```sh
bash "${CLAUDE_SKILL_DIR}/scripts/merge.sh" <n> --checks "<checks>" [--checked <sha>] [--delete-branch] && <move to done>
```

   - `--checks`: the settings' `checks`, with dependencies installed first as the project does.
   - `--checked <sha>`: only when the full checks passed on that exact head in this session; with a base
     that has not moved it skips the trial, since the squash is that same tree.
   - `--delete-branch`: when `deleteBranch` in the settings is `true`. Unset: leave it off if GitHub
     already deletes head branches (`gh api repos/{owner}/{repo} --jq .delete_branch_on_merge`); else ask
     once, before merging, unless the user's words already say, and save the answer as `deleteBranch` in
     `.claude/dialed.json` for the user to commit.
   - It stops on a draft, a conflict, requested changes or a failing check, runs the checks on the squash
     onto the latest base, and merges pinned to the head.
2. **On a stop,** report its reason and output; nothing was merged. A failed trial or a conflict: update
   the branch (`sync`), fix it through `tdd`, `verify`, push, and run it again. New commits: run it again.
3. **Confirm:** it prints `merged:` and the merge commit, then a `branch:` line per deletion. The card is
   in `done` unless the merge closed it and its adapter has nothing left to do; remove the card's worktree
   if dialed made one. Give the merge commit.
