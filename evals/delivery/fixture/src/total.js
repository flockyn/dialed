// Sums invoice lines. Amounts are in cents.
function total(lines) {
  return lines.reduce((sum, line) => sum + line.qty * line.cents, 0);
}

// TODO: show a currency symbol once invoices carry one.
function formatTotal(cents) {
  return String(cents / 100);
}

module.exports = { total, formatTotal };
