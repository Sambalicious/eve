import { describe, expect, it } from "vitest"

import { refusalReasonFor } from "./refusal-reason.js"

// The dashboard picks C-PROFILE-4a..4d / C-PROFILE-4 from this value (design-spec.r3.md).
describe("refusalReasonFor", () => {
  it.each([
    ["too_many_pages", "pages"],
    ["too_long", "characters"],
    ["too_much_text", "characters"],
    ["output_limit", "characters"],
    ["too_many_entries", "docx_limits"],
    ["too_large_uncompressed", "docx_limits"],
    ["compression_ratio", "docx_limits"],
    ["timeout", "parse_limits"],
    ["memory_limit", "parse_limits"],
    ["heap_limit", "parse_limits"],
    ["startup_timeout", "parse_limits"],
    ["too_short", "no_text"],
    ["not_a_docx", "no_text"],
    ["InvalidPDFException", "no_text"],
    ["child_failed", "no_text"],
  ] as const)("%s -> %s", (internal, reason) => {
    expect(refusalReasonFor(internal)).toBe(reason)
  })
})
