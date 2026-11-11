import test from "node:test"
import assert from "node:assert/strict"
import { compare, failedTests, parseKnownFailures } from "./known-failures.mjs"

const DOC = `# Known failures

## Known failures

| test | reason | owner |
|---|---|---|
| lead forces RLS | migration 0038 | someone |
| simplify-eve seeds | same | someone |

## Elsewhere
`

test("the doc table is read, and only under its own heading", () => {
  assert.deepEqual(
    parseKnownFailures(DOC).map((entry) => entry.name),
    ["lead forces RLS", "simplify-eve seeds"]
  )
})

test("failures come from the vitest json shape", () => {
  const report = {
    testResults: [
      {
        assertionResults: [
          { fullName: "a", status: "failed" },
          { fullName: "b", status: "passed" },
        ],
      },
    ],
  }
  assert.deepEqual(failedTests(report), ["a"])
})

test("a new red and a stale row are both reported", () => {
  const { unexpected, stale, expected } = compare(
    ["lead forces RLS", "brand new failure"],
    parseKnownFailures(DOC)
  )
  assert.deepEqual(unexpected, ["brand new failure"])
  assert.deepEqual(stale, ["simplify-eve seeds"])
  assert.deepEqual(expected, ["lead forces RLS"])
})
