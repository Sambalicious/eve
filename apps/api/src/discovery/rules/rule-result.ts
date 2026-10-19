/** One Eligibility rule's result (AC 4.1). `not_applicable` is only for sponsorship on a remote posting. */
export type RuleResult = "met" | "unverified" | "violated" | "not_applicable"

export type RuleName = "location" | "sponsorship" | "pay" | "hours" | "industry"

export const RULE_NAMES: readonly RuleName[] = ["location", "sponsorship", "pay", "hours", "industry"]

export type RuleOutcome = Readonly<{
  result: RuleResult
  /** Verbatim posting text that supports the result, or null when the posting doesn't say. */
  quote: string | null
}>

/** Lower-cased, accents folded, whitespace collapsed: the form keyword floors match against. */
export function foldForKeywords(text: string): string {
  return text
    .replace(/\p{Default_Ignorable_Code_Point}/gu, "")
    .normalize("NFKD")
    .replace(/\p{M}/gu, "")
    .replace(/[\u2010-\u2015\u2212]/g, "-")
    .replace(/\s+/g, " ")
    .toLowerCase()
}

/** The sentence (or line) of `text` that contains the match at `index`, trimmed. */
export function sentenceAround(text: string, index: number, length: number): string {
  const boundary = /[.!?\n;]/
  let start = index
  while (start > 0 && !boundary.test(text[start - 1] as string)) start -= 1
  let end = index + length
  while (end < text.length && !boundary.test(text[end] as string)) end += 1
  return text.slice(start, end).trim()
}

/** The sentences (or lines) of `text`, trimmed and without their final full stop. Each is still a substring. */
export function sentencesOf(text: string): string[] {
  return text
    .split(/(?<=[.!?;])\s+|\n+/)
    .map((sentence) => sentence.trim().replace(/[.;]$/, ""))
    .filter((sentence) => sentence !== "")
}
