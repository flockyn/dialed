---
name: merge
description: Merge a pull request once the user says so: trial on the latest base, then merge pinned to the commit that passed. Use for any merge, in any words.
---

# Merge

Only when the user says so, for the pull request they name; a finished review is not permission. A hook
blocks `gh pr merge` without `--match-head-commit`; never work around it with the API or a push.

1. **Merge with the script,** from the repository, chaining the card's move to `done` when the adapter
   needs one:

```sh
bash "${CLAUDE_PLUGIN_ROOT}/bin/merge.sh" <n> --checks "<checks>" [--checked <sha>] && <move to done>
```

   - `--checks`: the settings' `checks`, with dependencies installed first as the project does.
   - `--checked <sha>`: only when the full checks passed on that exact head in this session; with a base
     that has not moved it skips the trial, since the squash is that same tree.
   - It reads the pull request, stops on a draft, a conflict, requested changes or a check not passing,
     squashes onto the latest base in a throwaway worktree and runs the checks there, reads the head
     again, then runs `gh pr merge --squash --match-head-commit <sha>`.
2. **On a stop,** report its reason and output; nothing was merged. A failed trial or a conflict: update
   the branch (`sync`), fix it through `tdd`, `verify`, push, and run it again. New commits: run it again.
3. **Confirm:** it ends with `merged:` and the merge commit. The card is in `done` unless the merge closed
   it and its adapter has nothing left to do; remove the card's worktree if dialed made one; delete the
   branch only when the project's conventions say so. Give the merge commit.
