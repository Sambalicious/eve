import { describe, expect, it } from "vitest"

import { skipLine } from "./copy"
import type { JobPosting } from "./job-posting"

const row = (overrides: Partial<Pick<JobPosting, "skipReason" | "skipDetail" | "coverage">>) => ({
  skipReason: null,
  skipDetail: null,
  applicationSystem: "Greenhouse",
  coverage: null,
  ...overrides,
})

describe("skipLine (EPIC-0004 C-JC-SKIP-WEAK, C-JC-SKIP-TECH)", () => {
  it.each([
    [70, 6, 10, "Skipped: core Match 60% is below your 70%."],
    [70, 6, 9, "Skipped: core Match 66% is below your 70%."],
    [67, 2, 3, "Skipped: core Match 66% is below your 67%."],
    [70, 16, 23, "Skipped: core Match 69% is below your 70%."],
    [100, 9, 10, "Skipped: core Match 90% is below your 100%."],
    [1, 0, 5, "Skipped: core Match 0% is below your 1%."],
    [66, 21, 32, "Skipped: core Match 65% is below your 66%."],
  ])("weak_core_match at minimum %i with %i of %i reads %j (rounded down)", (thresholdPercent, covered, total, line) => {
    expect(skipLine(row({ skipReason: "weak_core_match", coverage: { covered, total, thresholdPercent } }))).toBe(line)
  })

  it("falls back to C-SKIP-4 when a weak_core_match row has no Match numbers", () => {
    expect(skipLine(row({ skipReason: "weak_core_match" }))).toBe("Skipped: core Match isn't strong enough.")
  })

  it("names technology_mismatch with \"doesn't mention\"", () => {
    expect(skipLine(row({ skipReason: "technology_mismatch", coverage: { covered: 8, total: 10, thresholdPercent: 70 } }))).toBe(
      "Skipped: doesn't mention your frameworks or technologies."
    )
  })
})
