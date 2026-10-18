---
name: raise
description: Open the pull request for a card whose work is done and verified - push its branch, open the PR linked to the card, and move the card to review. Use when the card's work is finished or the user asks to open a PR or MR.
---

# Raise

Run every command in the card's worktree (in a workspace, in each repository the card touched). Raising
is not merging: stop once the pull request is open.

## 1. Verify first

Use the `verify` skill. If it does not pass, stop and say what failed. Keep its real result for the body.

## 2. Check the commits

- `git status --porcelain` must be empty: commit what belongs to the card, and ask about anything else.
- Commit messages follow the project's conventions (`CLAUDE.md`, `CONTRIBUTING.md`, recent `git log`).
- With the `local` tracker, move the card to `review` now and commit the board change on this branch.

## 3. Push

`worktree` creates branches with `--no-track`, so set the upstream on the first push:

```sh
git push -u origin <branch>
```

Never force-push a branch someone else may have pulled unless the user says so. If the push is rejected,
stop and say why.

## 4. Open the pull request

- **Already open?** `gh pr list --head <branch> --json number,url --jq '.[]'`. If one is listed, report
  it and go to step 5 instead of opening another.
- **Title:** the project's convention (conventional commits when the log uses them), else the card title.
- **Body:** the project's template when there is one (`.github/pull_request_template.md`, the same name at
  the root or in `docs/`, any case; with several in `.github/PULL_REQUEST_TEMPLATE/`, ask which).
  Otherwise **What**, **Why** and **How it was tested**, the last with the real `verify` result.
- **Link the card:** for `github-issues` and `github-projects`, a closing keyword so the merge closes it:
  `Closes #42`, or `Closes octo/api#42` when the issue lives in another repository. For other trackers,
  the card's URL; for `local`, its id and the board path.
- **Base:** the branch `worktree` used. A closing keyword only acts when that is the default branch.
- **Draft** only when the user asks or the work is knowingly unfinished.

Write the body to a temp file, so quoting is safe on macOS, Linux and Git Bash:

```sh
body=$(mktemp)
# write the body into "$body"
gh pr create --base <base> --head <branch> --title "<title>" --body-file "$body"
rm "$body"
```

`gh pr create` prints the PR URL; keep it.

**Workspace:** one pull request per repository the card touched. Once all are open, add a line to each
body linking the others, with `gh pr edit <n> --body-file "$body"`.

## 5. Move the card to review

- Move it with the tracker adapter (already done for `local`), then confirm by reading the card
  itself, since lists lag behind.
- `github-projects`: the PR shows on the board through the linked issue. Never add the PR as its own item.

## 6. Report and stop

Give the PR URL(s) and the card's new state. Merging waits for the user: when they already said to
merge once it is verified, go on with `merge`; otherwise stop here.

## Without a code host

When `host` is `none`, there is no pull request: say so, skip steps 3 and 4, move the card to `review`,
and report the branch and its last commit for the user to review.
