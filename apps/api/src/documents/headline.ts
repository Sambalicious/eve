/**
 * Rule 1 (EPIC-0012): the resume headline. The owner's rule is that the title may change but the evidence
 * may not, so the backend prints the posting's role title under the Candidate's name only when one single
 * approved experience title already holds every meaningful word of it. Never a model line and never a fact.
 *
 * No subset and no combine: a word the profile does not support prints nothing at all, and two titles never
 * join to make a third ("Sustainability Analyst" plus "Head of Finance" never yields "Head of
 * Sustainability"). Seniority words are ordinary words with no ladder: Lead is not Senior.
 *
 * Pure and deterministic. `headlineFor` answers what to print; `headlineDecision` also carries the count of
 * words the profile does not support, for the one log line the caller writes.
 */
import { normaliseForAts } from "../ats/ats-score.js"
import { letterName } from "../career-profile/posting-name.js"
import { containsContactDetail } from "./contact-detail.js"

/** A printed title longer than this is not a role title. */
export const HEADLINE_MAX_WORDS = 8

/** Words that carry no meaning about the role, so the profile need not state them. */
const STOP_WORDS = new Set(["a", "an", "and", "the", "of", "at", "in", "for", "to", "with", "on", "or"])

/**
 * Separators between two titles held in one entry (design Revision 1, R5). A slash, pipe, semicolon,
 * comma or arrow splits with or without spaces; an ampersand, plus, dash or the words and/to split only
 * when written with spaces around them. Words never combine across segments.
 */
const TITLE_SEGMENT_BREAK = /\s*(?:\/|\||;|,|→|->)\s*|\s+(?:&|\+|–|—|-|and|to)\s+/gi

export type HeadlineDecision = Readonly<{
  /** The posting title to print, or null when no single profile title supports it. */
  headline: string | null
  /** Meaningful posting-title words no single profile title states. For the log line only. */
  missing: number
}>

/** The posting title to print under the Candidate's name, or null. D1: only the approved profile supports it. */
export function headlineFor(
  roleTitle: string | null | undefined,
  profileTitles: readonly string[],
  approvedTitles: readonly string[] = []
): string | null {
  return headlineDecision(roleTitle, profileTitles, approvedTitles).headline
}

/**
 * `headlineFor` plus the missing-word count. `approvedTitles` are extra single title candidates (an
 * owner-approved alternate on the Career Profile in a later epic); they never combine with each other.
 */
export function headlineDecision(
  roleTitle: string | null | undefined,
  profileTitles: readonly string[],
  approvedTitles: readonly string[] = []
): HeadlineDecision {
  const printed = printableTitle(roleTitle)
  if (printed === null) return { headline: null, missing: 0 }
  const wanted = tokensOf(printed)
  // No meaningful word means no claim to support (and a title such as "The" that says nothing).
  if (wanted.length === 0) return { headline: null, missing: 0 }
  // Every profile segment is its own title, and words never combine across segments (Revision 1, R5).
  // An approved alternate is one extra single title as the owner wrote it, so it is not split.
  const titles = [...profileTitles.flatMap(titleSegments), ...approvedTitles].map(tokensOf).filter((title) => title.length > 0)
  let missing = wanted.length
  for (const title of titles) {
    if (supported(title, wanted)) return { headline: printed, missing: 0 }
    missing = Math.min(missing, uncovered(title, wanted))
  }
  // More than one segment in the posting title is two roles, or a role plus a location, never one title.
  if (titleSegments(printed).length > 1) return { headline: null, missing }
  return { headline: null, missing }
}

/** The non-empty title segments of one experience title or posting title (Revision 1, R5). */
function titleSegments(text: string): string[] {
  return text
    .split(TITLE_SEGMENT_BREAK)
    .map((segment) => segment.replace(/\s+/gu, " ").trim())
    .filter((segment) => segment !== "")
}

/**
 * The title as printed: parenthesised parts removed ("(m/f/d)"), trimmed, then refused when it holds a
 * digit or contact detail, runs past `HEADLINE_MAX_WORDS`, or fails `letterName` (SEC-410).
 */
function printableTitle(roleTitle: string | null | undefined): string | null {
  if (roleTitle == null) return null
  const printed = roleTitle.replace(/\([^)]*\)/g, " ").replace(/\s+/gu, " ").trim()
  if (printed === "" || /\p{N}/u.test(printed)) return null
  if (printed.split(" ").length > HEADLINE_MAX_WORDS) return null
  if (containsContactDetail(printed, null)) return null
  return letterName(printed)
}

/**
 * A title's meaningful words, compared the way the posting and the profile spell them: `normaliseForAts`,
 * sr to senior and jr to junior, stop words dropped, plurals singularised, acronyms as written.
 */
function tokensOf(text: string): string[] {
  return normaliseForAts(text)
    .split(" ")
    .filter((word) => word !== "")
    .map((word) => (word === "sr" ? "senior" : word === "jr" ? "junior" : word))
    .filter((word) => !STOP_WORDS.has(word))
    .map(singular)
}

/** "Strategies" to "strategy", "Engineers" to "engineer"; a word ending "ss" is left alone. */
function singular(word: string): string {
  if (word.length > 3 && word.endsWith("ies")) return `${word.slice(0, -3)}y`
  if (word.length > 3 && word.endsWith("s") && !word.endsWith("ss")) return word.slice(0, -1)
  return word
}

/** Every way to read a title, with any run of adjacent words joined ("frontend" = "front end"), both ways. */
function variants(tokens: readonly string[]): string[][] {
  const out: string[][] = []
  const walk = (index: number, acc: string[]) => {
    if (index >= tokens.length) {
      out.push([...acc])
      return
    }
    acc.push(tokens[index]!)
    walk(index + 1, acc)
    acc.pop()
    if (index + 1 < tokens.length) {
      acc.push(`${tokens[index]}${tokens[index + 1]}`)
      walk(index + 2, acc)
      acc.pop()
    }
  }
  walk(0, [])
  return out
}

/** True when one single profile title holds every meaningful word of the posting title, in any order. */
function supported(title: readonly string[], wanted: readonly string[]): boolean {
  const titles = variants(title)
  return variants(wanted).some((words) => titles.some((candidate) => covers(candidate, words)))
}

/** Multiset subset: every word in `needed` appears at least as often in `available`. */
function covers(available: readonly string[], needed: readonly string[]): boolean {
  const counts = new Map<string, number>()
  for (const word of available) counts.set(word, (counts.get(word) ?? 0) + 1)
  for (const word of needed) {
    const left = counts.get(word) ?? 0
    if (left === 0) return false
    counts.set(word, left - 1)
  }
  return true
}

/**
 * How many meaningful words of the posting title one profile title does not state. Counted one by one,
 * without the join rule, because it only feeds the diagnostic log line.
 */
function uncovered(title: readonly string[], wanted: readonly string[]): number {
  const counts = new Map<string, number>()
  for (const word of title) counts.set(word, (counts.get(word) ?? 0) + 1)
  let missing = 0
  for (const word of wanted) {
    const left = counts.get(word) ?? 0
    if (left === 0) missing += 1
    else counts.set(word, left - 1)
  }
  return missing
}
