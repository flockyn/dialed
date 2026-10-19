# Update the tracker from the code host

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
