import { jobCriteriaRequestSchema } from "@eve/contracts"
import { describe, expect, it } from "vitest"

// The real mapping the API runs on a refused PUT /v1/job-criteria body.
import { jobCriteriaFieldErrors as apiFieldErrors } from "../../../../api/src/job-criteria/field-errors"
import { jobCriteriaFieldErrors as fakeFieldErrors } from "./career-setup-api"

const valid = { minCoreMatchPercent: 70, frameworks: ["React"], technologies: ["TypeScript"] }
const many = (count: number) => Array.from({ length: count }, (_, i) => `Tech${i}`)

/**
 * CR-07: the MSW fake keeps its own copy of the API's field-error mapping. Both
 * run here on the same schema issues; any drift fails this test, not a web
 * test that would pass against a stale fake.
 */
describe("job criteria fieldErrors: MSW fake matches the API mapping", () => {
  it.each<[string, unknown]>([
    ["a valid body", valid],
    ["a non-object body", "text"],
    ["an array body", [valid]],
    ["null", null],
    ["an unknown key", { ...valid, baseVersion: 3 }],
    ["a missing field", { frameworks: [], technologies: [] }],
    ["Match out of range", { ...valid, minCoreMatchPercent: 0 }],
    ["Match not an integer", { ...valid, minCoreMatchPercent: 70.5 }],
    ["Match as a string", { ...valid, minCoreMatchPercent: "70" }],
    ["a list that is not an array", { ...valid, frameworks: "React" }],
    ["a 21-entry list", { ...valid, technologies: many(21) }],
    ["an empty entry", { ...valid, frameworks: ["React", "   "] }],
    ["a 41-character entry", { ...valid, technologies: ["x".repeat(41)] }],
    ["a disallowed character", { ...valid, frameworks: ["Rust!"] }],
    ["entries with no letter or digit (CR-01)", { ...valid, frameworks: [".", "-"], technologies: ["_"] }],
    ["a duplicate within a list", { ...valid, frameworks: ["React", "react"] }],
    ["a duplicate across lists", { ...valid, frameworks: ["Node.js"], technologies: ["NodeJS"] }],
    ["a non-string entry", { ...valid, technologies: [42] }],
    ["several problems on one entry and others", { minCoreMatchPercent: 101, frameworks: ["", "x".repeat(41) + "!"], technologies: many(22) }],
  ])("%s", (_name, body) => {
    const parsed = jobCriteriaRequestSchema.safeParse(body)
    const issues = parsed.success ? [] : parsed.error.issues
    expect(fakeFieldErrors(body, issues)).toEqual(apiFieldErrors(body, issues))
  })

  it("covers every problem the contract names, so the cases above are not all trivial", () => {
    const bodies = [
      { ...valid, minCoreMatchPercent: 0 },
      { ...valid, technologies: many(21) },
      { ...valid, frameworks: ["   "] },
      { ...valid, frameworks: ["x".repeat(41)] },
      { ...valid, frameworks: ["Rust!"] },
      { ...valid, frameworks: ["React", "react"] },
      { ...valid, technologies: [42] },
    ]
    const problems = new Set(
      bodies.flatMap((body) => {
        const parsed = jobCriteriaRequestSchema.safeParse(body)
        return parsed.success ? [] : apiFieldErrors(body, parsed.error.issues).map((error) => error.problem)
      })
    )
    expect([...problems].sort()).toEqual(
      ["duplicate_entry", "entry_disallowed_characters", "entry_empty", "entry_too_long", "invalid", "too_many_entries"].sort()
    )
  })
})
