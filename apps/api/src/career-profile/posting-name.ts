import { QUALIFICATION_WORDS, claimWords, statesNumber } from "./claim-check.js"

/** Longest role title or employer name the backend writes into a letter sentence (SEC-410). */
export const LETTER_NAME_MAX_LENGTH = 80
/** Longest role title or employer name stored at ingestion (SEC-410). */
export const STORED_NAME_MAX_LENGTH = 200

// Control, format and line/paragraph separator characters, and every default-ignorable code point.
const NON_PRINTING = /[\p{Cc}\p{Cf}\p{Zl}\p{Zp}]|\p{Default_Ignorable_Code_Point}/gu

/**
 * SEC-410, at ingestion: one line, no control or invisible characters, single
 * spaces, at most STORED_NAME_MAX_LENGTH characters. Empty becomes null.
 */
export function cleanPostingName(raw: string | null | undefined): string | null {
  if (raw == null) return null
  const line = raw.replace(NON_PRINTING, " ").replace(/\s+/gu, " ").trim().slice(0, STORED_NAME_MAX_LENGTH).trim()
  return line === "" ? null : line
}

// Sentence punctuation that could end the backend's sentence and start another.
const SENTENCE_PUNCTUATION = /[.!?;:\u2026\u3002\uff01\uff1f\uff1b\uff1a]/u
// First-person and biography words: a name never states something about the Candidate.
const BIOGRAPHY_WORDS = new Set([
  "i", "me", "my", "mine", "myself", "i'm", "i've", "im", "ive",
  "former", "formerly", "previously", "ex", "hold", "holds", "held", "led", "years", "experience", "hired", "worked",
])

/**
 * SEC-410: the posting's role or company as the backend may write it into the
 * greeting, opening and closing, or null for the generic sentence. Rejected:
 * empty, a newline or other non-printing character in the raw value, more than
 * LETTER_NAME_MAX_LENGTH characters, sentence punctuation, any number or date,
 * a qualification word, or a first-person or biography word. Title and skill
 * words ("Senior", "React") stay allowed: in "I am applying for the … role"
 * they name the posting, not the Candidate (deviation from the finding's
 * "claim words" rule, which would drop every normal role title).
 */
export function letterName(raw: string | null | undefined): string | null {
  if (raw == null) return null
  if (/[\p{Cc}\p{Cf}\p{Zl}\p{Zp}]/u.test(raw.replace(/[\t ]/g, "")) || /\p{Default_Ignorable_Code_Point}/u.test(raw)) return null
  const name = raw.replace(/\s+/gu, " ").trim()
  if (name === "" || name.length > LETTER_NAME_MAX_LENGTH) return null
  if (SENTENCE_PUNCTUATION.test(name) || statesNumber(name)) return null
  const words = claimWords(name)
  if (words.some((word) => QUALIFICATION_WORDS.has(word) || BIOGRAPHY_WORDS.has(word))) return null
  return name
}
