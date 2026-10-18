---
name: worktree
description: Create, list or remove the git worktree a card is worked in - a branch from the latest base, its own directory and, when set, its own port block. Use when a card was just picked, when the user wants an isolated workspace for a card, or when a merged or abandoned card's worktree should go.
---

# Worktree

Settings come from `worktrees` in `.claude/dialed.json`: `dir` (relative to the settings root) and, when
ports are wanted, `portBase` and `portStep`. In a workspace, run each git command as `git -C <repo>` in
every repository the card touches, with worktree paths relative to that repository (`../<dir>/...`).

## Create

1. **Name the branch:** `<type>/<card id>-<slug>`, the type from the card's nature (`feat`, `fix`,
   `chore`, `docs`) and a slug of two to four lowercase words from its title: `feat/42-invoice-csv`. When
   the project's conventions name branches differently, follow them and say so.
2. **Find the base:** the default branch, `git symbolic-ref --short refs/remotes/origin/HEAD` without the
   `origin/`. When that is unset on GitHub, `gh repo view --json defaultBranchRef --jq .defaultBranchRef.name`.
   With `host: none`, the branch the main checkout is on.
3. **Without `worktrees` in settings,** the user works in the current checkout: stop if `git status
   --porcelain` shows changes, otherwise `git fetch origin <base>` and `git switch --no-track -c <branch>
   origin/<base>` (the local `<base>` with `host: none`). Say no worktree was made, and stop here.
4. **Workspace:** ask which repositories the card touches. Each gets a worktree on the same branch, at
   `<dir>/<card id>-<slug>/<repo>`; a single repository's goes at `<dir>/<card id>-<slug>`.
5. **Ignore the directory:** when `<dir>` is inside a repository, make sure its `.gitignore` has `/<dir>/`.
6. **Add the worktree** from the latest base (the local `<base>` with `host: none`, no fetch):

```sh
git fetch origin <base>
git worktree add --no-track -b <branch> <dir>/<card id>-<slug> origin/<base>
```

7. **Ports, only when `portBase` is set:** the slot is the lowest number from 0 that no dialed branch holds,
   checked in every repository of the workspace. Record it on the branch, the same slot in each repository:

```sh
git config --get-regexp '^branch\..*\.dialedslot$'
git config branch.<branch>.dialedslot <slot>
```

   An empty list means slot 0. The block is `portBase + slot * portStep` to that plus `portStep - 1`.
   Tell the user the range, and, when the project's docs name the variable its ports come from (such as
   `PORT` in `.env.example`), how to set it there. Write no env file yourself.
8. **Install dependencies** in the worktree the way the project's docs say, only when the checks need them.
   Run nothing else.
9. End by saying where the worktree is, its branch and port range, and that the card's work happens there.

## List

```sh
git worktree list --porcelain
git config --get-regexp '^branch\..*\.dialedslot$'
```

Show each worktree under `<dir>`: path, branch, card id (from the branch name), and port block when it has
a slot.

## Remove

After a merge, or when the user abandons the card. Run from the main checkout.

1. **Look for work that would be lost:**

```sh
git -C <path> status --porcelain
git -C <path> log --oneline HEAD --not --remotes
```

   Any output means uncommitted or unpushed work. Stop and show it unless the card was just merged (its
   squash is on the base) or the user confirms it may go.
2. **Remove the worktree and free its slot:**

```sh
git worktree remove <path>
git config --unset branch.<branch>.dialedslot
```

   Skip the unset when the branch has no slot. Use `--force` on the remove only after the user confirmed
   in step 1.
3. **Delete the local branch only if merged:** `git branch -d <branch>`. A squash merge makes `-d` refuse;
   then use `-D` only when the merge is confirmed (`gh pr view <branch> --json state --jq .state` says
   `MERGED`, or `merge` just landed it with `host: none`). Otherwise keep the branch and say so.
