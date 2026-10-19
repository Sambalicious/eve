import { type RuleOutcome, foldForKeywords, sentencesOf } from "./rule-result.js"

/**
 * AC 4.7 keyword floor. Judged by the employer's business, never the role title,
 * so "Gamified Learning" in a title does not match. A match on the model's
 * business summary or in a sentence that describes the employer violates,
 * whatever else the model said.
 */
const EXCLUDED_BUSINESS: readonly RegExp[] = [
  /\badult (content|entertainment|video|site)s?\b/,
  /\bporn(ography|ographic)?\b/,
  /\b(video ?games?|mobile games?|game studio|games studio|gaming (platform|company|studio))\b/,
  /\bonline gaming\b/,
  /\besports?\b/,
  /\b(casino|igaming|i-gaming|gambling|lottery|slot games?|poker)\b/,
  /\b(sports ?betting|betting|bookmaker|sportsbook|wagering)\b/,
]

/** Phrases that mark a sentence as describing the employer, not the role. */
const EMPLOYER_SENTENCE = /\b(we are|we're|is an?|is the|company|our (platform|business|products?|studio)|builds|operates|headquarter)/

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
    const folded = foldForKeywords(sentence)
    if (EXCLUDED_BUSINESS.some((pattern) => pattern.test(folded)) && EMPLOYER_SENTENCE.test(folded)) return sentence
  }
  return null
}
