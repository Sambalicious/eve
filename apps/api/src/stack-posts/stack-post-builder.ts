import { STACK_POST_SNIPPET_MAX, STACK_POST_TITLE_MAX, normaliseTechnologyName } from "@eve/contracts"

import { decodeEntities } from "../discovery/sources/discovered-posting.js"
import { nameAppearsInQuote } from "../discovery/technology-extraction.js"
import type { RawEntry } from "./alert-feed-parser.js"
import { type StackPostTarget, stackPostTarget } from "./stack-post-target.js"

/** Pure: raw feed entries to the rows Eve stores (AC 5.1-5.7). No I/O, no AI. */
export type CandidateStackPost = StackPostTarget &
  Readonly<{
    title: string
    snippet: string
    publishedAt: Date | null
    matchedTechnologies: readonly string[]
  }>

export type MatchCriteria = Readonly<{ frameworks: readonly string[]; technologies: readonly string[] }>

const EARLIEST_DATE = Date.UTC(2000, 0, 1)
const ONE_DAY_MS = 24 * 60 * 60 * 1000

/**
 * Feed HTML to text. Unlike `htmlToText`, inline tags (`<b>`, `<i>`) are
 * removed without adding a space, so "<b>React</b>," stays "React,"; block
 * tags become a space. Entities are decoded after the tags are gone, so an
 * escaped `&lt;script&gt;` stays visible text.
 */
function feedHtmlToText(html: string): string {
  return decodeEntities(
    html
      .replace(/<\s*(script|style)[^>]*>[\s\S]*?<\s*\/\s*\1\s*>/gi, " ")
      .replace(/<\s*\/?\s*(br|p|div|li|ul|ol|h\d|tr|td|table|blockquote)\b[^>]*>/gi, " ")
      .replace(/<[^>]*>/g, "")
  )
}

/** AC 5.5: plain text, whitespace collapsed, capped in code points after cleaning. */
export function plainText(raw: string, isHtml: boolean, max: number): string {
  const text = (isHtml ? feedHtmlToText(raw) : decodeEntities(raw)).replace(/\s+/gu, " ").trim()
  const codePoints = Array.from(text)
  return codePoints.length > max ? codePoints.slice(0, max).join("") : text
}

/** AC 5.7: a finite date from 2000-01-01 to one day after `now`, else null. */
export function feedDate(value: string | null, now: Date): Date | null {
  if (!value) return null
  const time = Date.parse(value)
  if (!Number.isFinite(time) || time < EARLIEST_DATE || time > now.getTime() + ONE_DAY_MS) return null
  return new Date(time)
}

/**
 * AC 5.6: Job criteria entries, Frameworks then Technologies, found as whole
 * tokens through the EPIC-0004 alias table, in the entered form, each once.
 */
export function matchTechnologies(criteria: MatchCriteria, title: string, snippet: string): string[] {
  const text = `${title} \n ${snippet}`
  const seen = new Set<string>()
  const matched: string[] = []
  for (const entry of [...criteria.frameworks, ...criteria.technologies]) {
    const key = normaliseTechnologyName(entry)
    if (key === "" || seen.has(key)) continue
    if (nameAppearsInQuote(entry, text)) {
      seen.add(key)
      matched.push(entry)
    }
  }
  return matched
}

/** Keeps LinkedIn posts and articles only; the first entry wins for a repeated canonical URL (AC 5.3). */
export function toStackPosts(entries: readonly RawEntry[], criteria: MatchCriteria, now: Date): CandidateStackPost[] {
  const posts: CandidateStackPost[] = []
  const seen = new Set<string>()
  for (const entry of entries) {
    const target = stackPostTarget(entry.link)
    if (!target || seen.has(target.canonicalUrl)) continue
    seen.add(target.canonicalUrl)
    const title = plainText(entry.title, entry.titleIsHtml, STACK_POST_TITLE_MAX)
    const snippet = plainText(entry.snippet, entry.snippetIsHtml, STACK_POST_SNIPPET_MAX)
    posts.push({
      ...target,
      title,
      snippet,
      publishedAt: feedDate(entry.published, now) ?? feedDate(entry.updated, now),
      matchedTechnologies: matchTechnologies(criteria, title, snippet),
    })
  }
  return posts
}
