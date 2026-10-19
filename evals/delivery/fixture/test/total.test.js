const test = require("node:test");
const assert = require("node:assert");
const { total } = require("../src/total");

test("sums quantity times price", () => {
  assert.strictEqual(total([{ qty: 2, cents: 450 }, { qty: 1, cents: 100 }]), 1000);
});

test("an empty invoice is zero", () => {
  assert.strictEqual(total([]), 0);
});
