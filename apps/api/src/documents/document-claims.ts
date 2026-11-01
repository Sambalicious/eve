import { factClaimsMissing, numbersIn } from "../career-profile/claim-check.js"
import { containsContactDetail } from "./contact-detail.js"
import { type ContactHeader, type CoverLetterContent, type DocumentContent, type DocumentLine, type ResumeContent, linesOf } from "./document-model.js"

export type ClaimFailureReason = "unsupported_claim" | "unknown_fact" | "no_fact" | "contact_detail" | "names_target"

export type DocumentValidation =
  | Readonly<{ ok: true }>
  | Readonly<{
      ok: false
      reason: ClaimFailureReason
      /** The document line that failed, shown in C-DOC-3 as "Claim: …". */
      claim: string
      /** The words or numbers in it that no cited fact supports. */
      unsupported: string[]
    }>

/** What a cover letter may name without a fact: the employer and role it is addressed to. */
export type LetterTarget = Readonly<{ employer: string; roleTitle: string }>

/**
 * AC 5.3, in code: every line must cite approved Career Profile facts, and
 * every claim in it (number, date, capitalised word, and the lower-case
 * skills, titles and qualifications in DOCUMENT_CLAIM_WORDS) must appear in
 * the text of the facts it cites. Rephrasing and reordering pass because only
 * claims are compared (claim-check). The first failing line blocks the whole
 * document and is returned.
 *
 * SEC-403 r2: in a cover letter, a model line that names the target employer
 * or role title is blocked (`names_target`), with no context exemption. The
 * backend's greeting, opening, closing line and sign-off are not model lines
 * (`linesOf` returns the body paragraphs only) and are not validated.
 *
 * SEC-401: a line with an email, a phone number or an identifying contact line
 * is blocked (`contact_detail`).
 *
 * `facts` must hold the approved version's facts only; a draft fact ID is
 * therefore "unknown_fact".
 */
export function validateDocument(
  content: DocumentContent,
  facts: ReadonlyMap<string, string>,
  target: LetterTarget | null = null,
  contact: ContactHeader | null = null,
  meaningChecked: ReadonlySet<string> = new Set()
): DocumentValidation {
  for (const line of linesOf(content)) {
    const failure = checkLine(line, facts, target, contact, meaningChecked)
    if (failure) return failure
  }
  return { ok: true }
}

/**
 * Resume lines only: a tailored bullet that fails the claim check falls back to the approved wording of
 * the first fact it cites, which passes by construction, instead of blocking the whole resume; a failing
 * summary or skills line is dropped. A
 * fallback that would repeat a line already in its list is dropped. Lines with unknown or no facts, a
 * contact detail, or a fallback that still fails are left alone, so `validateDocument` blocks them as
 * before. Headings are never changed. Cover letters keep the whole-document block.
 *
 * `facts`: the validation map (fact text plus its section heading); `wording`: each fact's own text.
 */
export function fallBackToFactWording(
  resume: ResumeContent,
  facts: ReadonlyMap<string, string>,
  wording: ReadonlyMap<string, string>,
  contact: ContactHeader | null,
  meaningChecked: ReadonlySet<string> = new Set()
): Readonly<{ resume: ResumeContent; replaced: number }> {
  let replaced = 0
  // Bullets fall back to their fact's wording; a summary or skills line that fails is dropped, as a
  // role's fact would read wrongly there.
  const repair = (lines: readonly DocumentLine[], mode: "fallback" | "drop" = "fallback"): DocumentLine[] => {
    const out: DocumentLine[] = []
    for (const line of lines) {
      const failure = checkLine(line, facts, null, contact, meaningChecked)
      const first = line.factIds[0]
      const original = first === undefined ? undefined : wording.get(first)
      if (failure === null || failure.ok || failure.reason !== "unsupported_claim" || first === undefined || original === undefined) {
        out.push(line)
        continue
      }
      // First keep the line's own sentences that pass; only when none does, use the fact's wording.
      const trimmed = supportedSentences(line, facts, contact)
      if (trimmed !== null) {
        replaced += 1
        out.push(trimmed)
        continue
      }
      if (mode === "drop") {
        replaced += 1
        continue
      }
      const fallback: DocumentLine = { text: original, factIds: [first] }
      if (checkLine(fallback, facts, null, contact) !== null) {
        out.push(line)
        continue
      }
      replaced += 1
      // Skip a fallback that repeats a bullet already kept, but never leave the list empty.
      if (!out.some((kept) => kept.text === fallback.text) || out.length === 0) out.push(fallback)
    }
    return out
  }
  return {
    resume: {
      ...resume,
      summary: repair(resume.summary, "drop"),
      experience: resume.experience.map((entry) => ({ ...entry, bullets: repair(entry.bullets) })),
      skills: repair(resume.skills, "drop"),
      education: resume.education,
    },
    replaced,
  }
}

/**
 * Lines worth a meaning check: they fail the word check only on lower-case wording, so every number,
 * listed skill, title, qualification and capitalised name in them already comes from their cited facts,
 * and they cite only known facts, hold no contact detail and don't name the target. Everything else is
 * decided by code alone.
 */
export function needsMeaningCheck(line: DocumentLine, facts: ReadonlyMap<string, string>, target: LetterTarget | null, contact: ContactHeader | null): boolean {
  if (line.factIds.length === 0) return false
  const strict = checkLine(line, facts, target, contact)
  if (strict === null || strict.ok || strict.reason !== "unsupported_claim") return false
  return checkLine(line, facts, target, contact, new Set([line.text])) === null
}

/**
 * Cover letters: a paragraph that fails the claim check keeps only its sentences that pass on their own
 * (an added "Leadership is a skill I rely on." goes, the facts around it stay). A paragraph with no
 * passing sentence is dropped while at least one paragraph remains; otherwise it is kept and
 * `validateDocument` blocks the letter as before. Names-target, contact and unknown-fact failures are
 * never trimmed.
 */
export function dropUnsupportedSentences(
  letter: CoverLetterContent,
  facts: ReadonlyMap<string, string>,
  target: LetterTarget,
  contact: ContactHeader | null,
  meaningChecked: ReadonlySet<string> = new Set()
): Readonly<{ letter: CoverLetterContent; dropped: number }> {
  let dropped = 0
  const kept: DocumentLine[] = []
  letter.paragraphs.forEach((paragraph, index) => {
    const failure = checkLine(paragraph, facts, target, contact, meaningChecked)
    if (failure === null || failure.ok || failure.reason !== "unsupported_claim") {
      kept.push(paragraph)
      return
    }
    const trimmed = supportedSentences(paragraph, facts, contact, target)
    dropped += 1
    if (trimmed !== null) kept.push(trimmed)
    else if (kept.length === 0 && index === letter.paragraphs.length - 1) kept.push(paragraph)
  })
  return { letter: { ...letter, paragraphs: kept }, dropped }
}

/** The line's sentences that pass the claim check alone, joined, or null when none does or nothing was cut. */
function supportedSentences(line: DocumentLine, facts: ReadonlyMap<string, string>, contact: ContactHeader | null, target: LetterTarget | null = null): DocumentLine | null {
  // Split after ".", "!" or "?" before a capital, but not after an abbreviation ("e.g.", "U.S.", "Dr.").
  const sentences = line.text.split(/(?<![A-Za-z]\.[A-Za-z]\.)(?<!\b(?:e\.g|i\.e|etc|vs|Dr|Mr|Mrs|Ms|St|Inc|Ltd|Co|No|[A-Z]))(?<=[.!?])\s+(?=[A-Z])/)
  if (sentences.length < 2) return null
  const passing = sentences.filter((sentence) => checkLine({ text: sentence, factIds: line.factIds }, facts, target, contact) === null)
  if (passing.length === 0 || passing.length === sentences.length) return null
  const joined: DocumentLine = { text: passing.join(" "), factIds: line.factIds }
  return checkLine(joined, facts, target, contact) === null ? joined : null
}

function checkLine(
  line: DocumentLine,
  facts: ReadonlyMap<string, string>,
  target: LetterTarget | null,
  contact: ContactHeader | null,
  meaningChecked: ReadonlySet<string> = new Set()
): DocumentValidation | null {
  if (containsContactDetail(line.text, contact)) return { ok: false, reason: "contact_detail", claim: line.text, unsupported: [] }
  if (line.factIds.some((id) => !facts.has(id))) return { ok: false, reason: "unknown_fact", claim: line.text, unsupported: [] }
  if (target !== null && namesTarget(line.text, target)) return { ok: false, reason: "names_target", claim: line.text, unsupported: [] }
  const support = line.factIds.map((id) => facts.get(id) ?? "").join(". ")
  const unsupported = factClaimsMissing(line.text, support, { documentWords: true, meaningChecked: meaningChecked.has(line.text) })
  if (unsupported.length === 0) {
    const cited = line.factIds.map((id) => facts.get(id) ?? "")
    if (numbersFromOneFact(line.text, cited)) return null
    return { ok: false, reason: "unsupported_claim", claim: line.text, unsupported: numbersIn(line.text) }
  }
  if (line.factIds.length === 0) return { ok: false, reason: "no_fact", claim: line.text, unsupported }
  return { ok: false, reason: "unsupported_claim", claim: line.text, unsupported }
}

/**
 * CR4-01 (Candidate default): a line's numbers must all come from a single
 * cited fact, in the order that fact states them, so a swapped number ("from 3
 * weeks to 2 days") or one borrowed from another fact ("from 6 weeks") blocks.
 *
 * Deviation, recorded in the slice 5 backend report: when the whole line
 * fails, each clause is tried on its own, so "I cut our release cycle from 2
 * weeks to 3 days and mentored 6 junior developers" (two facts, one clause
 * each) still passes. Clauses split only at ";" and at "and", "while",
 * "which", "where" or a comma before a subject pronoun, never at a bare comma,
 * so "from 3 weeks, to 2 days" is still one clause.
 */
function numbersFromOneFact(text: string, cited: readonly string[]): boolean {
  const factNumbers = cited.map(numbersIn)
  const fits = (part: string) => {
    const numbers = numbersIn(part)
    return numbers.length === 0 || factNumbers.some((fact) => isOrderedSubsequence(numbers, fact))
  }
  return fits(text) || clausesOf(text).every(fits)
}

function clausesOf(text: string): string[] {
  return text.split(/;|,?\s+(?:and|while|which|where)\s+|,\s+(?=(?:i|we|he|she|they|it|my|our)\b)/i)
}

function isOrderedSubsequence(numbers: readonly string[], fact: readonly string[]): boolean {
  let at = 0
  for (const value of fact) if (at < numbers.length && numbers[at] === value) at += 1
  return at === numbers.length
}

/**
 * SEC-403 r2: the model never names the target employer or role; the backend
 * writes every sentence that does. A model line names the target when, after
 * folding case, accents, invisible characters and whitespace, it contains the
 * whole employer name or the whole role title as words. Partial use ("Senior",
 * "Staff Engineer" from a longer title) is not exempt either: those words are
 * claims and must come from the cited facts like any other.
 */
export function namesTarget(text: string, target: LetterTarget): boolean {
  const line = ` ${foldWords(text)} `
  return [target.employer, target.roleTitle].some((name) => {
    const words = foldWords(name)
    return words !== "" && line.includes(` ${words} `)
  })
}

/** Lower case, accents and invisible characters removed, every non-letter/digit run as one space. */
function foldWords(text: string): string {
  return text
    .replace(/\p{Default_Ignorable_Code_Point}/gu, "")
    .normalize("NFKD")
    .replace(/\p{M}/gu, "")
    .toLowerCase()
    .replace(/'s\b/g, "")
    .replace(/[^\p{L}\p{N}]+/gu, " ")
    .trim()
}
