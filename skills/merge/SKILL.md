---
name: merge
description: Merge a pull request once the user says so: trial on the latest base, then merge pinned to the commit that passed. Use for any merge, in any words.
---

# Merge

Merge only when the user says so, for the pull request they name. Finished review is not permission.
A hook blocks `gh pr merge` without `--match-head-commit`; never work around it with the API or a push.

## 1. Read the pull request

```sh
gh pr view <n> --json number,title,headRefName,headRefOid,baseRefName,isDraft,mergeable,reviewDecision \
  --jq '{number, title, head: .headRefName, sha: .headRefOid, base: .baseRefName, isDraft, mergeable, reviewDecision}'
gh pr checks <n> --json name,bucket --jq '.[] | select(.bucket != "pass" and .bucket != "skipping")'
```

Stop and say why when it is a draft, `mergeable` is `CONFLICTING`, `reviewDecision` is `CHANGES_REQUESTED`,
or any check is not passing or skipped. Keep `sha`: it is the commit this merge is for.

## 2. Trial the squash on the latest base

Skip steps 2 and 3, and say so, when the base has not moved since the branch was checked: `git fetch
origin <base>`, then `git merge-base --is-ancestor origin/<base> <sha>` succeeds, and the full checks
passed on `<sha>` in this session. The squash is then that same tree.

```sh
git fetch origin <base> pull/<n>/head
trial=$(mktemp -d)/trial
git worktree add --detach "$trial" origin/<base>
git -C "$trial" merge --squash <sha>
```

A conflict means the branch needs updating first: remove the worktree and stop.

## 3. Run the full checks there

- Run every command in `checks` from `.claude/dialed.json` inside `$trial` (in a workspace, the one for
  this repository), installing dependencies first as the project does.
- Report the real output. Any failure stops the merge; say what failed.

Then remove the trial: `git worktree remove --force "$trial"`.

## 4. Merge, pinned

Read `headRefOid` again. If it changed, new commits arrived: start over from step 1. Pass the sha itself,
not a shell variable, so the guard and the user can see what is pinned.

```sh
gh pr merge <n> --squash --match-head-commit <sha> --subject "<title> (#<n>)" \
  && gh pr view <n> --json state,mergeCommit --jq '{state, sha: .mergeCommit.oid}'
```

Chain the card's move to `done` (step 5) onto the same command when the adapter needs one.

Delete the branch only when the project's conventions say so.

## 5. Confirm and tidy

- The `gh pr view` after the merge must say `MERGED`.
- Move the card to `done` with the tracker adapter, unless the merge already closed it and its adapter has
  nothing left to do.
- Remove the card's worktree if dialed made one, and tell the user the merge commit.

## Without a code host

When `host` is `none`, there is no pull request.

- **Base not moved** (`git merge-base --is-ancestor <base> <branch>`) and the full checks passed on the
  branch's last commit in this session: squash straight onto it, `git switch <base>`, `git merge --squash
  <branch>`, and commit once with the branch's summary and the card id.
- **Otherwise** trial it: `git worktree add --detach "$trial" <base>`, `git -C "$trial" merge --squash
  <branch>`, and run step 3. When it passes, commit the squash in the trial, run `git merge --ff-only
  <that commit>` on the base branch, and remove the worktree.
- With the `local` tracker, move the card to `done` in that same commit.
