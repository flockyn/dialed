---
name: raise
description: Push a verified card's branch, open its pull request linked to the card, move it to review. Use when the card is verified or the user asks for a PR.
---

# Raise

In the card's worktree (each repository the card touched in a workspace). Raising is not merging: stop
once the pull request is open.

1. **Verify first** with `verify`; if it does not pass, stop and say what failed. Keep its result for the
   body.
2. **Commits:** `git status --porcelain` ends empty: commit what belongs to the card, ask about anything
   else. Messages follow the project's conventions (`CLAUDE.md`, `CONTRIBUTING.md`, recent `git log`).
   With the `local` tracker, move the card to `review` now and commit that on this branch.
3. **Push** with `git push -u origin <branch>`: branches are made `--no-track`. Never force-push a branch
   someone else may have pulled unless the user says so; a rejected push: stop and say why.
4. **Pull request,** committed, pushed and opened in one command:
   - Already open (`gh pr list --head <branch> --json number,url --jq '.[]'`): report it, go to 5.
   - **Title:** the project's convention (conventional commits when the log uses them), else the card's.
   - **Body:** the project's template (`.github/pull_request_template.md`, the same name at the root or in
     `docs/`, any case; several in `.github/PULL_REQUEST_TEMPLATE/`: ask which), else **What**, **Why**
     and **How it was tested** with the real `verify` result.
   - **Link the card:** on GitHub trackers a closing keyword, `Closes #42`, or `Closes octo/api#42` from
     another repository; other trackers, the card's URL; `local`, its id and the board path.
   - **Base:** the branch `worktree` used; a closing keyword acts only on the default branch. **Draft**
     only when the user asks or the work is knowingly unfinished.
   - The body goes through a temp file, so quoting is safe on macOS, Linux and Git Bash:
     `body=$(mktemp); <write it>; gh pr create --base <base> --head <branch> --title "<title>" --body-file "$body"; rm "$body"`.
     Keep the URL it prints.
   - **Workspace:** one pull request per repository; once all are open, link the others in each body with
     `gh pr edit <n> --body-file "$body"`.
5. **Review:** move the card with the adapter (done already for `local`) and confirm by reading the card,
   since lists lag. `github-projects`: never add the pull request as its own item.
6. **Report and stop:** the URL(s) and the card's state. Go on with `merge` only when the user already
   said to merge once it is verified.

**No code host** (`host: none`): no pull request. Say so, skip 3 and 4, move the card to `review`, and
report the branch and its last commit for the user to review.
