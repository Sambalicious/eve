import { describe, expect, it } from "vitest"

import { toSafeReturnPath } from "./return-path.js"

// Gherkin: dashboard.feature "After sign-in the Candidate returns to the page they asked for"
// and "An expired session sends the Candidate to sign in again" (return-to part).
describe("toSafeReturnPath", () => {
  it.each([
    ["/applications/R-1042", "/applications/R-1042"],
    ["/applications/R-1042#resume", "/applications/R-1042#resume"],
    ["/blocked?tab=login", "/blocked?tab=login"],
    ["/dashboard", "/dashboard"],
  ])("keeps the same-origin dashboard path %s", (input, expected) => {
    expect(toSafeReturnPath(input)).toBe(expected)
  })

  it.each([
    ["missing", undefined],
    ["non-string", ["/dashboard"]],
    ["empty", ""],
    ["absolute URL", "https://evil.example/phish"],
    ["protocol-relative", "//evil.example/phish"],
    ["backslash host", "/\\evil.example"],
    ["scheme", "javascript:alert(1)"],
    ["relative without slash", "applications/R-1042"],
    ["control character", "/app\nlications"],
    ["tab trick", "/\t/evil.example"],
    ["API path", "/v1/session"],
    ["API root", "/v1"],
    ["sign-in loop", "/sign-in?next=/dashboard"],
    ["over-long", `/${"a".repeat(2048)}`],
  ])("falls back to /dashboard for %s", (_label, input) => {
    expect(toSafeReturnPath(input)).toBe("/dashboard")
  })

  it("normalises dot segments without leaving the origin", () => {
    expect(toSafeReturnPath("/a/../blocked")).toBe("/blocked")
  })

  it("rejects dot segments that resolve to an API path", () => {
    expect(toSafeReturnPath("/x/../v1/session")).toBe("/dashboard")
  })
})
