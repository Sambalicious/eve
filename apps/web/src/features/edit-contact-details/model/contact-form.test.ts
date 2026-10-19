import { describe, expect, it } from "vitest"

import { validateContact } from "./contact-form"

describe("validateContact (contract candidateContactSchema)", () => {
  it("trims the name and drops blank lines", () => {
    expect(validateContact("  Ada Okafor ", "Lagos, Nigeria\n\n  ada@example.com  \n")).toEqual({
      value: { fullName: "Ada Okafor", lines: ["Lagos, Nigeria", "ada@example.com"] },
      errors: {},
    })
  })

  it("requires a name", () => {
    expect(validateContact("   ", "").errors).toEqual({ fullName: "Enter your name." })
  })

  it("allows 120 characters and refuses 121, for the name and for a line", () => {
    expect(validateContact("a".repeat(120), "b".repeat(120)).value).not.toBeNull()
    expect(validateContact("a".repeat(121), "").errors.fullName).toBe("Keep your name under 120 characters.")
    expect(validateContact("Ada", "b".repeat(121)).errors.lines).toBe("Keep each line under 120 characters.")
  })

  it("allows 4 lines and refuses 5", () => {
    expect(validateContact("Ada", "1\n2\n3\n4").value?.lines).toHaveLength(4)
    expect(validateContact("Ada", "1\n2\n3\n4\n5").errors.lines).toBe("Use at most 4 lines.")
  })
})
