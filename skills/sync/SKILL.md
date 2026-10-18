---
name: sync
description: Keep a card's branch and the tracker in step with reality - bring the branch up to date with its base (rebase or merge, conflicts resolved, verified, pushed safely), and move cards whose pull requests were opened, merged or closed. Use when the base moved, merge stopped on a conflict, a PR is behind, or the board looks stale.
---

# Sync

## A. Update the branch from its base

When the base moved, `merge` stopped on a conflict, or the pull request shows it is behind. Work in the
card's worktree (in a workspace, in each repository the card touched).

### 1. Check and fetch

- `git status --porcelain` must be empty. Otherwise stop and ask the user to commit first; never stash.
- Find the base as `worktree` finds it, then fetch it and the branch, and keep the branch's remote sha:

```sh
git fetch origin <base>
git fetch origin <branch>
git rev-parse origin/<branch>
```

  A branch not pushed yet has no remote sha; skip that fetch.

### 2. Choose rebase or merge

- Follow the project's conventions first (`CONTRIBUTING.md`, `CLAUDE.md`, how recent PRs were updated).
- Otherwise look for other people's work on the branch:

```sh
git log --oneline HEAD..origin/<branch>
git log --format='%h %ae %s' origin/<base>..origin/<branch>
```

- **Rebase** when the first is empty and every author in the second is the user (`git config user.email`):
  only this card's commits, so rewriting them hurts no one.
- **Merge** when someone else pushed: take their commits with `git merge --ff-only origin/<branch>`, then
  merge the base, so their history stays as it is.
- Tell the user which and why.

```sh
git rebase origin/<base>
git merge origin/<base>
```

### 3. Resolve conflicts

- When a dedicated conflict-resolution skill is installed, prefer it for this step.
- For each conflict, read the base's change (`git log -p origin/<base> -- <file>`) and the card's intent,
  and write the result that keeps both. Never take one side wholesale to make it go away.
- When it needs a product decision, stop: `git rebase --abort` or `git merge --abort`, and ask.
- `git add <file>`, then `git rebase --continue` or `git commit --no-edit`.
- After the last conflict, use the `verify` skill. If it fails, fix it before pushing.

### 4. Push

- **After a rebase**, pin the lease to the sha from step 1, so a push made since then is refused:

```sh
git push --force-with-lease=<branch>:<sha> origin <branch>
```

- **After a merge**, a plain `git push origin <branch>`.
- Never `--force` without the lease. A refused push means someone pushed meanwhile: start again at step 1.
- A branch not pushed yet: `git push -u origin <branch>`.

### 5. Report

Which way and why, the commits now on top of `<base>@<short sha>` (`git log --oneline origin/<base>..HEAD`),
conflicts and how each was resolved, and the `verify` result.

**`host: none`:** use the local `<base>` and skip the fetches and the push.

## B. Update the tracker from the code host

When the user asks, or before `pick` when cards look stale.

1. Read settings and the adapter as `pick` does; use only the adapter's operations.
2. List the cards in `doing` and `review`, filtered by the owner label when one is set.
3. Find each card's branch, `<type>/<card id>-<slug>`, and its pull request:

```sh
git fetch --prune origin
git branch -a --list '*/<card id>-*'
gh pr list --head <branch> --state all --json number,state,url
```

   On GitHub trackers, when the branch is gone, the issue's linked pull requests:
   `gh issue view <n> -R <owner/repo> --json closedByPullRequestsReferences`.
4. Compare:
   - PR `MERGED`, card not `done`: move to `done`.
   - Card in `doing`, PR `OPEN`: move to `review`.
   - Card in `review`, PR `CLOSED` unmerged: ask the user, back to `ready` or `doing`?
   - Card in `doing` with no branch and no PR: only report it.
5. List the planned moves and wait for the user's OK, unless they asked to just do it.
6. Move each card, then confirm by reading the card itself, since lists lag behind.
7. Report the moves made and the cards left as they were.

**`host: none`:** there are no PRs. A card is merged when its branch is in `git branch --merged <base>`,
or, since `merge` squashes, when merging it would change nothing (git 2.38 or later):

```sh
git merge-tree --write-tree <base> <branch>
git rev-parse '<base>^{tree}'
```

When the first line of `merge-tree` equals the base's tree, the branch's work is on the base. A branch with
commits that is not merged counts as an open PR.
