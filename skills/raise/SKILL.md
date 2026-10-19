---
name: raise
description: Open a verified card's pull request, linked to the card, and move it to review. Use for a PR.
---

# Raise

In the card's worktree; raising is not merging, so stop once the pull request is open.

1. **Verify first** with `verify`; if it fails, stop and say what failed. Its result goes in the body.
2. **Commit** what belongs to the card (ask about anything else) so `git status --porcelain` is empty,
   in the project's message style (`CLAUDE.md`, `CONTRIBUTING.md`, `git log`). `local` tracker: the move
   to `review` is committed on this branch.
3. **Push and open,** in one command: `git push -u origin <branch>` (never force-push a shared branch
   unasked; a rejection stops it), then `body=$(mktemp); <write it>; gh pr create --base <base> --head
   <branch> --title "<title>" --body-file "$body"; rm "$body"`, keeping the URL.
   - An open pull request for the branch (`gh pr list --head <branch>`) is reused, not doubled.
   - **Title** in the project's style (conventional commits when the log uses them), else the card's.
   - **Body:** the project's template (`.github/pull_request_template.md`, at the root or in `docs/`, any
     case; several in `.github/PULL_REQUEST_TEMPLATE/`: ask), else **What**, **Why**, **How it was
     tested** with the real result. Link the card: `Closes #42` (`Closes octo/api#42` across
     repositories) on GitHub trackers, which acts only on the default branch; else its URL, or for
     `local` its id and board path. **Draft** only when asked or knowingly unfinished.
4. **Review:** move the card with the adapter (already done for `local`), confirmed. On
   `github-projects` never add the pull request as its own item.
5. **Report and stop:** the URL and the card's state; `merge` only when the user already said to merge.
