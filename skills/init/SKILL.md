---
name: init
description: Set up dialed for a project: tracker, host, checks, conventions into .claude/dialed.json.
disable-model-invocation: true
---

# Init

Writes the project settings every other dialed skill reads. Detect first, then ask only what detection
could not settle, one question at a time.

## 1. Find the root

- **Single repo:** the current directory is a git repository. Settings go in its `.claude/`.
- **Workspace:** the current directory is not a repository but holds several side by side. Settings go in
  the workspace `.claude/`, and `workspace.repos` lists each repository's path.
- If `.claude/dialed.json` already exists, show it and ask what to change instead of starting over.

## 2. Detect, then confirm

| Setting | Where to look |
|---|---|
| Code host | `git remote get-url origin`: github.com → `github`, no remote → `none`; any other host is not supported yet, so say so |
| Tracker | Ask, offering what the host suggests (a GitHub remote suggests `github-projects` or `github-issues`) and always `local` |
| Checks | `Makefile` check/test/lint targets, `package.json` scripts, `pubspec.yaml`, `go.mod`, `Cargo.toml`, the development docs; one command per repository |
| Conventions | `CONTRIBUTING.md`, `docs/*conventions*`, `docs/*architecture*`, `docs/development.md`, `CLAUDE.md` |
| Worktrees | Ask whether issue work happens in worktrees, the directory for them, and whether each needs its own port block |

Show what you found and ask the user to confirm or correct it before going on.

## 3. Set up the tracker

Read the adapter for the chosen tracker and follow its **Setup** section:

- `github-projects`: `${CLAUDE_PLUGIN_ROOT}/trackers/github-projects.md`
- `github-issues`: `${CLAUDE_PLUGIN_ROOT}/trackers/github-issues.md`
- `local`: `${CLAUDE_PLUGIN_ROOT}/trackers/local.md`

For any other tracker, say it is not supported yet and offer `local`.

Every adapter maps the tracker's own columns to the five dialed states: `backlog`, `ready`, `doing`,
`review`, `done`. Columns that map to none of them (such as "On Hold") are left out and never touched.

## 4. Ask the team rules

- **Review cap:** how many cards may sit in `review` before no new work is picked up (default none).
- **Owner label:** whether cards are split between people or machines by a label, and which label is
  this one's. This value is personal, so it goes in `.claude/dialed.local.json`, never the shared file.
- **Delete branches after merge:** whether `merge` deletes the pull request's branch (default yes). Skip
  the question when GitHub already does (`gh api repos/{owner}/{repo} --jq .delete_branch_on_merge`).
- **Handoff threshold:** when a long session should stop at a clean point and hand off to a fresh one.
  `auto` (default) hands off at 85% of the model's context window, before Claude Code would compact it; a
  number such as `500000`
  hands off once the context reaches that many tokens; `off` never hands off.

## 5. Write the files

`.claude/dialed.json`, shared with the team:

```json
{
  "workspace": { "repos": ["api", "web"] },
  "host": "github",
  "tracker": { "type": "github-projects", "...": "fields from the adapter" },
  "reviewCap": 10,
  "deleteBranch": true,
  "checks": { "api": "make check", "web": "pnpm test" },
  "conventions": ["CONTRIBUTING.md"],
  "worktrees": { "dir": "worktrees", "portBase": 30000, "portStep": 10 },
  "handoff": 500000
}
```

Leave out `workspace` for a single repo, and make `checks` a single string there. Leave out `reviewCap`
and `worktrees` when the user does not want them, `handoff` when it is `auto`, and `deleteBranch` when
GitHub already deletes branches.

`.claude/dialed.local.json`, personal: `{ "ownerLabel": "laptop" }`. Write it only when there is an
owner label, and then, when the root is a repository, add it to the `.gitignore`.

## 6. Prove it works

Use the adapter to list the cards in `ready` (filtered by the owner label when set) and show them. If the
call fails, fix the settings with the user before finishing.

End by listing the files written and suggesting the user commit `.claude/dialed.json`.
