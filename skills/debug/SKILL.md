---
name: debug
description: Find and fix the root cause of a failure systematically - reproduce it, narrow it down, test one hypothesis at a time, fix the cause and add a regression test. Use when a test, check, build or command fails, or the code behaves differently from what is expected.
---

# Debug

Evidence before edits. When a dedicated debugging skill is installed, prefer it, and still keep the
rules in step 4.

## 1. Reproduce

- Run the failing command yourself and keep the exact command and output.
- Read the whole error: the first error, the stack trace down to the project's own code, the line.
- Cannot reproduce: say so, and gather what differs (inputs, environment, versions, order of tests)
  before changing anything.
- Flaky: run it several times and note how often it fails; that is part of the evidence.

## 2. Narrow down

- **What changed:** `git log --oneline -10`, `git diff`, and `git diff origin/<base>...HEAD` for the
  card's work.
- **It used to work:** `git bisect start <bad> <good>`, then `git bisect run <command>` when the check is
  scriptable; `git bisect reset` when done.
- **Smallest failing case:** cut the input, the test or the steps until one more cut makes it pass.
- Look at the real values (a debugger, a log line, a failing assertion), not what the code seems to do.

## 3. One hypothesis at a time

1. State it: "the loop stops one row early, so the last invoice is dropped".
2. Test it with one change or one observation that would prove it wrong.
3. Wrong: undo that change, note what it ruled out, and form the next one.
4. Right: unless a failing test already shows it, write the regression test first with `tdd`, and see
   it fail for this reason.
5. Fix the root cause, not the symptom: no catch-all, sleep, retry or special case that hides it.
6. Run the regression test, then the full `checks` from `.claude/dialed.json`, and report real output.

## 4. Rules

- No guess-and-patch loops. **After two failed fixes, stop** and report what is known: the
  reproduction, what was ruled out, the open hypotheses, and what would settle them.
- Never weaken, skip or delete a test, or loosen a check, to make it pass. A wrong test is fixed and
  said so.
- Remove every debug line and temporary change before committing.
- A cause outside the card (another module, a dependency, the environment): report it, don't fix it
  unasked.

## 5. Report

```markdown
**Debug · CSV export drops the last invoice**
- **Repro:** `./bin/export --month 2026-03`: 3 invoices in, 2 rows out
- **Cause:** `invoices/csv.go:18` loops to `len(rows)-1`, a change from `b4c5d6e`
- **Fix:** loop over every row; regression test `TestLastInvoiceIncluded` red, then green
- **Checks:** `make check` passed
```
