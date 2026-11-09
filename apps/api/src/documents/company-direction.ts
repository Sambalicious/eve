/**
 * EPIC-0012 rule 4 (design 2c to 2e, owner decision D2: posting text only). The employer's own
 * direction may be quoted in one cover-letter sentence, and that sentence says nothing about the
 * Candidate. Code enforces the shape; the meaning check reads the same sentence for claims (2f).
 *
 * A stored quote is a verified, verbatim forward statement of the posting (design 2a). The model may
 * copy three or more of its words between quotation marks, in a sentence that addresses the employer
 * ("you" or "your") and holds no first-person word. The copied span is removed before the claim and
 * number checks; every other word of the line is checked against the cited facts as before. An
 * unquoted or altered quote stays in, so "your 2030 agenda" still fails on "2030". The resume and the
 * summary never get the allowance (design 2c).
 */

/**
 * One quoted direction sentence is allowed per cover letter (design 2d). One object carries that
 * allowance through one validation pass; `used` flips when a span is actually stripped, so a second
 * direction sentence is checked with its quote still in place and fails as an unsourced claim.
 */
export type DirectionAllowance = { used: boolean }

export function directionAllowance(): DirectionAllowance {
  return { used: false }
}

/** First person words (design 2d): the direction sentence speaks about the employer, not the Candidate. */
const FIRST_PERSON: ReadonlySet<string> = new Set(["i", "me", "my", "mine", "myself", "we", "our", "us"])

/** A quotation-marked span: straight or typographic double quotes (design 2d). */
const QUOTED_SPAN = /["“]([^"“”]+)["”]/g

/** At least this many words must be copied from one stored quote (design 2d). */
const MIN_SPAN_WORDS = 3

/** Abbreviations a sentence does not end at ("e.g.", "U.S.", "Dr."), as the letter repair splits lines. */
const SENTENCE_BREAK =
  /(?<![A-Za-z]\.[A-Za-z]\.)(?<!\b(?:e\.g|i\.e|etc|vs|Dr|Mr|Mrs|Ms|St|Inc|Ltd|Co|No|[A-Z]))(?<=[.!?])\s+(?=[A-Z])/

/** The sentences of a line, split the same way the letter repair splits them. */
export function sentencesOf(text: string): string[] {
  return text.split(SENTENCE_BREAK)
}

/**
 * The line with its first copied direction span removed, or null when it carries none. Only the first
 * sentence in the letter that meets design 2d is stripped: `allowance.used` is set when that happens.
 * Nothing else in the line changes, so every other word is still checked against the facts.
 */
export function withoutDirectionQuote(text: string, quotes: readonly string[], allowance: DirectionAllowance): string | null {
  if (allowance.used) return null
  const stored = quotes.map(foldedQuote).filter((quote) => quote !== "")
  if (stored.length === 0) return null
  for (const sentence of sentencesOf(text)) {
    for (const span of sentence.matchAll(QUOTED_SPAN)) {
      if (!isCopied(span[1] ?? "", stored)) continue
      // With the span gone, the sentence must address the employer and say nothing about the Candidate.
      const rest = sentence.replace(span[0], " ")
      if (!/\b(?:you|your)\b/i.test(rest) || hasFirstPerson(rest)) continue
      allowance.used = true
      return text.replace(sentence, rest)
    }
  }
  return null
}

/** Three or more words, copied exactly from one stored quote. Case stays as written (design 2d). */
function isCopied(quoted: string, stored: readonly string[]): boolean {
  const span = foldedQuote(quoted)
  if (span.split(" ").filter((word) => /[\p{L}\p{N}]/u.test(word)).length < MIN_SPAN_WORDS) return false
  return stored.some((quote) => quote.includes(span))
}

/**
 * The form a copied span is compared in: whitespace collapsed and typographic apostrophes read as
 * straight ones. Everything else, case included, must match the stored quote word for word.
 */
function foldedQuote(text: string): string {
  return text.replace(/[’‘]/g, "'").replace(/\s+/g, " ").trim()
}

/** A first person word anywhere in the sentence ("I", "we've", "our") makes it a claim, not a direction. */
function hasFirstPerson(text: string): boolean {
  const words = text.toLowerCase().replace(/[’‘]/g, "'").match(/[a-z]+(?:'[a-z]+)*/g) ?? []
  return words.some((word) => FIRST_PERSON.has(word) || /^(?:i|we)'/.test(word))
}
