const test = require("node:test");
const assert = require("node:assert");
const { execFileSync } = require("node:child_process");

test("tally prints the total of its lines", () => {
  assert.strictEqual(execFileSync("node", ["bin/tally.js", "2x450", "1x100"]).toString(), "10\n");
});
