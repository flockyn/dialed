## Workspace (`workspace.repos` set)

- Each path in `workspace.repos` is a git repository of its own: run git as `git -C <repo>`, and every
  step (`verify`, `raise`, `sync`, `merge`) in each repository the card touched.
- `checks` is keyed by repository path: `{ "api": "make check" }` runs `make check` in `api`'s worktree.
  A repository without an entry: say so and suggest `/dialed:init`.
- `worktree` asks which repositories the card touches and gives each a worktree on the same branch, at
  `<dir>/<card id>-<slug>/<repo>`, with paths relative to that repository (`../<dir>/...`), and the same
  port slot in each repository.
- `raise` opens one pull request per repository; once all are open, it adds a line to each body linking
  the others, with `gh pr edit <n> --body-file "$body"`. `merge` runs that repository's checks.
