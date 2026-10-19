import type { CoverLetterStatus, DocumentFailure, DocumentKind } from "./application"

/** Copy from design-spec.r4.md (F5, C-DOC-1 to C-DOC-4, status vocabulary). Exact strings. */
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
  /** Status vocabulary "Prepared for you" (info, FileCheck). */
  preparedForYou: "Prepared for you",
  /** Status vocabulary "Submitting / Checking / Drafting": generation reads "Generating". */
  generating: "Generating",
  /** Same as the contract's contact_details_missing message. */
  contactMissing: "Add your name to your contact details before generating documents.",
  /** Same as the contract's application_not_eligible message. */
  notEligible: "Only a ranked Job Posting with a strong Match can become an Application.",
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

/**
 * OPEN[designer] FE4-3: no copy for generation failures. These follow the
 * slice 3 "Not checked: …" lines in tone.
 */
export const documentFailureLine: Record<DocumentFailure, string> = {
  not_approved: "Documents weren't generated: Anthropic isn't approved yet.",
  not_configured: "Documents weren't generated: the Anthropic API key isn't configured on the server.",
  provider_error: "Documents weren't generated: Anthropic didn't answer. Try again later.",
  invalid_output: "Documents weren't generated: the AI answer couldn't be used. Try again later.",
  timed_out: "Documents weren't generated: it took too long. Try again later.",
  no_career_profile: "Documents weren't generated: approve your Career Profile first.",
  render_check_failed: "Documents weren't generated: the PDF text didn't match its source. Try again later.",
}
