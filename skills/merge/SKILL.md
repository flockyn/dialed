---
name: merge
description: Merge a pull request once the user says so: trial on the latest base, then merge pinned to the commit that passed. Use for any merge, in any words.
---

# Merge

Only when the user says so, for the pull request they name; a finished review is not permission. A hook
blocks `gh pr merge` without `--match-head-commit`; never work around it with the API or a push.

1. **Read it,** in one command:

```sh
gh pr view <n> --json number,title,headRefName,headRefOid,baseRefName,isDraft,mergeable,reviewDecision \
  --jq '{number, title, head: .headRefName, sha: .headRefOid, base: .baseRefName, isDraft, mergeable, reviewDecision}'
gh pr checks <n> --json name,bucket --jq '.[] | select(.bucket != "pass" and .bucket != "skipping")'
git fetch -q origin pull/<n>/head <base> && git merge-base --is-ancestor origin/<base> FETCH_HEAD && echo base not moved
```

   Stop and say why on a draft, `CONFLICTING`, `CHANGES_REQUESTED`, or a check not passing or skipped.
   Keep `sha`: the commit this merge is for.
2. **Trial on the latest base,** so what lands is what was tested. Skip it, and say so, when the base has
   not moved and the full checks passed on `<sha>` in this session: the squash is that same tree.

```sh
trial=$(mktemp -d)/trial
git worktree add --detach "$trial" origin/<base> && git -C "$trial" merge --squash <sha> \
  && (cd "$trial" && <checks> 2>&1 | tail -30); git worktree remove --force "$trial"
```

   A conflict means the branch needs updating: stop. Install dependencies first as the project does, and
   run every `checks` command (this repository's in a workspace). Any failure stops the merge: say what
   failed, with the real output.
3. **Merge, pinned:** read `headRefOid` again; if it changed, new commits arrived: start over. Pass the
   sha itself, not a variable, so the guard and the user see what is pinned. Chain the card's move to
   `done` when the adapter needs one. Delete the branch only when the project's conventions say so.

```sh
gh pr merge <n> --squash --match-head-commit <sha> --subject "<title> (#<n>)" \
  && gh pr view <n> --json state,mergeCommit --jq '{state, sha: .mergeCommit.oid}'
```

4. **Confirm:** the state is `MERGED`; the card is in `done` unless the merge closed it and its adapter
   has nothing left to do; the card's worktree is removed if dialed made one. Give the merge commit.

**No code host** (`host: none`):
- Base not moved (`git merge-base --is-ancestor <base> <branch>`) and the full checks passed on the
  branch's last commit this session: `git switch <base> && git merge --squash <branch>`, then one commit
  with the branch's summary and the card id.
- Otherwise trial it: `git worktree add --detach "$trial" <base>`, `git -C "$trial" merge --squash
  <branch>`, and the checks there. When they pass, commit in the trial, `git merge --ff-only <that
  commit>` on the base branch, and remove the worktree.
- With the `local` tracker, the card moves to `done` in that same commit.
