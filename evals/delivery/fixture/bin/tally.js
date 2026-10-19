#!/usr/bin/env node
// Prints an invoice total: tally <qty>x<cents> ...
const { total, formatTotal } = require("../src/total");

const lines = process.argv.slice(2).map((arg) => {
  const [qty, cents] = arg.split("x").map(Number);
  return { qty, cents };
});
console.log(formatTotal(total(lines)));
