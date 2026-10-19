import { describe, expect, it } from "vitest"

import { type FxTable, FX_RATES } from "../fx-rates.js"
import { evaluatePay, parsePayText } from "./pay.js"

const RATES: FxTable = { source: "test", date: "2026-10-20", usdPerUnit: { USD: 1, EUR: 1.25, GBP: 1.3 } }

function payFrom(text: string, rates: FxTable = RATES) {
  return evaluatePay({ structured: null, quote: text, postingText: text }, rates)
}

describe("pay floor USD 2,000 per month gross (AC 4.5)", () => {
  it.each([
    ["USD 1,500–2,000 per month gross", "met"],
    ["USD 1,500–1,999 per month gross", "violated"],
    ["USD 18,000–24,000 per year", "met"],
    ["USD 18,000–23,999 per year", "violated"],
    ["USD 2,500–4,000 per month gross", "met"],
  ])("%s is %s", (range, result) => {
    expect(payFrom(range).result).toBe(result)
  })

  it.each([
    ["USD 10.00–11.54 per hour", "2000.27", "met"],
    ["USD 10.00–11.53 per hour", "1998.53", "violated"],
    ["USD 30–40 per hour", "6933.33", "met"],
  ])("hourly %s normalises to %s a month at 40 h/week", (range, monthly, result) => {
    const pay = payFrom(range)
    expect(pay.normalizedMonthlyMaxUsd).toBe(monthly)
    expect(pay.result).toBe(result)
  })

  it.each([
    ["EUR 15,000–19,200 per year", "2000.00", "met"],
    ["EUR 15,000–19,199 per year", "1999.90", "violated"],
    ["GBP 40,000–55,000 per year", "5958.33", "met"],
  ])("converts %s to USD at the dated rate", (range, monthly, result) => {
    const pay = payFrom(range)
    expect(pay.normalizedMonthlyMaxUsd).toBe(monthly)
    expect(pay.result).toBe(result)
  })

  it("undisclosed pay is Unverified", () => {
    expect(payFrom("Remote Frontend Engineer. Build our React app.").result).toBe("unverified")
  })

  it("a currency missing from the rate table is Unverified, never guessed", () => {
    expect(payFrom("NGN 900,000–1,200,000 per month").result).toBe("unverified")
  })

  it("prefers structured board fields over the posting text", () => {
    const pay = evaluatePay(
      {
        structured: { currency: "USD", min: 60_000, max: 80_000, period: "year", label: "USD 60,000–80,000 per year" },
        quote: "USD 1,000 per month",
        postingText: "USD 1,000 per month",
      },
      RATES
    )
    expect(pay.result).toBe("met")
    expect(pay.source).toBe("structured")
  })

  it("scans the posting text when the model found no pay quote (keyword floor)", () => {
    const text = "Great team. Salary USD 18,000–23,999 per year. Apply now."
    expect(evaluatePay({ structured: null, quote: null, postingText: text }, RATES).result).toBe("violated")
  })

  it("reads k suffixes, dollar signs and single figures", () => {
    expect(parsePayText("$90k - $120k per year")).toMatchObject({ currency: "USD", min: 90_000, max: 120_000, period: "year" })
    expect(parsePayText("Up to €5,000 a month")).toMatchObject({ currency: "EUR", max: 5_000, period: "month" })
  })

  it("ships a dated ECB rate table with its source", () => {
    expect(FX_RATES.date).toBe("2026-10-16")
    expect(FX_RATES.source).toContain("ecb.europa.eu")
    expect(FX_RATES.usdPerUnit.USD).toBe(1)
    expect(FX_RATES.usdPerUnit.EUR).toBeCloseTo(1.1253, 4)
  })
})
