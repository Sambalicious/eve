import {
  APPLICATIONS_PATH,
  applicationDetailSchema,
  applicationDocumentsGeneratePath,
  applicationPath,
  applicationSummarySchema,
  applicationsResponseSchema,
  createApplicationResponseSchema,
  DOCUMENTS_PATH,
  documentsListResponseSchema,
  type ApplicationDetail as ApplicationDetailBody,
  type ApplicationListItem,
  type ApplicationSummary,
  type ApplicationsRetentionFilter,
  type DocumentsListResponse,
  type OverrideDecision as OverrideDecisionBody,
  type TailoredDocument as TailoredDocumentBody,
} from "@eve/contracts"

import { apiRequest } from "@/shared/api"
import type { Application, ApplicationDetail, DocumentFiles, DocumentsListRow } from "../model/application"

/** All Applications (newest first), or with `retention` exactly those due or waiting, earliest expiry first (E5.7). */
export async function fetchApplications(retention: ApplicationsRetentionFilter | null = null): Promise<Application[]> {
  const response = await apiRequest(retention ? `${APPLICATIONS_PATH}?retention=${retention}` : APPLICATIONS_PATH)
  return applicationsResponseSchema.parse(await response.json()).applications.map(toListApplication)
}

export async function fetchApplication(id: string): Promise<ApplicationDetail> {
  const response = await apiRequest(applicationPath(encodeURIComponent(id)))
  return toDetail(applicationDetailSchema.parse(await response.json()))
}

/**
 * `created: false` means the requisition already had an Application; it is returned.
 * v1.24.0 (AA-2.1): `acknowledgement` is the decision the override dialog showed, sent unchanged.
 */
export async function createApplication(
  jobPostingId: string,
  csrfToken: string,
  acknowledgement: Readonly<Omit<OverrideDecisionBody, "violatedRules">> & { readonly violatedRules: readonly string[] } | null = null
): Promise<{ created: boolean; application: Application }> {
  const json = acknowledgement
    ? { jobPostingId, acknowledgement: { confirmed: true as const, decision: { ...acknowledgement, violatedRules: [...acknowledgement.violatedRules] } } }
    : { jobPostingId }
  const response = await apiRequest(APPLICATIONS_PATH, { method: "POST", csrfToken, json })
  const body = createApplicationResponseSchema.parse(await response.json())
  return { created: body.created, application: toApplication(body.application) }
}

export async function generateDocuments(id: string, csrfToken: string): Promise<Application> {
  const response = await apiRequest(applicationDocumentsGeneratePath(encodeURIComponent(id)), { method: "POST", csrfToken })
  return toApplication(applicationSummarySchema.parse(await response.json()))
}

export async function fetchDocumentsList(): Promise<DocumentsListRow[]> {
  const response = await apiRequest(DOCUMENTS_PATH)
  return documentsListResponseSchema.parse(await response.json()).rows.map(toRow)
}

/**
 * Fetches a document with the session cookie and returns its bytes as a Blob.
 * The preview shows it from a `blob:` URL, as the contract advises.
 */
export async function fetchDocumentBlob(url: string): Promise<Blob> {
  const response = await apiRequest(url)
  return response.blob()
}

/** A list row: the Application plus the read-only board fields (C4). */
function toListApplication(body: ApplicationListItem): Application {
  return {
    ...toApplication(body),
    board: {
      submissionState: body.submissionState,
      submissionKind: body.submissionKind,
      sampleState: body.sampleState,
      latestOutcome: body.latestOutcome,
      requestForAction: body.requestForAction,
    },
  }
}

export function toApplication(body: ApplicationSummary): Application {
  return {
    id: body.id,
    jobPostingId: body.jobPostingId,
    company: body.company,
    roleTitle: body.roleTitle,
    requisitionId: body.requisitionId,
    applicationUrl: body.applicationUrl,
    pastedDescription: body.pastedDescription,
    manualOnly: body.manualOnly,
    state: body.state,
    careerProfileVersion: body.careerProfileVersion,
    blocked: body.state === "documents_blocked" && body.blockedDocument ? { document: body.blockedDocument, claim: body.blockedClaim } : null,
    failure: body.failure,
    coverLetterStatus: body.coverLetterStatus,
    createdAt: body.createdAt,
    updatedAt: body.updatedAt,
    detailsDeletedAt: body.detailsDeletedAt ?? null,
    expiresOn: body.expiresOn,
    override: body.override && { ...body.override, violatedRules: body.override.violatedRules && [...body.override.violatedRules] },
  }
}

function toDetail(body: ApplicationDetailBody): ApplicationDetail {
  return {
    ...toApplication(body),
    documents: body.documents.map((d) => ({ ...toFiles(d), previewText: [...d.previewText] })),
    posting: body.posting && { status: body.posting.status, hidden: body.posting.hidden },
    latestDrop: body.latestDrop && { at: body.latestDrop.at, reason: body.latestDrop.reason },
  }
}

function toFiles(d: Omit<TailoredDocumentBody, "previewText">): DocumentFiles {
  return { kind: d.kind, careerProfileVersion: d.careerProfileVersion, createdAt: d.createdAt, pdfUrl: d.pdfUrl, docxUrl: d.docxUrl, ats: d.ats ?? null }
}

function toRow(row: DocumentsListResponse["rows"][number]): DocumentsListRow {
  return {
    applicationId: row.applicationId,
    company: row.company,
    roleTitle: row.roleTitle,
    requisitionId: row.requisitionId,
    pastedDescription: row.pastedDescription,
    coverLetterStatus: row.coverLetterStatus,
    resume: row.resume && toFiles(row.resume),
    coverLetter: row.coverLetter && toFiles(row.coverLetter),
  }
}
