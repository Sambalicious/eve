import { describe, expect, it } from "vitest"

import { registrationFieldErrors, verificationFieldErrors } from "./field-errors.js"

/**
 * v1.15.1: CR-E5-01 (every field error together, future date included),
 * CR-E5-04 (code points after trimming) and SEC-E5-06 (`invalid_characters`).
 * Per field the first that applies: missing, then invalid_characters, then too_long.
 */
const TODAY = "2026-10-21"
const FEED_A = "https://www.google.com/alerts/feeds/01234567890123456789/9876543210987654321"
const err = (field: string, problem: string) => ({ field, position: null, problem })

describe("verificationFieldErrors", () => {
  it.each([
    [{ verifiedOn: "2026-10-22", verificationBasis: "   " }, [err("verifiedOn", "future_date"), err("verificationBasis", "missing")]],
    [{ verifiedOn: "2026-02-30", verificationBasis: "b".repeat(501) }, [err("verifiedOn", "invalid"), err("verificationBasis", "too_long")]],
    [{ verifiedOn: "2099-01-01", verificationBasis: "basis\u0000x" }, [err("verifiedOn", "future_date"), err("verificationBasis", "invalid_characters")]],
    [{}, [err("verifiedOn", "missing"), err("verificationBasis", "missing")]],
    [{ verifiedOn: TODAY, verificationBasis: "ok" }, []],
    [{ verifiedOn: "2026-10-22", verificationBasis: "ok" }, [err("verifiedOn", "future_date")]],
  ])("%j -> %j", (body, expected) => {
    expect(verificationFieldErrors(body, TODAY)).toEqual(expected)
  })

  it.each([
    ["basis\u0000x", "invalid_characters"],
    ["\u0000", "invalid_characters"],
    ["Reviewed\u001b[31m terms", "invalid_characters"],
    ["Reviewed\u007f terms", "invalid_characters"],
    ["Reviewed\u000b terms", "invalid_characters"],
    ["   ", "missing"],
    [`${"a".repeat(500)}\u0000`, "invalid_characters"],
    [`${"a".repeat(501)}\u0000`, "invalid_characters"],
    ["😀".repeat(501), "too_long"],
    [`${"a".repeat(499)}🇳🇬`, "too_long"],
    [`${"a".repeat(498)}\r\nb`, "too_long"],
  ])("basis %#: %s", (verificationBasis, problem) => {
    expect(verificationFieldErrors({ verifiedOn: "2026-10-20", verificationBasis }, TODAY)).toEqual([err("verificationBasis", problem)])
  })

  it.each(["😀".repeat(500), `     ${"😀".repeat(500)}     `, `${"a".repeat(499)}😀`, "Reviewed\r\nGoogle\tAlerts terms.\n"])("basis %#: no error", (verificationBasis) => {
    expect(verificationFieldErrors({ verifiedOn: "2026-10-20", verificationBasis }, TODAY)).toEqual([])
  })
})

describe("registrationFieldErrors", () => {
  it.each([
    ["lab\u0000el", "invalid_characters"],
    ["React\tposts", "invalid_characters"],
    ["React\nposts", "invalid_characters"],
    ["React\rposts", "invalid_characters"],
    ["React\u001b[2Jposts", "invalid_characters"],
    ["React\u007fposts", "invalid_characters"],
    [`${"l".repeat(61)}\u0000`, "invalid_characters"],
    ["😀".repeat(61), "too_long"],
    [`${"a".repeat(59)}🇳🇬`, "too_long"],
  ])("label %j: %s", (label, problem) => {
    expect(registrationFieldErrors({ url: FEED_A, label })).toEqual([err("label", problem)])
  })

  it.each(["😀".repeat(60), `    ${"😀".repeat(60)}    `, `${"a".repeat(59)}😀`, "React\u0085posts", "React\u00a0posts", "Réact 🚀 posts"])("label %j: no error", (label) => {
    expect(registrationFieldErrors({ url: FEED_A, label })).toEqual([])
  })

  it("reports the URL and label errors together (CR-E5-01)", () => {
    expect(registrationFieldErrors({ url: "https://www.google.com/search?q=react", label: "lab\u0000el" })).toEqual([err("url", "invalid_format"), err("label", "invalid_characters")])
    expect(registrationFieldErrors({ url: "nope", label: "😀".repeat(40) })).toEqual([err("url", "invalid_format")])
  })
})
