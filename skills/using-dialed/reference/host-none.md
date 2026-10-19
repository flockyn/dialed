## No code host (`host: none`)

- No pull request and nothing to fetch: branch from, diff against and merge into the local `<base>`.
- **Merge allowed, base not moved** (`git merge-base --is-ancestor <base> <branch>`) and `verify` passed
  on the branch's last commit this session: skip `raise` and `merge`; `git switch <base> && git merge
  --squash <branch>`, then one commit with the branch's summary and the card id.
- **Base moved:** trial it, `trial=$(mktemp -d)/trial`: `git worktree add --detach "$trial" <base>`, `git -C "$trial" merge
  --squash <branch>`, the full checks there; when they pass, commit in the trial, `git merge --ff-only
  <that commit>` on the base branch, and remove the worktree.
- **Merge not allowed yet:** move the card to `review` and report the branch and its last commit for the
  user to review.
- With the `local` tracker, the card moves to `done` in the merge commit.
- After the squash lands, `git branch -D <branch>` when `deleteBranch` is `true`; unset, ask once and save
  it as `merge` does.
