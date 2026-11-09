/**
 * Rule 1 (EPIC-0012): the resume headline. The owner's rule is that the title may change but the evidence
 * may not, so the backend prints the posting's role title under the Candidate's name only when one single
 * approved experience title already holds every meaningful word of it. Never a model line and never a fact.
 *
 * No subset and no combine: a word the profile does not support prints nothing at all, and two titles never
 * join to make a third ("Sustainability Analyst" plus "Head of Finance" never yields "Head of
 * Sustainability"). Seniority words are ordinary words with no ladder: Lead is not Senior.
 *
 * Revision 2, R12: the posting title's tokens must appear as one contiguous run, in the same order, inside
 * one single profile title. Stop words count as tokens ("head of" must appear as written), and a posting
 * title with more than one segment prints nothing before matching is tried.
 *
 * Revision 3, R18: an experience title in the profile is cut at the relation word that introduces another
 * role ("Assistant to the Head of Finance" keeps "Assistant"), split at the R5 separators plus brackets, and
 * stripped of a trailing period ("from 2023", "II", "present"). A segment then supports the posting title
 * only as optional step-down words followed by the posting title's tokens and nothing after them, so
 * "Senior Consultant" still prints "Consultant" but "Deputy Head of Finance" prints nothing.
 *
 * Pure and deterministic. `headlineFor` answers what to print; `headlineDecision` also carries the count of
 * words the profile does not support, for the one log line the caller writes.
 */
import { normaliseForAts } from "../ats/ats-score.js"
import { MONTH_AND_DAY_NAMES } from "../career-profile/claim-check.js"
import { letterName } from "../career-profile/posting-name.js"
import { containsContactDetail } from "./contact-detail.js"

/** A printed title longer than this is not a role title. */
export const HEADLINE_MAX_WORDS = 8

/** Words that carry no meaning about the role, so the profile need not state them. */
const STOP_WORDS = new Set(["a", "an", "and", "the", "of", "at", "in", "for", "to", "with", "on", "or"])

/**
 * Separators between two titles held in one entry (design Revision 1, R5, Revision 3 R18). A slash, pipe,
 * semicolon, comma, arrow or bracket splits with or without spaces; an ampersand, plus, dash or the word
 * and splits only when written with spaces around them. Words never combine across segments. "to" is no
 * longer a separator: it starts a relation, and the relation cut removes the other role first.
 */
const TITLE_SEGMENT_BREAK = /\s*(?:\/|\||;|,|→|->|\(|\)|\[|\])\s*|\s+(?:&|\+|–|—|-|and)\s+/gi

/**
 * Revision 3, R18: the words that start a relation to another role ("Analyst reporting to the Head of
 * Finance"). A profile title is cut at the first one that introduces more text, so the other person's title
 * is never read as the Candidate's.
 */
const TITLE_RELATION_WORDS = [
  "to", "under", "for", "reporting", "reports", "reported", "supporting", "supports", "supported",
  "assisting", "assists", "assisted", "serving", "serves", "served",
] as const

const TITLE_RELATION = new RegExp(`\\b(?:${TITLE_RELATION_WORDS.join("|")})\\b`, "gi")

/**
 * Revision 3, R18: title levels and status words a trailing period may end with ("Engineer II", "Head of
 * Finance from 2023", "Head of Finance, current").
 */
const TITLE_PERIOD_WORDS: ReadonlySet<string> = new Set(["i", "ii", "iii", "iv", "v", "present", "current", "now", "date"])

/** Words that may lead a trailing period ("from 2023", "since March", "until 2024"). */
const TITLE_PERIOD_LEAD_WORDS: ReadonlySet<string> = new Set(["from", "since", "until", "till", "in"])

/**
 * Revision 3, R18: words that may stand in front of the posting title as a step down. "Senior Consultant"
 * prints "Consultant"; nothing else may precede the run.
 */
const HEADLINE_STEP_DOWN_WORDS: ReadonlySet<string> = new Set(["senior", "junior", "lead", "principal", "staff"])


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
  // No meaningful word means no claim to support (and a title such as "The" that says nothing). Stop words
  // are kept in `wanted` because they must match, but they never make a title meaningful (R12).
  const wantedMeaningful = wanted.filter((word) => !STOP_WORDS.has(word))
  if (wantedMeaningful.length === 0) return { headline: null, missing: 0 }
  // Every profile segment is its own title, and words never combine across segments (Revision 1, R5). The
  // relation cut and the trailing period run before the match (Revision 3, R18). An approved alternate is one
  // extra single title as the owner wrote it, so it is not cut, split or trimmed.
  const approved = approvedTitles.map(tokensOf).filter((title) => title.length > 0)
  const titles = [
    ...profileTitles.flatMap((title) => titleSegments(relationCut(title))).map(profileTitleTokens).filter((title) => title.length > 0),
    ...approved,
  ]
  let missing = wantedMeaningful.length
  for (const title of titles) missing = Math.min(missing, uncovered(title, wantedMeaningful))
  // An owner-approved alternate is one exact title the owner wrote, so it still supports a posting title
  // that R5 splits into two segments ("Head of Research & Development", 3h).
  if (approved.some((title) => supported(title, wanted))) return { headline: printed, missing: 0 }
  // More than one segment in the posting title is two roles, or a role plus a location, never one title.
  // Revision 2, M1: this runs before matching, so a supported multi-segment title never prints.
  if (titleSegments(printed).length > 1) return { headline: null, missing }
  for (const title of titles) if (supported(title, wanted)) return { headline: printed, missing: 0 }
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
 * Revision 3, R18: the profile title up to the first relation word that introduces more text. A relation
 * word that ends the title is part of the title ("Head of Sustainability Reporting" stays whole, so the
 * posting title is not its tail and nothing prints).
 */
function relationCut(text: string): string {
  for (const match of text.matchAll(TITLE_RELATION)) {
    const at = match.index ?? 0
    if (/\S/u.test(text.slice(at + match[0].length))) return text.slice(0, at)
  }
  return text
}

/** Revision 3, R18: one profile segment's tokens, with its trailing period (a date, a level) removed. */
function profileTitleTokens(segment: string): string[] {
  return trimTrailingPeriod(tokensOf(segment))
}

/**
 * Revision 3, R18: from the end of the title, remove the period tokens (numbers, levels, months, "present"),
 * and the one word that may lead them ("from 2023"). "Head of Finance from 2023" reads "head of finance".
 */
function trimTrailingPeriod(tokens: readonly string[]): string[] {
  const out = [...tokens]
  let removed = false
  while (out.length > 0 && isPeriodToken(out[out.length - 1]!)) {
    out.pop()
    removed = true
  }
  const lead = out.at(-1)
  if (removed && lead !== undefined && TITLE_PERIOD_LEAD_WORDS.has(lead)) out.pop()
  return out
}

function isPeriodToken(token: string): boolean {
  return /^\p{N}+$/u.test(token) || TITLE_PERIOD_WORDS.has(token) || MONTH_AND_DAY_NAMES.has(token)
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
 * A title's tokens, compared the way the posting and the profile spell them: `normaliseForAts`, sr to
 * senior and jr to junior, plurals singularised, acronyms as written. Stop words are tokens here (Revision
 * 2, R12); `uncovered` takes only the meaningful ones.
 */
function tokensOf(text: string): string[] {
  return normaliseForAts(text)
    .split(" ")
    .filter((word) => word !== "")
    .map((word) => (word === "sr" ? "senior" : word === "jr" ? "junior" : word))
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

/**
 * True when one profile segment supports the posting title (Revision 3, R18): for some join variant of each
 * side, the segment is a run of step-down words followed by the posting title's tokens exactly, with nothing
 * after them. The join rule is applied on both sides, so "frontend" is one run of "front end" and the reverse.
 */
function supported(title: readonly string[], wanted: readonly string[]): boolean {
  const titles = variants(title)
  return variants(wanted).some((run) => titles.some((candidate) => runEnds(candidate, run)))
}

/** True when `run` is the tail of `available` and every word before it is a step-down word (R18). */
function runEnds(available: readonly string[], run: readonly string[]): boolean {
  if (run.length > available.length) return false
  const lead = available.length - run.length
  for (let offset = 0; offset < run.length; offset += 1) {
    if (available[lead + offset] !== run[offset]) return false
  }
  return available.slice(0, lead).every((word) => HEADLINE_STEP_DOWN_WORDS.has(word))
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
