---
name: tdd
description: Build a card test-first: a failing test per point, the least code to pass, refactor green. Use when writing code with behaviour to test.
---

# TDD

One small loop per point of the card. Prefer a dedicated TDD skill when one is installed, still ending
with step 4.

1. **How the project tests:** the framework, layout, naming and shared helpers of the existing tests;
   write new ones the same way. How to run one test (docs, `Makefile`, `package.json`) and the full
   `checks`. No tests and no framework yet: ask; never add a framework or test library unasked.
2. **Per point:**
   - **Red:** one test named for the behaviour, not the function. Run it and see it fail for the right
     reason: the assertion, not a typo, import or setup error. A test that passes at once proves
     nothing: fix it, or say the behaviour already exists.
   - **Green:** the least code that passes, run with the tests near it. **Refactor** green, running the
     tests after each change. Commit when green if the project commits in small steps.
   - A clear fix fits one command, the fix only after the red run:
     `<add test>; <checks> 2>&1 | tail -30; <apply fix> && <checks> 2>&1 | tail -30`.
     Never grep a run: its failure is the evidence.
   - Test through the public surface; mock only what is slow or outside the project (network, clock,
     payment provider). Never weaken, skip or delete a test to pass; a wrong test is fixed and said so.
3. **No test first** for config, docs, copy, styling, generated code or a dependency bump: prove it
   another way (the build, a lint, the generator re-run, a look) and say which case it is. An unknown
   API: a throwaway spike, deleted, then test-first.
4. **Finish:** the full `checks` for real; on failure fix it or use `debug`. Report each point with its
   test and the checks result, then hand to `verify`: TDD alone does not make the card done.
   `- totals use two decimals: TestTotalsTwoDecimals red (want 12.50, got 12.5), then green`
