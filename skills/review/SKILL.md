---
name: review
description: Review a pull request against its card and conventions, findings by severity. Use when asked.
---

# Review

Review so `merge` gets work worth merging. Reviewing is not merging, and a clean review is not permission
to merge. When a code-review skill is installed (Claude Code's `code-review`), run it on the pull request
for step 3, without `--comment` or `--fix`, then report and post as in steps 4 and 5. When a reviewer
agent for the diff's stack is installed (crafted's `<stack>:reviewer`, such as `go:reviewer`, and
`security:auditor` when the diff touches auth, payments or secrets), start it on the diff for step 3 too,
and fold its findings into step 4's report.

## 1. Find the pull request

- **Named by the user:** a number or URL.
- **From a card in `review`:** its linked PR. `raise` writes the card in the body (`Closes #42`, the card's
  URL, or its local id), and the branch carries the card id (`feat/42-invoice-csv`):

```sh
gh pr list --search "42 in:body" --json number,title,headRefName,url
```

  Keep the one whose body links the card or whose branch has its id. None or several: say so and ask.
- **Otherwise:** the current branch's PR, `gh pr view --json number --jq .number`.

## 2. Gather, cheaply

```sh
gh pr view <n> --json number,title,body,author,baseRefName,headRefOid,isDraft \
  --jq '{number, title, body, author: .author.login, base: .baseRefName, sha: .headRefOid, isDraft}'
gh pr diff <n>
gh pr checks <n> --json name,bucket --jq '.[] | select(.bucket != "pass" and .bucket != "skipping")'
```

- **The card:** from the body or branch, read with the adapter for `tracker.type` at
  `${CLAUDE_PLUGIN_ROOT}/trackers/<type>.md` ("Read a card"). No card: say so and review against the body.
- **Conventions:** `CLAUDE.md`, `CONTRIBUTING.md` and each doc in `conventions` in `.claude/dialed.json`.
- On a large diff, `gh pr diff <n> --name-only` first, then read file by file.

## 3. Review along

- **Scope:** it does what the card asks, every acceptance point, and nothing else.
- **Impact:** past the card. For each function, export, flag, config key, schema, route or output the
  diff changes, find its callers and consumers (`git grep`) and check they still hold. A breaking change,
  migration or new default the card does not mention is blocking.
- **Correctness:** logic, edge cases (empty, missing, large, concurrent), error paths.
- **Tests:** they would fail without the change, and cover the card's points.
- **Conventions:** the project's own, as written in its docs.
- **Security:** secrets, injection, unsafe or unchecked input, permissions.
- **Leftovers:** debug output, commented-out code, stray `TODO`s added by this work.
- **Checks:** a failing or pending check is blocking.

Read the surrounding code when the diff alone cannot settle a point; do not guess.

## 4. Report

Each finding has file:line and what is wrong, then its **Cause** and its **Solution**, most severe first,
marked **blocking** or **suggestion**. No praise padding, no style nits the project's linters already
cover. Be extremely concise: sacrifice grammar for concision.

```markdown
**Review · #57 feat: export invoices as CSV** at `a1b2c3d` for card #42
1. **Blocking** `invoices/csv.go:48`: 12.50 prints as 12.5; card asks two decimals.
   - **Cause:** totals formatted with `%v`, drops trailing zeros.
   - **Solution:** `%.2f`, add a case to `TestTotals`.
2. **Suggestion** `invoices/csv.go:12`: header row rebuilt per invoice.
   - **Cause:** built inside the loop.
   - **Solution:** build once before it.
- **Checks:** all passing
- **Result:** one blocking finding
```

Say plainly when there is nothing blocking.

## 5. Post the findings

On GitHub, the report goes on the pull request as well as in the conversation, from a temp file:

```sh
body=$(mktemp)
# write the report into "$body"
gh pr review <n> --request-changes --body-file "$body"
rm "$body"
```

- **Blocking:** `--request-changes`. **Only suggestions:** `--comment`. **No findings:** `--approve` with
  the body `LGTM`.
- Your own PR (`author` equals `gh api user --jq .login`): always `--comment`; GitHub refuses the others.
- Never merge. Merging is the `merge` skill and waits for the user.

## Reviewing this session's own work

Be as strict as with anyone else's. List the fixes to make; make them only when the user says so.

## Without a code host

When `host` is `none`, review the branch's diff against its local base (`git diff <base>...<branch>`) the
same way, and report in the conversation only: there is no pull request to post on.
