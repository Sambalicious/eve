import { factClaimsMissing } from "../career-profile/claim-check.js"
import { containsContactDetail } from "./contact-detail.js"
import { type ContactHeader, type DocumentContent, type DocumentLine, linesOf } from "./document-model.js"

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
  contact: ContactHeader | null = null
): DocumentValidation {
  for (const line of linesOf(content)) {
    const failure = checkLine(line, facts, target, contact)
    if (failure) return failure
  }
  return { ok: true }
}

function checkLine(line: DocumentLine, facts: ReadonlyMap<string, string>, target: LetterTarget | null, contact: ContactHeader | null): DocumentValidation | null {
  if (containsContactDetail(line.text, contact)) return { ok: false, reason: "contact_detail", claim: line.text, unsupported: [] }
  if (line.factIds.some((id) => !facts.has(id))) return { ok: false, reason: "unknown_fact", claim: line.text, unsupported: [] }
  if (target !== null && namesTarget(line.text, target)) return { ok: false, reason: "names_target", claim: line.text, unsupported: [] }
  const support = line.factIds.map((id) => facts.get(id) ?? "").join(". ")
  const unsupported = factClaimsMissing(line.text, support, { documentWords: true })
  if (unsupported.length === 0) return null
  if (line.factIds.length === 0) return { ok: false, reason: "no_fact", claim: line.text, unsupported }
  return { ok: false, reason: "unsupported_claim", claim: line.text, unsupported }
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
