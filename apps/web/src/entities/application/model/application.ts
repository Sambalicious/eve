/** Application and its Tailored Documents as the dashboard uses them (CONTEXT.md: Application, Tailored Document). */

export type ApplicationState = "prepared" | "generating" | "documents_ready" | "documents_blocked" | "documents_failed"

export type DocumentKind = "resume" | "cover_letter"

export type DocumentFailure =
  | "not_approved"
  | "not_configured"
  | "provider_error"
  | "invalid_output"
  | "timed_out"
  | "no_career_profile"
  | "render_check_failed"
  | "storage_error"
  | "interrupted"

export type CoverLetterStatus = "not_submitted" | "uploaded" | "no_field"

export interface DocumentFiles {
  readonly kind: DocumentKind
  readonly careerProfileVersion: number
  readonly createdAt: string
  /** Same-origin `/v1/...` paths. */
  readonly pdfUrl: string
  readonly docxUrl: string
}

export interface TailoredDocument extends DocumentFiles {
  /** Rendered text in reading order, for the accessible text preview. */
  readonly previewText: readonly string[]
}

export interface Application {
  readonly id: string
  readonly jobPostingId: string
  readonly company: string | null
  readonly roleTitle: string | null
  readonly requisitionId: string
  readonly applicationUrl: string
  readonly state: ApplicationState
  readonly careerProfileVersion: number | null
  readonly blocked: { readonly document: DocumentKind; readonly claim: string | null } | null
  readonly failure: DocumentFailure | null
  readonly coverLetterStatus: CoverLetterStatus
  readonly createdAt: string
  /** Last change to the row. */
  readonly updatedAt: string
  /** Set once the Candidate deleted the detailed records (AC 10.3): the row is then the minimal record. */
  readonly detailsDeletedAt: string | null
  /**
   * v1.16.0 (E5.2): the WAT date (`YYYY-MM-DD`) automatic expiry deletes the
   * detailed records on. Null once they are deleted; undefined when an older
   * api did not send it ("unknown", not "deleted").
   */
  readonly expiresOn: string | null | undefined
}

export interface ApplicationDetail extends Application {
  readonly documents: readonly TailoredDocument[]
}

export interface DocumentsListRow {
  readonly applicationId: string
  readonly company: string | null
  readonly roleTitle: string | null
  readonly requisitionId: string
  readonly coverLetterStatus: CoverLetterStatus
  readonly resume: DocumentFiles | null
  readonly coverLetter: DocumentFiles | null
}

/** "Senior Frontend Engineer at Acme", falling back to whichever part exists, then the requisition ID. */
export function applicationName(app: Pick<Application, "roleTitle" | "company" | "requisitionId">): string {
  if (app.roleTitle && app.company) return `${app.roleTitle} at ${app.company}`
  return app.roleTitle ?? app.company ?? app.requisitionId
}

/** Same-origin download path of a Tailored Document (api-contract v1.5.0). */
export function documentDownloadUrl(id: string, kind: DocumentKind, format: "pdf" | "docx"): string {
  return `/v1/applications/${encodeURIComponent(id)}/documents/${kind === "resume" ? "resume" : "cover-letter"}.${format}`
}
