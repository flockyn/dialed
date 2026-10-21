---
name: tdd
description: Build a card test-first: a failing test per point, the least code to pass. Use when writing code.
---

# TDD

One loop per point of the card. Prefer a dedicated TDD skill when installed, still ending with step 4.
When an expertise skill for the card's stack is installed (crafted's `<stack>:expert`, such as
`go:expert`), load it before the first point and write the code by it.

1. **How the project tests:** write tests like the existing ones (framework, layout, naming, helpers);
   find how to run one and the full `checks`. No tests or framework: ask; never add one unasked.
2. **Per point:** a test named for the behaviour; run it and see it fail for the right reason (the
   assertion, not a typo, import or setup error); a test passing at once proves nothing. Then the least
   code that passes, run with the tests near it; refactor green. Commit when green if the project commits
   in small steps. A clear fix fits one command, the fix only after the red run:
   `<add test>; <checks> 2>&1 | tail -30; <apply fix> && <checks> 2>&1 | tail -30`. Never grep a run.
   - Test the public surface; mock only what is slow or outside (network, clock, payments). Never weaken,
     skip or delete a test to pass; a wrong test is fixed and said so.
3. **No test first** for config, docs, copy, styling, generated code or a dependency bump: prove it
   another way (build, lint, regenerate, a look) and say so. An unknown API: a spike, deleted, then tests.
4. **Finish:** when Claude Code's `simplify` skill is available, run it on the card's diff; then the full `checks` for real (on failure fix or `debug`); report each point as
   `name: TestName red (want 12.50, got 12.5), then green`, then `verify`.
