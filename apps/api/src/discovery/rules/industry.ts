import { type RuleOutcome, foldForKeywords, sentencesOf } from "./rule-result.js"

/**
 * AC 4.7 keyword floor. A match on the model's business summary, or any
 * sentence of the posting text with one of these terms, violates whatever the
 * model said (SEC-303). The terms name a business, not a role feature, so
 * "Gamified Learning" or "gaming" alone does not match.
 */
const EXCLUDED_BUSINESS: readonly RegExp[] = [
  /\badult (content|entertainment|video|site|films?|streaming)s?\b/,
  /\bporn(ography|ographic)?\b/,
  /\b(video ?games?|mobile games?|game studio|games studio|gaming (platform|company|studio))\b/,
  /\bonline gaming\b/,
  /\besports?\b/,
  /\b(casino|igaming|i-gaming|gambling|lottery|slot games?|poker)\b/,
  /\b(sports ?betting|betting|bookmaker|sportsbook|wager(s|ing|ed)?|bets)\b/,
]

export function evaluateIndustry(input: Readonly<{
  postingText: string
  employerBusiness: string | null
  businessQuote: string | null
}>): RuleOutcome {
  const business = input.employerBusiness === null ? null : foldForKeywords(input.employerBusiness)
  if (business !== null && EXCLUDED_BUSINESS.some((pattern) => pattern.test(business))) {
    return { result: "violated", quote: input.businessQuote }
  }
  const floor = employerSentenceMatch(input.postingText)
  if (floor !== null) return { result: "violated", quote: floor }
  if (business !== null && business.trim() !== "") return { result: "met", quote: input.businessQuote }
  return { result: "unverified", quote: null }
}

function employerSentenceMatch(text: string): string | null {
  for (const sentence of sentencesOf(text)) {
    if (EXCLUDED_BUSINESS.some((pattern) => pattern.test(foldForKeywords(sentence)))) return sentence
  }
  return null
}
