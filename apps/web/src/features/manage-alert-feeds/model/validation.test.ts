import { describe, expect, it } from "vitest"

import { checkFeedForm, checkVerification, todayWat } from "./validation"

const FEED_A = "https://www.google.com/alerts/feeds/01234567890123456789/9876543210987654321"
const NOW = new Date("2026-10-21T12:00:00Z")

describe("todayWat", () => {
  it.each([
    ["2026-10-21T12:00:00Z", "2026-10-21"],
    ["2026-10-21T22:59:59Z", "2026-10-21"],
    ["2026-10-21T23:00:00Z", "2026-10-22"],
  ])("%s is %s in WAT", (now, day) => {
    expect(todayWat(new Date(now))).toBe(day)
  })
})

describe("checkVerification (AFV)", () => {
  const basis = "Reviewed Google Alerts terms."
  it.each(["2026-02-30", "2026-13-01", "2025-02-29", "2026-00-10", "20-10-2026", ""])("date %j is refused", (date) => {
    expect(checkVerification({ date, basis }, NOW).date).toBe("Enter the verification date.")
  })
  it.each(["2026-10-21", "2020-01-01", "2024-02-29"])("date %s is accepted", (date) => {
    expect(checkVerification({ date, basis }, NOW)).toEqual({})
  })
  it("today in WAT is the limit", () => {
    expect(checkVerification({ date: "2026-10-22", basis }, NOW).date).toBe("Enter today or an earlier date.")
    expect(checkVerification({ date: "2026-10-22", basis }, new Date("2026-10-21T23:30:00Z"))).toEqual({})
    expect(checkVerification({ date: "2026-10-22", basis }, new Date("2026-10-21T22:59:59Z")).date).toBe("Enter today or an earlier date.")
  })
  it.each(["", "   ", "\t\n "])("basis %j is blank", (b) => {
    expect(checkVerification({ date: "2026-10-20", basis: b }, NOW).basis).toBe("Enter the basis for permitted use.")
  })
  it("basis length is measured after trimming", () => {
    expect(checkVerification({ date: "2026-10-20", basis: `     ${"a".repeat(500)}     ` }, NOW)).toEqual({})
    expect(checkVerification({ date: "2026-10-20", basis: "a".repeat(501) }, NOW).basis).toBe("Use 500 characters or fewer.")
  })
})

describe("checkFeedForm (AF, design-spec F4 step 3 order)", () => {
  const empty = 0
  it("accepts FEED_A with spaces around it, and short digit runs", () => {
    expect(checkFeedForm({ url: `   ${FEED_A}  `, label: "React posts" }, empty)).toEqual({})
    expect(checkFeedForm({ url: "https://www.google.com/alerts/feeds/1/2", label: "" }, empty)).toEqual({})
  })
  it.each([
    "http://www.google.com/alerts/feeds/1/2",
    "https://WWW.GOOGLE.COM/alerts/feeds/1/2",
    `${FEED_A}/`,
    `${FEED_A}?hl=en`,
    "https://www.google.com/alerts/feeds/０１２３/9876543210987654321",
    "https://www.google.com/search?q=x",
    "",
    "   ",
  ])("refuses %j with the format line", (url) => {
    expect(checkFeedForm({ url, label: "" }, empty).url).toBe(
      "This isn't a Google Alerts feed URL. Those start with https://www.google.com/alerts/feeds/"
    )
  })
  it("limit comes before format (duplicates need the stored URL, so only the server checks them); label separately", () => {
    expect(checkFeedForm({ url: "nope", label: "" }, 10).url).toBe("The limit is 10 Alert feeds. Remove one to add another.")
    expect(checkFeedForm({ url: FEED_A, label: ` ${"a".repeat(60)} ` }, empty)).toEqual({})
    expect(checkFeedForm({ url: FEED_A, label: "a".repeat(61) }, empty).label).toBe("Use 60 characters or fewer.")
  })
})
