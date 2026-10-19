import { factClaimsMissing } from "../career-profile/claim-check.js"
import { containsContactDetail } from "./contact-detail.js"
import { type ContactHeader, type DocumentContent, type DocumentLine, linesOf } from "./document-model.js"

export type ClaimFailureReason = "unsupported_claim" | "unknown_fact" | "no_fact" | "contact_detail"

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
 * SEC-403: the cover letter's target employer and role title are never
 * evidence. Only their whole phrase, where the letter addresses the
 * application ("applying for the <role> role at <employer>", "join <employer>
 * as a <role>"), is removed from the line before checking. Every other
 * occurrence, and every part of them, must come from the cited facts.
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
  const support = line.factIds.map((id) => facts.get(id) ?? "").join(". ")
  const checked = target === null ? line.text : withoutAddressing(line.text, target)
  const unsupported = factClaimsMissing(checked, support, { documentWords: true })
  if (unsupported.length === 0) return null
  if (line.factIds.length === 0) return { ok: false, reason: "no_fact", claim: line.text, unsupported }
  return { ok: false, reason: "unsupported_claim", claim: line.text, unsupported }
}

const ROLE_NOUN = String.raw`(?:role|position|opening|vacancy|job|post)`
const EMPLOYER_LEAD = String.raw`(?:${ROLE_NOUN}\s+(?:at|with)|(?:join|joining|apply\s+to|applying\s+to|application\s+(?:to|at|with)|interest\s+in|team\s+at|hiring\s+team\s+at)(?:\s+the\s+team\s+at)?)`

/**
 * Blanks the whole target phrases where they address the application. Blanked
 * text keeps its length, so sentence starts and offsets are unchanged.
 */
export function withoutAddressing(text: string, target: LetterTarget): string {
  const role = phrase(target.roleTitle)
  const employer = phrase(target.employer)
  let out = text
  const blank = (pattern: RegExp, group: number) => {
    out = out.replace(pattern, (...args: unknown[]) => {
      const match = args[0] as string
      const parts = args.slice(1, -2) as Array<string | undefined>
      const target = parts[group - 1]
      if (!target) return match
      const at = match.lastIndexOf(target)
      return match.slice(0, at) + " ".repeat(target.length) + match.slice(at + target.length)
    })
  }
  if (employer) {
    // "<role noun> at <employer>", "join <employer>", "application to <employer>".
    blank(new RegExp(String.raw`\b${EMPLOYER_LEAD}\s+(${employer})\b`, "gi"), 1)
  }
  if (role) {
    // "<role> role|position", "join <employer> as a <role>".
    blank(new RegExp(String.raw`\b(${role})(?=\s+${ROLE_NOUN}\b)`, "gi"), 1)
    if (employer) blank(new RegExp(String.raw`\b(?:join|joining)\s+(?:${employer}|\s+)\s+as\s+(?:an?\s+|the\s+)?(${role})\b`, "gi"), 1)
  }
  return out
}

/** The phrase as a regex source that matches its words with any spacing; null when empty. */
function phrase(text: string): string | null {
  const words = text.trim().split(/\s+/).filter(Boolean)
  if (words.length === 0) return null
  return words.map((word) => word.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")).join(String.raw`\s+`)
}
