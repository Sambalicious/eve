/**
 * Fact-to-quote consistency (CR2-02, SEC-203, Candidate decision 2026-10-18).
 * Backend code, not the model, decides whether a drafted fact or section heading
 * says more than its quote. Rephrasing is allowed: only *claims* are compared.
 *
 * Claims (what must appear in the quote):
 * - Numbers: digits with optional thousands separators and decimals, scaled by a
 *   following magnitude (k, thousand, m, million, bn, b, billion), and number words
 *   two to ninety-nine ("four", "twenty-five"). "one" is not a claim, because it is
 *   usually a pronoun ("one of the first"); it still counts as support in a quote.
 *   Canonical form is the plain decimal value, so 1,000,000 = 1000000 = 1m and
 *   01 = 1. A trailing "%" or "percent" is not part of the claim.
 * - Months: a month name or abbreviation (jan, sept, september, ...) that is
 *   capitalised or followed by a year counts as its number (January = 1 = 01), so
 *   "January 2021" matches "01/2021". Lower-case "may" or "march" alone is a word.
 * - Ongoing end dates: a year followed by "-", "to", "until" or "till" and then
 *   present, current, now, today, date or ongoing is the claim "present". A fact
 *   that says "2021-Present" against a quote "2021-2024" is dropped.
 * - Facts: every word that contains an upper-case letter (proper nouns, titles,
 *   employers, acronyms such as AWS, PhD, iOS). The first word of each sentence is
 *   exempt unless it is an acronym or has inner capitals, because a fact may start
 *   with a different verb ("Shipped" for "built"). The pronoun "I" is exempt.
 * - Headings: every word of the title and employer (lower case too, minus short
 *   stopwords and generic section labels such as "Skills" or "Summary"), and every
 *   number, month and ongoing marker in the dates.
 *
 * Normalisation applied to both sides before comparing:
 * - Unicode NFKD with combining marks removed, so "Société" = "Societe" (PDF
 *   extraction often drops accents); typographic dashes become "-".
 * - Case-insensitive comparison; words are compared whole, never as substrings,
 *   so "Lagosville" is not supported by "Lagos".
 * - Tokens are runs of letters and digits, keeping "+" and "#" (C++, C#); "." splits
 *   ("Node.js" = node, js); other punctuation is ignored.
 * - Common company and title abbreviations are expanded on both sides: ltd =
 *   limited, inc = incorporated, corp = corporation, co = company, sr = senior,
 *   jr = junior, mgr = manager, univ = university, dept = department.
 *
 * False-drop risk for real CVs, and why this is acceptable: every rule above is
 * aimed at the ways the same fact is written differently (case, accents, dashes,
 * number formats, month names versus numbers, "Present" versus "current",
 * abbreviations, a new leading verb). What remains is a model that adds a proper
 * noun or number that the quote doesn't contain. Dropping it is the decision, and
 * the Candidate sees the dropped count and can add the fact back by hand.
 */

const MONTHS: Readonly<Record<string, number>> = {
  jan: 1, january: 1, feb: 2, february: 2, mar: 3, march: 3, apr: 4, april: 4, may: 5, jun: 6, june: 6,
  jul: 7, july: 7, aug: 8, august: 8, sep: 9, sept: 9, september: 9, oct: 10, october: 10, nov: 11,
  november: 11, dec: 12, december: 12,
}
const UNITS: Readonly<Record<string, number>> = {
  one: 1, two: 2, three: 3, four: 4, five: 5, six: 6, seven: 7, eight: 8, nine: 9, ten: 10, eleven: 11,
  twelve: 12, thirteen: 13, fourteen: 14, fifteen: 15, sixteen: 16, seventeen: 17, eighteen: 18, nineteen: 19,
}
const TENS: Readonly<Record<string, number>> = {
  twenty: 20, thirty: 30, forty: 40, fifty: 50, sixty: 60, seventy: 70, eighty: 80, ninety: 90,
}
const MAGNITUDES: Readonly<Record<string, number>> = {
  k: 1e3, thousand: 1e3, m: 1e6, million: 1e6, b: 1e9, bn: 1e9, billion: 1e9,
}
const ABBREVIATIONS: Readonly<Record<string, string>> = {
  ltd: "limited", inc: "incorporated", corp: "corporation", co: "company", sr: "senior", jr: "junior",
  mgr: "manager", univ: "university", dept: "department",
}
const HEADING_STOPWORDS = new Set(["a", "an", "and", "the", "of", "at", "in", "for", "to", "with", "on", "&"])
const GENERIC_SECTION_WORDS = new Set([
  "skills", "skill", "technical", "summary", "professional", "profile", "experience", "work", "education",
  "certifications", "certification", "projects", "languages", "other", "about", "core", "key", "competencies",
  "qualifications", "achievements", "employment", "history", "career", "objective", "interests", "awards",
  "publications", "volunteering", "volunteer", "tools", "technologies", "overview", "additional", "information",
])
const PRESENT = "present"
const NUMBER_WORD = new RegExp(
  `\\b(?:(${Object.keys(TENS).join("|")})(?:[-\\s]+(${Object.keys(UNITS).slice(0, 9).join("|")}))?|(${Object.keys(UNITS).join("|")}))\\b`,
  "gi"
)
const DIGITS = /(\d{1,3}(?:,\d{3})+|\d+)(\.\d+)?(?:\s*(k|thousand|million|bn|billion|m|b)\b)?/gi
const ONGOING = /\b((?:19|20)\d{2})\s*(?:-|to|until|till)\s*(present|current|now|today|date|ongoing)\b/gi
const TOKEN = /[\p{L}\p{N}][\p{L}\p{N}+#]*/gu

type Claim = Readonly<{ value: string; isWord: boolean; capitalised: boolean; acronymLike: boolean; sentenceStart: boolean }>

/** Claims in a fact that its quote does not support, in order of first appearance. Empty means keep. */
export function factClaimsMissing(fact: string, quote: string): string[] {
  const support = supportOf(quote)
  const claims = tokenise(fact).filter((claim) => {
    if (!claim.isWord) return claim.value !== "1" || !claim.fromWord
    if (claim.value === "i") return false
    if (!claim.capitalised) return false
    return !claim.sentenceStart || claim.acronymLike
  })
  return missing(claims.map((claim) => claim.value), support)
}

/** Claims in a section heading that its quote does not support. Empty means keep. */
export function headingClaimsMissing(
  heading: Readonly<{ title: string; organization: string | null; period: string | null }>,
  quote: string
): string[] {
  const support = supportOf(quote)
  const words = [heading.title, heading.organization ?? ""].flatMap((part) =>
    tokenise(part)
      .filter((claim) => !claim.isWord || (!HEADING_STOPWORDS.has(claim.value) && !GENERIC_SECTION_WORDS.has(claim.value)))
      .map((claim) => claim.value)
  )
  const dates = tokenise(heading.period ?? "", { monthsAnyCase: true }).filter((claim) => !claim.isWord || claim.value === PRESENT)
  return missing([...words, ...dates.map((claim) => claim.value)], support)
}

function missing(claims: readonly string[], support: ReadonlySet<string>): string[] {
  return [...new Set(claims.filter((claim) => !support.has(claim)))]
}

function supportOf(quote: string): ReadonlySet<string> {
  return new Set(tokenise(quote).map((claim) => claim.value))
}

type Token = Claim & { fromWord?: boolean }

/** Every claim-shaped token of `text`, with case information taken before lower-casing. */
function tokenise(raw: string, options: { monthsAnyCase?: boolean } = {}): Token[] {
  const tokens: Token[] = []
  const spans: { start: number; token: Token }[] = []
  let text = foldAccents(raw)

  // Ongoing end dates first, so "Present" is not also read as a capitalised word.
  text = text.replace(ONGOING, (match: string, year: string, _word: string, offset: number) => {
    spans.push({ start: offset, token: number(year) })
    spans.push({ start: offset + match.length - 1, token: { value: PRESENT, isWord: false, capitalised: false, acronymLike: false, sentenceStart: false } })
    return " ".repeat(match.length)
  })
  text = text.replace(DIGITS, (match: string, whole: string, fraction: string | undefined, magnitude: string | undefined, offset: number) => {
    const value = Number(`${whole.replaceAll(",", "")}${fraction ?? ""}`) * (magnitude ? (MAGNITUDES[magnitude.toLowerCase()] ?? 1) : 1)
    spans.push({ start: offset, token: number(formatNumber(value)) })
    return " ".repeat(match.length)
  })
  text = text.replace(NUMBER_WORD, (match: string, tens: string | undefined, unit: string | undefined, single: string | undefined, offset: number) => {
    const value = tens ? (TENS[tens.toLowerCase()] ?? 0) + (unit ? (UNITS[unit.toLowerCase()] ?? 0) : 0) : (UNITS[(single ?? "").toLowerCase()] ?? 0)
    spans.push({ start: offset, token: { ...number(String(value)), fromWord: true } })
    return " ".repeat(match.length)
  })

  for (const match of text.matchAll(TOKEN)) {
    const word = match[0]
    const offset = match.index
    const lower = word.toLowerCase()
    const capitalised = /\p{Lu}/u.test(word)
    const month = MONTHS[lower]
    const followedByYear = /^\s+(?:19|20)\d{2}\b/.test(text.slice(offset + word.length))
    if (month !== undefined && (capitalised || followedByYear || options.monthsAnyCase)) {
      spans.push({ start: offset, token: number(String(month)) })
      continue
    }
    spans.push({
      start: offset,
      token: {
        value: ABBREVIATIONS[lower] ?? lower,
        isWord: true,
        capitalised,
        acronymLike: /^.+\p{Lu}/u.test(word) && word.length >= 2,
        sentenceStart: isSentenceStart(text, offset),
      },
    })
  }
  for (const span of spans.sort((a, b) => a.start - b.start)) tokens.push(span.token)
  return tokens
}

function number(value: string): Token {
  return { value, isWord: false, capitalised: false, acronymLike: false, sentenceStart: false }
}

function formatNumber(value: number): string {
  return Number.isInteger(value) ? String(value) : String(Number(value.toFixed(6)))
}

/** True for the first word of the text or of a sentence (after . ! ? ; : and a space). */
function isSentenceStart(text: string, offset: number): boolean {
  const before = text.slice(0, offset).trimEnd()
  return before === "" || /[.!?;:]$/.test(before)
}

function foldAccents(text: string): string {
  return text
    .normalize("NFKD")
    .replace(/\p{M}/gu, "")
    .replace(/[\u2010-\u2015\u2212]/g, "-")
}
