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
import { stem } from "../career-profile/claim-check.js"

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

/** At least this many tokens must be copied from one stored quote (design 2d, Revision 1 R3). */
const MIN_SPAN_WORDS = 3

/** Punctuation stripped from each end of a token before the copy test (Revision 1, R3). */
const TOKEN_EDGE = /^[.,;:!?"“”]+|[.,;:!?"“”]+$/g

/**
 * EPIC-0012 Revision 2, R11: words that present the employer's goal as met, reached or delivered. In a
 * letter paragraph that used the direction allowance, one of these outside the quoted span is a hard fail
 * and the sentence holding it drops.
 */
export const COMPLETION_WORDS: ReadonlySet<string> = new Set([
  "met", "meet", "meets", "achieved", "achieve", "reached", "reach", "delivered", "deliver", "delivers",
  "hit", "done", "completed", "accomplished", "fulfilled", "realised", "realized", "exceeded", "surpassed",
])

/**
 * EPIC-0012 Revision 3, R20: the same claim in other grammatical forms. A closed word list cannot hold every
 * inflection, so a word matches when its `stem()` matches the stem of the list's words and of the extra base
 * forms here. Accepted cost: "meeting" or "complete" as a noun in that one paragraph drops its sentence.
 */
export const COMPLETION_STEMS: ReadonlySet<string> = new Set(
  [
    ...COMPLETION_WORDS,
    "fulfil", "fulfill", "surpass", "exceed", "accomplish", "complete", "achieve", "deliver", "reach", "meet",
    "realise", "realize",
  ].map((word) => stem(word))
)

/** Forms whose stem is not a hint of the word: stem("hitting") is "hitt" (R20). */
const COMPLETION_FORMS: ReadonlySet<string> = new Set(["hitting"])

/** The first completion word in `text`, lower-cased, or null (Revision 2, R11; by stem, Revision 3 R20). */
export function completionWordIn(text: string): string | null {
  const words = text.toLowerCase().match(/[\p{L}]+/gu) ?? []
  return words.find((word) => COMPLETION_WORDS.has(word) || COMPLETION_FORMS.has(word) || COMPLETION_STEMS.has(stem(word))) ?? null
}

/**
 * The closed list of words a direction sentence may keep once its quoted span is gone (Revision 1, R4).
 * No verb of completion and no fact word is here, so the sentence can only say the employer has the goal.
 */
const DIRECTION_FRAME_WORDS: ReadonlySet<string> = new Set([
  "your", "you", "plan", "plans", "aim", "aims", "goal", "goals", "target", "targets", "ambition",
  "ambitions", "commitment", "pledge", "mission", "stated", "public", "to", "of", "is", "are", "a",
  "the", "this", "clear",
])

/**
 * The frame words as a read-only set (EPIC-0012 Revision 2 addendum, D): the prompt spec checks that every
 * opening word named in A4 is one of these.
 */
export function directionFrameWords(): ReadonlySet<string> {
  return DIRECTION_FRAME_WORDS
}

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
  const stored = quotes.filter((quote) => quote.trim() !== "")
  if (stored.length === 0) return null
  for (const sentence of sentencesOf(text)) {
    for (const span of sentence.matchAll(QUOTED_SPAN)) {
      if (!isCopied(span[1] ?? "", stored)) continue
      // With the span gone, the sentence must address the employer, say nothing about the Candidate, and
      // keep only frame words: any other word means the quote is not stripped (Revision 1, R4).
      const rest = sentence.replace(span[0], " ")
      if (!/\b(?:you|your)\b/i.test(rest) || hasFirstPerson(rest) || !isDirectionFrame(rest)) continue
      allowance.used = true
      return text.replace(sentence, rest)
    }
  }
  return null
}

/** True when every word left in the sentence is on the closed frame-word list (Revision 1, R4). */
function isDirectionFrame(text: string): boolean {
  const words = text.toLowerCase().match(/[\p{L}\p{N}]+(?:['’][\p{L}\p{N}]+)*/gu) ?? []
  return words.every((word) => DIRECTION_FRAME_WORDS.has(word))
}

/**
 * Three or more whole tokens copied from one stored quote (Revision 1, R3). Tokens are whitespace
 * separated and carry no edge punctuation (percent signs, currency signs and digits stay), so a span
 * cut inside a number ("by 4" from "by 40%") is not a copy. Case stays as written.
 */
function isCopied(quoted: string, stored: readonly string[]): boolean {
  const span = quoteTokens(quoted)
  if (span.length < MIN_SPAN_WORDS) return false
  return stored.some((quote) => {
    const tokens = quoteTokens(quote)
    for (let start = 0; start + span.length <= tokens.length; start++) {
      if (span.every((token, offset) => tokens[start + offset] === token)) return true
    }
    return false
  })
}

/** The comparable tokens of a span or quote: split on whitespace, then strip edge punctuation (R3). */
function quoteTokens(text: string): string[] {
  return text
    .trim()
    .split(/\s+/)
    .map((token) => token.replace(TOKEN_EDGE, ""))
    .filter((token) => token !== "")
}

/**
 * The characters drawn as a tick or a double tick that Unicode does not put in a quotation or bracket
 * category (EPIC-0012 Revision 5, R23 step 1). Some are letters or symbols: the list only adds marks, so a
 * missing entry only matters for a character outside Pi, Pf, Ps and Pe.
 */
const QUOTE_LOOK_ALIKES: ReadonlySet<string> = new Set([
  `"`, `'`, "`", "´", "˝",
  "′", "″", "‴", "‵", "‶", "‷", "⁗",
  "＂", "＇", "｀",
  "ʹ", "ʺ", "ʻ", "ʼ", "ʽ", "ʾ", "ʿ", "ˈ", "ˊ", "ˋ", "ˮ",
  "〃",
  "❛", "❜", "❝", "❞", "❟", "❠",
  "🙶", "🙷", "🙸",
  "׳", "״",
  "Ꞌ", "ꞌ",
])

/** Brackets that stay plain text in every width (R23 step 1b); every other bracket counts as a mark. */
const PLAIN_BRACKETS: ReadonlySet<string> = new Set([..."()[]{}"])

const QUOTATION_CATEGORY = /^[\p{Pi}\p{Pf}\p{Ps}\p{Pe}]$/u
const BRACKET_CATEGORY = /^[\p{Ps}\p{Pe}]$/u

/**
 * True when one code point can hold a quotation (EPIC-0012 Revision 5, R23 step 1). It reads a single code
 * point, so callers iterate with `[...text]`: marks in the astral plane (🙶) are one character there and two
 * UTF-16 units in a `string`. Ordinary brackets, in every width, are plain text: parentheses, square and
 * curly brackets say nothing about provenance. Everything else in Pi, Pf, Ps or Pe is a mark, and so is every
 * tick look-alike in `QUOTE_LOOK_ALIKES`.
 */
export function isQuoteLike(char: string): boolean {
  if (QUOTE_LOOK_ALIKES.has(char)) return true
  if (!QUOTATION_CATEGORY.test(char)) return false
  return !(BRACKET_CATEGORY.test(char) && PLAIN_BRACKETS.has(char.normalize("NFKC")))
}

/**
 * EPIC-0012 Revision 4, R22: the first quoted span in `text` that no source backs, or null. A quotation in
 * a document line may only repeat words the document can point at: a verified direction quote of the
 * posting, or the validation text of a fact the line cites. A span is backed when its tokens are a
 * contiguous run of one source's tokens, at any length. An unbalanced mark fails closed: the sentence is
 * returned as the unsourced span. Provenance is a string question, so code answers it here and the judge's
 * prompt never changes.
 */
export function unsourcedQuotationIn(text: string, sources: readonly string[]): string | null {
  const sourceTokens = sources.map(quotationTokens)
  for (const sentence of sentencesOf(text)) {
    if (doubleMarkCount(sentence) % 2 === 1) return sentence
    const marks = quotedSpans(sentence)
    if (marks.unbalanced) return sentence
    for (const span of marks.spans) {
      const tokens = quotationTokens(span)
      // An empty span ("“”") says nothing, so there is nothing to source.
      if (tokens.length === 0) continue
      if (!sourceTokens.some((source) => containsTokenRun(source, tokens))) return span
    }
  }
  return null
}

/**
 * The paired quotation marks (R22). None of these is ever an apostrophe, so they pair in order whatever their
 * family or orientation: "…", „…”, ”…”, “…“, »…«, ‹…›, 「…」, 『…』, ﹁…﹂, 〝…〞, and so on.
 */
const PAIRED_MARKS = `"“”„‟«»‹›「」『』﹁﹂﹃﹄〝〞〟＂″`

/** The single quotation marks (R22). Any of these may be an apostrophe instead of a quote. */
const SINGLE_MARKS = `'‘’‚‛´′＇ʼʻ\``

/** A left mark is never a correct apostrophe, so it opens even between two letters (R22, step 2). */
const LEFT_SINGLE_MARKS = "‘‚‛"

const PAIRED_MARK = new RegExp(`[${PAIRED_MARKS}]`, "gu")
const SINGLE_MARK = new RegExp(`[${SINGLE_MARKS}]`, "gu")
const WORD_CHARACTER = /[\p{L}\p{N}]/u

/** The letters after an in-word mark that make it an apostrophe ("team's", "don't", "they're", "we'll"). */
const APOSTROPHE_TAILS: ReadonlySet<string> = new Set(["s", "m", "t", "d", "re", "ve", "ll"])

/** Words after an unpaired opener that make it an elision rather than a quotation ("'Twas", "'til"). */
const ELISIONS: ReadonlySet<string> = new Set(["tis", "twas", "twere", "twill", "em", "n", "cause", "til", "bout"])

/** An odd count of paired marks in a sentence is an unbalanced quote (R22, step 1). */
function doubleMarkCount(text: string): number {
  return text.match(PAIRED_MARK)?.length ?? 0
}

/** How a single mark reads in its sentence: a quote opener, a quote closer, an apostrophe, or either (R22). */
type MarkKind = "opener" | "soft-opener" | "apostrophe" | "closer" | "both"

/** One quoted span: where it starts, and the text between its marks. */
type FoundSpan = Readonly<{ at: number; text: string }>

/**
 * The quoted spans of one sentence, in the order they appear, or `unbalanced` when a single mark opens and
 * nothing closes it (R22). Paired marks pair in order with the orientation ignored; single marks are read by
 * context, and a span runs to the last closer before the next opener, so an inner apostrophe or possessive
 * never ends it early.
 */
function quotedSpans(sentence: string): { spans: string[]; unbalanced: boolean } {
  const found: FoundSpan[] = []
  const paired = [...sentence.matchAll(PAIRED_MARK)]
  for (let index = 0; index + 1 < paired.length; index += 2) {
    const open = paired[index]
    const close = paired[index + 1]
    if (open === undefined || close === undefined) break
    const at = open.index ?? 0
    found.push({ at, text: sentence.slice(at + 1, close.index ?? 0) })
  }
  const single = singleSpans(sentence)
  if (single.unbalanced) return { spans: [], unbalanced: true }
  found.push(...single.spans)
  return { spans: found.sort((left, right) => left.at - right.at).map((span) => span.text), unbalanced: false }
}

/** The single-mark spans of one sentence (R22, steps 2 and 3). */
function singleSpans(sentence: string): { spans: FoundSpan[]; unbalanced: boolean } {
  const marks = [...sentence.matchAll(SINGLE_MARK)].map((match) => ({
    at: match.index ?? 0,
    kind: classifyMark(sentence, match.index ?? 0),
  }))
  const spans: FoundSpan[] = []
  let index = 0
  while (index < marks.length) {
    const mark = marks[index]
    if (mark === undefined) break
    if (mark.kind === "apostrophe" || mark.kind === "closer") {
      index += 1
      continue
    }
    let close = -1
    for (let later = index + 1; later < marks.length; later += 1) {
      const next = marks[later]
      if (next === undefined) break
      if (next.kind === "opener" || next.kind === "soft-opener") break
      if (next.kind === "closer" || next.kind === "both") close = later
    }
    if (close === -1) {
      // A soft opener with nothing to close it is a mark inside a word, not a quotation. An opener or a both
      // fails closed unless it is an elision, so a stray mark is never read as a quote.
      if (mark.kind !== "soft-opener" && !isElision(sentence, mark.at)) return { spans: [], unbalanced: true }
      index += 1
      continue
    }
    const closer = marks[close]
    if (closer === undefined) break
    spans.push({ at: mark.at, text: sentence.slice(mark.at + 1, closer.at) })
    index = close + 1
  }
  return { spans, unbalanced: false }
}

/** A single mark's context: a letter or digit on each side, on one side, or neither (R22, step 2). */
function classifyMark(sentence: string, at: number): MarkKind {
  const before = sentence[at - 1]
  const after = sentence[at + 1]
  const left = before !== undefined && WORD_CHARACTER.test(before)
  const right = after !== undefined && WORD_CHARACTER.test(after)
  if (left && right) {
    if (LEFT_SINGLE_MARKS.includes(sentence[at] ?? "")) return "opener"
    if (isApostrophe(sentence, at)) return "apostrophe"
    return "soft-opener"
  }
  if (right) return "opener"
  if (left) return "closer"
  return "both"
}

/** True when an in-word mark is a correct apostrophe: a contraction tail, or a one-letter word before it. */
function isApostrophe(sentence: string, at: number): boolean {
  const tail = (sentence.slice(at + 1).match(/^[\p{L}]+/u)?.[0] ?? "").toLowerCase()
  if (APOSTROPHE_TAILS.has(tail)) return true
  const word = sentence.slice(0, at).match(/[\p{L}]+$/u)?.[0] ?? ""
  return word.length === 1
}

/** True when an unpaired opener starts an elision ("'Twas", "'til", "'90s") rather than a quotation (R22). */
function isElision(sentence: string, at: number): boolean {
  const word = (sentence.slice(at + 1).match(/^[\p{L}\p{N}]+/u)?.[0] ?? "").toLowerCase()
  if (word === "") return false
  return ELISIONS.has(word) || /^\d{2}s?$/.test(word)
}

/** Punctuation, symbols and the letter-like apostrophes stripped from a token's edges (R22, step 5). */
const QUOTATION_TOKEN_EDGE = /^[\p{P}\p{S}ʼʻ]+|[\p{P}\p{S}ʼʻ]+$/gu

/** A span's or source's comparable tokens: whitespace split, edge punctuation removed, case folded (R19). */
function quotationTokens(text: string): string[] {
  return text
    .trim()
    .split(/\s+/)
    .map((token) => token.replace(QUOTATION_TOKEN_EDGE, "").toLowerCase())
    .filter((token) => token !== "")
}

/** True when `run` is a contiguous slice of `available`, in the same order (R19: one token is enough). */
function containsTokenRun(available: readonly string[], run: readonly string[]): boolean {
  if (run.length === 0 || run.length > available.length) return false
  for (let start = 0; start + run.length <= available.length; start += 1) {
    if (run.every((token, offset) => available[start + offset] === token)) return true
  }
  return false
}

/** A first person word anywhere in the sentence ("I", "we've", "our") makes it a claim, not a direction. */
function hasFirstPerson(text: string): boolean {
  const words = text.toLowerCase().replace(/[’‘]/g, "'").match(/[a-z]+(?:'[a-z]+)*/g) ?? []
  return words.some((word) => FIRST_PERSON.has(word) || /^(?:i|we)'/.test(word))
}
