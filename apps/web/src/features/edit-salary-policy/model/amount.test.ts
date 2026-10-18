import { describe, expect, it } from "vitest"

import { parseAmount } from "./amount"

describe("parseAmount", () => {
  it.each([
    ["48000", 48000],
    ["48,000", 48000],
    ["5000.50", 5000.5],
    ["100000000", 100_000_000],
  ])("accepts %s", (input, expected) => expect(parseAmount(input)).toBe(expected))

  it.each(["", "0", "-5", "12.345", "abc", "100000000.01", "1e5"])("refuses %j", (input) =>
    expect(parseAmount(input)).toBeNull()
  )
})
