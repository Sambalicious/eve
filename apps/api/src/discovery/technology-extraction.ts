import { KNOWN_TECHNOLOGY_FORMS, normaliseTechnologyName, stripTechnologyName } from "@eve/contracts"

import { normaliseForQuote } from "../career-profile/source-quote.js"

/** AC 4.1, 4.9: the first 40 items that pass are kept; the rest are discarded. */
export const TECHNOLOGY_ITEM_LIMIT = 40
/** AC 4.1, 4.9: a trimmed name over 60 characters is dropped alone. */
export const TECHNOLOGY_NAME_MAX_LENGTH = 60
/** SEC-004: the same cap as every other extracted quote (`posting-extraction.ts`); a longer quote drops its item alone. */
export const TECHNOLOGY_QUOTE_MAX_LENGTH = 600
/**
 * SEC-005 (AC 4.10): Unicode bidirectional controls (U+202A to U+202E, U+2066
 * to U+2069, U+200E, U+200F, U+061C). They can visually reorder a quote on the
 * detail page, and `normaliseForQuote` removes them only for comparison, so a
 * quote carrying one is dropped alone, before verification.
 */
const BIDI_CONTROL = /[\u202A-\u202E\u2066-\u2069\u200E\u200F\u061C]/u
/** Longest token run compared; a 60-character name has at most this many words. */
const MAX_NGRAM = 12
/** Longest known multi-word name ("Google Cloud Platform") in words. */
const MAX_KNOWN_SPAN = 4

export type VerifiedTechnology = Readonly<{ name: string; quote: string }>

export type TechnologyVerification = Readonly<{
  /** null = no technology data ("not checked", AC 4.8); [] = checked, none verified. */
  technologies: VerifiedTechnology[] | null
  /** Items dropped by AC 4.9 checks (feeds the Open question 3 review). Excludes items past the 40th. */
  droppedCount: number
}>

/** Multi-word names the table knows ("react native", "google cloud platform"), as stripped forms. */
const MULTI_WORD_FORMS: ReadonlySet<string> = new Set([...KNOWN_TECHNOLOGY_FORMS].filter((form) => form.length > 0))

/**
 * AC 4.2, 4.8, 4.9. `raw` is what the tolerant schema parsed: `undefined` when
 * the field was missing or not an array (no technology data), otherwise an
 * array whose malformed items are `null`. Items are checked in model order and
 * dropped individually; the first 40 that pass are kept.
 */
export function verifyTechnologies(raw: readonly unknown[] | undefined, postingText: string): TechnologyVerification {
  if (raw === undefined) return { technologies: null, droppedCount: 0 }
  const haystack = normaliseForQuote(postingText)
  const kept: VerifiedTechnology[] = []
  let dropped = 0
  for (const item of raw) {
    if (kept.length >= TECHNOLOGY_ITEM_LIMIT) break
    const verified = verifyItem(item, haystack)
    if (verified) kept.push(verified)
    else dropped += 1
  }
  return { technologies: kept, droppedCount: dropped }
}

function verifyItem(item: unknown, haystack: string): VerifiedTechnology | null {
  if (typeof item !== "object" || item === null) return null
  const { name, quote } = item as Record<string, unknown>
  if (typeof name !== "string" || typeof quote !== "string") return null
  const trimmed = name.trim()
  if (trimmed.length === 0 || trimmed.length > TECHNOLOGY_NAME_MAX_LENGTH) return null
  if (quote.length > TECHNOLOGY_QUOTE_MAX_LENGTH) return null
  if (BIDI_CONTROL.test(quote)) return null
  const needle = normaliseForQuote(quote)
  if (needle.length === 0) return null
  for (const span of anchoredSpans(needle, haystack)) {
    if (nameInTokens(trimmed, span)) return { name: trimmed, quote }
  }
  return null
}

const TOKEN_SPLIT = /[\s,;:()[\]{}!?"'|]+/u
const SEPARATOR = /[\s,;:()[\]{}!?"'|]/u
const WORD_CHAR = /[\p{L}\p{N}]/u

/** Where a quote sits in the posting: its whole tokens, plus up to 3 posting tokens either side for masking. */
type AnchoredSpan = Readonly<{ left: string[]; core: string[]; right: string[] }>

/**
 * SEC-001 (AC 4.2). Every place the normalised quote occurs in the normalised
 * posting on word boundaries: letters and digits are word characters, so an
 * edge is valid unless a word character of the quote touches a word character
 * of the posting ("java" never anchors inside "javascript", "go" never inside
 * "good"). Symbols keep names like C#, C++, .NET and Node.js anchorable.
 *
 * Each match is widened to whole posting tokens (out to the nearest
 * separator), so the name is checked against what the posting says there, not
 * the model's cut: a quote "c" taken from "C#" widens to "c#" and never yields
 * C. Neighbouring tokens are kept only so a longer known name around the match
 * ("React Native") masks a shorter one ("React", AC 3.5).
 */
function* anchoredSpans(needle: string, haystack: string): Generator<AnchoredSpan> {
  const first = needle[0] ?? ""
  const last = needle[needle.length - 1] ?? ""
  for (let at = haystack.indexOf(needle); at !== -1; at = haystack.indexOf(needle, at + 1)) {
    const end = at + needle.length
    const before = haystack[at - 1]
    const after = haystack[end]
    if (before !== undefined && WORD_CHAR.test(first) && WORD_CHAR.test(before)) continue
    if (after !== undefined && WORD_CHAR.test(last) && WORD_CHAR.test(after)) continue
    let start = at
    while (start > 0 && !SEPARATOR.test(haystack[start - 1] ?? " ")) start -= 1
    let stop = end
    while (stop < haystack.length && !SEPARATOR.test(haystack[stop] ?? " ")) stop += 1
    yield {
      left: tokenise(haystack.slice(0, start)).slice(-(MAX_KNOWN_SPAN - 1)),
      core: tokenise(haystack.slice(start, stop)),
      right: tokenise(haystack.slice(stop)).slice(0, MAX_KNOWN_SPAN - 1),
    }
  }
}

function tokenise(normalised: string): string[] {
  return normalised
    .split(TOKEN_SPLIT)
    .map((token) => token.replace(/^[.\-_]+|[.\-_]+$/gu, ""))
    .filter((token) => token.length > 0)
}

/**
 * AC 4.2: the name must be one the quote uses, or its alias, as a whole run
 * of tokens. `verifyItem` passes the matched posting span, widened to whole
 * tokens, not the raw quote. The text is tokenised; "/"-joined tokens also offer their parts ("React/Redux" gives
 * React). Runs of 1 to 12 tokens are compared in canonical form. A run that
 * lies inside a longer known multi-word name ("React Native") is skipped, so
 * "React Native" never yields "React". Substrings never count: "Preact" is
 * not "React".
 */
export function nameAppearsInQuote(name: string, quote: string): boolean {
  return nameInTokens(name, { left: [], core: tokenise(normaliseForQuote(quote)), right: [] })
}

/** The name must be a whole run of `core` tokens; `left` and `right` only feed the known-name masking. */
function nameInTokens(name: string, span: AnchoredSpan): boolean {
  const target = normaliseTechnologyName(name)
  if (target === "") return false
  const { core } = span
  if (core.some((token) => token.includes("/") && token.split("/").some((part) => normaliseTechnologyName(part) === target))) return true
  const tokens = [...span.left, ...core, ...span.right]
  const offset = span.left.length
  const known = knownSpans(tokens)
  for (let size = 1; size <= Math.min(MAX_NGRAM, core.length); size += 1) {
    for (let start = offset; start + size <= offset + core.length; start += 1) {
      if (normaliseTechnologyName(tokens.slice(start, start + size).join(" ")) !== target) continue
      const insideLongerName = known.some((outer) => outer.start <= start && start + size <= outer.end && outer.end - outer.start > size && outer.canonical !== target)
      if (!insideLongerName) return true
    }
  }
  return false
}

type KnownSpan = Readonly<{ start: number; end: number; canonical: string }>

/** Runs of 2 to 4 tokens that form a name the alias table knows. */
function knownSpans(tokens: readonly string[]): KnownSpan[] {
  const spans: KnownSpan[] = []
  for (let size = 2; size <= MAX_KNOWN_SPAN; size += 1) {
    for (let start = 0; start + size <= tokens.length; start += 1) {
      const stripped = stripTechnologyName(tokens.slice(start, start + size).join(" "))
      if (MULTI_WORD_FORMS.has(stripped)) spans.push({ start, end: start + size, canonical: normaliseTechnologyName(stripped) })
    }
  }
  return spans
}
