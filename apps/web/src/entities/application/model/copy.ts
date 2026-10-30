import type { CoverLetterStatus, DocumentFailure, DocumentKind } from "./application"

/** Copy from design-spec.r4.md (F5, C-DOC-1 to C-DOC-31, status vocabulary). Exact strings. */
export const applicationCopy = {
  documentsHeading: "Documents",
  documentsPageTitle: "Documents",
  tabs: { resume: "Resume", cover_letter: "Cover letter" } satisfies Record<DocumentKind, string>,
  downloadPdf: "Download PDF",
  downloadDocx: "Download DOCX",
  openPdf: "Open PDF",
  /** Header item, AC 5.1 r2. */
  profileVersion: (n: number) => `Career Profile version ${n}`,
  /** C-DOC-1, C-DOC-2. */
  coverLetterUploaded: "Uploaded with the Application.",
  coverLetterNotUploaded: "Not uploaded. The form had no cover letter field. Stored here for your records.",
  /** Short forms for the Documents table. */
  coverLetterShort: { uploaded: "Uploaded", no_field: "Not uploaded" },
  /** C-DOC-3. */
  blocked: {
    title: "Document blocked",
    text: (document: DocumentKind) =>
      `The ${document === "resume" ? "resume" : "cover letter"} included a claim with no matching Career Profile fact, so this Application didn't go ahead.`,
    claim: (claim: string) => `Claim: "${claim}"`,
  },
  /** C-DOC-4. */
  empty: {
    title: "No Tailored Documents yet",
    text: "Each Application gets its own resume and cover letter, generated from your approved Career Profile.",
  },
  /** C-DOC-5 to C-DOC-8: status badges. */
  badge: {
    preparedForYou: "Prepared for you",
    generating: "Generating",
    blocked: "Document blocked",
    failed: "Not generated",
  },
  /** C-DOC-11: label, and the accessible name with the posting. */
  prepare: "Prepare documents",
  prepareFor: (role: string, company: string) => `Prepare documents for ${role} at ${company}`,
  /** Apply anyway: the same action on a skipped or excluded posting. */
  prepareAnyway: "Prepare documents anyway",
  prepareAnywayFor: (role: string, company: string) => `Prepare documents anyway for ${role} at ${company}`,
  /** C-DOC-12. */
  noDocumentsYet: "No documents yet. Generate a resume and cover letter for this posting from your approved Career Profile.",
  /** C-DOC-13. */
  generate: "Generate documents",
  generateAgain: "Generate again",
  starting: "Starting…",
  /** C-DOC-14. */
  writing: "Writing your resume and cover letter. This usually takes under a minute.",
  /** C-DOC-15. */
  emptyTab: (kind: DocumentKind) => `No ${kind === "resume" ? "resume" : "cover letter"} for this Application yet.`,
  /** C-DOC-16. */
  previewFailed: "The preview couldn't load. The downloads below still work.",
  /** C-DOC-17. */
  coverLetterStatusHeader: "Cover letter status",
  /** C-DOC-30 and C-DOC-31. */
  contactMissing: "Add your name to your contact details before generating documents. Nothing was sent.",
  addContactDetails: "Add contact details",
  /** Same as the contract's application_not_eligible message. */
  notEligible: "This Job Posting is still being checked or couldn't be checked, so it can't become an Application yet.",
  notFound: {
    title: "Not found",
    text: "This Application doesn't exist or its records were cleared.",
  },
} as const

/** Cover letter line under its tab, or null before submission (slice 5 sets it). */
export function coverLetterLine(status: CoverLetterStatus): string | null {
  if (status === "uploaded") return applicationCopy.coverLetterUploaded
  if (status === "no_field") return applicationCopy.coverLetterNotUploaded
  return null
}

/** What the Candidate can do about a failure: generate again, or follow a link. */
export type FailureAction =
  | { readonly kind: "generate" }
  | { readonly kind: "link"; readonly label: string; readonly to: string }
  | { readonly kind: "none" }

export interface FailureCopy {
  readonly line: string
  /** Muted second line (C-DOC-28 only). */
  readonly detail: string | null
  readonly action: FailureAction
}

const GENERATE: FailureAction = { kind: "generate" }

/** C-DOC-20 to C-DOC-29 (design-spec.r4.md), one per `failure` value. */
export const documentFailureCopy: Record<DocumentFailure, FailureCopy> = {
  not_approved: {
    line: "Documents weren't generated: Anthropic isn't approved, so nothing was sent.",
    detail: null,
    action: { kind: "link", label: "Review and approve", to: "/privacy#ai-provider" },
  },
  not_configured: {
    line: "Documents weren't generated: the Anthropic API key is missing on the server, so nothing was sent. Add it to the server's environment, then generate again.",
    detail: null,
    action: { kind: "none" },
  },
  provider_error: { line: "Documents weren't generated: Anthropic didn't answer. Try again in a few minutes.", detail: null, action: GENERATE },
  invalid_output: {
    line: "Documents weren't generated: Anthropic's reply couldn't be turned into a resume and cover letter, so nothing was kept. Generate again.",
    detail: null,
    action: GENERATE,
  },
  timed_out: { line: "Documents weren't generated: Anthropic took too long. Try again in a few minutes.", detail: null, action: GENERATE },
  no_career_profile: {
    line: "Documents weren't generated: you don't have an approved Career Profile yet.",
    detail: null,
    action: { kind: "link", label: "Go to Career Profile", to: "/profile" },
  },
  render_check_failed: {
    line: "Documents weren't generated: the PDF's text didn't match what was written, so it wasn't kept. Generate again.",
    detail: null,
    action: GENERATE,
  },
  storage_error: {
    line: "Couldn't save your documents on the server. Nothing was lost; try again later.",
    detail: "Your Career Profile and this posting are fine. The server's storage needs fixing, so another try may fail the same way until it is.",
    action: GENERATE,
  },
  interrupted: {
    line: "Documents weren't generated: the server restarted while they were being written. Nothing was lost.",
    detail: null,
    action: GENERATE,
  },
}

/** C-DOC-27: any failure without its own copy, including `documents_failed` with no reason. */
export const UNKNOWN_FAILURE: FailureCopy = { line: "Documents weren't generated. Generate again.", detail: null, action: GENERATE }

export function failureCopy(failure: DocumentFailure | null): FailureCopy {
  return (failure && documentFailureCopy[failure]) ?? UNKNOWN_FAILURE
}
