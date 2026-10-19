import type { FxTable } from "../fx-rates.js"
import { type RuleResult, sentenceAround } from "./rule-result.js"

/** USD 2,000 per month gross (AC 4.5), in cents. */
export const PAY_FLOOR_MONTHLY_USD_CENTS = 200_000
/** Candidate decision r1: hourly pay converts at 40 hours a week, 52 weeks a year. */
const HOURS_PER_MONTH = (40 * 52) / 12

export type PayPeriod = "hour" | "month" | "year"

export type PayRange = Readonly<{
  currency: string
  min: number | null
  max: number
  period: PayPeriod
  /** Text shown as the quote when the range came from a structured board field. */
  label?: string
}>

export type PayInput = Readonly<{
  /** Pay from the board API's own fields; preferred when present. */
  structured: PayRange | null
  /** The model's verbatim pay quote, already checked to be a substring of the posting. */
  quote: string | null
  postingText: string
}>

export type PayOutcome = Readonly<{
  result: RuleResult
  quote: string | null
  /** Normalised monthly gross maximum in USD with 2 decimals, or null when unknown. */
  normalizedMonthlyMaxUsd: string | null
  source: "structured" | "posting" | "none"
  fxRateDate: string | null
}>

const SYMBOLS: Readonly<Record<string, string>> = { $: "USD", "€": "EUR", "£": "GBP" }
/** Codes read as currencies; any other three capitals (ISO, UTC, SOC) are not pay. */
const CURRENCY_CODES: ReadonlySet<string> = new Set([
  "USD", "EUR", "GBP", "CAD", "AUD", "CHF", "SEK", "NOK", "DKK", "PLN", "CZK", "INR", "SGD", "NZD", "ZAR",
  "JPY", "BRL", "MXN", "ILS", "TRY", "NGN", "KES", "GHS", "EGP", "AED", "SAR",
])
const CURRENCY = String.raw`(?:[A-Z]{3}|[$€£])`
const NUMBER = String.raw`\d[\d,]*(?:\.\d+)?\s?[kK]?`
const RANGE_SEPARATOR = String.raw`\s*(?:-|–|—|to)\s*`
const PAY_PATTERN = new RegExp(
  String.raw`(${CURRENCY})\s?(${NUMBER})(?:${RANGE_SEPARATOR}(?:${CURRENCY})?\s?(${NUMBER}))?([^.\n;]{0,40})`,
  "g"
)
const PERIODS: ReadonlyArray<[PayPeriod, RegExp]> = [
  ["hour", /\b(per hour|an hour|hourly|\/\s?h(ou)?r|ph)\b/i],
  ["month", /\b(per month|a month|monthly|\/\s?mo(nth)?|pm)\b/i],
  ["year", /\b(per year|a year|per annum|annual(ly)?|yearly|\/\s?y(ea)?r|pa)\b/i],
]

/**
 * Reads the first pay figure or range in `text`. A range with no stated period
 * is read as yearly only when its maximum is at least 12,000 (no monthly or
 * hourly tech salary is that large); otherwise the period is unknown and the
 * text is not used.
 */
export function parsePayText(text: string): PayRange | null {
  for (const match of text.matchAll(PAY_PATTERN)) {
    const currency = SYMBOLS[match[1] as string] ?? (match[1] as string)
    if (!CURRENCY_CODES.has(currency)) continue
    const first = amount(match[2] as string)
    const second = match[3] === undefined ? null : amount(match[3])
    const max = second ?? first
    const min = second === null ? null : first
    const period = periodOf(match[4] ?? "", max)
    if (period === null || max <= 0) continue
    return { currency, min, max, period }
  }
  return null
}

/** Computes the pay rule in code. The model only points at text; it cannot set the result. */
export function evaluatePay(input: PayInput, rates: FxTable): PayOutcome {
  if (input.structured) {
    return outcomeFor(input.structured, input.structured.label ?? null, "structured", rates)
  }
  for (const candidate of [input.quote, input.postingText]) {
    if (!candidate) continue
    const range = parsePayText(candidate)
    if (range) return outcomeFor(range, input.quote ?? quoteOf(candidate), "posting", rates)
  }
  return { result: "unverified", quote: null, normalizedMonthlyMaxUsd: null, source: "none", fxRateDate: null }
}

function outcomeFor(range: PayRange, quote: string | null, source: "structured" | "posting", rates: FxTable): PayOutcome {
  const usdPerUnit = rates.usdPerUnit[range.currency.toUpperCase()]
  if (usdPerUnit === undefined) {
    return { result: "unverified", quote, normalizedMonthlyMaxUsd: null, source, fxRateDate: null }
  }
  const cents = Math.round(monthly(range.max, range.period) * usdPerUnit * 100)
  return {
    result: cents >= PAY_FLOOR_MONTHLY_USD_CENTS ? "met" : "violated",
    quote,
    normalizedMonthlyMaxUsd: (cents / 100).toFixed(2),
    source,
    fxRateDate: range.currency.toUpperCase() === "USD" ? null : rates.date,
  }
}

function monthly(value: number, period: PayPeriod): number {
  if (period === "hour") return value * HOURS_PER_MONTH
  if (period === "year") return value / 12
  return value
}

function amount(raw: string): number {
  const trimmed = raw.replace(/[,\s]/g, "")
  const thousands = /k$/i.test(trimmed)
  const value = Number.parseFloat(thousands ? trimmed.slice(0, -1) : trimmed)
  return thousands ? value * 1000 : value
}

function periodOf(tail: string, max: number): PayPeriod | null {
  for (const [period, pattern] of PERIODS) if (pattern.test(tail)) return period
  return max >= 12_000 ? "year" : null
}

function quoteOf(text: string): string | null {
  PAY_PATTERN.lastIndex = 0
  const match = PAY_PATTERN.exec(text)
  PAY_PATTERN.lastIndex = 0
  return match ? sentenceAround(text, match.index, match[0].trimEnd().length) : null
}
