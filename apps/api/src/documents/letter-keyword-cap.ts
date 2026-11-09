/**
 * Rule 3 (EPIC-0012), Revision 1 R7: the cover letter holds at most three mentions of one keyword (owner
 * decision D4). Stuffing never blocks: from the fourth mention on, the sentence that holds it is dropped
 * while its paragraph keeps at least one sentence, so the letter still reads and no claim check changes.
 *
 * Only the body paragraphs are counted and trimmed. The greeting, opening, closing line and sign-off are
 * backend text, not model lines: a keyword there is neither counted nor changed.
 *
 * A mention is one sentence the keyword appears in, matched with the resume's whole-word matcher
 * (`containsKeyword`), so aliases count like the keyword itself and two forms of one keyword count once.
 */
import { type AtsKeyword, containsKeyword, normaliseForAts } from "../ats/ats-score.js"
import { sentencesOf } from "./company-direction.js"
import type { CoverLetterContent } from "./document-model.js"

/** At most this many mentions of one keyword in a letter's body paragraphs (owner decision D4). */
export const LETTER_KEYWORD_LIMIT = 3

export type LetterKeywordCap = Readonly<{
  letter: CoverLetterContent
  /** Keyword mentions counted in the body paragraphs before any sentence was dropped. */
  mentions: number
  /** Body sentences dropped because their keyword was already at the limit. */
  dropped: number
}>

/** Drops the body sentences holding the fourth and later mentions of a keyword. Never blocks. */
export function capLetterKeywords(letter: CoverLetterContent, keywords: readonly AtsKeyword[]): LetterKeywordCap {
  const distinct = distinctKeywords(keywords)
  // Mentions kept so far, per normalised keyword form. A dropped sentence is not counted: the cap is
  // already reached, so every later sentence holding that keyword is dropped as well.
  const counted = new Map<string, number>()
  let mentions = 0
  let dropped = 0
  const paragraphs = letter.paragraphs.map((paragraph) => {
    const sentences = sentencesOf(paragraph.text)
    const kept: string[] = []
    let cut = 0
    for (const sentence of sentences) {
      const holding = keywordsIn(sentence, distinct)
      mentions += holding.length
      if (holding.some((keyword) => atLimit(counted, keyword))) {
        cut += 1
        continue
      }
      for (const keyword of holding) countMention(counted, keyword)
      kept.push(sentence)
    }
    if (kept.length === 0) {
      // A paragraph always keeps a sentence, so the only sentence of a paragraph stays even at the cap.
      const only = sentences[0] ?? paragraph.text
      for (const keyword of keywordsIn(only, distinct)) countMention(counted, keyword)
      kept.push(only)
      cut = Math.max(0, cut - 1)
    }
    if (cut === 0) return paragraph
    dropped += cut
    return { ...paragraph, text: kept.join(" ") }
  })
  return { letter: { ...letter, paragraphs }, mentions, dropped }
}

function keywordsIn(sentence: string, keywords: readonly AtsKeyword[]): string[] {
  const normalised = normaliseForAts(sentence)
  return keywords.filter(({ keyword }) => containsKeyword(normalised, keyword)).map(({ keyword }) => keyword)
}

function atLimit(counted: ReadonlyMap<string, number>, keyword: string): boolean {
  return (counted.get(normaliseForAts(keyword)) ?? 0) >= LETTER_KEYWORD_LIMIT
}

function countMention(counted: Map<string, number>, keyword: string): void {
  const form = normaliseForAts(keyword)
  counted.set(form, (counted.get(form) ?? 0) + 1)
}

function distinctKeywords(keywords: readonly AtsKeyword[]): AtsKeyword[] {
  const seen = new Set<string>()
  return keywords.filter(({ keyword }) => {
    const form = normaliseForAts(keyword)
    if (seen.has(form)) return false
    seen.add(form)
    return true
  })
}
