import {
  AUTOMATIC_SUBMISSION_PATH,
  CSRF_HEADER,
  REASON_MAX,
  reasonRequestSchema,
  sampleResultSchema,
  setAutomaticRequestSchema,
  SUBMISSION_STATUS_PATH,
  SUBMISSIONS_PATH,
  submissionListResponseSchema,
  submissionListViewSchema,
  submissionSchema,
  submissionStatusSchema,
  type ApplicationDetail,
  type SampleResult,
  type Submission,
  type SubmissionStatus,
} from "@job-assistant/contracts"
import { http, HttpResponse, type JsonBodyType } from "msw"

import { apiErrorResponse, TEST_CSRF_TOKEN } from "./contract-handlers"
import type { DocumentsApi } from "./documents-api"

/**
 * An in-memory stand-in for the slice 5 API (api-contract.md v1.6.1), layered
 * on the slice 4 fake so Applications and their Submissions share one store.
 * Every JSON body is parsed with the contract schema before it is sent. The
 * fake decides nothing the backend decides: a sample approval returns
 * `nextSampleResult`, which a test sets.
 */
export interface SubmissionApiState {
  status: SubmissionStatus
  /** Submission per Application ID; missing means "not in submission". */
  submissions: Record<string, Submission>
  /** What the next sample approval ends as; updates the Submission and count. */
  nextSampleResult: (id: string) => { result: SampleResult["result"]; submission: Partial<Submission> }
}

const NOW = "2026-10-20T09:15:00.000Z"

export function submission(overrides: Partial<Submission> = {}): Submission {
  return {
    state: null,
    kind: null,
    attemptNumber: 0,
    submittedAt: null,
    submittedWatDay: null,
    evidence: null,
    captchaAfterSubmit: false,
    blockedReason: null,
    blockedSubReason: null,
    blockedDetail: null,
    blockedAt: null,
    queuedForWatDay: null,
    sample: null,
    declinedReason: null,
    manualCompletedAt: null,
    ...overrides,
  }
}

export const awaitingSample = (o: Partial<Submission> = {}) =>
  submission({ kind: "sample", sample: { state: "awaiting_review", rejectReason: null, counts: false }, ...o })

export const uncertain = (o: Partial<Submission> = {}) =>
  submission({ state: "uncertain", kind: "automatic", attemptNumber: 1, submittedAt: NOW, submittedWatDay: "2026-10-20", ...o })

export const blocked = (reason: NonNullable<Submission["blockedReason"]>, detail: string | null, o: Partial<Submission> = {}) =>
  submission({ state: "blocked", kind: "automatic", blockedReason: reason, blockedDetail: detail, blockedAt: NOW, ...o })

export function submissionStatus(overrides: Partial<SubmissionStatus> = {}): SubmissionStatus {
  return {
    automaticEnabled: false,
    gatePassedAt: null,
    careerProfileApproved: true,
    existingApplicationsCompletedAt: "2026-10-17T09:00:00.000Z",
    countingSamples: 2,
    requiredSamples: 5,
    todayWatDay: "2026-10-20",
    todayCount: 0,
    cap: 5,
    queuedForTomorrow: 0,
    globalPaused: false,
    ...overrides,
  }
}

export function createSubmissionApi(documents: DocumentsApi, initial: Partial<SubmissionApiState> = {}) {
  const state: SubmissionApiState = {
    status: submissionStatus(),
    submissions: {},
    nextSampleResult: () => ({
      result: "confirmed",
      submission: { state: "confirmed", submittedAt: NOW, submittedWatDay: "2026-10-20", evidence: { kind: "confirmation_page", text: "Thanks for applying", observedAt: NOW } },
    }),
    ...initial,
  }
  const requests = documents.requests
  const respond = <T,>(schema: { parse: (input: unknown) => T }, body: T, status = 200) =>
    HttpResponse.json(schema.parse(body) as JsonBodyType, { status, headers: { "cache-control": "no-store" } })
  const csrfRefused = (request: Request) => request.headers.get(CSRF_HEADER) !== TEST_CSRF_TOKEN
  const app = (id: unknown): ApplicationDetail | undefined => documents.state.applications.find((a) => a.id === id)
  const sub = (id: string) => (state.submissions[id] ??= submission())
  const record = (request: Request, body: unknown) => requests.push({ method: request.method, path: new URL(request.url).pathname, body })
  const summary = (a: ApplicationDetail) => {
    // eslint-disable-next-line @typescript-eslint/no-unused-vars
    const { documents: _documents, ...rest } = a
    return rest
  }

  /** Runs `change` for an existing Application and answers with its Submission. */
  const action = (path: string, change: (s: Submission, id: string, body: unknown) => Response | void, withBody = false) =>
    http.post(path, async ({ request, params }) => {
      if (csrfRefused(request)) return apiErrorResponse("csrf_invalid")
      const body = withBody ? await request.json().catch(() => undefined) : null
      record(request, body)
      const id = String(params.id)
      if (!app(id)) return apiErrorResponse("not_found")
      const refused = change(sub(id), id, body)
      if (refused) return refused
      return respond(submissionSchema, sub(id))
    })

  const readReason = (body: unknown): string | Response => {
    const parsed = reasonRequestSchema.safeParse(body)
    if (!parsed.success || parsed.data.reason.length > REASON_MAX) return apiErrorResponse("bad_request")
    if (parsed.data.reason.trim() === "") return apiErrorResponse("reason_empty")
    return parsed.data.reason.trim()
  }

  const handlers = [
    http.get(SUBMISSION_STATUS_PATH, () => respond(submissionStatusSchema, state.status)),
    http.put(AUTOMATIC_SUBMISSION_PATH, async ({ request }) => {
      if (csrfRefused(request)) return apiErrorResponse("csrf_invalid")
      const body = await request.json().catch(() => undefined)
      record(request, body)
      const parsed = setAutomaticRequestSchema.safeParse(body)
      if (!parsed.success) return apiErrorResponse("bad_request")
      if (parsed.data.enabled && state.status.gatePassedAt === null) return apiErrorResponse("gate_requirements_unmet")
      state.status = { ...state.status, automaticEnabled: parsed.data.enabled }
      return respond(submissionStatusSchema, state.status)
    }),
    http.get(SUBMISSIONS_PATH, ({ request }) => {
      const view = submissionListViewSchema.safeParse(new URL(request.url).searchParams.get("view"))
      if (!view.success) return apiErrorResponse("bad_request")
      const wants = (s: Submission) => {
        const held = s.state === "blocked" && s.blockedReason === "same_company_review"
        if (view.data === "held") return held
        if (view.data === "blocked") return s.state === "blocked" && !held
        if (view.data === "uncertain") return s.state === "uncertain"
        return s.state === "blocked" || s.state === "uncertain"
      }
      const rows = documents.state.applications
        .filter((a) => state.submissions[a.id] && wants(state.submissions[a.id]))
        .map((a) => ({ application: summary(a), submission: state.submissions[a.id] }))
      return respond(submissionListResponseSchema, { rows })
    }),
    http.get("/v1/applications/:id/submission", ({ params }) => {
      const id = String(params.id)
      if (!app(id)) return apiErrorResponse("not_found")
      return respond(submissionSchema, sub(id))
    }),
    http.post("/v1/applications/:id/sample/approve", ({ request, params }) => {
      if (csrfRefused(request)) return apiErrorResponse("csrf_invalid")
      record(request, null)
      const id = String(params.id)
      if (!app(id)) return apiErrorResponse("not_found")
      const s = sub(id)
      const result = (r: SampleResult["result"], alreadyDone: boolean) =>
        respond(sampleResultSchema, { result: r, alreadyDone, countingSamples: state.status.countingSamples, gatePassedAt: state.status.gatePassedAt })
      if (s.sample?.state === "approved") return result(resultOf(s), true)
      if (s.sample?.state !== "awaiting_review") return apiErrorResponse("not_a_sample")
      const next = state.nextSampleResult(id)
      if (next.result === "not_submitted") return result("not_submitted", false)
      const counts = next.result === "confirmed" || next.result === "uncertain"
      Object.assign(s, next.submission, { kind: "sample", sample: { state: "approved", rejectReason: null, counts } })
      if (counts) state.status = { ...state.status, countingSamples: state.status.countingSamples + 1 }
      return result(next.result, false)
    }),
    action("/v1/applications/:id/sample/reject", (s, _id, body) => {
      if (s.sample?.state === "rejected") return
      if (s.sample?.state !== "awaiting_review") return apiErrorResponse("not_a_sample")
      const reason = readReason(body)
      if (typeof reason !== "string") return reason
      s.sample = { state: "rejected", rejectReason: reason, counts: false }
    }, true),
    action("/v1/applications/:id/queue", (s) => {
      if (s.state === "queued") return
      if (s.state === "blocked" && s.blockedReason === "automation_incomplete") return apiErrorResponse("automation_incomplete_not_requeueable")
      Object.assign(s, { state: "queued", kind: "automatic", blockedReason: null, blockedSubReason: null, blockedDetail: null, blockedAt: null })
    }),
    action("/v1/applications/:id/mark-confirmed", (s) => {
      if (s.state === "confirmed") return
      if (s.state !== "uncertain") return apiErrorResponse("application_state_conflict")
      Object.assign(s, { state: "confirmed", evidence: { kind: "marked_confirmed", text: null, observedAt: NOW } })
    }),
    action("/v1/applications/:id/mark-not-submitted", (s) => {
      if (s.state === "confirmed" || s.state === "queued" || s.state === "not_submitted") return
      if (s.state !== "uncertain") return apiErrorResponse("application_state_conflict")
      const fresh = s.kind === "automatic" && s.attemptNumber < 2
      if (s.sample?.counts) {
        s.sample = { ...s.sample, counts: false }
        state.status = { ...state.status, countingSamples: state.status.countingSamples - 1 }
      }
      Object.assign(s, { state: fresh ? "queued" : "not_submitted" })
    }),
    action("/v1/applications/:id/manual-complete", (s) => {
      if (s.state === "manual") return
      if (s.state !== "blocked") return apiErrorResponse("application_state_conflict")
      Object.assign(s, { state: "manual", manualCompletedAt: NOW })
    }),
    action("/v1/applications/:id/same-company/approve", (s) => {
      if (s.state === "declined") return apiErrorResponse("posting_declined")
      if (s.state === "queued") return
      if (s.state !== "blocked" || s.blockedReason !== "same_company_review") return apiErrorResponse("application_state_conflict")
      Object.assign(s, { state: "queued", blockedReason: null, blockedDetail: null, blockedAt: null })
    }),
    action("/v1/applications/:id/same-company/decline", (s, _id, body) => {
      if (s.state === "declined") return
      if (s.state !== "blocked" || s.blockedReason !== "same_company_review") return apiErrorResponse("application_state_conflict")
      const reason = readReason(body)
      if (typeof reason !== "string") return reason
      Object.assign(s, { state: "declined", declinedReason: reason })
    }, true),
  ]
  return { state, requests, handlers }
}

function resultOf(s: Submission): SampleResult["result"] {
  if (s.state === "confirmed" || s.state === "uncertain" || s.state === "blocked") return s.state
  return "not_submitted"
}

export type SubmissionApi = ReturnType<typeof createSubmissionApi>

/** Read-only defaults: a fresh installation (gate pending, nothing in submission). */
export const freshSubmissionHandlers = [
  http.get(SUBMISSION_STATUS_PATH, () =>
    HttpResponse.json(submissionStatusSchema.parse(submissionStatus({ countingSamples: 0, careerProfileApproved: false, existingApplicationsCompletedAt: null })))
  ),
  http.get(SUBMISSIONS_PATH, () => HttpResponse.json(submissionListResponseSchema.parse({ rows: [] }))),
  // Slice 4 tests' Applications have not entered submission.
  http.get("/v1/applications/:id/submission", () => HttpResponse.json(submissionSchema.parse(submission()))),
]
