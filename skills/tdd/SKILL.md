---
name: tdd
description: Build a card test-first: a failing test per point, the least code to pass, refactor green. Use when writing code with behaviour to test.
---

# TDD

One small loop per point of the card. When a dedicated TDD skill is installed, prefer it, and still end
with step 4.

## 1. Find how the project tests

- The framework and layout from the existing tests: where they live, how they are named, the helpers
  they share. Write new tests the same way.
- How to run one test (from the project docs, `Makefile` or `package.json` scripts), and the full
  `checks` in `.claude/dialed.json` (a string, or per repository in a workspace).
- No tests and no framework yet: ask before adding one. Never add a framework or test library unasked.

## 2. The loop, one point at a time

1. **Red:** write one test for the next point of the card, named for the behaviour, not the function.
2. Run it and see it fail **for the right reason**: the assertion, not a typo, import or setup error.
   Show the output unfiltered (`2>&1 | tail -30`), never through grep: the failure is the evidence.
   A test that passes at once proves nothing: fix the test or say the behaviour already exists.
3. **Green:** write the least code that makes it pass. No extra cases, options or layers yet.
4. Run it again and see it pass, with the tests near it.
5. **Refactor:** tidy names and duplication in code and test, running the tests after each change.
6. Commit when green if the project commits in small steps, then the next point.

- A clear fix fits one command, the fix only after the red run:
  `<add test>; <checks> 2>&1 | tail -30; <apply fix> && <checks> 2>&1 | tail -30`.
- Test behaviour through the public surface, not private details or mocks of your own code.
- Mock only what is slow or outside the project (network, clock, payment provider).
- Never weaken, skip or delete a test to make it pass; a wrong test is fixed and said so.

## 3. When TDD does not fit

- Pure config, docs, copy, styling, generated code or a dependency bump: no test first. Make the change,
  then prove it another way (the build, a lint, the generator re-run, a look at the result).
- Exploring an unknown API: a throwaway spike is fine; delete it, then build test-first.
- Say which case it is instead of writing a test that checks nothing.

## 4. Finish

- Run the full `checks` for real, not just the new tests. On failure, fix it or use `debug`.
- Report real output: each point with its test, and the checks command with pass or fail.

```markdown
**TDD · #42 Export invoices as CSV**
- one row per invoice: `TestOneRowPerInvoice` red (want 3 rows, got 0), then green
- totals use two decimals: `TestTotalsTwoDecimals` red (want 12.50, got 12.5), then green
- **Checks:** `make check` passed
```

Then hand to `verify`; TDD alone does not make the card done.
