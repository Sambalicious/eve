import { factClaimsMissing } from "../career-profile/claim-check.js"
import { type DocumentContent, type DocumentLine, linesOf } from "./document-model.js"

export type ClaimFailureReason = "unsupported_claim" | "unknown_fact" | "no_fact"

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
 * `facts` must hold the approved version's facts only; a draft fact ID is
 * therefore "unknown_fact".
 */
export function validateDocument(
  content: DocumentContent,
  facts: ReadonlyMap<string, string>,
  target: LetterTarget | null = null
): DocumentValidation {
  const allowed = target === null ? "" : ` ${target.employer} ${target.roleTitle}`
  for (const line of linesOf(content)) {
    const failure = checkLine(line, facts, allowed)
    if (failure) return failure
  }
  return { ok: true }
}

function checkLine(line: DocumentLine, facts: ReadonlyMap<string, string>, allowed: string): DocumentValidation | null {
  if (line.factIds.some((id) => !facts.has(id))) return { ok: false, reason: "unknown_fact", claim: line.text, unsupported: [] }
  const support = line.factIds.map((id) => facts.get(id) ?? "").join(". ") + allowed
  const unsupported = factClaimsMissing(line.text, support, { documentWords: true })
  if (unsupported.length === 0) return null
  if (line.factIds.length === 0) return { ok: false, reason: "no_fact", claim: line.text, unsupported }
  return { ok: false, reason: "unsupported_claim", claim: line.text, unsupported }
}
