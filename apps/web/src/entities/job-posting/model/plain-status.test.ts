import { describe, expect, it } from "vitest"

import type { PostingStatus } from "./job-posting"
import { postingWord, postingWordCopy, waitingReasonLine } from "./plain-status"

const word = (status: PostingStatus, hiddenReason: Parameters<typeof postingWord>[0]["hiddenReason"] = null) => postingWordCopy[postingWord({ status, hiddenReason })]

describe("postingWord (ST posting words, AC-4.1)", () => {
  it.each([
    ["checking", "Checking"],
    ["waiting_to_be_checked", "Checking"],
    ["ranked", "Good match"],
    ["skipped", "Not a match"],
    ["excluded", "Not a match"],
    ["evaluation_failed", "Couldn't check"],
    ["not_checked", "Couldn't check"],
  ] as const)("%s -> %s", (status, expected) => {
    expect(word(status)).toBe(expected)
  })

  it.each(["off_target", "below_seniority_floor", "undated", "older_than_60_days"] as const)("hidden by %s wins over every status", (reason) => {
    for (const status of ["checking", "ranked", "skipped", "not_checked", "evaluation_failed"] as const) {
      expect(word(status, reason)).toBe("Hidden")
    }
  })

  it("only the five posting words exist", () => {
    expect(Object.values(postingWordCopy).sort()).toEqual(["Checking", "Couldn't check", "Good match", "Hidden", "Not a match"])
  })

  it("a waiting posting shows why it waits", () => {
    expect(waitingReasonLine("waiting_to_be_checked", "cost_pause")).toMatch(/ceiling/)
    expect(waitingReasonLine("waiting_to_be_checked", "checks_not_enabled")).toMatch(/turned on for your account/)
    expect(waitingReasonLine("waiting_to_be_checked", null)).toMatch(/turn/)
    expect(waitingReasonLine("ranked", null)).toBeNull()
  })
})
