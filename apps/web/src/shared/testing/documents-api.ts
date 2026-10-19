import {
  APPLICATIONS_PATH,
  applicationDetailSchema,
  applicationsResponseSchema,
  applicationSummarySchema,
  CANDIDATE_CONTACT_PATH,
  candidateContactSchema,
  createApplicationRequestSchema,
  createApplicationResponseSchema,
  CSRF_HEADER,
  DOCUMENTS_PATH,
  documentDownloadPath,
  documentsListResponseSchema,
  type ApplicationDetail,
  type ApplicationSummary,
  type CandidateContact,
  type TailoredDocument,
} from "@job-assistant/contracts"
import { http, HttpResponse, type JsonBodyType } from "msw"

import { apiErrorResponse, TEST_CSRF_TOKEN } from "./contract-handlers"

/**
 * An in-memory stand-in for the slice 4 API (api-contract.md v1.5.0):
 * contact details, Applications, document generation, downloads and the
 * Documents list. Every JSON body is parsed with the contract schema before
 * it is sent. Downloads answer with the contract's headers and a tiny PDF.
 */
export interface DocumentsState {
  contact: CandidateContact | { fullName: ""; lines: [] }
  applications: ApplicationDetail[]
  /** Job Posting IDs that are `ranked`, so POST /v1/applications accepts them. */
  rankedPostingIds: string[]
  /** What a generation turns the Application into once it runs. */
  nextGeneration: (app: ApplicationDetail) => ApplicationDetail
}

const NOW = "2026-10-19T10:00:00.000Z"
let counter = 0
export const applicationId = () => `30000000-0000-4000-8000-${String(++counter).padStart(12, "0")}`

/** A minimal valid PDF, so a preview has real bytes. */
export const TINY_PDF = "%PDF-1.4\n1 0 obj<</Type/Catalog/Pages 2 0 R>>endobj\n2 0 obj<</Type/Pages/Kids[]/Count 0>>endobj\ntrailer<</Root 1 0 R>>\n%%EOF\n"

export function tailoredDocument(id: string, kind: TailoredDocument["kind"], version = 1): TailoredDocument {
  return {
    kind,
    careerProfileVersion: version,
    createdAt: NOW,
    pdfUrl: documentDownloadPath(id, kind, "pdf"),
    docxUrl: documentDownloadPath(id, kind, "docx"),
    previewText:
      kind === "resume"
        ? ["Ada Okafor", "Lagos, Nigeria · ada@example.com", "Summary", "Senior frontend engineer who builds products from scratch to production.", "Experience", "Built a React and TypeScript merchant dashboard from scratch to production at Brightwave Ltd"]
        : ["Ada Okafor", "Dear Acme Payments hiring team,", "I built a React and TypeScript merchant dashboard from scratch to production at Brightwave Ltd.", "Kind regards,", "Ada Okafor"],
  }
}

/** An Application with both documents ready, generated from Career Profile version 1. */
export function readyApplication(overrides: Partial<ApplicationDetail> = {}): ApplicationDetail {
  const id = overrides.id ?? applicationId()
  return {
    id,
    jobPostingId: "10000000-0000-4000-8000-000000000001",
    company: "Acme Payments",
    roleTitle: "Senior Frontend Engineer",
    requisitionId: "R-1042",
    applicationUrl: "https://boards.greenhouse.io/acme/jobs/1042",
    state: "documents_ready",
    careerProfileVersion: 1,
    blockedDocument: null,
    blockedClaim: null,
    failure: null,
    coverLetterStatus: "not_submitted",
    createdAt: NOW,
    updatedAt: NOW,
    documents: [tailoredDocument(id, "resume"), tailoredDocument(id, "cover_letter")],
    ...overrides,
  }
}

function summaryOf(app: ApplicationDetail): ApplicationSummary {
  // eslint-disable-next-line @typescript-eslint/no-unused-vars
  const { documents, ...summary } = app
  return summary
}

export function createDocumentsApi(initial: Partial<DocumentsState> = {}) {
  const state: DocumentsState = {
    contact: { fullName: "Ada Okafor", lines: ["Lagos, Nigeria", "ada@example.com"] },
    applications: [],
    rankedPostingIds: [],
    nextGeneration: (app) => readyApplication({ ...app, state: "documents_ready", careerProfileVersion: 1, documents: [tailoredDocument(app.id, "resume"), tailoredDocument(app.id, "cover_letter")] }),
    ...initial,
  }
  const requests: { method: string; path: string; body: unknown }[] = []
  const respond = <T,>(schema: { parse: (input: unknown) => T }, body: T, status = 200) =>
    HttpResponse.json(schema.parse(body) as JsonBodyType, { status, headers: { "cache-control": "no-store" } })
  const csrfRefused = (request: Request) => request.headers.get(CSRF_HEADER) !== TEST_CSRF_TOKEN
  const readJson = async (request: Request): Promise<unknown> => request.json().catch(() => undefined)
  const record = (request: Request, body: unknown) =>
    requests.push({ method: request.method, path: new URL(request.url).pathname, body })
  const find = (id: unknown) => state.applications.find((a) => a.id === id)
  /**
   * Generation finishes on the second detail read after it starts: the first
   * read (the refetch right after POST) still sees `generating`, as it would
   * while a background job runs; the next poll sees the result.
   */
  const pending = new Map<string, number>()

  const handlers = [
    http.get(CANDIDATE_CONTACT_PATH, () =>
      HttpResponse.json(state.contact.fullName === "" ? { fullName: "", lines: [] } : candidateContactSchema.parse(state.contact))
    ),
    http.put(CANDIDATE_CONTACT_PATH, async ({ request }) => {
      if (csrfRefused(request)) return apiErrorResponse("csrf_invalid")
      const body = await readJson(request)
      record(request, body)
      const parsed = candidateContactSchema.safeParse(body)
      if (!parsed.success) return apiErrorResponse("bad_request")
      state.contact = parsed.data
      return respond(candidateContactSchema, parsed.data)
    }),
    http.get(APPLICATIONS_PATH, () => respond(applicationsResponseSchema, { applications: state.applications.map(summaryOf) })),
    http.post(APPLICATIONS_PATH, async ({ request }) => {
      if (csrfRefused(request)) return apiErrorResponse("csrf_invalid")
      const body = await readJson(request)
      record(request, body)
      const parsed = createApplicationRequestSchema.safeParse(body)
      if (!parsed.success) return apiErrorResponse("bad_request")
      const existing = state.applications.find((a) => a.jobPostingId === parsed.data.jobPostingId)
      if (existing) return respond(createApplicationResponseSchema, { created: false, application: summaryOf(existing) })
      if (!state.rankedPostingIds.includes(parsed.data.jobPostingId)) return apiErrorResponse("application_not_eligible")
      const id = applicationId()
      const created = readyApplication({ id, jobPostingId: parsed.data.jobPostingId, state: "prepared", careerProfileVersion: null, documents: [] })
      state.applications.unshift(created)
      return respond(createApplicationResponseSchema, { created: true, application: summaryOf(created) }, 201)
    }),
    http.get(`${APPLICATIONS_PATH}/:id`, ({ params }) => {
      const app = find(params.id)
      if (!app) return apiErrorResponse("not_found")
      const reads = pending.get(app.id)
      if (reads !== undefined) {
        if (reads >= 1) {
          pending.delete(app.id)
          Object.assign(app, state.nextGeneration(app))
        } else pending.set(app.id, reads + 1)
      }
      return respond(applicationDetailSchema, app)
    }),
    http.post(`${APPLICATIONS_PATH}/:id/documents/generate`, ({ request, params }) => {
      if (csrfRefused(request)) return apiErrorResponse("csrf_invalid")
      record(request, null)
      const app = find(params.id)
      if (!app) return apiErrorResponse("not_found")
      if (state.contact.fullName === "") return apiErrorResponse("contact_details_missing")
      if (app.state !== "generating") {
        Object.assign(app, { state: "generating", documents: [], blockedDocument: null, blockedClaim: null, failure: null })
        pending.set(app.id, 0)
      }
      return respond(applicationSummarySchema, summaryOf(app), 202)
    }),
    http.get(`${APPLICATIONS_PATH}/:id/documents/:file`, ({ params }) => {
      const app = find(params.id)
      const match = /^(resume|cover-letter)\.(pdf|docx)$/.exec(String(params.file))
      if (!app || !match) return apiErrorResponse("not_found")
      const kind = match[1] === "resume" ? "resume" : "cover_letter"
      if (app.state !== "documents_ready" || !app.documents.some((d) => d.kind === kind)) return apiErrorResponse("document_not_available")
      const pdf = match[2] === "pdf"
      return new HttpResponse(pdf ? TINY_PDF : "PK-docx", {
        headers: {
          "content-type": pdf ? "application/pdf" : "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
          "content-disposition": `attachment; filename="${kind === "resume" ? "Resume" : "Cover letter"} - ${app.company ?? ""} - ${app.requisitionId}.${match[2]}"`,
          "x-content-type-options": "nosniff",
          "cache-control": "private, no-store",
          "content-security-policy": "sandbox; default-src 'none'",
        },
      })
    }),
    http.get(DOCUMENTS_PATH, () =>
      respond(documentsListResponseSchema, {
        rows: state.applications
          .filter((a) => a.documents.length > 0)
          .map((a) => {
            const strip = (kind: TailoredDocument["kind"]) => {
              const doc = a.documents.find((d) => d.kind === kind)
              if (!doc) return null
              // eslint-disable-next-line @typescript-eslint/no-unused-vars
              const { previewText, ...rest } = doc
              return rest
            }
            return {
              applicationId: a.id,
              company: a.company,
              roleTitle: a.roleTitle,
              requisitionId: a.requisitionId,
              coverLetterStatus: a.coverLetterStatus,
              resume: strip("resume"),
              coverLetter: strip("cover_letter"),
            }
          }),
      })
    ),
  ]

  return { state, requests, handlers }
}

export type DocumentsApi = ReturnType<typeof createDocumentsApi>

/** Read-only defaults: a contact with a name, no Applications. */
export const freshDocumentsHandlers = createDocumentsApi().handlers.filter((_, i) => i === 0 || i === 2 || i === 7)
