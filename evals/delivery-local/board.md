# Board

## Backlog

- **#2** Decide the invoice number format
  Plain counters or carrying the year, before anything prints them.

## Ready

- **#1** Print the invoice number above the total · depends: #2
  - `tally` prints `Invoice <number>` above the total
- **#3** Show totals with two decimals
  The total is printed as a plain number (`10`, `12.5`), which reads badly on an invoice.
  - `tally` prints totals with two decimals: 1000 cents is `10.00`, 1250 cents is `12.50`
  - a credit note (a negative total) keeps its minus sign: -450 cents is `-4.50`
  - tests cover both

## Doing

## Review

## Done
